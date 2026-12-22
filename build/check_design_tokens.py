#!/usr/bin/env python3
"""設計 token 守門（docs/設計說明.md 第 11 節）。

抓「又在元件裡寫死顏色／間距」：
  1. UI/Settings.html 的 <style>：色碼只准出現在 :root；margin／padding／gap 的 px 要是 4 的倍數
     （鐘面預覽 .clock／.digit／.bg／.over 例外：它照實際鐘面的比例畫）；要有 prefers-reduced-motion。
  2. UI/Settings.html 的 <script>：色碼只准出現在 CANVAS_COLORS 那一行。
  3. *.ahk：顏色只准寫在 Theme.ahk。非顏色的十六進位常數（視窗樣式、HRESULT、遮罩、點陣運算碼）列在 NOT_COLORS。
用法：python3 build/check_design_tokens.py [repo 目錄]；全部通過印 OK、結束碼 0。
"""
import re, sys, pathlib

root = pathlib.Path(sys.argv[1] if len(sys.argv) > 1 else pathlib.Path(__file__).resolve().parent.parent)
problems = []

# 不是顏色的十六進位常數（出現在哪裡、做什麼）
NOT_COLORS = {
    '0x08000020', '0x08080020', '0x08080000',  # 擴充視窗樣式 WS_EX_*（Gui 選項 +E0x…）
    '0x100000',                                 # Guard.ahk：SYNCHRONIZE 權限
    '0xCC0020',                                 # SRCCOPY 點陣運算碼
    '0x80004002', '0x80004005',                 # HRESULT E_NOINTERFACE／E_FAIL
    '0xFFFFFFFF', '0xffffffff', '0x7FFFFFFF',   # 位元遮罩
    '0x31415352',                               # 'RSA1' BCrypt 公鑰標頭
}
HEX_RE = re.compile(r'#[0-9a-fA-F]{3,8}(?![0-9a-fA-F\w])')
COLOR_FUNC_RE = re.compile(r'\b(rgba?|hsla?)\(\s*\d')

# ---- 1. 樣式表 ----
html = (root / 'UI/Settings.html').read_text(encoding='utf-8')
css = html[html.index('<style>') + 7:html.index('</style>')]
css_nodata = re.sub(r'url\(data:[^)]*\)', 'url()', css)
root_block = re.search(r':root\{[^}]*\}', css_nodata)
if not root_block:
    problems.append('Settings.html：沒有 :root token 區塊')
rest = css_nodata.replace(root_block.group(0), '') if root_block else css_nodata
for m in HEX_RE.finditer(rest):
    ctx = rest[max(0, m.start() - 60):m.end()].split('}')[-1]
    problems.append(f'Settings.html <style>：寫死色碼 {m.group(0)}（…{ctx}）')
for m in COLOR_FUNC_RE.finditer(rest):
    problems.append(f'Settings.html <style>：寫死顏色函式 {rest[m.start():m.start()+30]}')
SPACING_SKIP = re.compile(r'\.clock|\.digit|\.bg\b|\.over')
for rule in re.finditer(r'([^{}]+)\{([^{}]*)\}', rest):
    sel, body = rule.group(1).strip(), rule.group(2)
    if SPACING_SKIP.search(sel) or sel.startswith('@'):
        continue
    for decl in body.split(';'):
        if ':' not in decl:
            continue
        k, v = decl.split(':', 1)
        if not re.fullmatch(r'(margin|padding|gap|row-gap|column-gap)(-[a-z-]+)?', k.strip()):
            continue
        for px in re.findall(r'(?<![\w.-])(\d+(?:\.\d+)?)px', v):
            # 1px／3px 是控制項內部（色票內距、開關圓鈕）的例外，見設計說明 11.2
            if float(px) % 4 and not (sel, k.strip()) in {('.switch', 'padding'), ('.line input[type=color]', 'padding')}:
                problems.append(f'Settings.html：{sel} {k.strip()}: {v.strip()}（不在 4 的格線上）')
if 'prefers-reduced-motion' not in css:
    problems.append('Settings.html：沒有 prefers-reduced-motion 規則')

# ---- 2. 頁面程式 ----
scripts = re.findall(r'<script>(.*?)</script>', html[html.index('</style>'):], re.S)
for sc in scripts:
    for line in sc.split('\n'):
        if 'const CANVAS_COLORS=' in line:
            continue
        for m in HEX_RE.finditer(line):
            problems.append(f'Settings.html <script>：寫死色碼 {m.group(0)}（{line.strip()[:80]}）')
        if re.search(r"rgba?\(\s*\d", line):
            problems.append(f'Settings.html <script>：寫死 rgb 顏色（{line.strip()[:80]}）')

# ---- 3. AHK ----
AHK_RES = [
    (re.compile(r'\b0x[0-9A-Fa-f]{6}(?:[0-9A-Fa-f]{2})?\b'), '十六進位色碼'),
    (re.compile(r'"[0-9A-Fa-f]{6}"'), 'RRGGBB 字串'),
    (re.compile(r'(?<=[\s"])c[0-9A-Fa-f]{6}\b'), 'Gui 選項色 c…'),
]
for f in sorted(root.glob('*.ahk')):
    if f.name in ('Theme.ahk', 'Assets.ahk'):
        continue
    for n, line in enumerate(f.read_text(encoding='utf-8-sig').splitlines(), 1):
        code = line.split(' ;')[0]
        for rx, what in AHK_RES:
            for m in rx.finditer(code):
                if m.group(0) in NOT_COLORS:
                    continue
                problems.append(f'{f.name}:{n}：{what} {m.group(0)}（顏色請放 Theme.ahk）')

if problems:
    print('\n'.join('FAIL ' + p for p in problems))
    sys.exit(1)
print('OK 設計 token 檢查通過')
