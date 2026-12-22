; WebView2 STA callbacks. Each receiver owns its own vtable until COM releases it.
class PanelReceiver {
    static live := Map()
    static vtbl := 0
    static Create(iid,fn) {
        if !this.vtbl {
            this.vtbl := Buffer(A_PtrSize*4)
            for i,method in [ReceiverQuery,ReceiverAdd,ReceiverDrop,ReceiverInvoke]
                NumPut("Ptr",CallbackCreate(method,"", [3,1,1,3][i]),this.vtbl,(i-1)*A_PtrSize)
        }
        mem := Buffer(A_PtrSize+16)
        NumPut("Ptr",this.vtbl.Ptr,mem)
        DllCall("ole32\CLSIDFromString","WStr","{" iid "}","Ptr",mem.Ptr+A_PtrSize)
        this.live[mem.Ptr] := {mem:mem,fn:fn,refs:1}
        return mem.Ptr
    }
}
ReceiverQuery(p,iid,out) {
    static unk := Buffer(16,0)
    NumPut("UChar",192,unk,8), NumPut("UChar",70,unk,15)
    if DllCall("msvcrt\memcmp","Ptr",iid,"Ptr",unk,"UPtr",16,"CDecl Int") && DllCall("msvcrt\memcmp","Ptr",iid,"Ptr",p+A_PtrSize,"UPtr",16,"CDecl Int") {
        NumPut("Ptr",0,out)
        return 0x80004002
    }
    NumPut("Ptr",p,out)
    ReceiverAdd(p)
    return 0
}
ReceiverAdd(p) {
    obj := PanelReceiver.live[p]
    obj.refs += 1
    return obj.refs
}
ReceiverDrop(p) {
    obj := PanelReceiver.live[p]
    obj.refs -= 1
    if !obj.refs
        PanelReceiver.live.Delete(p)
    return obj.refs
}
ReceiverInvoke(p,a,b) {
    global modern
    try {
        fn := PanelReceiver.live[p].fn
        fn.Call(a,b)
        return 0
    } catch as err {
        SetTimer(PanelFallback.Bind(UIError(err),modern),-1)
        return 0x80004005
    }
}
OptionsPanel(*) {
    global modern,panel,job
    if Positioning()
        StopFlip()
    if panel {
        panel.Show()
        return
    }
    if modern {
        if modern.ready
            modern.win.Show()
        return
    }
    if job {
        MsgBox(UiText("請先等本次偵測結束。","Wait for the current session to finish."))
        return
    }
    try {
        modern := SettingsHost()
        modern.Start()
    } catch as err {
        PanelFallback(UIError(err))
    }
}
UIError(ex) {
    detail := Type(ex) " L" ex.Line
    if ex is OSError
        detail .= Format(" 0x{:08X}",ex.Number & 0xFFFFFFFF)
    return detail
}
RetryDark(*) {
    if MsgBox(UiText("捨棄尚未儲存的修改並重試深色介面？","Discard unsaved changes and retry the dark interface?"),"Claude Voice Input Plus","OKCancel")!="OK"
        return
    ClosePanel()
    SetTimer(OptionsPanel,-1)
}
PanelFallback(reason,owner:=0) {
    global modern,panel,uiState,webVersion
    if (owner && modern!=owner) || (!modern && panel)
        return
    uiState := "W510 " (modern ? modern.stage : "host") " " reason
    CloseModern()
    ClassicSettings()
    Warn("W510",UiText("深色介面載入失敗，已切換傳統設定。Ctrl+Alt+F9 查看原因。","Classic settings opened. Press Ctrl+Alt+F9 for details."),uiState " WebView2=" webVersion)
}
CloseModern(*) {
    global modern,previewAt,updateReq
    if updateReq && updateReq.transferred
        return
    if modern {
        CancelRelease()
        if GlowPreview()
            StopGlow(true)
        host := modern
        modern := 0
        if previewAt
            StopFlip()
        host.Dispose()
    }
}
OpenClassic(*) {
    if Positioning()
        StopFlip()
    CloseModern()
    ClassicSettings()
}
SettingsURL(file) {
    ; Encode each UTF-8 byte so spaces, non-ASCII names, # and % remain path data.
    if !RegExMatch(file,"i)^[a-z]:\\")
        throw Error("Local settings path required")
    file := StrReplace(file,"\","/")
    buf := Buffer(StrPut(file,"UTF-8"))
    count := StrPut(file,buf,"UTF-8")-1
    result := "file:///"
    Loop count {
        n := NumGet(buf,A_Index-1,"UChar")
        ok := (n>=65 && n<=90) || (n>=97 && n<=122) || (n>=48 && n<=57) || InStr("/:-._~",Chr(n))
        result .= ok ? Chr(n) : Format("%{:02X}",n)
    }
    return result
}
class SettingsHost {
    started := false
    initSent := false
    stage := "html"
    ready := false
    ctl := 0
    web := 0
    closed := false
    Start() {
        global webVersion,uiState
        static loader := 0
        uiState := "Loading"
        dir := AssetRoot() "\UI"
        this.url := SettingsURL(dir "\Settings.html")
        if !FileExist(dir "\Settings.html")
            throw Error("Settings page")
        this.stage := "loader"
        if !loader {
            dll := dir (A_PtrSize=8 ? "\x64" : "\x86") "\WebView2Loader.dll"
            lib := DllCall("LoadLibraryW","WStr",dll,"Ptr")
            if !lib
                throw OSError(A_LastError)
            versionFn := DllCall("GetProcAddress","Ptr",lib,"AStr","GetAvailableCoreWebView2BrowserVersionString","Ptr")
            if versionFn {
                versionPtr := 0
                rc := DllCall(versionFn,"Ptr",0,"Ptr*",&versionPtr,"UInt")
                webVersion := versionPtr ? StrGet(versionPtr,"UTF-16") : Format("0x{:08X}",rc)
                if versionPtr
                    DllCall("ole32\CoTaskMemFree","Ptr",versionPtr)
            }
            if lib
                loader := DllCall("GetProcAddress","Ptr",lib,"AStr","CreateCoreWebView2EnvironmentWithOptions","Ptr")
            if !loader
                throw Error("Loader")
        }
        this.stage := "window"
        this.win := Gui("-Caption +Border -DPIScale","Claude Voice Input Plus 5.4.1")
        this.win.OnEvent("Escape",CloseModern)
        this.win.BackColor := Theme.WebViewBg
        this.win.OnEvent("Close",CloseModern)
        MonitorGetWorkArea(MonitorGetPrimary(),&l,&t,&r,&b)
        scale := Min(A_ScreenDPI/96,(r-l-24)/880,(b-t-24)/700)
        this.w := Round(880*scale), this.h := Round(700*scale)
        this.win.Show("Hide Center w" this.w " h" this.h)
        rad := Round(36*scale)
        try WinSetRegion("0-0 W" (this.w+2) " H" (this.h+2) " R" rad "-" rad,this.win.Hwnd)
        this.timeout := ObjBindMethod(this,"Expired")
        SetTimer(this.timeout,-12000)
        this.stage := "profile"
        root := UserRoot() "\WebView2\Panel511"
        DirCreate(root)
        this.stage := "environment"
        cb := PanelReceiver.Create("4e8a3389-c9d8-4bd2-b6b5-124fee6cc14d",ObjBindMethod(this,"Environment"))
        try DllCall(loader,"Ptr",0,"WStr",root,"Ptr",0,"Ptr",cb,"HRESULT")
        finally ReceiverDrop(cb)
    }
    Expired() {
        if !this.closed && !this.ready
            PanelFallback("timeout",this)
    }
    Environment(hr,env) {
        if this.closed
            return
        if hr || !env
            throw OSError(hr & 0xFFFFFFFF)
        this.stage := "controller"
        cb := PanelReceiver.Create("6c4819f3-c9b7-4260-8127-c9f5bde7f68c",ObjBindMethod(this,"Controller"))
        try ComCall(3,env,"Ptr",this.win.Hwnd,"Ptr",cb)
        finally ReceiverDrop(cb)
    }
    Subscribe(index,iid,method) {
        cb := PanelReceiver.Create(iid,ObjBindMethod(this,method))
        token := 0
        try ComCall(index,this.web,"Ptr",cb,"Int64*",&token)
        finally ReceiverDrop(cb)
    }
    Controller(hr,ctl) {
        if this.closed
            return
        if hr || !ctl
            throw OSError(hr & 0xFFFFFFFF)
        this.stage := "webview"
        ObjAddRef(ctl)
        this.ctl := ctl
        web := settings := 0
        ComCall(25,ctl,"Ptr*",&web)
        this.web := web
        ComCall(3,web,"Ptr*",&settings)
        try {
            for i in [8,10,12,14,16,18]
                ComCall(i,settings,"Int",0)
            ComCall(4,settings,"Int",1)
            ComCall(6,settings,"Int",1)
        } finally {
            ObjRelease(settings)
        }
        rect := Buffer(16,0)
        DllCall("GetClientRect","Ptr",this.win.Hwnd,"Ptr",rect)
        if A_PtrSize=8
            ComCall(6,ctl,"Ptr",rect)
        else
            ComCall(6,ctl,"Int64",0,"Int64",NumGet(rect,8,"Int64"))
        ComCall(4,ctl,"Int",1)
        this.stage := "events"
        this.Subscribe(7,"9adbe429-f36d-432b-9ddc-f8881fbd76e3","Navigation")
        this.Subscribe(15,"d33a35bf-1c49-4f98-93ab-006e0533fe1c","Finished")
        this.Subscribe(44,"d4c185fe-c81c-4989-97af-2d3fa7ab5651","Popup")
        this.Subscribe(34,"57213f19-00e6-49fa-8e07-898ea01ecbd2","Message")
        this.stage := "file-start"
        ComCall(5,web,"WStr",this.url)
    }
    ReadString(arg,index) {
        ptr := 0
        ComCall(index,arg,"Ptr*",&ptr)
        try return StrGet(ptr,"UTF-16")
        finally DllCall("ole32\CoTaskMemFree","Ptr",ptr)
    }
    Navigation(sender,arg) {
        if this.closed || this.started || this.ReadString(arg,3)!=this.url {
            ComCall(8,arg,"Int",1)
            if !this.closed && !this.started
                this.stage := "url-rejected"
            return
        }
        this.started := true
        this.stage := "file-loading"
    }
    Finished(sender,arg) {
        if this.closed || this.ready || !this.started
            return
        ok := status := 0
        ComCall(3,arg,"Int*",&ok)
        if !ok {
            ComCall(4,arg,"Int*",&status)
            SetTimer(PanelFallback.Bind("WebError-" status,this),-1)
            return
        }
        if !this.initSent && this.stage="file-loading"
            this.stage := "page-loaded"
    }
    Popup(sender,arg) {
        ComCall(7,arg,"Int",1)
    }
    Message(sender,arg) {
        if this.closed || !this.started
            return
        if this.ReadString(arg,3)!=this.url {
            if !this.ready
                this.stage := "source-rejected"
            return
        }
        msg := this.ReadString(arg,5)
        if StrLen(msg)<=4096
            SetTimer(ObjBindMethod(this,"Dispatch",msg),-1)
    }
    Send(str) {
        if !this.closed
            ComCall(33,this.web,"WStr",str)
    }
    Dispatch(msg) {
        global cfg,defaults,job,previewAt,uiState,updateReq
        if this.closed
            return
        try {
            if !this.ready && RegExMatch(msg,"^uierror=[0-9]{1,8}$") {
                PanelFallback(msg,this)
                return
            }
            if msg="boot" && !this.initSent {
                this.stage := "script-start"
                return
            }
            if msg="ready" && !this.ready {
                if this.initSent {
                    this.Send(this.initData)
                    return
                }
                this.stage := "init"
                data := "init" Chr(10) "AutoZH=" (UseTraditional(1) ? 1 : 0)
                for k,v in cfg
                    data .= Chr(10) k "=" v Chr(10) "default." k "=" defaults[k]
                try {
                    for name in ClockFamilies()
                        if ValidFamily(name)
                            data .= Chr(10) "font=" name
                }
                this.initData := data
                this.initSent := true
                this.Send(data)
                return
            }
            if msg="loaded" && !this.ready && this.initSent {
                this.initData := ""
                uiState := "OK"
                this.ready := true
                SetTimer(this.timeout,0)
                this.win.Show()
                try ComCall(12,this.ctl,"Int",0)
                return
            }
            if !this.ready
                return
            if msg="cancelupdate" {
                if updateReq && !updateReq.transferred
                    UpdateFinish(updateReq,"cancel")
                return
            }
            if msg="acceptupdate" {
                AcceptUpdate()
                return
            }
            if msg="close" {
                CloseModern()
                return
            }
            if msg="move" {
                if GetKeyState("LButton","P") {
                    DllCall("ReleaseCapture")
                    PostMessage(0xA1,2,0,,this.win.Hwnd)
                }
                return
            }
            if msg="glowstop" || msg="reset" {
                if GlowPreview()
                    StopGlow(true)
                if previewAt
                    StopFlip()
                return
            }
            if job {
                this.Send("busy")
                return
            }
            if SubStr(msg,1,5)="help:" {
                SupportAction(SubStr(msg,6))
                return
            }
            if msg="start" || msg="end" {
                PlayCue(msg,true)
                return
            }
            if msg="jump" {
                DemoJump()
                return
            }
            rows := StrSplit(msg,Chr(10))
            cmd := rows.RemoveAt(1)
            if cmd!="glow" && cmd!="save" && cmd!="preview" && cmd!="overtime" && cmd!="position"
                return
            opt := Map(), limitsMap := Limits()
            for row in rows {
                parts := StrSplit(row,"=", ,2)
                k := parts[1], val := parts[2]
                if !cfg.Has(k) || opt.Has(k)
                    throw Error("Field")
                if k="Family" {
                    if !ValidFamily(val)
                        throw Error("Font")
                    opt[k] := val
                } else {
                    span := limitsMap.Has(k) ? limitsMap[k] : [0,1]
                    if !IsInteger(val) || val<span[1] || val>span[2]
                        throw Error("Range")
                    opt[k] := Integer(val)
                }
            }
            if opt.Count!=cfg.Count
                throw Error("Incomplete")
            if cmd="glow" {
                StartGlow(opt,this.win.Hwnd,true)
                return
            }
            if cmd="save" {
                lines := "[Options]" Chr(13) Chr(10)
                for k,v in opt
                    lines .= k "=" v Chr(13) Chr(10)
                ApplySettings(opt,lines)
            } else {
                opt["EditPosition"] := cmd="position"
                if cmd="overtime"
                    opt["Seconds"] := 2
                Preview(opt)
            }
        } catch as err {
            Trace("SETTINGS error line=" err.Line " type=" Type(err))
            if !this.ready
                PanelFallback(UIError(err))
            else
                try this.Send("invalid")
        }
    }
    Dispose() {
        this.closed := true
        try SetTimer(this.timeout,0)
        this.timeout := 0
        if this.ctl
            try ComCall(24,this.ctl)
        if this.web
            ObjRelease(this.web)
        if this.ctl
            ObjRelease(this.ctl)
        this.web := this.ctl := 0
        try this.win.Destroy()
    }
}
