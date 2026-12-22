#!/usr/bin/env python3
"""Assemble the unsigned ClaudeVoiceInputPlus-vX.Y.Z-Windows-x64.zip (ten files, same order
and layout as v5.4.0). build/sign.mjs then appends Publisher.sha256 and signs it.

Python zipfile instead of the zip command: it marks non-ASCII names (使用說明.txt) as UTF-8,
which Windows Explorer and Update.ahk's tar.exe extraction both need. No archive comment,
because Publisher.html / sign.mjs expect the end record to be the last 22 bytes.

  python3 build/windows_zip.py <ClaudeVoiceInputPlus.exe> <README.html> <out dir>
"""
import hashlib, pathlib, sys, zipfile

ROOT = pathlib.Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / 'build'))
from version import current  # noqa: E402

# Copied unchanged from the source tree (the release checks compare them byte-for-byte).
SOURCE_FILES = ['LICENSE', 'NOTICE.txt', 'README-English.txt', '使用說明.txt',
                'Licenses/AutoHotkey.txt', 'UI/WebView2-LICENSE.txt', 'THIRD_PARTY.md']


def main():
    if len(sys.argv) != 4:
        sys.exit(__doc__)
    exe, readme, out = map(pathlib.Path, sys.argv[1:])
    ver = current()
    exe_bytes = exe.read_bytes()
    entries = [('ClaudeVoiceInputPlus.exe', exe_bytes),
               ('SHA256SUMS.txt', f'{hashlib.sha256(exe_bytes).hexdigest()}  ClaudeVoiceInputPlus.exe\n'.encode()),
               (f'ClaudeVoiceInputPlus-v{ver}-README.html', readme.read_bytes())]
    entries += [(name, (ROOT / name).read_bytes()) for name in SOURCE_FILES]
    out.mkdir(parents=True, exist_ok=True)
    target = out / f'ClaudeVoiceInputPlus-v{ver}-Windows-x64.zip'
    if target.exists():
        sys.exit(f'{target} already exists')
    with zipfile.ZipFile(target, 'w', zipfile.ZIP_DEFLATED, compresslevel=9) as z:
        for name, data in entries:
            z.writestr(zipfile.ZipInfo(name, date_time=(2026, 1, 1, 0, 0, 0)), data, zipfile.ZIP_DEFLATED)
    if target.stat().st_size >= 62 * 1024 * 1024:
        sys.exit('Windows ZIP is over 62 MB')
    print(target)


if __name__ == '__main__':
    main()
