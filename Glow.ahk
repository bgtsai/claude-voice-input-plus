; Four click-through strips. Sample corners more densely than straight runs.
GlowPreview() {
    global glowRun
    return glowRun && glowRun.demo
}
StopGlow(immediate:=false) {
    global glowRun
    if !glowRun
        return
    if !immediate {
        glowRun.fade := NowMs()
        SetTimer(GlowTick,33)
        return
    }
    SetTimer(GlowTick,0)
    old := glowRun
    glowRun := 0
    for strip in old.strips
        try strip.win.Destroy()
}
StartGlow(opt,target,demo:=false) {
    global glowRun
    Critical("On")
    if demo && GlowPreview() && opt["Spread"]=glowRun.opt["Spread"] && opt["AllScreens"]=glowRun.opt["AllScreens"] {
        glowRun.opt := opt
        glowRun.refresh := true
        SetTimer(GlowTick,33)
        return
    }
    StopGlow(true)
    try {
        runState := {opt:opt,demo:demo,strips:[],fade:0,start:NowMs(),refresh:true}
        glowRun := runState
        chosen := MonitorGetPrimary()
        try {
            WinGetPos(&x,&y,&w,&h,target)
            Loop MonitorGetCount() {
                MonitorGet(A_Index,&l,&t,&r,&b)
                if l<=x+w/2 && x+w/2<r && t<=y+h/2 && y+h/2<b
                    chosen := A_Index
            }
        }
        Loop MonitorGetCount() {
            if !opt["AllScreens"] && A_Index!=chosen
                continue
            MonitorGet(A_Index,&l,&t,&r,&b)
            w := r-l, h := b-t
            dpi := A_ScreenDPI
            try {
                mon := DllCall("MonitorFromPoint","Int64",((t+1)<<32)|((l+1)&0xffffffff),"UInt",2,"Ptr")
                if !DllCall("Shcore\GetDpiForMonitor","Ptr",mon,"Int",0,"UInt*",&dx:=0,"UInt*",&dy:=0)
                    dpi := dx
            }
            m := Min(Round(opt["Spread"]*dpi/96),w//5,h//5)
            if m<4
                continue
            for rect in [[0,0,w,m],[0,h-m,w,m],[0,m,m,h-2*m],[w-m,m,m,h-2*m]] {
                strip := {win:Gui("-Caption +AlwaysOnTop +ToolWindow +E0x08080020 -DPIScale"),x:l+rect[1],y:t+rect[2],parts:[],surface:SoftLayer(rect[3],rect[4])}
                runState.strips.Push(strip)
                Gfx("GdipSetCompositingMode","Ptr",strip.surface.gr,"Int",1)
                Gfx("GdipSetInterpolationMode","Ptr",strip.surface.gr,"Int",3)
                if rect[3]=w {
                    EdgePart(strip,rect,0,m,18,18,w,h,m)
                    EdgePart(strip,rect,m,w-2*m,110,18,w,h,m)
                    EdgePart(strip,rect,w-m,m,18,18,w,h,m)
                } else
                    EdgePart(strip,rect,0,m,18,84,w,h,m)
            }
        }
        runState.start := NowMs()
        SetTimer(GlowTick,33)
        GlowTick()
    } catch as e {
        StopGlow(true)
        Warn("W420",UiText("無法顯示焦點警示燈。","Focus glow unavailable."),"line=" e.Line)
    }
}
EdgePart(strip,rect,offset,len,nx,ny,w,h,m) {
    ; Pad the texture on all sides for bilinear filtering.
    img := SoftLayer(nx+2,ny+2)
    part := {src:img,x:offset,w:len,cols:nx,rows:ny,samples:[]}
    strip.parts.Push(part)
    Loop ny+2 {
        y := rect[2]+(A_Index-1.5)*rect[4]/ny
        v := Min(y,h-y)
        Loop nx+2 {
            x := rect[1]+offset+(A_Index-1.5)*len/nx
            u := Min(x,w-x)
            a := Max(0.001,u), b := Max(0.001,v)
            d := a*b/Sqrt(a*a+b*b)
            z := Min(1,d/m)
            light := Max(0,1-d*36/m/2.2)*0.78
            alpha := Min(1,(0.58*Exp(-z*4.8)+0.44*Exp(-z*13))*(1-z*z))
            blendX := Min(1,Max(0,(a-w/4)/(w/4)))
            blendY := Min(1,Max(0,(b-h/4)/(h/4)))
            q := u-v+v*blendX**2*(3-2*blendX)-u*blendY**2*(3-2*blendY)
            s := y<h/2 ? (x<w/2 ? q : w-q) : (x<w/2 ? 2*w+h-q : w+h+q)
            part.samples.Push({index:Floor(1024*(1+s/(2*(w+h))))&1023,high:light*255,mix:(1-light)*(1-0.64*Min(1,z*2)),alpha:alpha})
        }
    }
}
GlowPalette(opt,elapsed) {
    mode := opt["LightMode"]
    n := mode=5 ? 5 : (mode=4 ? 2 : 1)
    start := mode=5 ? 5 : mode-1
    colors := []
    Loop n {
        c := opt["Color" (start+A_Index-1)]
        colors.Push([c>>16,(c>>8)&255,c&255])
    }
    palette := []
    phase := Mod(elapsed/(opt["Speed"]*100),1)
    Loop 1024 {
        s := Mod(2+(A_Index-1)/1024+(opt["Reverse"] ? phase : -phase),1)
        k := Floor(s*n)
        a := colors[k+1], b := colors[Mod(k+1,n)+1]
        f := s*n-k, f := f*f*(3-2*f)
        d := opt["Reverse"] ? s : 1-s
        alpha := mode=3 ? 0.26+0.74*Exp(-Min(d*5,(1-d)**2*900)) : 1
        palette.Push({r:a[1]+f*(b[1]-a[1]),g:a[2]+f*(b[2]-a[2]),b:a[3]+f*(b[3]-a[3]),alpha:alpha})
    }
    return palette
}
GlowTick() {
    global glowRun
    Critical("On")
    if !glowRun
        return
    try {
        state := glowRun, opt := state.opt, mode := opt["LightMode"]
        elapsed := NowMs()-state.start
        fade := state.fade ? Max(0,1-(NowMs()-state.fade)/250) : Min(1,elapsed/200)
        if state.fade && fade<=0 {
            StopGlow(true)
            return
        }
        wave := (1+Cos(6.2831853*elapsed/(opt["Period"]*100)))/2
        intensity := mode=2 ? 0.25+0.75*wave : (mode>2 && opt["Breathe"] ? 0.65+0.35*wave : 1)
        opacity := Round(2.55*opt["Intensity"]*intensity*fade)
        redraw := state.refresh || mode>2
        if redraw
            palette := GlowPalette(opt,elapsed)
        for strip in state.strips {
            dst := strip.surface
            if redraw {
                for part in strip.parts {
                    ptr := part.src.bits
                    for px in part.samples {
                        c := palette[px.index+1], k := c.alpha*px.alpha
                        rgb := (Round(255*k)<<24) | (Round((px.high+c.r*px.mix)*k)<<16) | (Round((px.high+c.g*px.mix)*k)<<8) | Round((px.high+c.b*px.mix)*k)
                        ptr := NumPut("UInt",rgb,ptr)
                    }
                    Gfx("GdipDrawImageRectRectI","Ptr",dst.gr,"Ptr",part.src.img,"Int",part.x,"Int",0,"Int",part.w,"Int",dst.h,"Int",1,"Int",1,"Int",part.cols,"Int",part.rows,"Int",2,"Ptr",0,"Ptr",0,"Ptr",0)
                }
            }
            dst.Present(strip.win.Hwnd,strip.x,strip.y,opacity)
            if state.refresh
                DllCall("ShowWindow","Ptr",strip.win.Hwnd,"Int",4)
        }
        state.refresh := false
        if mode=1 && fade=1 && !state.fade
            SetTimer(GlowTick,0)
    } catch as e {
        StopGlow(true)
        Warn("W420",UiText("光效已停止，語音監聽繼續。","Glow stopped. Voice monitoring continues."),"line=" e.Line)
    }
}
