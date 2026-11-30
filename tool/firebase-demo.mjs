import assert from 'node:assert/strict';
import { randomBytes } from 'node:crypto';
import { readFile, writeFile } from 'node:fs/promises';

const project = 'worganice-rebuild-2026';
const config = JSON.parse((await readFile('.local/firebase-web.json', 'utf8')).replace(/^\uFEFF/, '')).sdkConfig;
assert.equal(config.projectId, project);
const database = `https://${project}-default-rtdb.asia-southeast1.firebasedatabase.app`;
const accountFile = '.local/demo-accounts.json';
const phase = process.argv[2];

async function auth(email, password, action = 'signInWithPassword') {
  const url = new URL(`https://identitytoolkit.googleapis.com/v1/accounts:${action}`);
  url.searchParams.set('key', config.apiKey);
  const response = await fetch(url, {
    method: 'POST', headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify({ email, password, returnSecureToken: true }),
    signal: AbortSignal.timeout(12000),
  });
  const result = await response.json();
  if (!response.ok) throw new Error(`Firebase Auth ${action} HTTP ${response.status}: ${result.error?.message?.split(' : ')[0]}`);
  return result;
}

if (phase === 'prepare') {
  let accounts;
  try { accounts = JSON.parse(await readFile(accountFile,'utf8')); }
  catch (error) {
    if (error.code !== 'ENOENT') throw error;
    const suffix = randomBytes(3).toString('hex');
    accounts = Object.fromEntries(['admin', 'c1', 'c2'].map(role => [role, {
      email: `wo-${role}-${suffix}@example.com`, password: randomBytes(20).toString('base64url'),
    }]));
    await writeFile(accountFile, JSON.stringify(accounts,null,2), { flag:'wx' });
  }
  const profiles = {};
  for (const [role, account] of Object.entries(accounts)) {
    let identity;
    try { identity = await auth(account.email,account.password,'signUp'); }
    catch (error) { if (!error.message.includes('EMAIL_EXISTS')) throw error; identity = await auth(account.email,account.password); }
    profiles[identity.localId] = { active:true, role:role === 'admin' ? 'ADMIN_WO' : 'CLIENT', ...(role === 'admin' ? {} : { client_id:role }) };
  }
  const workspace = JSON.parse((await readFile('.local/demo-workspace.json','utf8')).replace(/^\uFEFF/, ''));
  await writeFile('.local/demo-seed.json', JSON.stringify({ profiles, workspace }));
  await writeFile('.local/firebase-build.json', JSON.stringify({ FIREBASE_API_KEY:config.apiKey, FIREBASE_DATABASE_URL:database }));
  console.log('Created or signed in three synthetic accounts and prepared the RTDB seed.');
} else if (phase === 'verify') {
  const accounts = JSON.parse(await readFile(accountFile,'utf8'));
  async function request(path, identity, options = {}) {
    const url = new URL(`${database}/${path}.json`);
    if (identity) url.searchParams.set('auth', identity.idToken);
    const response = await fetch(url, { ...options, signal: AbortSignal.timeout(12000) });
    return { status:response.status, json:await response.json(), etag:response.headers.get('etag') };
  }
  const loggedIn = Object.fromEntries(await Promise.all(Object.entries(accounts).map(async ([role,a]) => [role,await auth(a.email,a.password)])));
  const workspace = await request('workspace',loggedIn.admin,{ headers:{'X-Firebase-ETag':'true'} });
  assert.equal(workspace.status,200);
  console.log('PASS cloud Admin authenticates and can read workspace');
  assert.ok(workspace.etag);
  const rewrite = await request('workspace',loggedIn.admin,{
    method:'PUT', headers:{'Content-Type':'application/json', 'if-match':workspace.etag}, body:JSON.stringify(workspace.json),
  });
  assert.equal(rewrite.status,200);
  assert.deepEqual(rewrite.json,workspace.json);
  console.log('PASS cloud Admin can save the unchanged demo workspace with its ETag');
  for (const [client,other,event] of [['c1','c2','e1'],['c2','c1','e2']]) {
    const identity = loggedIn[client];
    const current = await request(`workspace/views/${client}`,identity);
    assert.equal(current.status,200);
    assert.deepEqual(current.json.events.map(e=>e.id),[event]);
    assert.equal((await request(`workspace/views/${other}`,identity)).status,401);
    assert.equal((await request(`workspace/views/${client}`,identity,{
      method:'PUT', headers:{'Content-Type':'application/json'}, body:JSON.stringify(current.json),
    })).status,401);
    console.log(`PASS cloud ${client} receives only its linked event`);
    console.log(`PASS cloud ${client} is read-only`);
  }
  assert.equal((await request('workspace',null)).status,401);
  console.log('PASS cloud anonymous workspace request is denied');
} else {
  throw new Error('Use prepare or verify.');
}
