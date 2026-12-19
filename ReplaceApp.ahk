#Requires AutoHotkey v2.0.2
#SingleInstance Off
#NoTrayIcon
; Executed by a temporary copy of the old runtime. Never edit a live executable.
if A_Args.Length!=5
    ExitApp()
SetWorkingDir(A_ScriptDir)
parentPID := Integer(A_Args[1])
target := A_Args[2], staged := A_Args[3], zh := A_Args[4]="zh", newVersion := A_Args[5]
root := EnvGet("LOCALAPPDATA") "\ClaudeVoiceInputPlus"
SplitPath(A_ScriptDir,&token,&parentDir)
SplitPath(target,,&installDir,&ext)
if parentDir!=root "\Updates" || !RegExMatch(token,"^\d{14}-\d+-\d{6}$") || ext!="exe"
    ExitApp()
if !InStr(staged,target ".cvip-") || !RegExMatch(SubStr(staged,StrLen(target)+1),"^\.cvip-\d+\.new$") || ProcessGetPath(parentPID)!=target
    ExitApp()
old := target "." token ".bak"
ini := root "\Settings.ini"
backup := A_ScriptDir "\Settings.backup"
had := false, copied := false, replaced := false, child := 0
try {
    FileAppend("ok","waiting")
    Loop 200 {
        if FileExist("cancel")
            ExitApp()
        if FileExist("approved")
            break
        Sleep(100)
    }
    if !FileExist("approved")
        ExitApp()
    ProcessWaitClose(parentPID,15)
    if ProcessExist(parentPID)
        ExitApp()
    had := !!FileExist(ini)
    if had
        FileCopy(ini,backup,0)
    copied := true
    ; Wait for the optional guard to release the old image.
    Loop 45 {
        if DllCall("ReplaceFileW","WStr",target,"WStr",staged,"WStr",old,"UInt",0,"Ptr",0,"Ptr",0) {
            replaced := true
            break
        }
        if !FileExist(target) || FileExist(old)
            break
        Sleep(200)
    }
    if !replaced
        throw Error("Replace")
    Run('"' target '" --updated ' token,installDir,,&child)
    ok := false
    Loop 300 {
        if !ProcessExist(child)
            break
        if FileExist("ready") && FileRead("ready","UTF-8")=newVersion {
            Sleep(1400)
            ok := !!ProcessExist(child)
            break
        }
        Sleep(100)
    }
    if !ok
        throw Error("Startup")
    FileAppend("ok","done")
    if !FileExist(root "\Publisher.sha256")
        try FileCopy("pin",root "\Publisher.sha256",0)
    try FileDelete(old)
    try FileDelete(backup)

} catch as e {
    recovered := false
    try {
        if child && ProcessExist(child) && ProcessGetPath(child)=target {
            ProcessClose(child)
            ProcessWaitClose(child,8)
        }
        if FileExist(old) {
            Loop 40 {
                try {
                    FileMove(old,target,1)
                    break
                }
                Sleep(200)
            }
            if FileExist(old)
                throw Error("Restore")
        }
        else if replaced
            throw Error("No backup")
        if copied && had
            FileCopy(backup,ini,1)
        if copied && !had && FileExist(ini)
            FileMove(ini,A_ScriptDir "\failed-settings.ini",0)
        Run('"' target '"',installDir)
        recovered := true
    }
    try FileDelete(staged)
    msg := recovered ? (zh ? "更新失敗，已重新開啟原版程式。" : "Update failed. Reopened the previous app.") : (zh ? "自動復原未完成，請保留備份。" : "Recovery incomplete. Keep the backups.")
    MsgBox(msg "`n" old "`n" A_ScriptDir,"Claude Voice Input Plus","Icon!")
}
for name in ["zip","ClaudeVoiceInputPlus.exe","manifest","signature","pin"]
    try FileDelete(name)
ExitApp()
