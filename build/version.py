#!/usr/bin/env python3
"""App version in one place: read, check and bump.

The version string is repeated in the AHK sources, the settings page and both READMEs
(tray tips, window titles, crash log lines, the per-version asset folder in Desktop.ahk).
Update.ahk AppVersion() is the source of truth; build/package.mjs reads it from there.

  python3 build/version.py            print the current version
  python3 build/version.py check      fail if any listed file mentions another app version
  python3 build/version.py set X.Y.Z  replace the current version everywhere it is listed

build/Test-Recovery.ps1 is deliberately not listed: its 5.4.0 is only a token passed to
ReplaceApp.ahk and echoed back by the fake EXE; it must match itself, not the app version.
"""
import pathlib, re, sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
FILES = sorted(p.name for p in ROOT.glob('*.ahk')) + [
    'UI/Settings.html', 'README.md', 'README.zh-TW.md', 'README-English.txt', '使用說明.txt']
# Other version numbers that legitimately appear in those files.
NOT_APP = {'2.0.2',          # #Requires AutoHotkey v2.0.2+
           '1.0.2903.40'}    # WebView2Loader.dll version
TOKEN = re.compile(r'(?<![\d.])(\d+)\.(\d+)\.(\d+)(?:\.(\d+))?(?![\d.])')


def current():
    m = re.search(r'^AppVersion\(\) => "(\d+\.\d+\.\d+)"', (ROOT / 'Update.ahk').read_text('utf-8'), re.M)
    if not m:
        sys.exit('AppVersion() not found in Update.ahk')
    return m.group(1)


def valid(v):
    parts = v.split('.')
    return len(parts) == 3 and all(p.isdigit() and str(int(p)) == p and int(p) <= 65535 for p in parts)


def check(ver):
    bad = []
    for name in FILES:
        for n, line in enumerate((ROOT / name).read_text('utf-8-sig').splitlines(), 1):
            for m in TOKEN.finditer(line):
                three = '.'.join(m.group(1, 2, 3))
                if m.group(0) in NOT_APP:
                    continue
                if three == ver and m.group(4) in (None, '0'):
                    continue
                bad.append(f'{name}:{n}: {m.group(0)}')
    return bad


def main():
    args = sys.argv[1:]
    ver = current()
    if not args:
        print(ver)
    elif args[0] == 'check':
        bad = check(ver)
        for b in bad:
            print('version mismatch ->', b)
        if bad:
            sys.exit(f'{len(bad)} place(s) do not say {ver}')
        print(f'OK: all listed files say {ver}')
    elif args[0] == 'set' and len(args) == 2:
        new = args[1]
        if not valid(new):
            sys.exit('version must be X.Y.Z, each 0-65535 without leading zeros')
        if check(ver):
            sys.exit('run "check" first: the files are already inconsistent')
        pat = re.compile(r'(?<![\d.])' + re.escape(ver) + r'(?=(?:\.0)?(?![\d.]))')
        total = 0
        for name in FILES:
            p = ROOT / name
            raw = p.read_bytes()
            bom = raw.startswith(b'\xef\xbb\xbf')
            text, n = pat.subn(new, raw.decode('utf-8-sig'))
            if n:
                p.write_bytes((b'\xef\xbb\xbf' if bom else b'') + text.encode('utf-8'))
                total += n
                print(f'{name}: {n}')
        if check(new):
            sys.exit('bump left inconsistent versions')
        print(f'{ver} -> {new}: {total} replacement(s)')
    else:
        sys.exit(__doc__)


if __name__ == '__main__':
    main()
