#!/usr/bin/env python3
"""Build the offline bilingual ClaudeVoiceInputPlus-vX.Y.Z-README.html for the Windows ZIP.

Same shape as the hand-made v5.4.0 file: one self-contained page, Traditional Chinese
article first (#zh, shown when the URL ends in #zh) and English (#en, default); images and
linked repo files are embedded as data: URLs so the page works without network access.
Needs pandoc (apt install pandoc).

  python3 build/readme_html.py <out.html>
"""
import base64, html, mimetypes, pathlib, re, subprocess, sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / 'build'))
from version import current  # noqa: E402

STYLE = ('body{color:#24292f;font:16px/1.6 "Segoe UI","Microsoft JhengHei","Noto Sans CJK TC",sans-serif;max-width:900px;margin:30px auto;padding:0 20px 90px}'
         'article{display:none}article>p:first-child a{display:inline-block;padding:6px 10px}#zh:target, #en{display:block}#zh:target+#en{display:none}'
         'a{color:#0969da;text-decoration:none}a:hover{text-decoration:underline}img{max-width:100%;height:auto;border-radius:10px}'
         'h2{border-bottom:1px solid #ddd;padding-bottom:8px;margin-top:34px}h1{margin:0}'
         'blockquote{margin:24px 0;padding:1px 20px;border-left:4px solid #d36b3d;background:#ffefe520}'
         'table{border-collapse:collapse;width:100%}tr:nth-child(2n){background:#8881}td,th{border:1px solid #8885;padding:10px 14px}td:first-child{width:26%}'
         'li{margin:7px 0}code{background:#8882;padding:3px;overflow-wrap:anywhere}details{margin:18px 0}summary{cursor:pointer;color:#0969da}'
         ' @media(prefers-color-scheme:dark){body{background:#0d1117;color:#e6edf3}a,summary{color:#69adff}}')
TYPES = {'.md': 'text/markdown', '.txt': 'text/plain', '.py': 'text/x-python', '': 'text/plain',
         '.png': 'image/png', '.gif': 'image/gif', '.webp': 'image/webp'}


def data_url(rel):
    p = (ROOT / rel).resolve()
    if ROOT not in p.parents or not p.is_file():
        sys.exit(f'README links to a missing file: {rel}')
    mime = TYPES.get(p.suffix.lower()) or mimetypes.guess_type(p.name)[0] or 'application/octet-stream'
    return f'data:{mime};base64,' + base64.b64encode(p.read_bytes()).decode()


def render(md_name, own_id, other_md, other_id):
    body = subprocess.run(['pandoc', '-f', 'gfm', '-t', 'html', '--wrap=none', str(ROOT / md_name)],
                          check=True, capture_output=True, text=True, encoding='utf-8').stdout
    body = body.replace(f'href="{other_md}"', f'href="#{other_id}"')

    def src(m):
        return f'src="{data_url(html.unescape(m.group(1)))}"'
    body = re.sub(r'src="(?!https?:|data:)([^"]+)"', src, body)

    def link(m):
        rel = html.unescape(m.group(1))
        if rel.startswith('#'):
            return m.group(0)
        return f'download="{html.escape(pathlib.PurePosixPath(rel).name)}" href="{data_url(rel)}"'
    body = re.sub(r'href="(?!https?:|mailto:|data:|#)([^"]+)"', link, body)
    lang = ' lang="zh-Hant"' if own_id == 'zh' else ''
    return f'<article{lang} id="{own_id}">{body}</article>'


def main():
    if len(sys.argv) != 2:
        sys.exit(__doc__)
    ver = current()
    page = ('<!doctype html><html lang="en"><meta charset=utf-8>'
            f'<title>Claude Voice Input Plus · {ver}</title>'
            '<meta name="viewport" content="width=device-width,initial-scale=1">'
            f'<style>{STYLE}</style>'
            + render('README.zh-TW.md', 'zh', 'README.md', 'en')
            + render('README.md', 'en', 'README.zh-TW.md', 'zh')
            + '</html>')
    left = re.findall(r'(?:src|href)="(?!https?:|data:|#|mailto:)[^"]+"', page)
    if left:
        sys.exit(f'unresolved local references: {left[:5]}')
    pathlib.Path(sys.argv[1]).write_text(page, encoding='utf-8')
    print(f'{sys.argv[1]}: {len(page.encode()):,} bytes')


if __name__ == '__main__':
    main()
