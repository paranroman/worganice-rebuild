import argparse
import json
import re
import subprocess
import time
import xml.etree.ElementTree as ET
from pathlib import Path


PACKAGE = 'id.worganice.worganice_rebuild'
ACTIVITY = f'{PACKAGE}/.MainActivity'
XML = '/data/local/tmp/worganice-smoke.xml'


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument('--adb', required=True)
    parser.add_argument('--apk', required=True)
    parser.add_argument('--evidence', type=Path, required=True)
    parser.add_argument('--accounts', type=Path)
    parser.add_argument('--rose', action='store_true')
    args = parser.parse_args()
    args.evidence.mkdir(parents=True, exist_ok=True)

    def adb(*command):
        result = subprocess.run([args.adb, *command], capture_output=True, timeout=45)
        if result.returncode != 0:
            raise RuntimeError(f'ADB {command[0]} failed with exit code {result.returncode}')
        return result.stdout

    def snapshot():
        foreground = adb('shell', 'dumpsys', 'activity', 'activities').decode(errors='replace')
        active = [line for line in foreground.splitlines() if 'ResumedActivity' in line]
        if not any(PACKAGE in line for line in active):
            raise AssertionError('WOrganice is not resumed. Unlock the Android device and open WOrganice.')
        adb('shell', 'uiautomator', 'dump', XML)
        root = ET.fromstring(adb('exec-out', 'cat', XML))
        return [n.attrib for n in root.iter('node') if n.get('package') == PACKAGE]

    def nodes_for(text, nodes):
        return [n for n in nodes if text in ' '.join(n.get('text', '').split()) or text in ' '.join(n.get('content-desc', '').split())]

    def observe(text, retries=4):
        for _ in range(retries):
            state = snapshot()
            if nodes_for(text, state):
                return state
            time.sleep(.4)
        raise AssertionError(f'Expected WOrganice view to contain {text!r}')

    def tap_node(node):
        left, top, right, bottom = map(int, re.findall(r'\d+', node['bounds']))
        adb('shell', 'input', 'tap', str((left + right)//2), str((top + bottom)//2))

    def tap(text):
        state = observe(text)
        eligible = nodes_for(text, state)
        exact = [n for n in eligible if text in (n.get('text'), n.get('content-desc'))]
        tap_node((exact or eligible)[0])

    def capture(name):
        (args.evidence / f'{name}.png').write_bytes(adb('exec-out', 'screencap', '-p'))

    print('Android', adb('shell', 'getprop', 'ro.build.version.release').decode().strip(), flush=True)
    print('Model', adb('shell', 'getprop', 'ro.product.model').decode().strip(), flush=True)
    install = adb('install','-r','--no-streaming',args.apk).decode().strip()
    assert 'Success' in install, install
    print('PASS APK installed', flush=True)
    adb('shell','am','force-stop',PACKAGE)
    launch = adb('shell','am','start','-W','-n',ACTIVITY).decode().strip()
    assert 'Status: ok' in launch, launch
    observe('Selamat datang' if args.rose else 'Coba dengan data contoh')
    print('PASS app launched and demo entry appeared', flush=True)
    capture('android-01-login')

    admin_button = 'Masuk sebagai Admin • demo' if args.rose else 'Admin WO'
    dashboard = 'Hari istimewa, tertata rapi.' if args.rose else 'Dashboard Admin'
    event_a = 'Alya & Raka' if args.rose else 'Pernikahan Alya & Raka'
    event_b = 'Nadia & Dimas' if args.rose else 'Pernikahan Nadia & Dimas'

    def tap_client(role):
        if args.rose:
            tap('Masuk sebagai Klien • demo')
        tap(role)

    tap(admin_button)
    observe(dashboard)
    capture('android-02-admin')
    tap(event_a)
    observe('Rp12.500.000')
    print('PASS Admin opened event and saw expected Rp12.500.000 estimate', flush=True)
    capture('android-03-estimate')

    tap('Keluar')
    tap_client('Klien Alya & Raka')
    state = observe(event_a)
    assert not nodes_for(event_b, state)
    capture('android-04-client-a')
    if args.rose:
        for tab, title in [('Paket','Paket pilihan kalian'),('Persiapan','Persiapan hari bahagia'),('Vendor','Partner hari kalian')]:
            tap(tab)
            observe(title)
            capture('android-client-' + tab.lower())
        print('PASS separate client package, preparation, and vendor screens', flush=True)
    tap('Keluar')
    tap_client('Klien Nadia & Dimas')
    state = observe(event_b)
    assert not nodes_for(event_a, state)
    print('PASS sample clients saw different linked events', flush=True)
    capture('android-05-client-b')
    tap('Keluar')

    if args.accounts:
        accounts = json.loads(args.accounts.read_text(encoding='utf-8'))
        for role, expected in [
            ('admin', dashboard),
            ('c1', event_a),
            ('c2', event_b),
        ]:
            observe('Masuk ke Firebase')
            for is_password, key in [('false','email'),('true','password')]:
                fields = [n for n in snapshot() if n.get('class') == 'android.widget.EditText' and n.get('password') == is_password]
                assert len(fields) == 1, f'Expected Firebase {key} field'
                tap_node(fields[0])
                value = accounts[role][key]
                adb('shell', 'input', 'text', value)
                adb('shell','input','keyevent','4')
            tap('Masuk ke Firebase')
            state = observe(expected, retries=7)
            role_header = 'RUANG ADMIN WO' if role == 'admin' else 'RUANG KLIEN'
            assert nodes_for(role_header if args.rose else 'Firebase', state), 'Expected signed-in workspace'
            print(f'PASS Android Firebase login and expected workspace for {role}', flush=True)
            capture(f'android-firebase-{role}')
            tap('Keluar')

    tap(admin_button)
    observe(dashboard)
    print('PASS returned to Admin dashboard for presentation', flush=True)


if __name__ == '__main__':
    main()
