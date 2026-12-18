#Requires AutoHotkey v2.0.2
#SingleInstance Off
#NoTrayIcon
if A_Args.Length!=5
    ExitApp()
pid := Integer(A_Args[1])
ev := DllCall("OpenEventW","UInt",0x100000,"Int",0,"WStr",A_Args[2],"Ptr")
if !ev
    ExitApp()
while ProcessExist(pid) {
    if DllCall("WaitForSingleObject","Ptr",ev,"UInt",900,"UInt")=0
        ExitApp()
}
if DllCall("WaitForSingleObject","Ptr",ev,"UInt",300,"UInt")!=258
    ExitApp()
if A_Args[3]!="1" {
    try {
        DirCreate(EnvGet("LOCALAPPDATA") "\ClaudeVoiceInputPlus" "\Diagnostics")
        FileAppend("Claude Voice Input Plus 5.2.0 E901 | unexpected exit " A_Now " PID=" pid,EnvGet("LOCALAPPDATA") "\ClaudeVoiceInputPlus" "\Diagnostics\CVIP-" A_Now "-" A_TickCount "-E901.txt","UTF-8")
    }
}
if MsgBox((A_Args[4]="1" ? "Claude Voice Input Plus 已非預期停止。是否重新啟動？" : "Claude Voice Input Plus stopped unexpectedly. Restart it?"),"Claude Voice Input Plus  •  E901","YesNo Icon!")="Yes"
    Run(A_Args[5]="1" ? '"' A_AhkPath '"' : '"' A_AhkPath '" "' A_ScriptDir '\ClaudeVoiceInputPlus.ahk"')
