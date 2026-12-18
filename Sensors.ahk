NativeFocus() {
    g := Buffer(24 + 6*A_PtrSize, 0)
    NumPut("UInt", g.Size, g)
    if !DllCall("User32\GetGUIThreadInfo", "UInt", 0, "Ptr", g)
        return 0
    if NumGet(g,4,"UInt") & 0x1E
        return 0
    return NumGet(g,8+A_PtrSize,"Ptr")
}

EmView(target) {
    try {
        if !target || WinExist("A") != target || WinGetProcessName(target) != "EmEditor.exe"
            return 0
        h := NativeFocus()
        if h && WinGetClass(h) = "EmEditorView" && DllCall("User32\IsChild","Ptr",target,"Ptr",h)
            && DllCall("User32\IsWindowEnabled","Ptr",h) && DllCall("User32\IsWindowVisible","Ptr",h)
            return h
    }
    return 0
}

CaptureFocus(target) {
    try {
        if WinGetProcessName(target) = "EmEditor.exe"
            return EmView(target)
        return Focused()
    }
    return 0
}

SameField(target, first) {
    global ui
    if !target || !first || WinExist("A") != target
        return false
    if IsInteger(first)
        return EmView(target) = first
    now := Focused()
    ComCall(3,ui,"Ptr",first,"Ptr",now,"Int*",&same := 0)
    return same && Editable(now)
}

FocusReport() {
    try {
        target := WinExist("A")
        app := WinGetProcessName(target)
        h := NativeFocus()
        cls := h ? WinGetClass(h) : UiText("無控制項", "No control")
        ok := SameField(target,CaptureFocus(target))
        return app " / " cls (ok ? UiText("（已辨識）", " (identified)") : UiText("（無法確認）", " (unconfirmed)"))
    }
    return UiText("無法確認焦點", "Focus unknown")
}

ModifiersDown() {
    for key in ["Ctrl","Shift","Alt","LWin","RWin","LButton","v"]
        if GetKeyState(key,"P")
            return true
    return false
}

; 每個 COM 介面指標交給 AutoHotkey 管理，離開作用域時釋放。
InterfacePtr(p) {
    if !p
        throw Error(UiText("無法取得 UI Automation 介面", "UI Automation unavailable"))
    return ComValue(13,p,1)
}

Focused() {
    global ui
    ComCall(8,ui,"Ptr*", &p := 0)
    return InterfacePtr(p)
}

; GetCurrentPropertyValueEx，忽略預設值，避免把未知的唯讀狀態當作可寫。
Property(el,id) {
    v := Buffer(8 + 2*A_PtrSize,0)
    ComCall(11,el,"Int",id,"Int",1,"Ptr",v)
    try {
        switch NumGet(v,0,"UShort") {
            case 3: return NumGet(v,8,"Int")
            case 11: return NumGet(v,8,"Short") != 0
            case 8:
                strPtr := NumGet(v,8,"Ptr")
                return strPtr ? StrGet(strPtr,"UTF-16") : ""
        }
        throw Error(UiText("屬性不明", "Unknown property"))
    } finally {
        DllCall("OleAut32\VariantClear","Ptr",v)
    }
}

Editable(el) {
    kind := Property(el,30003)
    if (kind != 50004 && kind != 50030) || !Property(el,30008)
        || !Property(el,30010) || Property(el,30019) || Property(el,30022)
        return false
    try {
        return !Property(el,30046)
    } catch {
        ; 只允許有實際鍵盤焦點的標準 Windows 編輯控制項。
        h := Property(el,30020)
        if !h || ControlGetFocus("A") != h
            return false
        return RegExMatch(WinGetClass(h),"i)^(Edit|RichEdit[0-9]*[AW]?)$")
            && !(WinGetStyle(h) & 0x820)
    }
}

OwnPtr(p) {
    if !p
        throw Error("null COM pointer")
    return ComValue(13,p,1)
}
AudioNow() {
    stage := "init"
    try {
        en := ComObject("{BCDE0395-E52F-467C-8E3D-C4579291692E}","{A95664D2-9614-4F35-A746-DE8DB63617E6}")
        stage := "devices"
        ComCall(3,en,"Int",1,"UInt",1,"Ptr*",&p := 0)
        devices := OwnPtr(p)
        ComCall(3,devices,"UInt*",&count := 0)
        iid := Buffer(16)
        DllCall("Ole32\CLSIDFromString","WStr","{77AA99A0-1BD6-484F-8BC7-2C654C9A9B6F}","Ptr",iid,"HRESULT")
        s := "devices=" count
        Loop count {
            idx := A_Index
            try {
                stage := "device"
                ComCall(4,devices,"UInt",idx-1,"Ptr*",&p := 0)
                dev := OwnPtr(p)
                stage := "manager"
                ComCall(3,dev,"Ptr",iid,"UInt",23,"Ptr",0,"Ptr*",&p := 0)
                mgr := OwnPtr(p)
                stage := "sessions"
                ComCall(5,mgr,"Ptr*",&p := 0)
                sessions := OwnPtr(p)
                ComCall(3,sessions,"Int*",&total := 0)
                s .= " D" idx "[" total "]"
                Loop total {
                    try {
                        ComCall(4,sessions,"Int",A_Index-1,"Ptr*",&p := 0)
                        ctrl := OwnPtr(p)
                        ComCall(3,ctrl,"Int*",&state := 0)
                        ext := ComObjQuery(ctrl,"{BFB7FF88-7239-4FC9-8FA2-07C950BE9C6D}")
                        hr := ComCall(14,ext,"UInt*",&pid := 0,"Int")
                        if hr < 0
                            throw Error("PID")
                        name := "unknown"
                        if pid
                            try name := ProcessGetName(pid)
                        if name = "Claude.exe"
                            s .= " " name "#" pid "=" (state=1 ? "active" : "idle") (hr ? "(shared)" : "")
                    } catch as err {
                        s .= " session_error@" err.Line
                    }
                }
            } catch as err {
                s .= " D" idx "_error:" stage "@" err.Line
            }
        }
        return s
    } catch as err {
        return "error:" stage "@" err.Line
    }
}

MicStatus(s) {
    if RegExMatch(s,"i)Claude[.]exe#\d+=active(?!\(shared\))")
        return 1
    if InStr(s,"error") || InStr(s,"devices=0") || InStr(s,"(shared)")
        return -1
    return 0
}
