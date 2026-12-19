; 1 editable, 0 unknown, -1 non-editable, -2 sensitive or unsafe
FieldState(hwnd,field) {
    if !hwnd || WinExist("A")!=hwnd
        return -1
    try {
        app := WinGetProcessName(hwnd)
        if RegExMatch(app,"i)^(WindowsTerminal|powershell|pwsh|cmd|ConEmu64|mintty|putty|conhost)\.exe$") || WinGetClass(hwnd)="ConsoleWindowClass"
            return -2
        if app="EmEditor.exe" && EmView(hwnd)
            return 1
        h := NativeFocus()
        if h && RegExMatch(WinGetClass(h),"i)^(Edit|RichEdit[0-9]*[AW]?)$") && (WinGetStyle(h)&0x20)
            return -2
        if !field || IsInteger(field)
            return 0
        if Property(field,30019)
            return -2
        if !Property(field,30010) || Property(field,30022)
            return -1
        kind := Property(field,30003)
        if kind!=50004 && kind!=50030
            return kind=50025 || kind=50033 ? 0 : -1
        if Editable(field)
            return 1
        if Property(field,30046)
            return -1
    }
    return 0
}
SameElement(a,b) {
    global ui
    if !a || !b || IsInteger(a) || IsInteger(b)
        return false
    try {
        ComCall(3,ui,"Ptr",a,"Ptr",b,"Int*",&eq:=0)
        return !!eq
    }
    return false
}
WatchField(j) {
    global cfg
    t := NowMs()
    if t<j.poll || (!cfg["Glow"] && cfg["PasteMode"]!=4)
        return
    j.poll := t+240
    hwnd := WinExist("A")
    field := CaptureFocus(hwnd)
    state := FieldState(hwnd,field)
    if state!=j.state {
        Trace("FOCUS state=" state " window=" hwnd)
        j.state := state
        j.since := t
    }
    if hwnd!=j.target || j.crossed
        state := -1
    else if state=1 && cfg["PasteMode"]=4 && !j.idle && !j.clip && !j.manual && !j.invalid && !GetKeyState("LButton","P") {
        if j.reselect && (j.initial<=0 || !j.field || SameElement(field,j.field) || (IsInteger(field) && field=j.field)) {
            j.native := NativeFocus()
            j.field := field
            j.initial := 1
            j.blocked := j.reselect := false
            Trace("FOCUS reacquired in original window")
        }
    }
    show := cfg["Glow"] && (state<0 || (state=0 && cfg["UnknownGlow"] && t-j.since>=400))
    if show!=j.lit {
        j.lit := show
        if show
            StartGlow(cfg,hwnd)
        else
            StopGlow()
    }
}
PasteAllowed(j) {
    global cfg
    mode := cfg["PasteMode"]
    if j.invalid || j.crossed || !j.target || WinExist("A")!=j.target
        return false
    nowField := CaptureFocus(j.target)
    state := FieldState(j.target,nowField)
    Trace("CHECK mode=" mode " field=" state " start=" j.initial " pointerOrChange=" j.blocked)
    if state=-2
        return false
    if mode=5
        return true
    if j.blocked || NativeFocus()!=j.native
        return false
    try {
        if SameField(j.target,j.field)
            return true
    }
    if mode!=4 || state<0 || j.initial<0 || !j.native
        return false
    if state=0 || j.initial=0 {
        if j.field && nowField && SameElement(j.field,nowField)
            return true
        try return !j.field && !nowField && RegExMatch(WinGetClass(j.native),"i)^(Edit|RichEdit[0-9]*[AW]?|Scintilla|EmEditorView)$") && !(WinGetStyle(j.native)&0x820)
    }
    return false
}
ClipOwner() {
    h := DllCall("GetClipboardOwner","Ptr")
    if h
        try return WinGetProcessName(h)
    return ""
}
OnlyText() {
    if !DllCall("IsClipboardFormatAvailable","UInt",13)
        return false
    DllCall("SetLastError","UInt",0)
    fmt := 0
    while (fmt := DllCall("EnumClipboardFormats","UInt",fmt,"UInt")) {
        if fmt!=1 && fmt!=7 && fmt!=13 && fmt!=16
            return false
    }
    return A_LastError=0
}
ClearOld(j) {
    global cfg,lastVoice
    mode := cfg["ClearMode"]
    if mode=1 || j.overlap || j.manual || !j.original || Seq()!=j.original
        return
    if !DllCall("OpenClipboard","Ptr",A_ScriptHwnd) {
        Trace("CLEAR skipped busy")
        return
    }
    failed := false
    try {
        if Seq()!=j.original || !OnlyText()
            return
        if mode<4 && (ClipOwner()!="Claude.exe" || (mode=2 && lastVoice!=j.original))
            return
        if Seq()!=j.original
            return
        if DllCall("EmptyClipboard") {
            j.seq := Seq()
            lastVoice := 0
            Trace("CLEAR previous plain text mode=" mode)
        } else
            failed := true
    } finally {
        DllCall("CloseClipboard")
    }
    if failed
        Warn("W308",UiText("無法清除舊文字，僅接受新結果。","Could not clear old text. Only new results will be accepted."))
}
