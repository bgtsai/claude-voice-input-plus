Limits() => Map("CheckRate",[1,3],"Delay",[0,60],"Language",[1,3],"FrameColor",[1,2],"DigitMode",[1,3],"Weight",[1,3],"Fill",[1,3],"Theme",[1,2],"PosX",[-1000000,1000000],"PosY",[-1000000,1000000],"Frame",[1,3],"Opacity",[40,100],"Trigger",[1,3],"PasteMode",[1,5],"ClearMode", [1, 4], "LightMode", [1, 5], "Intensity", [10, 100], "Spread", [12, 72], "Speed", [20, 160], "Period", [10, 50], "Color0", [0, 16777215], "Color1", [0, 16777215], "Color2", [0, 16777215], "Color3", [0, 16777215], "Color4", [0, 16777215], "Color5", [0, 16777215], "Color6", [0, 16777215], "Color7", [0, 16777215], "Color8", [0, 16777215], "Color9", [0, 16777215],"Seconds",[5,99],"Size",[1,3],"Corner",[1,5],"Wait",[1,12],"Confirm",[100,800],"LogMode",[1,3],"Days",[1,90],"ErrorDays",[1,180],"Limit",[5,500],"WarnTime",[3,30])
LoadOptions() {
    global cfg,cfgPath,defaults
    bounds := Limits()
    for name,def in defaults {
        v := IniRead(cfgPath,"Options",name,def)
        if name="Family" {
            if ValidFamily(v)
                cfg[name] := v
            continue
        }
        b := bounds.Has(name) ? bounds[name] : [0,1]
        if IsInteger(v) && v>=b[1] && v<=b[2]
            cfg[name] := Integer(v)
    }
}
SetGuard() {
    global guardEvent,cfg,traditionalUI
    if guardEvent {
        DllCall("SetEvent","Ptr",guardEvent)
        DllCall("CloseHandle","Ptr",guardEvent)
        guardEvent := 0
    }
    if !cfg["Guard"]
        return
    pid := DllCall("GetCurrentProcessId")
    name := "Local\ClaudeVoiceInputPlus_" pid "_" NowMs()
    guardEvent := DllCall("CreateEventW","Ptr",0,"Int",1,"Int",0,"WStr",name,"Ptr")
    try {
        if !guardEvent || !FileExist(AssetRoot() "\Guard.ahk")
            throw Error("guard")
        runner := A_IsCompiled ? '"' A_ScriptFullPath '" /script ' : '"' A_AhkPath '" '
        Run(runner '"' AssetRoot() '\Guard.ahk" ' pid ' ' name ' ' cfg["LogMode"] ' ' (traditionalUI ? 1 : 0) ' ' (A_IsCompiled ? 1 : 0))
    } catch {
        Warn("W503",UiText("未能啟動獨立監看程式。主程式仍會運作。", "Recovery helper unavailable. Claude Voice Input Plus is still running."))
    }
}
MakeMenu() {
    global paused
    m := A_TrayMenu
    m.Delete()
    m.Add(UiText("開啟設定", "Settings"),(*)=>OptionsPanel())
    m.Default := UiText("開啟設定", "Settings")
    m.Add(UiText("拖曳定位翻頁鐘（放開即儲存）","Position clock (release to save)"),PositionFromTray)
    m.Add(UiText("傳統設定（備援）","Classic settings"),OpenClassic)
    m.Add(UiText("暫停監聽", "Pause monitoring"),TogglePause)
    if paused
        m.Check(UiText("暫停監聽", "Pause monitoring"))
    m.Add(UiText("狀態與自檢    Ctrl＋Alt＋F9", "Status check    Ctrl+Alt+F9"),(*)=>Health())
    m.Add(UiText("焦點測試    Ctrl＋Alt＋F8", "Check focus    Ctrl+Alt+F8"),(*)=>FocusTest())
    m.Add()
    m.Add(UiText("預覽小克跳跳","Preview jump"),DemoJump)
    m.Add(UiText("預覽提示框", "Preview notification"),(*)=>Notify("Claude Voice Input Plus 5.4.1",UiText("這是提示框預覽，按右上角的圓形 × 即可關閉。", "Select the round × button to dismiss this preview.")))
    m.Add(UiText("預覽翻頁鐘", "Preview clock"),(*)=>Preview())
    m.Add(UiText("試聽開始音效", "Play start sound"),(*)=>PlayCue("start",true))
    m.Add(UiText("試聽結束音效", "Play end sound"),(*)=>PlayCue("end",true))
    m.Add()
    m.Add(UiText("開啟紀錄所在資料夾", "Open log location"),(*)=>Run('explorer.exe "' UserRoot() '"'))
    m.Add(UiText("定位最近異常報告", "Locate latest error report"),(*)=>ExportReport("error"))
    m.Add(UiText("匯出最近一次錄音診斷", "Export last session diagnostics"),(*)=>ExportReport("session"))
    m.Add()
    m.Add(UiText("重新啟動", "Restart"),(*)=>Reload())
    m.Add(UiText("結束", "Exit"),(*)=>ExitApp())
    A_IconTip := UiText("Claude Voice Input Plus 5.4.1  •  監聽中", "Claude Voice Input Plus 5.4.1  •  Monitoring")
}
TogglePause(*) {
    global paused
    paused := !paused
    A_TrayMenu.ToggleCheck(UiText("暫停監聽", "Pause monitoring"))
    A_IconTip := paused ? UiText("Claude Voice Input Plus 5.4.1  •  已暫停", "Claude Voice Input Plus 5.4.1  •  Paused") : UiText("Claude Voice Input Plus 5.4.1  •  監聽中", "Claude Voice Input Plus 5.4.1  •  Monitoring")
    EndJob("pause")
    ShowStatus(false)
    StopFlip()
    Notify("Claude Voice Input Plus 5.4.1",paused ? UiText("已暫停監聽。", "Monitoring paused.") : UiText("已恢復監聽。", "Monitoring resumed."),false)
}
ClassicSettings() {
    global cfg,panel,job
    if job && job.phase!="wait" {
        MsgBox(UiText("請先等本次偵測結束。", "Wait for this session to finish."))
        return
    }
    if panel {
        panel.Show()
        return
    }
    panel := Gui(,UiText("Claude Voice Input Plus 5.4.1   /   偏好設定", "Claude Voice Input Plus 5.4.1   /   Settings"))
    p := panel
    p.SetFont("s10",UiText("Microsoft JhengHei UI","Segoe UI"))
    p.BackColor := Theme.PanelBg
    p.SetFont("s12 Bold")
    p.AddText("x20 y14 w239 h37","Claude Voice Input Plus")
    p.SetFont("s10 Norm")
    p.AddText("x259 y21 w81 h26 Right",UiText("介面語言","Language"))
    p.AddDropDownList("x350 y16 w134 Choose" cfg["Language"] " vLanguage",[UiText("自動 Auto","Auto"),"繁體中文","English"])
    tabs := p.AddTab3("x18 y60 w466 h375",[UiText("輸入", "Input"),UiText("翻頁鐘", "Clock"),UiText("數字字型", "Digits"),UiText("圖示與音效", "Tray & sound"),UiText("診斷與復原", "Diagnostics"),UiText("一般","General")])
    tabs.UseTab(1)
    Choice(p,114,UiText("監聽按鍵", "Trigger key"),"Trigger",[UiText("右 Ctrl", "Right Ctrl"),UiText("右 Shift", "Right Shift"),UiText("兩者皆可", "Either key")])
    Choice(p,162,UiText("文字補貼", "Paste mode"),"PasteMode",[UiText("關閉","Off"),UiText("嚴格貼上", "Strict"),UiText("僅提醒，不自動貼上", "Notify only"),UiText("智慧貼上","Smart"),UiText("強制貼上","Force")])
    Numeric(p,210,UiText("等待新文字（1–12 秒）", "Wait for text (1–12 s)"),"Wait")
    Numeric(p,258,UiText("確認停止（100–800 毫秒）", "Confirm stop (100–800 ms)"),"Confirm")
    Numeric(p,306,UiText("警示停留（3–30 秒）", "Alert duration (3–30 s)"),"WarnTime")
    Choice(p,353,UiText("清除純文字","Clear plain text"),"ClearMode",[UiText("保留","Keep"),UiText("上次聽寫","Last dictation"),"Claude",UiText("所有","All")])
    ; 按鍵設定只控制本工具，須與 Claude 一致。沒有新文字時安靜結束。按鍵放開不會直接結束錄音。", "Match the trigger key in Claude. No new text means no paste. Releasing the key does not directly stop capture."))
    tabs.UseTab(2)
    for item in [["Clock",UiText("顯示翻頁鐘", "Show clock"),40],["Motion",UiText("翻頁動畫", "Flip digits"),175],["Glass",UiText("背景模糊", "Blur"),310]]
        p.AddCheckBox("x" item[3] " y105 w130 v" item[1] " Checked" cfg[item[1]],item[2])
    Numeric(p,133,UiText("倒數秒數（5–99 秒）", "Countdown (5–99 s)"),"Seconds")
    Choice(p,167,UiText("卡片配色", "Card colors"),"Theme",[UiText("白底黑字", "Black on white"),UiText("深底白字", "White on dark")])
    Choice(p,201,UiText("外框顏色", "Frame color"),"FrameColor",[UiText("黑色", "Black"),UiText("白色", "White")])
    Choice(p,235,UiText("外框寬度", "Frame width"),"Frame",[UiText("窄", "Thin"),UiText("標準", "Standard"),UiText("厚", "Thick")])
    Choice(p,269,UiText("顯示尺寸", "Clock size"),"Size",[UiText("小", "Small"),UiText("標準", "Standard"),UiText("大", "Large")])
    Choice(p,303,UiText("翻頁鐘位置","Clock position"),"Corner",[UiText("右下", "Bottom right"),UiText("左下", "Bottom left"),UiText("右上", "Top right"),UiText("左上", "Top left"),UiText("自訂位置","Custom position")])
    p.AddText("x40 y341 w185",UiText("外框不透明度（%）", "Frame opacity (%)"))
    p.AddSlider("x220 y336 w243 Range40-100 ToolTip vOpacity",cfg["Opacity"])
    p.AddButton("x40 y374 w125 h32",UiText("預覽翻頁鐘","Preview clock")).OnEvent("Click",PanelPreview)
    p.AddButton("x176 y374 w132 h32",UiText("拖曳定位","Position clock")).OnEvent("Click",(*)=>ClockDemo(1))
    p.AddButton("x319 y374 w139 h32",UiText("預覽超時","Preview overtime")).OnEvent("Click",(*)=>ClockDemo(2))
    p.AddText("x40 y408 w421 h21 c" Theme.PanelNote,UiText("預覽時暫停偵測。拖曳放開後，按「儲存」固定位置。","Monitoring pauses. Drag, release, then select Save."))
    p.AddEdit("Hidden x42 y110 w50 vPosX",cfg["PosX"])
    p.AddEdit("Hidden x42 y110 w50 vPosY",cfg["PosY"])
    tabs.UseTab(3)
    Choice(p,108,UiText("數字來源", "Digit source"),"DigitMode",[UiText("自繪數字（圓點零）", "Custom digits (dotted zero)"),UiText("Windows 系統字型", "Windows font"),UiText("自繪特粗（圓點零）","Extra bold digits")])
    p.AddText("x40 y155 w420",UiText("字型名稱（可從清單選取或輸入）", "Font family (select or type a name)"))
    families := []
    try {
        for familyName in ClockFamilies()
            families.Push(familyName)
    }
    combo := p.AddComboBox("x40 y180 w418 r10 Sort vFamily",families)
    combo.Text := cfg["Family"]
    Choice(p,223,UiText("字重", "Weight"),"Weight",[UiText("一般 400", "Regular 400"),UiText("粗體 700", "Bold 700"),UiText("特粗 900", "Heavy 900")])
    Choice(p,262,UiText("自動適配", "Auto fit"),"Fill",[UiText("留白較多", "More padding"),UiText("標準", "Standard"),UiText("放大", "Larger digits")])
    p.AddText("x40 y305 w420 h57 c" Theme.PanelNote,UiText("系統字型會依 0 到 9 的字形自動縮放。字重及零的樣式取決於字型。自繪模式保留原有配色與比例。", "All ten digits share one fitted size. Weight and zero design depend on the font. Custom digits keep their original shape."))
    p.AddButton("x40 y375 w145 h33",UiText("預覽翻頁鐘", "Preview clock")).OnEvent("Click",PanelPreview)
    p.AddText("x201 y380 w255 c" Theme.PanelNote,UiText("預覽約 5 秒，期間暫停偵測。", "Monitoring pauses for 5 seconds."))
    p["DigitMode"].OnEvent("Change",FontModeChanged)
    FontModeChanged()
    tabs.UseTab(4)
    p.AddText("x40 y121 w414 h70 c" Theme.PanelNote,UiText("待機時小克保持靜止。偵測到 Claude 收音時，小克會持續蹲下、跳起，直到收音停止。","The tray icon jumps while Claude captures audio and returns to its resting pose when capture stops."))
    p.AddButton("x40 y209 w145 h34",UiText("預覽小克跳跳","Preview jump")).OnEvent("Click",DemoJump)
    p.AddText("x201 y216 w252 c" Theme.PanelNote,UiText("請看系統匣的小克，約 4 秒。", "Watch the tray for 4 seconds."))
    Toggle(p,279,UiText("開始音效", "Start sound"),"StartSound")
    Toggle(p,320,UiText("結束音效", "End sound"),"EndSound")
    p.AddText("x40 y375 w407 h42 c" Theme.PanelNote,UiText("預覽不會開啟麥克風。按「儲存」後套用設定。", "Preview does not use the microphone. Select Save to apply."))
    tabs.UseTab(5)
    Choice(p,110,UiText("診斷記錄", "Logging"),"LogMode",[UiText("關閉，不保留暫存", "Off (no history)"),UiText("僅異常（建議）", "Errors only (recommended)"),UiText("完整事件記錄", "All events")])
    Numeric(p,156,UiText("一般紀錄保留（1–90 天）", "Log retention (1–90 days)"),"Days")
    Numeric(p,199,UiText("異常紀錄保留（1–180 天）", "Error retention (1–180 days)"),"ErrorDays")
    Numeric(p,242,UiText("容量上限（5–500 MB）", "Storage limit (5–500 MB)"),"Limit")
    Toggle(p,291,UiText("主程式意外退出時，詢問是否重新啟動", "Ask to restart after an unexpected exit"),"Guard")
    p.AddText("x40 y335 w416 h85 c" Theme.PanelNote,UiText("僅異常模式會在記憶體保留最近事件，發生問題才寫檔。關閉後停止記錄及自動清理，舊檔仍保留。所有模式都不記錄語音或文字內容。", "Errors only keeps recent events in memory until an error occurs. Off stops logging and cleanup but keeps existing files. Logs exclude audio and text content."))
    tabs.UseTab(6)
    Toggle(p,115,UiText("登入 Windows 時啟動","Start at Windows sign-in"),"AutoStart")
    Numeric(p,168,UiText("登入延遲（0–60 秒）","Sign-in delay (0–60 s)"),"Delay")
    Toggle(p,210,UiText("顯示啟動通知","Show startup notification"),"StartNotice")

    Toggle(p,244,UiText("自動檢查更新","Check for updates"),"AutoCheck")
    Toggle(p,268,UiText("焦點警示燈","Focus glow"),"Glow")
    Toggle(p,302,UiText("焦點不明時警示","Include unknown focus"),"UnknownGlow")
    Toggle(p,336,UiText("補貼通知","Paste notifications"),"PasteAlert")
    Toggle(p,370,UiText("異常通知","Error notifications"),"ErrorAlert")
    tabs.UseTab()
    p.AddButton("x18 y454 w112 h36",UiText("還原預設", "Defaults")).OnEvent("Click",ResetFields)
    p.AddButton("x136 y454 w118 h36",UiText("重試深色介面","Retry dark UI")).OnEvent("Click",RetryDark)
    p.AddButton("x262 y454 w100 h36",UiText("取消", "Cancel")).OnEvent("Click",ClosePanel)
    p.AddButton("x374 y454 w110 h36 Default",UiText("儲存", "Save")).OnEvent("Click",SaveFields)
    p.OnEvent("Close",ClosePanel)
    p.OnEvent("Escape",ClosePanel)
    p.Show("w502 h510")
}
ValidFamily(v) {
    return StrLen(v)>0 && StrLen(v)<=31 && !RegExMatch(v,"[[:cntrl:]]|^@")
}
FontModeChanged(*) {
    global panel
    for k in ["Family","Weight","Fill"]
        panel[k].Enabled := panel["DigitMode"].Value=2
}
ReadFamily(p) {
    global defaults
    value := Trim(p["Family"].Text)
    if ValidFamily(value)
        return value
    if p["DigitMode"].Value!=2
        return defaults["Family"]
    MsgBox(UiText("請從清單選取字型，或輸入最多 31 個字元的字型家族名稱。", "Choose a font or enter a family name of up to 31 characters."))
    return ""
}
PanelPreview(*) => ClockDemo(0)
ClockDemo(mode) {
    global panel,cfg
    opt := cfg.Clone()
    opt["Family"] := ReadFamily(panel)
    if opt["Family"]=""
        return
    for k in ["Motion","Glass","Size","Corner","Frame","FrameColor","Theme","Opacity","DigitMode","Weight","Fill"]
        opt[k] := panel[k].Value
    sec := panel["Seconds"].Value
    if !IsInteger(sec) || sec<5 || sec>99 {
        MsgBox(UiText("倒數秒數請填 5 到 99 的整數。", "Enter a whole number from 5 to 99."))
        return
    }
    opt["Seconds"] := Integer(sec)
    opt["PosX"] := Integer(panel["PosX"].Value)
    opt["PosY"] := Integer(panel["PosY"].Value)
    opt["EditPosition"] := mode=1
    if mode=2
        opt["Seconds"] := 2
    Preview(opt)
}
Choice(p,y,caption,name,choices) {
    global cfg
    p.AddText("x40 y" y+4 " w187",caption)
    p.AddDropDownList("x228 y" y " w231 Choose" cfg[name] " v" name,choices)
}
Numeric(p,y,caption,name) {
    global cfg
    p.AddText("x40 y" y+4 " w240",caption)
    p.AddEdit("x345 y" y " w112 Number v" name,cfg[name])
}
Toggle(p,y,caption,name) {
    global cfg
    p.AddCheckBox("x40 y" y " w420 v" name " Checked" cfg[name],caption)
}
ResetFields(*) {
    global panel,defaults,previewAt
    if previewAt
        StopFlip()
    for k,v in defaults {
        try ctl := panel[k]
        catch
            continue
        if k="Family"
            panel[k].Text := v
        else
            panel[k].Value := v
    }
    FontModeChanged()
}
ClosePanel(*) {
    global panel,previewAt
    if previewAt
        StopFlip()
    if panel
        panel.Destroy()
    panel := 0
}
SaveFields(*) {
    global cfg,cfgPath,panel,job,ring,pending,lastRun,latestError,traditionalUI
    if job {
        MsgBox(UiText("請等本次偵測結束後再儲存。", "Wait for this session to finish before saving."))
        return
    }
    bounds := Limits()
    nextCfg := cfg.Clone()
    lines := "[Options]`r`n"
    for k in cfg {
        if k="Family" {
            nextCfg[k] := ReadFamily(panel)
            if nextCfg[k]=""
                return
            lines .= k "=" nextCfg[k] "`r`n"
            continue
        }
        val := nextCfg[k]
        try val := panel[k].Value
        b := bounds.Has(k) ? bounds[k] : [0,1]
        if !IsInteger(val) || val<b[1] || val>b[2] {
            MsgBox(k UiText(" 請輸入 ", " requires an integer from ") b[1] UiText(" 到 ", " to ") b[2] UiText(" 的整數。", "."))
            return
        }
        nextCfg[k] := Integer(val)
        lines .= k "=" nextCfg[k] "`r`n"
    }
    ApplySettings(nextCfg,lines)
}
ApplySettings(nextCfg,lines) {
    global cfg,cfgPath,job,ring,pending,lastRun,latestError,traditionalUI
    Critical("On")
    if job {
        MsgBox(UiText("請等本次偵測結束後再儲存。","Wait for capture to finish before saving."))
        return
    }
    tmp := cfgPath "." NowMs() ".tmp"
    try {
        FileAppend(lines,tmp,"UTF-16")
        if !SyncLogin(nextCfg["AutoStart"],cfg["AutoStart"]) {
            try FileDelete(tmp)
            return
        }
        try FileMove(tmp,cfgPath,1)
        catch as err {
            try LoginShortcut(cfg["AutoStart"])
            throw err
        }
    } catch {
        MsgBox(UiText("設定未儲存，請確認資料夾可寫入。", "Settings not saved. Check folder permissions."))
        return
    }
    Critical("On")
    StopFlip()
    FlushErrors(true)
    cfg := nextCfg
    traditionalUI := UseTraditional(cfg["Language"])
    MakeMenu()
    ShowStatus(false)
    if cfg["LogMode"]=1 {
        ring := []
        pending := []
        lastRun := latestError := ""
    }
    ClosePanel()
    CloseModern()
    Notify(UiText("設定已儲存", "Settings saved"),UiText("下一次語音輸入即會套用。", "Changes will apply to your next session."),false)
    InitJournal()
    SetGuard()
}
HideToast(*) {
    global toast,helloFrame
    SetTimer(AnimateHello,0)
    helloFrame := 0
    SetTimer(HideToast,0)
    if toast
        toast.Destroy()
    toast := 0
}
FocusTest() {
    MsgBox(FocusReport(),UiText("Claude Voice Input Plus 5.4.1   /   目前的焦點", "Claude Voice Input Plus 5.4.1   /   Current focus"))
}
Health() {
    global uiState,webVersion
    global job,cfg,paused,logBroken,ui
    info := UiText("監聽狀態　", "Monitoring: ") (paused ? UiText("暫停", "Paused") : (job ? job.phase : UiText("待機", "Idle")))
    info .= "`n" (A_IsCompiled ? "EXE" : "AHK") "  /  " UserRoot()
    info .= "`nLanguage  " UiText("繁體中文","English") "  /  Windows " Format("0x{:04X}",DllCall("Kernel32\GetUserDefaultUILanguage","UShort"))
    info .= "`nClaude　" (ProcessExist("Claude.exe") ? UiText("執行中", "Running") : UiText("尚未啟動", "Not running"))
    info .= UiText("`n設定介面　","`nSettings UI: ") (FileExist(AssetRoot() "\UI\Settings.html") && FileExist(AssetRoot() (A_PtrSize=8 ? "\UI\x64" : "\UI\x86") "\WebView2Loader.dll") ? UiText("檔案齊全","Files present") : UiText("檔案遺失","Files missing"))
    info .= "`nWebView2  " webVersion "  /  " uiState
    info .= UiText("`n焦點　", "`nFocus: ") FocusReport() "`nUI Automation　" (ui ? UiText("可用", "Available") : UiText("無法建立", "Unavailable"))
    info .= UiText("`n擷取工作階段　", "`nCapture session: ") AudioNow()
    for cue in ["start","end"]
        info .= "`n" cue ".wav　" (FileExist(AssetRoot() "\cue_" cue ".wav") ? UiText("存在", "Found") : UiText("遺失", "Missing"))
    info .= UiText("`n翻頁鐘字圖　", "`nCustom digits: ") (FileExist(AssetRoot() "\Digits.bmp") && FileExist(AssetRoot() "\DigitsHeavy.bmp") ? UiText("存在", "Found") : UiText("遺失", "Missing"))
    info .= UiText("`n診斷　", "`nDiagnostics: ") (logBroken ? UiText("寫檔異常", "Write error") : [UiText("關閉", "Off"),UiText("僅異常", "Errors only"),UiText("完整", "All events")][cfg["LogMode"]])
    MsgBox(info,UiText("Claude Voice Input Plus 5.4.1   /   即時自檢", "Claude Voice Input Plus 5.4.1   /   Status"))
}

UseTraditional(mode) {
    if mode!=1
        return mode=2
    id := DllCall("Kernel32\GetUserDefaultUILanguage","UShort")
    return id=0x0404 || id=0x0C04 || id=0x1404 || id=0x7C04
}
UiText(zh,en) {
    global traditionalUI
    return traditionalUI ? zh : en
}
