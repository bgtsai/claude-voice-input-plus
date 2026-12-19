from pathlib import Path
p=Path(__file__).resolve().parent.parent
for f in p.glob('*.ahk'):f.write_text(f.read_text(encoding='utf-8-sig'),encoding='utf-8-sig',newline='\r\n')
s='; Files used by the compiled edition. Launch from source uses the originals.\nDeployAssets(dst) {\n'
for f in sorted(p.rglob('*')):
 if not f.is_file() or f.name not in ['Guard.ahk','ReplaceApp.ahk'] and (f.suffix=='.ahk' or f.relative_to(p).parts[0] not in ['Icons','Licenses','UI'] and f.suffix not in ['.wav','.bmp','.ico']):continue
 name=str(f.relative_to(p)).replace('/','\\')
 s+=f'    if !FileExist(dst "\\{name}") || FileGetSize(dst "\\{name}")!={f.stat().st_size}\n        FileInstall("{name}",dst "\\{name}",1)\n'
s+='}\n'
(p/'Assets.ahk').write_text(s,encoding='utf-8-sig',newline='\r\n')
