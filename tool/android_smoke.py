import argparse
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
    args = parser.parse_args()
    args.evidence.mkdir(parents=True, exist_ok=True)

    def adb(*command):
        result = subprocess.run([args.adb, *command], capture_output=True, check=True, timeout=45)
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
        return [n for n in nodes if text in n.get('text', '') or text in n.get('content-desc', '')]

    def observe(text, retries=4):
        for _ in range(retries):
            state = snapshot()
            if nodes_for(text, state):
                return state
            time.sleep(.4)
        raise AssertionError(f'Expected WOrganice view to contain {text!r}')

    def tap(text):
        state = observe(text)
        eligible = nodes_for(text, state)
        exact = [n for n in eligible if text in (n.get('text'), n.get('content-desc'))]
        node = (exact or eligible)[0]
        left, top, right, bottom = map(int, re.findall(r'\d+', node['bounds']))
        adb('shell', 'input', 'tap', str((left + right)//2), str((top + bottom)//2))

    def capture(name):
        (args.evidence / f'{name}.png').write_bytes(adb('exec-out', 'screencap', '-p'))

    print('Android', adb('shell', 'getprop', 'ro.build.version.release').decode().strip(), flush=True)
    print('Model', adb('shell', 'getprop', 'ro.product.model').decode().strip(), flush=True)
    install = adb('install','-r','--no-streaming',args.apk).decode().strip()
    assert 'Success' in install, install
    print('PASS APK installed', flush=True)
    launch = adb('shell','am','start','-W','-n',ACTIVITY).decode().strip()
    assert 'Status: ok' in launch, launch
    observe('Coba dengan data contoh')
    print('PASS app launched and demo entry appeared', flush=True)
    capture('android-01-login')

    tap('Admin WO')
    observe('Dashboard Admin')
    capture('android-02-admin')
    tap('Pernikahan Alya & Raka')
    observe('Rp12.500.000')
    print('PASS Admin opened event and saw expected Rp12.500.000 estimate', flush=True)
    capture('android-03-estimate')

    tap('Keluar')
    tap('Klien Alya & Raka')
    state = observe('Pernikahan Alya & Raka')
    assert not nodes_for('Pernikahan Nadia & Dimas', state)
    capture('android-04-client-a')
    tap('Keluar')
    tap('Klien Nadia & Dimas')
    state = observe('Pernikahan Nadia & Dimas')
    assert not nodes_for('Pernikahan Alya & Raka', state)
    print('PASS sample clients saw different linked events', flush=True)
    capture('android-05-client-b')
    tap('Keluar')
    tap('Admin WO')
    observe('Dashboard Admin')
    print('PASS returned to Admin dashboard for presentation', flush=True)


if __name__ == '__main__':
    main()
