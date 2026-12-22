; Top-down 32-bit DIB for GDI, plus a premultiplied alpha surface for the compositor.
class InkBoard extends Board {
    __New(w,h) {
        this.w := w, this.h := h
        this.dc := DllCall("gdi32\CreateCompatibleDC","Ptr",0,"Ptr")
        info := Buffer(40,0), bits := 0
        NumPut("UInt",40,"Int",w,"Int",-h,"UShort",1,"UShort",32,info)
        this.bmp := DllCall("gdi32\CreateDIBSection","Ptr",this.dc,"Ptr",info,"UInt",0,"Ptr*",&bits,"Ptr",0,"UInt",0,"Ptr")
        if !bits
            throw Error("DIB")
        this.bits := bits
        this.old := DllCall("gdi32\SelectObject","Ptr",this.dc,"Ptr",this.bmp,"Ptr")
        DllCall("gdi32\SelectObject","Ptr",this.dc,"Ptr",DllCall("gdi32\GetStockObject","Int",8,"Ptr"),"Ptr")
        DllCall("gdi32\SetStretchBltMode","Ptr",this.dc,"Int",4)
        DllCall("gdi32\SetBrushOrgEx","Ptr",this.dc,"Int",0,"Int",0,"Ptr",0)
    }
}
Gfx(fn,args*) {
    status := DllCall("gdiplus\" fn,args*)
    if status
        throw Error(fn " failed",,status)
}
StartGraphics() {
    static token := 0
    if token
        return
    init := Buffer(A_PtrSize=8 ? 24 : 16,0)
    NumPut("UInt",1,init)
    if !DllCall("LoadLibraryW","WStr","gdiplus.dll","Ptr")
        throw Error("GDI+")
    Gfx("GdiplusStartup","Ptr*",&token,"Ptr",init,"Ptr",0)
    OnExit((*)=>StopGraphics(token))
}
StopGraphics(token) {
    DllCall("gdiplus\GdiplusShutdown","Ptr",token)
    return 0
}
class SoftLayer extends InkBoard {
    __New(w,h) {
        StartGraphics()
        super.__New(w,h)
        img := gr := 0
        Gfx("GdipCreateBitmapFromScan0","Int",w,"Int",h,"Int",w*4,"Int",0xE200B,"Ptr",this.bits,"Ptr*",&img)
        this.img := img
        Gfx("GdipGetImageGraphicsContext","Ptr",img,"Ptr*",&gr)
        this.gr := gr
        Gfx("GdipSetSmoothingMode","Ptr",gr,"Int",4)
        Gfx("GdipSetPixelOffsetMode","Ptr",gr,"Int",4)
        Gfx("GdipGraphicsClear","Ptr",gr,"UInt",0)
    }
    __Delete() {
        try DllCall("gdiplus\GdipDeleteGraphics","Ptr",this.gr)
        try DllCall("gdiplus\GdipDisposeImage","Ptr",this.img)
        super.__Delete()
    }
    ; Cubic corner transitions. Only the free corner is rounded when docked.
    Shape(x,y,w,h,r,corner:=0) {
        path := 0
        Gfx("GdipCreatePath","Int",0,"Ptr*",&path)
        try {
            for i,v in [[x,y,1,1],[x+w,y,-1,1],[x+w,y+h,-1,-1],[x,y+h,1,-1]] {
                a := v[1], b := v[2], dx := v[3], dy := v[4]
                d := !corner || corner=i ? r : 0
                k := d*0.32
                if Mod(i,2)
                    Gfx("GdipAddPathBezier","Ptr",path,"Float",a,"Float",b+dy*d,"Float",a,"Float",b+dy*k,"Float",a+dx*k,"Float",b,"Float",a+dx*d,"Float",b)
                else
                    Gfx("GdipAddPathBezier","Ptr",path,"Float",a+dx*d,"Float",b,"Float",a+dx*k,"Float",b,"Float",a,"Float",b+dy*k,"Float",a,"Float",b+dy*d)
            }
            Gfx("GdipClosePathFigure","Ptr",path)
            return path
        } catch as err {
            DllCall("gdiplus\GdipDeletePath","Ptr",path)
            throw err
        }
    }
    Paint(src,paths,shift:=0) {
        tex := brush := 0
        try {
            if IsObject(src) {
                DllCall("gdi32\GdiFlush")
                Gfx("GdipCreateBitmapFromScan0","Int",src.w,"Int",src.h,"Int",src.w*4,"Int",0x22009,"Ptr",src.bits,"Ptr*",&tex)
                Gfx("GdipCreateTexture","Ptr",tex,"Int",4,"Ptr*",&brush)
                if shift
                    Gfx("GdipTranslateTextureTransform","Ptr",brush,"Float",shift,"Float",0,"Int",0)
            } else
                Gfx("GdipCreateSolidFill","UInt",src,"Ptr*",&brush)
            Gfx("GdipGraphicsClear","Ptr",this.gr,"UInt",0)
            for path in paths
                Gfx("GdipFillPath","Ptr",this.gr,"Ptr",brush,"Ptr",path)
            Gfx("GdipFlush","Ptr",this.gr,"Int",1)
        } finally {
            if brush
                DllCall("gdiplus\GdipDeleteBrush","Ptr",brush)
            if tex
                DllCall("gdiplus\GdipDisposeImage","Ptr",tex)
        }
    }
    Round(src,r,corner:=0) {
        p := this.Shape(0,0,this.w,this.h,r,corner)
        try this.Paint(src,[p])
        finally DllCall("gdiplus\GdipDeletePath","Ptr",p)
    }
    Cross(x,y,r) {
        br := pen := 0
        try {
            Gfx("GdipCreateSolidFill","UInt",Theme.NotifyClose,"Ptr*",&br)
            Gfx("GdipFillEllipse","Ptr",this.gr,"Ptr",br,"Float",x-r,"Float",y-r,"Float",2*r,"Float",2*r)
            Gfx("GdipCreatePen1","UInt",Theme.NotifyCloseMark,"Float",r*0.125,"Int",2,"Ptr*",&pen)
            Gfx("GdipSetPenStartCap","Ptr",pen,"Int",2)
            Gfx("GdipSetPenEndCap","Ptr",pen,"Int",2)
            d := r*0.29
            for dir in [-1,1]
                Gfx("GdipDrawLine","Ptr",this.gr,"Ptr",pen,"Float",x-d,"Float",y-dir*d,"Float",x+d,"Float",y+dir*d)
        } finally {
            if br
                DllCall("gdiplus\GdipDeleteBrush","Ptr",br)
            if pen
                DllCall("gdiplus\GdipDeletePen","Ptr",pen)
        }
    }
    Present(hwnd,x,y,opacity:=255) {
        Gfx("GdipFlush","Ptr",this.gr,"Int",1)
        sz := Buffer(8), pt := Buffer(8,0), dst := Buffer(8), blend := Buffer(4,0)
        NumPut("Int",this.w,"Int",this.h,sz)
        NumPut("Int",x,"Int",y,dst)
        NumPut("UChar",opacity,"UChar",1,blend,2)
        if !DllCall("UpdateLayeredWindow","Ptr",hwnd,"Ptr",0,"Ptr",dst,"Ptr",sz,"Ptr",this.dc,"Ptr",pt,"UInt",0,"Ptr",blend,"UInt",2)
            throw OSError()
    }
}
ToastText(img,str,x,y,w,h,sz,weight,color) {
    font := DllCall("gdi32\CreateFontW","Int",-sz,"Int",0,"Int",0,"Int",0,"Int",weight,"UInt",0,"UInt",0,"UInt",0,"UInt",1,"UInt",0,"UInt",0,"UInt",4,"UInt",0,"WStr",UiText("Microsoft JhengHei UI","Segoe UI"),"Ptr")
    old := DllCall("gdi32\SelectObject","Ptr",img.dc,"Ptr",font,"Ptr")
    try {
        rect := Buffer(16)
        NumPut("Int",x,"Int",y,"Int",x+w,"Int",y+h,rect)
        DllCall("gdi32\SetBkMode","Ptr",img.dc,"Int",1)
        DllCall("gdi32\SetTextColor","Ptr",img.dc,"UInt",color)
        DllCall("DrawTextW","Ptr",img.dc,"WStr",str,"Int",-1,"Ptr",rect,"UInt",0x810)
    } finally {
        DllCall("gdi32\SelectObject","Ptr",img.dc,"Ptr",old)
        DllCall("gdi32\DeleteObject","Ptr",font)
    }
}
ToastClick(wp,lp,msg,hwnd) {
    global toast
    if !toast || toast.Hwnd!=hwnd
        return
    s := A_ScreenDPI/96
    if ((lp & 65535)-390*s)**2+(((lp>>16) & 65535)-25*s)**2<=(16*s)**2
        HideToast()
    return 0
}
StartupNotice(*) {
    Notify(UiText("Claude Voice Input Plus 5.4.2  已啟動","Claude Voice Input Plus 5.4.2 ready"),UiText("雙擊系統匣的小克，開啟設定。","Double-click the tray icon for settings."),false,true)
}
; Eleven original 16 px poses, scaled on the pixel grid. The tray remains independent.
HelloPose(img,s,i) {
    static poses := [[2,14,2,5,3],[4,14,1,5,2],[6,14,1,5,2],[4,14,2,4,3],[1,14,3,4,3],[0,12,2,3,3],[0,11,2,2,3],[0,12,2,3,3],[1,14,3,4,3],[5,14,1,5,2],[3,14,2,5,3]]
    v := poses[i], top := v[1], foot := v[2], depth := v[3]
    unit := Max(1,Round(3*s)), x := Round(43*s)-8*unit, y := Round(52*s)-8*unit
    ink := Theme.MascotInk
    img.Box(x,y,16*unit,16*unit,0,Theme.NotifyBg)
    img.Box(x+2*unit,y+top*unit,12*unit,unit,0,ink)
    img.Box(x+unit,y+(top+1)*unit,14*unit,(foot-depth-top)*unit,0,ink)
    for col in [1,5,9,13]
        img.Box(x+col*unit,y+(foot-depth+1)*unit,2*unit,depth*unit,0,ink)
    for col in [0,15]
        img.Box(x+col*unit,y+(top+v[4])*unit,unit,2*unit,0,ink)
    for col in [5,10]
        img.Box(x+col*unit,y+(top+1+(top>=4))*unit,unit,v[5]*unit,0,Theme.MascotEye)
}
AnimateHello(*) {
    global toast,helloFrame
    Critical("On")
    a := helloFrame
    if !a || !toast || toast.Hwnd!=a.hwnd
        return
    try {
        delays := JumpDelays()
        a.i := Mod(a.i,delays.Length)+1
        HelloPose(a.raw,a.s,a.i)
        a.layer.Round(a.raw,18*a.s)
        a.layer.Cross(390*a.s,25*a.s,14*a.s)
        a.layer.Present(a.hwnd,a.x,a.y)
        SetTimer(AnimateHello,-delays[a.i])
    } catch as err {
        helloFrame := 0
        try Trace("W407 startup animation line=" err.Line)
    }
}
Notify(title,body,warning:=true,hello:=false) {
    global toast,cfg,helloFrame
    HideToast()
    try {
        s := A_ScreenDPI/96, w := Round(416*s), h := Round(104*s)
        raw := InkBoard(w,h)
        raw.Box(0,0,w,h,0,Theme.NotifyBg)
        if hello
            HelloPose(raw,s,1)
        ToastText(raw,title,Round((hello ? 83 : 18)*s),Round((hello ? 25 : 12)*s),Round((hello ? 284 : 346)*s),Round(26*s),Round((hello ? 14 : 15)*s),700,warning ? Theme.NotifyWarn : Theme.NotifyTitle)
        ToastText(raw,body,Round((hello ? 83 : 18)*s),Round((hello ? 55 : 43)*s),Round((hello ? 315 : 380)*s),Round((hello ? 44 : 56)*s),Round(14*s),400,Theme.NotifyText)
        layer := SoftLayer(w,h)
        layer.Round(raw,18*s)
        layer.Cross(390*s,25*s,14*s)
        MonitorGetWorkArea(MonitorGetPrimary(),&l,,&r,&b)
        toast := Gui("+AlwaysOnTop -Caption +ToolWindow +E0x08080000 -DPIScale")
        layer.Present(toast.Hwnd,(l+r-w)//2,b-h-Round(24*s))
        DllCall("ShowWindow","Ptr",toast.Hwnd,"Int",4)
        if hello {
            helloFrame := {raw:raw,layer:layer,hwnd:toast.Hwnd,s:s,i:1,x:(l+r-w)//2,y:b-h-Round(24*s)}
            SetTimer(AnimateHello,-JumpDelays()[1])
        }
        SetTimer(HideToast,warning ? -1000*cfg["WarnTime"] : -3000)
    } catch as err {
        HideToast()
        try TrayTip(body,title,warning ? 2 : 1)
        try Trace("W407 notice line=" err.Line " " err.Message)
    }
}
