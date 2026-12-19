# Run under Windows PowerShell 5.1. Supply the Windows EXE from the same build.
# No GitHub access, production settings, elevation or execution-policy changes.
param([Parameter(Mandatory=$true)][string] $AppExe)
$ErrorActionPreference = 'Stop'
$exe = (Resolve-Path -LiteralPath $AppExe).Path
$oldLocal = $env:LOCALAPPDATA
$temp = Join-Path ([IO.Path]::GetTempPath()) ('CVIP-test-' + [Guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $temp | Out-Null
$finished = $false
try {
    $env:LOCALAPPDATA = $temp
    $root = Join-Path $temp 'ClaudeVoiceInputPlus'
    $fixture = @'
using System;
using System.IO;
using System.Threading;
class Fixture {
  static void Main(string[] args) {
    string root=Path.Combine(Environment.GetEnvironmentVariable("LOCALAPPDATA"),"ClaudeVoiceInputPlus");
    if(args.Length==1 && args[0]=="hold"){
      for(int i=0;i<300 && !File.Exists(Path.Combine(root,"exit"));i++)Thread.Sleep(100);
    } else if(args.Length==2 && args[0]=="--updated"){
      string dir=Path.Combine(root,"Updates",args[1]);
      if(File.Exists(Path.Combine(root,"fail"))){
        File.WriteAllText(Path.Combine(root,"Settings.ini"),"failed migration");
        return;
      }
      File.WriteAllText(Path.Combine(dir,"ready"),"5.4.0");
      Thread.Sleep(3500);
    } else File.WriteAllText(Path.Combine(root,"reopened"),"ok");
  }
}
'@
    $one = Join-Path $temp 'original.exe'
    $two = Join-Path $temp 'candidate.exe'
    Add-Type -TypeDefinition $fixture -OutputAssembly $one -OutputType ConsoleApplication
    Add-Type -TypeDefinition ($fixture.Replace('class Fixture','class Candidate')) -OutputAssembly $two -OutputType ConsoleApplication
    $target = Join-Path $temp 'CVIP fixture.exe'
    foreach ($case in @('ok','fail')) {
        $token = '20000101000000-1234-' + (Get-Random -Minimum 100000 -Maximum 999999)
        $dir = Join-Path $root "Updates\$token"
        New-Item -ItemType Directory -Path $dir -Force | Out-Null
        Copy-Item -LiteralPath "$PSScriptRoot\..\ReplaceApp.ahk" -Destination $dir
        Copy-Item -LiteralPath $exe -Destination "$dir\Runner.exe"
        Copy-Item -LiteralPath $one -Destination $target -Force
        Copy-Item -LiteralPath $two -Destination "$target.cvip-123.new"
        $ini = Join-Path $root 'Settings.ini'
        [IO.File]::WriteAllText($ini,'[Options]' + [Environment]::NewLine + 'Spread=53')
        $expected = (Get-FileHash $ini).Hash
        if ($case -eq 'fail') {New-Item -ItemType File -Path "$root\fail" | Out-Null}
        if (Test-Path "$root\exit") {Remove-Item -LiteralPath "$root\exit"}
        $proc = Start-Process -FilePath $target -ArgumentList 'hold' -WindowStyle Hidden -PassThru
        $params = '/script "{0}\ReplaceApp.ahk" {1} "{2}" "{2}.cvip-123.new" en 5.4.0' -f $dir,$proc.Id,$target
        $worker = Start-Process -FilePath "$dir\Runner.exe" -ArgumentList $params -WorkingDirectory $dir -PassThru
        for ($i=0; $i -lt 100 -and !(Test-Path "$dir\waiting"); $i++) {Start-Sleep -Milliseconds 100}
        if (!(Test-Path "$dir\waiting")) {throw 'Helper did not start'}
        New-Item -ItemType File -Path "$dir\approved" | Out-Null
        New-Item -ItemType File -Path "$root\exit" | Out-Null
        if ($case -eq 'fail') {Write-Host 'Expected rollback dialog. Click OK to continue.'}
        if (!$worker.WaitForExit(90000)) {throw 'Helper timed out'}
        if ($expected -ne (Get-FileHash $ini).Hash) {throw 'Settings changed'}
        if ($case -eq 'ok') {
            if (!(Test-Path "$dir\done") -or (Get-FileHash $target).Hash -ne (Get-FileHash $two).Hash) {throw 'Replacement failed'}
        } else {
            if (!(Test-Path "$root\reopened") -or (Get-FileHash $target).Hash -ne (Get-FileHash $one).Hash) {throw 'Rollback failed'}
        }
        Write-Host "PASS $case"
        Start-Sleep -Seconds 4
    }
    $finished = $true
} finally {
    $env:LOCALAPPDATA = $oldLocal
    if ($finished) {Remove-Item -LiteralPath $temp -Recurse -Force} else {Write-Host "Test artifacts at $temp"}
}
