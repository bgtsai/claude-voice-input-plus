import * as PE from 'pe-library';
import * as RE from 'resedit';
import fs from 'node:fs';
import path from 'node:path';
import {createHash} from 'node:crypto';
import {fileURLToPath} from 'node:url';
const root=path.resolve(path.dirname(fileURLToPath(import.meta.url)),'..');
const file=name=>fs.readFileSync(path.join(root,name.replaceAll('\\','/')));
const text=name=>file(name).toString('utf8').replace(/^\uFEFF/,'').replace(/\r?\n/g,'\r\n');
// Version comes from Update.ahk AppVersion() (single source, see build/version.py).
const version=/^AppVersion\(\) => "(\d+)\.(\d+)\.(\d+)"/m.exec(text('Update.ahk'));
if(!version)throw Error('AppVersion() not found in Update.ahk');
const [ver,major,minor,patch]=[version.slice(1).join('.'),...version.slice(1).map(Number)];
const base=fs.readFileSync(process.argv[2]);
if(createHash('sha256').update(base).digest('hex')!=='30305c37179b77b78ab05020df4948bcc7e1956065774cffbb5820a4ca8a8479')throw Error('Expected the official v2.0.34 AutoHotkey64.exe');
const exe=PE.NtExecutable.from(base);
const res=PE.NtExecutableResource.from(exe);
const icon=RE.Data.IconFile.from(file('ClaudeVoiceInputPlus.ico'));
RE.Resource.IconGroupEntry.replaceIconsForResource(res.entries,159,1033,icon.icons.map(x=>x.data));
const vi=RE.Resource.VersionInfo.fromEntries(res.entries)[0];
vi.setFileVersion(major,minor,patch,0,1033);vi.setProductVersion(major,minor,patch,0,1033);
for(const lang of vi.getAllLanguagesForStringValues()){
 vi.setStringValues(lang,{FileDescription:'Claude Voice Input Plus',ProductName:'Claude Voice Input Plus',CompanyName:'Claude Voice Input Plus contributors',InternalName:'ClaudeVoiceInputPlus',OriginalFilename:'ClaudeVoiceInputPlus.exe',FileVersion:ver,ProductVersion:ver});
}
vi.outputToResourceEntries(res.entries);
const rc=(id,bin)=>res.entries.push({type:10,id,lang:1033,codepage:0,bin:Uint8Array.from(bin).buffer});
const script=text('ClaudeVoiceInputPlus.ahk').replace(/^#Include[ \t]+([^\r\n]+)/gm,(_,name)=>text(name.trim()));
if(/^#Include/m.test(script))throw Error('Unexpected include');
rc(1,Buffer.from(script,'utf8'));
for(const [,name] of script.matchAll(/^\s*FileInstall\("([^"]+)"/gm))rc(name.toUpperCase(),file(name));
res.outputResource(exe);
exe.newHeader.optionalHeader.checkSum=1;
fs.writeFileSync(process.argv[3]||'ClaudeVoiceInputPlus.exe',Buffer.from(exe.generate()));
