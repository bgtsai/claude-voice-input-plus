;@Ahk2Exe-SetMainIcon ClaudeVoiceInputPlus.ico
;@Ahk2Exe-SetName Claude Voice Input Plus
;@Ahk2Exe-SetDescription Claude Voice Input Plus
;@Ahk2Exe-SetVersion 5.4.0.0
#Requires AutoHotkey v2.0.2
#SingleInstance Force
#Include Theme.ahk
#Include Desktop.ahk
#Include Assets.ahk
#Include Sensors.ahk
#Include Panel.ahk
#Include Modern.ahk
#Include Journal.ahk
#Include Flip.ahk
#Include ClockFont.ahk
#Include Smooth.ahk
#Include Status.ahk
#Include Focus.ahk
#Include Glow.ahk
#Include Support.ahk
#Include Update.ahk
SetWorkingDir(A_ScriptDir)
SetTitleMatchMode(2)
try cfgPath := PrepareApp()
catch as initFailure {
    MsgBox("Claude Voice Input Plus — 無法初始化資源 / Cannot initialize files." Chr(10) initFailure.Message Chr(10) UserRoot())
    ExitApp()
}
lastVoice := 0
glowRun := 0
updateReq := 0
checkedLaunch := false
checkAfter := 0
defaults := Map("AutoCheck",1,"CheckRate",2,"ClearMode", 3, "PasteAlert", 1, "ErrorAlert", 1, "Glow", 1, "UnknownGlow", 0, "LightMode", 2, "Intensity", 75, "Spread", 36, "Speed", 60, "Period", 18, "Reverse", 0, "Breathe", 0, "AllScreens", 0, "Color0", 16725069, "Color1", 16725069, "Color2", 16725069, "Color3", 16725069, "Color4", 16755506, "Color5", 2460415, "Color6", 10114303, "Color7", 16728216, "Color8", 16750904, "Color9", 1564603,"AutoStart",0,"StartNotice",1,"Delay",0,"Language",1,"Trigger",1,"PasteMode",4,"Seconds",20,"Size",2,"Corner",1,"Clock",1,"Motion",1,"StartSound",1,"EndSound",1,"Wait",4,"Confirm",160,"LogMode",2,"Days",7,"ErrorDays",30,"Limit",50,"WarnTime",3,"Guard",0,"PosX",0,"PosY",0,"Theme",1,"Frame",2,"FrameColor",1,"Glass",1,"Opacity",85,"DigitMode",1,"Weight",2,"Fill",2,"Family","JetBrains Maple Mono")
cfg := defaults.Clone()
ui := 0
try ui := ComObject("{FF48DBA4-60EF-4201-AA87-54103EEF594E}", "{30CBE57D-D9D0-452A-AB13-7AC5AC4825EE}")
job := 0
paused := false
panel := 0
modern := 0
uiState := "-"
webVersion := "-"
toast := 0
helloFrame := 0
flip := 0
previewAt := 0
recentPaste := -10000
busyUntil := 0
tailUntil := 0
lastBeat := NowMs()
lastClean := 0
ring := []
pending := []
lastRun := ""
latestError := ""
logBroken := false
guardEvent := 0
streaming := false
streamFrame := 0
streamDemo := 0

LoadOptions()
traditionalUI := UseTraditional(cfg["Language"])
if LoginLaunch() {
    if !cfg["AutoStart"]
        ExitApp()
    if cfg["Delay"] {
        Suspend(true)
        Sleep(cfg["Delay"]*1000)
        lastBeat := NowMs()
        Suspend(false)
    }
}
OnExit(Shutdown)
OnError(Fault)
MakeMenu()
OnMessage(0x201,ToastClick)
OnMessage(0x201,BeginClockDrag)
InitJournal()
ShowStatus(false)
if !(A_Args.Length=2 && A_Args[1]="--updated" && RegExMatch(A_Args[2],"^\d{14}-\d+-\d{6}$") && FileExist(UpdateFolder() "\" A_Args[2] "\approved"))
    SetGuard()
OnClipboardChange(ClipboardUpdate)
SetTimer(Pulse,45)
SetTimer(Maintain,1000)
if cfg["AutoStart"] && !LoginLaunch() && FileExist(LoginLink())
    SyncLogin(1,1)
CleanUpdates()
UpdateStartup()
SetTimer(ScheduleUpdate,-15000)
SetTimer(CheckPeriodic,60000)
CheckPeriodic() => ScheduleUpdate()
return

~*RCtrl::Arm("RCtrl")
~*RShift::Arm("RShift")
~*RCtrl Up::KeyReleased("RCtrl")
~*RShift Up::KeyReleased("RShift")
~$^v::ManualPaste()
~$+Insert::ManualPaste()
~*LButton::PointerChanged()
~*RButton::PointerChanged()
^!F8::FocusTest()
^!F9::Health()
#HotIf Positioning()
Esc::StopFlip()
#HotIf

NowMs() => DllCall("Kernel32\GetTickCount64","Int64")
Seq() => DllCall("User32\GetClipboardSequenceNumber","UInt")

Arm(key) {
    global job,cfg,paused,previewAt,busyUntil,tailUntil
    if GlowPreview() || paused || previewAt || NowMs()<busyUntil || (cfg["Trigger"]=1 && key!="RCtrl") || (cfg["Trigger"]=2 && key!="RShift")
        return
    if job && job.phase!="wait" {
        job.repeats += 1
        if job.repeats=1
            Trace("DOWN repeated; keeping original job")
        return
    }
    for k in ["LShift","LCtrl","Alt","LWin","RWin","LButton","RButton",key="RCtrl" ? "RShift" : "RCtrl"]
        if GetKeyState(k,"P")
            return
    if !ProcessExist("Claude.exe")
        return
    Critical("On")
    t := NowMs()
    target := WinExist("A")
    if job {
        if t-job.stop<150
            return
        if job.clip
            Warn("W306",UiText("前一筆文字尚未處理，請核對輸入內容。", "Previous text is still pending. Check the input field."))
        EndJob("superseded")
    }
    overlap := t<tailUntil
    j := {phase:"armed",id:A_Now "-" t,at:t,key:key,up:0,target:target,field:0,native:NativeFocus(),seq:Seq(),clip:0,clipAt:0,blocked:false,manual:false,overlap:overlap,attempted:false,start:0,stop:0,idle:0,repeats:0,notices:Map(),mic:0,prevMic:"",query:0,failed:0,marked:false,observedIdle:false}
    j.original := j.seq
    j.poll := j.lit := j.crossed := j.invalid := j.reselect := 0
    j.state := 99, j.since := t
    job := j
    Trace("DOWN " key " hwnd=" target " focus=" j.native " overlap=" overlap)
    CheckSensors(j)
    j.field := CaptureFocus(target)
    j.initial := FieldState(target,j.field)
    j.reselect := j.initial<=0
    try Trace("TARGET " WinGetProcessName(target) " class=" (j.native ? WinGetClass(j.native) : "-"))
}
KeyReleased(key) {
    global job
    if job && job.key=key && !job.up {
        job.up := NowMs()
        Trace("UP " key)
    }
}
PointerChanged() {
    global job,toast
    if toast {
        MouseGetPos(,,&under)
        if under=toast.Hwnd
            return
    }
    if job && job.phase!="wait"
        job.reselect := true
    if job && !job.blocked {
        job.blocked := true
        Trace("POINTER changed")
    }
}
ManualPaste() {
    global recentPaste,job
    recentPaste := NowMs()
    if job {
        job.manual := true
        Trace("MANUAL paste shortcut")
    }
}
ClipboardUpdate(*) {
    global job,cfg,lastVoice
    if !job || job.manual
        return
    Critical("On")
    j := job
    n := Seq()
    if !n || n=j.seq
        return
    j.seq := n
    h := DllCall("User32\GetClipboardOwner","Ptr")
    owner := "unknown"
    if h
        try owner := WinGetProcessName(h)
    txt := DllCall("User32\IsClipboardFormatAvailable","UInt",13)
    Trace("CLIP seq=" n " owner=" owner " unicode=" txt)
    if j.clip && (owner!="Claude.exe" || !txt) {
        j.invalid := true
        j.clip := 0
        j.blocked := true
        if j.phase!="armed"
            Warn("W304",UiText("剪貼簿已被覆蓋，已取消補貼。請核對文字。", "Clipboard overwritten. Paste canceled. Check the text."))
    }
    if txt && owner="Claude.exe" && j.phase!="armed" {
        if j.clip
            Trace("CLIP newer Claude sequence; debounce")
        lastVoice := n
        j.clip := n
        j.clipAt := NowMs()
    }
}
CheckSensors(j) {
    t := NowMs()
    if j.phase="wait" || t<j.query
        return
    j.query := t+90
    info := AudioNow()
    if info!=j.prevMic {
        Trace("MIC " info)
        j.prevMic := info
    }
    state := MicStatus(info)
    if state<0 {
        j.idle := 0
        if !j.failed
            j.failed := t
        return
    }
    j.failed := 0
    if state {
        if !j.mic {
            j.mic := t
            if !j.observedIdle {
                j.overlap := true
                Trace("ACTIVE on first sample; auto-paste inhibited")
            }
        }
        j.idle := 0
    } else if j.phase="record" {
        if !j.idle
            j.idle := t
    } else {
        j.observedIdle := true
        j.mic := 0
    }
}
Pulse() {
    global job,lastBeat,cfg,tailUntil
    Critical("On")
    t := NowMs()
    gap := t-lastBeat
    lastBeat := t
    if !job
        return
    j := job
    if gap>3000 && t-j.at>2500 {
        Warn("E108",UiText("系統暫停過久，已取消本次補貼並恢復監聽。", "Long system pause. Paste canceled. Monitoring resumed."))
        EndJob("gap")
        return
    }
    if !ProcessExist("Claude.exe") {
        Warn("E102",UiText("Claude 已關閉，本次任務已取消。", "Claude closed. This session was canceled."))
        EndJob("lost")
        return
    }
    f := NativeFocus()
    if WinExist("A")!=j.target
        j.crossed := true
    if j.crossed || f!=j.native {
        if !j.blocked
            Trace("FOCUS change hwnd=" WinExist("A") " control=" f)
        j.blocked := true
    }
    ClipboardUpdate()
    CheckSensors(j)
    t := NowMs()
    if j.phase="armed" {
        if j.mic && !j.failed && t-j.at>=200 {
            j.phase := "record"
            j.start := j.mic
            Trace("RECORD start")
            MarkRun()
            ShowStatus(true)
            ClearOld(j)
            PlayCue("start")
            WatchField(j)
            if cfg["Clock"]
                StartFlip(j.target)
        } else if t-j.at>2300 {
            if j.failed && (!j.up || j.up-j.at>300)
                Warn("E202",UiText("無法確認 Claude 擷取狀態，請執行自檢。", "Cannot confirm audio capture. Run the status check."))
            EndJob("unconfirmed")
        }
        return
    }
    if j.phase="record" {
        if !j.idle
            WatchField(j)
        if j.failed && t-j.failed>1100 {
            Warn("E202",UiText("無法查詢音訊狀態，已停止計時。請確認 Claude。", "Audio unavailable. Timer stopped. Check Claude."))
            EndJob("audio lost")
            return
        }
        if j.idle && t-j.idle>=cfg["Confirm"] {
            j.phase := "wait"
            j.stop := t
            Trace("RECORD end idle_ms=" (j.idle-j.at))
            ShowStatus(false)
            StopFlip()
            StopGlow()
            PlayCue("end")
            tailUntil := t+cfg["Wait"]*1000
        } else if t-j.start>180000 {
            Warn("E203",UiText("錄音狀態超過三分鐘，已重設監聽。請確認 Claude。", "Capture exceeded three minutes. Monitoring reset. Check Claude."))
            EndJob("safety timeout")
        }
        return
    }
    if j.manual || cfg["PasteMode"]=1 {
        tailUntil := 0
        EndJob("no automatic paste")
        return
    }
    if t-j.stop>cfg["Wait"]*1000+1500 {
        if j.clip
            Warn("W305",UiText("剪貼簿持續變動，請確認內容。", "Clipboard keeps changing. Check its contents."))
        EndJob("limit")
        return
    }
    if j.clip && t-j.clipAt>=350 {
        if ModifiersDown() && t-j.stop<1200
            return
        PasteOnce(j)
        tailUntil := 0
        EndJob("processed")
    } else if !j.clip && t-j.stop>=cfg["Wait"]*1000 {
        Trace("NO clipboard result")
        EndJob("quiet")
    }
}
PasteOnce(j) {
    global cfg,job,recentPaste,paused
    if j.attempted || j.manual || recentPaste>=j.at-200
        return
    h := DllCall("User32\GetClipboardOwner","Ptr")
    owner := ""
    if h
        try owner := WinGetProcessName(h)
    if j.clip!=Seq() || owner!="Claude.exe" {
        Warn("W304",UiText("剪貼簿已更新，已取消補貼。", "Clipboard changed. Paste canceled."))
        return
    }
    if cfg["PasteMode"]=3 || j.overlap || j.clipAt<j.idle-600 {
        Warn("W306",UiText("已收到 Claude 文字。請確認是否已輸入，必要時按 Ctrl＋V。", "Claude text received. Check the field and press Ctrl+V if needed."))
        return
    }
    ok := false
    try ok := PasteAllowed(j)
    Trace("DECISION allowed=" ok " cross=" j.crossed " modifiers=" ModifiersDown())
    if !ok || ModifiersDown() || paused || !job || j.clip!=Seq() || WinExist("A")!=j.target || (cfg["PasteMode"]!=5 && NativeFocus()!=j.native) {
        Warn("W301",UiText("位置已改變或無法確認。請核對剪貼簿後手動貼上。", "Target changed or unknown. Check the clipboard and paste manually."))
        return
    }
    j.attempted := true
    if j.clip!=Seq() || WinExist("A")!=j.target || ModifiersDown() || j.manual || ClipOwner()!="Claude.exe" || !DllCall("IsClipboardFormatAvailable","UInt",13) {
        Warn("W307",UiText("貼上前狀態改變，請確認文字。", "Target changed before paste. Check the text."))
        return
    }
    try {
        SendInput("^v")
        Trace("PASTE sent, not verified")
    } catch as e {
        Warn("E303",UiText("無法確認貼上結果，請核對文字。未重試。", "Paste unconfirmed. Check the text. No retry was sent."),"line=" e.Line)
    }
}
PlayCue(which,force:=false) {
    global cfg
    if !force && !cfg[which="start" ? "StartSound" : "EndSound"]
        return
    path := AssetRoot() "\cue_" which ".wav"
    if !FileExist(path) || !DllCall("winmm\PlaySoundW","WStr",path,"Ptr",0,"UInt",0x20003)
        Warn("W401",UiText("音效無法播放，其他功能仍可使用。", "Sound unavailable. Other features remain active."),which)
    else
        Trace("SOUND requested " which)
}
EndJob(why) {
    global job
    if !job
        return
    Trace("END " why " repeated_down=" job.repeats)
    if job.phase="record"
        ShowStatus(false)
    j := job
    job := 0
    if j.phase!="wait"
        try StopGlow(true)
    try StopFlip()
    if j.marked
        CloseRun(j)
}
Shutdown(*) {
    global guardEvent
    if guardEvent
        DllCall("SetEvent","Ptr",guardEvent)
    try CloseModern()
    try EndJob("shutdown")
    try FlushErrors(true)
    try StopGlow(true)
    try StopFlip()
}
Fault(e,mode) {
    global job,busyUntil
    static handling := false
    if handling
        return false
    handling := true
    try {
        busyUntil := NowMs()+900
        Warn("E900",UiText("執行異常，已取消本次任務。請確認文字後再試。", "Session canceled after an error. Check the text before retrying."),Type(e) " line=" e.Line " " e.What)
        EndJob("exception")
    } finally {
        job := 0
        try ShowStatus(false)
        handling := false
    }
    return mode="Return"
}
