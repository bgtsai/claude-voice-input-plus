; Offscreen GDI double buffer, half-card projection and moving fold shadow.
class Board {
    __New(w,h,path:="") {
        this.dc := DllCall("gdi32\CreateCompatibleDC","Ptr",0,"Ptr")
        desk := DllCall("GetDC","Ptr",0,"Ptr")
        this.bmp := path!="" ? DllCall("User32\LoadImageW","Ptr",0,"WStr",path,"UInt",0,"Int",0,"Int",0,"UInt",0x2010,"Ptr") : DllCall("gdi32\CreateCompatibleBitmap","Ptr",desk,"Int",w,"Int",h,"Ptr")
        DllCall("ReleaseDC","Ptr",0,"Ptr",desk)
        if !this.bmp
            throw Error("Missing bitmap")
        this.old := DllCall("gdi32\SelectObject","Ptr",this.dc,"Ptr",this.bmp,"Ptr")
        if !this.old
            throw Error("GDI bitmap")
        this.pen := DllCall("gdi32\SelectObject","Ptr",this.dc,"Ptr",DllCall("gdi32\GetStockObject","Int",8,"Ptr"),"Ptr")
        DllCall("gdi32\SetStretchBltMode","Ptr",this.dc,"Int",4)
        DllCall("gdi32\SetBrushOrgEx","Ptr",this.dc,"Int",0,"Int",0,"Ptr",0)
    }
    __Delete() {
        try DllCall("gdi32\SelectObject","Ptr",this.dc,"Ptr",this.old)
        try DllCall("gdi32\DeleteObject","Ptr",this.bmp)
        try DllCall("gdi32\DeleteDC","Ptr",this.dc)
    }
    Box(x,y,w,h,r,col) {
        brush := DllCall("gdi32\CreateSolidBrush","UInt",col,"Ptr")
        old := DllCall("gdi32\SelectObject","Ptr",this.dc,"Ptr",brush,"Ptr")
        DllCall("gdi32\RoundRect","Ptr",this.dc,"Int",x,"Int",y,"Int",x+w+1,"Int",y+h+1,"Int",r,"Int",r)
        DllCall("gdi32\SelectObject","Ptr",this.dc,"Ptr",old)
        DllCall("gdi32\DeleteObject","Ptr",brush)
    }
    Copy(src,x,y,w,h,sx,sy,sw,sh) {
        DllCall("gdi32\StretchBlt","Ptr",this.dc,"Int",x,"Int",y,"Int",w,"Int",h,"Ptr",src.dc,"Int",sx,"Int",sy,"Int",sw,"Int",sh,"UInt",0xCC0020)
    }
}
class FlipClock {
    __New(target,opt) {
        this.seconds := opt["Seconds"]
        this.motion := opt["Motion"]
        mon := MonitorGetPrimary()
        try {
            WinGetPos(&x,&y,&w,&h,target)
            Loop MonitorGetCount() {
                MonitorGet(A_Index,&l,&t,&r,&b)
                if l<=x+w/2 && x+w/2<r && t<=y+h/2 && y+h/2<b
                    mon := A_Index
            }
        }
        MonitorGetWorkArea(mon,&l,&t,&r,&b)
        scale := [0.8,1,1.3][opt["Size"]]*A_ScreenDPI/96
        pad := Round([16,22,28][opt["Frame"]]*scale)
        this.cw := Round(98*scale)
        this.w := this.cw*2+Round(7*scale)
        this.h := Round(72*scale)*2
        this.x := Mod(opt["Corner"],2) ? r-this.w-pad : l+pad
        this.y := opt["Corner"]<3 ? b-this.h-pad : t+pad
        this.edit := opt.Has("EditPosition") && opt["EditPosition"]
        this.quick := opt.Has("QuickPosition") && opt["QuickPosition"]
        this.drag := 0
        this.pad := pad, this.scale := scale
        this.light := opt["FrameColor"]=2
        this.alpha := Round(255*opt["Opacity"]/100)
        if opt["Corner"]=5 {
            pos := ClockFit(opt["PosX"],opt["PosY"],this.w+2*pad,this.h+2*pad)
            this.x := pos.x+pad, this.y := pos.y+pad
        }
        this.row := (opt["Theme"]-1)*352
        this.last := -1
        this.shown := this.fallback := false
        this.atlas := ClockDigits(opt)
        this.main := Board(752,352)
        this.out := InkBoard(this.w,this.h)
        this.layer := SoftLayer(this.w,this.h)
        this.masks := []
        this.shade := Board(240,176)
        this.shade.Box(0,0,240,176,0,0)
        style := "-Caption +AlwaysOnTop +ToolWindow +E0x08080020 -DPIScale"
        try {
            for x0 in [0,this.w-this.cw]
                this.masks.Push(this.layer.Shape(x0,0,this.cw,this.h,this.cw*0.115))
            if this.edit
                style := StrReplace(style,"08080020","08080000")
            useBlur := !this.edit && opt["Glass"] && opt["Opacity"]<100
            if useBlur
                this.blur := Gui(style)
            this.back := Gui(useBlur ? style " +Owner" this.blur.Hwnd : style)
            hwnd := this.back.Hwnd
            this.g := Gui(style " +Owner" hwnd)
            base := SoftLayer(this.w+2*pad,this.h+2*pad)
            this.baseLayer := base
            corner := this.edit ? 0 : [1,2,4,3,0][opt["Corner"]]
            this.framePath := base.Shape(0,0,base.w,base.h,Round(21*scale),corner)
            base.Paint(this.light ? Theme.FrameLight : Theme.FrameDark,[this.framePath])
            base.Present(hwnd,this.x-pad,this.y-pad,this.alpha)
            if useBlur {
                ok := 0
                try {
                    ; Keep the blur inset so it cannot square off the alpha edge.
                    this.blur.BackColor := opt["FrameColor"]=1 ? Theme.BlurDark : Theme.BlurLight
                    gap := Round(7*scale)
                    DllCall("SetLayeredWindowAttributes","Ptr",this.blur.Hwnd,"UInt",0,"UChar",1,"UInt",2)
                    this.blur.Show("NA x" (this.x-pad+gap) " y" (this.y-pad+gap) " w" (base.w-2*gap) " h" (base.h-2*gap))
                    accent := Buffer(16,0), data := Buffer(3*A_PtrSize,0)
                    NumPut("Int",3,accent)
                    NumPut("Int",19,data)
                    NumPut("Ptr",accent.Ptr,"UPtr",accent.Size,data,A_PtrSize)
                    ok := DllCall("User32\SetWindowCompositionAttribute","Ptr",this.blur.Hwnd,"Ptr",data,"Int")
                }
                if !ok
                    Trace("CLOCK blur unavailable")
            }
            DllCall("ShowWindow","Ptr",hwnd,"Int",4)
        } catch as err {
            this.Close()
            throw err
        }
    }
    Close() {
        try this.g.Destroy()
        try this.back.Destroy()
        try this.blur.Destroy()
        try DllCall("gdiplus\GdipDeletePath","Ptr",this.framePath)
        while this.masks.Length
            DllCall("gdiplus\GdipDeletePath","Ptr",this.masks.Pop())
    }
    Tile(x,old,new,p) {
        m := this.main, src := this.atlas, row := this.row
        if old=new || p>=1 {
            m.Copy(src,x,0,240,352,new*240,row,240,352)
            return
        }
        m.Copy(src,x,0,240,176,new*240,row,240,176)
        m.Copy(src,x,176,240,176,old*240,row+176,240,176)
        h := Round(176*Abs(Cos(p*3.14159265)))
        if h>0 {
            y := p<0.5 ? 176-h : 176
            m.Copy(src,x,y,240,h,(p<0.5 ? old : new)*240,row+(p<0.5 ? 0 : 176),240,176)
            alpha := Round((1-h/176)*130)
            DllCall("msimg32\AlphaBlend","Ptr",m.dc,"Int",x,"Int",y,"Int",240,"Int",h,"Ptr",this.shade.dc,"Int",0,"Int",0,"Int",240,"Int",176,"UInt",alpha<<16)
        }
    }
    Stripes(ms) {
        if !this.HasOwnProp("pattern") {
            base := this.baseLayer
            period := Max(16,Round(this.scale*28))
            tex := InkBoard(base.w+period+4,base.h)
            gr := pen := 0
            try {
                Gfx("GdipCreateFromHDC","Ptr",tex.dc,"Ptr*",&gr)
                Gfx("GdipSetSmoothingMode","Ptr",gr,"Int",4)
                Gfx("GdipGraphicsClear","Ptr",gr,"UInt",this.light ? Theme.FrameLight : Theme.FrameDark)
                Gfx("GdipCreatePen1","UInt",this.light ? Theme.StripeLight : Theme.StripeDark,"Float",period/Sqrt(8),"Int",2,"Ptr*",&pen)
                x := -period
                while x<tex.w+tex.h+period {
                    Gfx("GdipDrawLine","Ptr",gr,"Ptr",pen,"Float",x+period,"Float",-period,"Float",x-tex.h-period,"Float",tex.h+period)
                    x += period
                }
                Gfx("GdipFlush","Ptr",gr,"Int",1)
            } finally {
                if pen
                    DllCall("gdiplus\GdipDeletePen","Ptr",pen)
                if gr
                    DllCall("gdiplus\GdipDeleteGraphics","Ptr",gr)
            }
            this.period := period
            this.pattern := tex
        }
        phase := Mod(ms*0.024*this.scale,this.period)
        this.baseLayer.Paint(this.pattern,[this.framePath],-phase-1)
        this.baseLayer.Present(this.back.Hwnd,this.x-this.pad,this.y-this.pad,this.alpha)
    }
    ThreeDigits() {
        for path in this.masks
            DllCall("gdiplus\GdipDeletePath","Ptr",path)
        this.masks := []
        cw := this.w*240/752
        h := Round(cw*352/240)
        this.smallH := h
        this.smallY := (this.h-h)//2
        Loop 3
            this.masks.Push(this.layer.Shape((A_Index-1)*256*this.w/752,this.smallY,cw,h,cw*0.115))
    }
    Draw(n) {
        global cfg
        now := NowMs()
        if this.fallback {
            this.label.Text := Format("{:02}",n)
            return
        }
        if this.last!=n {
            if n>=100 && this.last<100
                this.ThreeDigits()
            this.from := (this.last>=0 && Abs(this.last-n)=1 && this.motion) ? this.last : n
            this.origin := now
            this.last := n
            this.complete := false
        } else if this.complete
            return
        p := this.from=n ? 1 : Min(1,(now-this.origin)/500)
        this.complete := p>=1
        m := this.main
        p := p*p*(3-2*p)
        m.Box(0,0,752,352,0,Theme.DigitCanvas)
        if n>=100 {
            this.Tile(0,this.from//100,n//100,p)
            this.Tile(256,Mod(this.from//10,10),Mod(n//10,10),p)
            this.Tile(512,Mod(this.from,10),Mod(n,10),p)
            this.out.Copy(m,0,this.smallY,this.w,this.smallH,0,0,752,352)
        } else {
            this.Tile(0,this.from//10,n//10,p)
            this.Tile(256,Mod(this.from,10),Mod(n,10),p)
            this.out.Copy(m,0,0,this.w,this.h,0,0,496,352)
        }
        DllCall("gdi32\PatBlt","Ptr",this.out.dc,"Int",0,"Int",this.h//2,"Int",this.w,"Int",Max(1,Round(this.cw/120)),"UInt",0x42)
        this.layer.Paint(this.out,this.masks)
        this.layer.Present(this.g.Hwnd,this.x,this.y)
        if !this.shown {
            DllCall("ShowWindow","Ptr",this.g.Hwnd,"Int",4)
            this.shown := true
        }
    }
    Simple() {
        this.g.Destroy()
        this.g := Gui("-Caption +AlwaysOnTop +ToolWindow +E0x08000020 -DPIScale")
        this.g.BackColor := Theme.SimpleBg
        this.g.SetFont("s" Round(this.h*0.46*96/A_ScreenDPI) " Bold c" Theme.SimpleText,"Arial")
        this.label := this.g.AddText("x0 y0 Center +0x200 w" this.w " h" this.h,"")
        this.g.Show("NA x" this.x " y" this.y " w" this.w " h" this.h)
        this.fallback := true
    }
}
Preview(opt:=0) {
    global previewAt,job
    if job
        return
    StopFlip()
    previewAt := NowMs()
    StartFlip(WinExist("A"),opt)
    if Positioning()
        Notify(UiText("請直接拖曳桌面鐘面","Drag the desktop clock"),UiText("不用按 Ctrl。放開滑鼠完成定位，Esc 取消。","No Ctrl needed. Release to place, Esc to cancel."),false)
}
StartFlip(h,opt:=0) {
    global flip,cfg
    try {
        flip := FlipClock(h,opt ? opt : cfg)
        Trace("CLOCK show")
        SetTimer(Animate,flip.edit ? 16 : 30)
        Animate()
    } catch as err {
        StopFlip()
        Warn("W402",UiText("翻頁鐘建立失敗。語音偵測仍可使用。", "Clock unavailable. Voice monitoring remains active."),"line=" err.Line)
    }
}
Animate() {
    global flip,previewAt,job,cfg
    if !flip
        return
    if previewAt {
        elapsed := NowMs()-previewAt
        if flip.edit {
            if GetKeyState("Esc","P") {
                StopFlip()
                return
            }
            if flip.drag {
                try TrackClock(flip)
                catch {
                    StopFlip()
                    Warn("W408",UiText("定位失敗，請重新拖曳。","Positioning failed. Please try again."))
                }
                return
            }
            elapsed := 0
        }
        if elapsed>5200 {
            StopFlip()
            return
        }
    } else if job && job.phase="record"
        elapsed := NowMs()-job.start
    else
        return
    delta := elapsed-flip.seconds*1000
    n := delta<0 ? Ceil(-delta/1000) : 1+Floor(delta/1000)
    if delta>=0 && !flip.fallback && !flip.HasOwnProp("stripeFailure") {
        try flip.Stripes(delta)
        catch as err {
            flip.stripeFailure := true
            Warn("W409",UiText("已超時，斜紋無法顯示，秒數持續累計。","Overtime. Stripes failed. Seconds are counting up."),"line=" err.Line)
        }
    }
    try flip.Draw(n)
    catch as err {
        try {
            if flip.fallback
                throw Error()
            flip.Simple()
            Warn("W403",UiText("動畫繪製異常，已改用靜態倒數。", "Animation failed. Using a static countdown."),"line=" err.Line)
        } catch {
            StopFlip()
            Warn("W404",UiText("倒數無法顯示，請自行留意錄音時間。", "Timer unavailable. Watch the recording time."))
        }
    }
}
StopFlip() {
    global flip,previewAt
    SetTimer(Animate,0)
    previewAt := 0
    if flip {
        try flip.Close()
        flip := 0
        Trace("CLOCK hide")
    }
}
ClockFit(x,y,w,h) {
    best := 1.0e30
    Loop MonitorGetCount() {
        MonitorGetWorkArea(A_Index,&l,&t,&r,&b)
        dx := Max(l,Min(x,r-w)), dy := Max(t,Min(y,b-h))
        score := (dx-x)**2+(dy-y)**2
        if score<best {
            best := score
            pos := {x:dx,y:dy}
        }
    }
    return pos
}
BeginClockDrag(wp,lp,msg,hwnd) {
    global flip,previewAt
    if !previewAt || !flip || !flip.edit || (hwnd!=flip.g.Hwnd && hwnd!=flip.back.Hwnd)
        return
    CoordMode("Mouse","Screen")
    MouseGetPos(&x,&y)
    flip.drag := {dx:x-flip.x,dy:y-flip.y}
    return 0
}
TrackClock(c) {
    global panel,modern,cfg
    CoordMode("Mouse","Screen")
    MouseGetPos(&mx,&my)
    x := mx-c.drag.dx, y := my-c.drag.dy
    done := !GetKeyState("LButton","P")
    if done {
        pos := ClockFit(x-c.pad,y-c.pad,c.w+c.pad*2,c.h+c.pad*2)
        x := pos.x+c.pad, y := pos.y+c.pad
    }
    if x!=c.x || y!=c.y {
        c.x := x, c.y := y
        MoveClockLayer(c.back,x-c.pad,y-c.pad)
        MoveClockLayer(c.g,x,y)
    }
    if done {
        if c.quick {
            nextCfg := cfg.Clone()
            nextCfg["PosX"] := x-c.pad
            nextCfg["PosY"] := y-c.pad
            nextCfg["Corner"] := 5
            lines := "[Options]" Chr(13) Chr(10)
            for k,v in nextCfg
                lines .= k "=" v Chr(13) Chr(10)
            StopFlip()
            ApplySettings(nextCfg,lines)
            return
        }
        if modern
            modern.Send("position=" (x-c.pad) "," (y-c.pad))
        if panel {
            panel["PosX"].Value := x-c.pad
            panel["PosY"].Value := y-c.pad
            panel["Corner"].Value := 5
        }
        StopFlip()
        Notify(UiText("位置已選取","Position selected"),UiText("按「儲存」套用，或按「取消」還原。","Select Save to apply or Cancel to discard."),false)
    }
}
MoveClockLayer(g,x,y) {
    if !DllCall("SetWindowPos","Ptr",g.Hwnd,"Ptr",0,"Int",x,"Int",y,"Int",0,"Int",0,"UInt",0x15)
        throw OSError()
}
