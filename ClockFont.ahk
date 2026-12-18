; GDI desktop font families. Keep upright TrueType outlines only.
ClockFamily(names,lf,tm,kind,param) {
    if kind & 4 {
        name := StrGet(lf+28,"UTF-16")
        if name!="" && SubStr(name,1,1)!="@"
            names[name] := true
    }
    return 1
}
ClockFamilies() {
    names := Map()
    lf := Buffer(92,0)
    NumPut("UChar",1,lf,23)
    cb := CallbackCreate(ClockFamily.Bind(names),"Fast",4)
    dc := DllCall("GetDC","Ptr",0,"Ptr")
    try {
        DllCall("gdi32\EnumFontFamiliesExW","Ptr",dc,"Ptr",lf,"Ptr",cb,"Ptr",0,"UInt",0)
    } finally {
        DllCall("ReleaseDC","Ptr",0,"Ptr",dc)
        CallbackFree(cb)
    }
    return names
}
ClockDigits(opt) {
    static key := "", cached := 0
    if opt["DigitMode"]=3 {
        try {
            return Board(1,1,AssetRoot() "\DigitsHeavy.bmp")
        } catch as err {
            Warn("W406",UiText("特粗字圖無法載入，已改用預設數字。","Heavy digits unavailable. Using default digits."),"line=" err.Line)
        }
    }
    if opt["DigitMode"]=2 {
        id := opt["Family"] "|" opt["Weight"] "|" opt["Fill"]
        if cached && id=key
            return cached
        try {
            result := MakeDigits(opt)
            cached := result
            key := id
            return result
        } catch as err {
            Warn("W406",UiText("字型無法使用或缺少數字，已改用自繪數字。", "Font unavailable or missing digits. Using custom digits."),"line=" err.Line)
        }
    }
    return Board(1,1,AssetRoot() "\Digits.bmp")
}
MakeDigits(opt) {
    ; Measure a reference em, then recheck at final size to account for hinting.
    face := opt["Family"]
    weight := [400,700,900][opt["Weight"]]
    ratio := [0.85,1,1.17][opt["Fill"]]
    maxW := Round(154*ratio), maxH := Round(190*ratio)
    boardImg := Board(2400,704)
    dc := boardImg.dc
    mat := Buffer(16,0), gm := Buffer(20,0), actual := Buffer(64,0)
    NumPut("Int",65536,"Int",0,"Int",0,"Int",65536,mat)
    em := 256
    Loop 6 {
        font := DllCall("gdi32\CreateFontW","Int",-em,"Int",0,"Int",0,"Int",0,"Int",weight,"UInt",0,"UInt",0,"UInt",0,"UInt",1,"UInt",4,"UInt",0,"UInt",4,"UInt",0,"WStr",face,"Ptr")
        if !font
            throw Error("Font creation")
        prev := DllCall("gdi32\SelectObject","Ptr",dc,"Ptr",font,"Ptr")
        try {
            if !prev || !DllCall("gdi32\GetTextFaceW","Ptr",dc,"Int",32,"Ptr",actual) || StrGet(actual,"UTF-16")!=face
                throw Error("Font substitution")
            glyphs := Buffer(20,0)
            if DllCall("gdi32\GetGlyphIndicesW","Ptr",dc,"WStr","0123456789","Int",10,"Ptr",glyphs,"UInt",1)!=10
                throw Error("Glyph lookup")
            boxes := [], widest := 0, topY := 0x7FFFFFFF, bottomY := -0x7FFFFFFF
            Loop 10 {
                idx := A_Index-1
                if NumGet(glyphs,idx*2,"UShort")=65535 || DllCall("gdi32\GetGlyphOutlineW","Ptr",dc,"UInt",48+idx,"UInt",0,"Ptr",gm,"UInt",0,"Ptr",0,"Ptr",mat,"Int")=-1
                    throw Error("Missing numeral")
                w := NumGet(gm,0,"UInt"), h := NumGet(gm,4,"UInt")
                left := NumGet(gm,8,"Int"), y := -NumGet(gm,12,"Int")
                if !w || !h
                    throw Error("Empty numeral")
                boxes.Push({w:w,left:left})
                widest := Max(widest,w)
                topY := Min(topY,y), bottomY := Max(bottomY,y+h)
            }
            height := bottomY-topY
            if A_Index>1 && widest<=maxW && height<=maxH {
                PaintDigits(boardImg,boxes,Round(176-(topY+bottomY)/2))
                return boardImg
            }
            em := Min(1600,Floor(em*Min(maxW/widest,maxH/height)))
            if em<8
                break
        } finally {
            DllCall("gdi32\SelectObject","Ptr",dc,"Ptr",prev)
            DllCall("gdi32\DeleteObject","Ptr",font)
        }
    }
    throw Error("Font size")
}
PaintDigits(img,boxes,baseline) {
    dc := img.dc, clip := Buffer(16,0)
    DllCall("gdi32\SetTextAlign","Ptr",dc,"UInt",24)
    DllCall("gdi32\SetBkMode","Ptr",dc,"Int",1)
    for part,colors in [[0xF5F5F5,0x1E1C1C],[0xE5E3E3,0x363333],[0x1E1C1C,0xF5F5F5],[0x282626,0xE8E8E8]] {
        y := (part-1)*176
        img.Box(0,y,2400,176,0,colors[1])
        DllCall("gdi32\SetTextColor","Ptr",dc,"UInt",colors[2])
        for i,box in boxes {
            x := (i-1)*240
            NumPut("Int",x,"Int",y,"Int",x+240,"Int",y+176,clip)
            pos := x+Round((240-box.w)/2)-box.left
            if !DllCall("gdi32\ExtTextOutW","Ptr",dc,"Int",pos,"Int",baseline+(part>2 ? 352 : 0),"UInt",4,"Ptr",clip,"WStr",String(i-1),"UInt",1,"Ptr",0)
                throw Error("Draw numeral")
        }
    }
}
