ShowStatus(active,demo:=false) {
    global cfg,streaming,streamFrame,streamDemo,paused
    prior := A_IsCritical
    Critical("On")
    try {
        stage := "reset", icon := "Idle"
        SetTimer(NextJump,0)
        streaming := active
        streamFrame := 0
        streamDemo := demo ? NowMs()+4000 : 0
        A_IconTip := "Claude Voice Input Plus 5.2.0  •  " (demo ? UiText("預覽", "Preview") : (paused ? UiText("已暫停", "Paused") : (active ? UiText("Claude 擷取中", "Claude capturing audio") : UiText("監聽中", "Monitoring"))))
        if active
            NextJump()
        else {
            stage := "static"
            TraySetIcon(AssetRoot() "\Icons\" icon ".ico",1,true)
        }
    } catch as err {
        streaming := false
        TrayFailure(stage,icon,err)
    } finally {
        Critical(prior)
    }
}
JumpDelays() {
    static delays := [230,70,120,50,50,70,130,70,50,80,60]
    return delays
}
NextJump() {
    global streamFrame,streaming,streamDemo
    jump := JumpDelays()
    prior := A_IsCritical
    Critical("On")
    try {
        stage := "frame", icon := "Idle"
        if !streaming
            return
        if streamDemo && NowMs()>=streamDemo {
            ShowStatus(false)
            return
        }
        icon := "Jump" String(Integer(streamFrame))
        stage := "display"
        TraySetIcon(AssetRoot() "\Icons\" icon ".ico",1,true)
        stage := "timer"
        delay := jump[streamFrame+1]
        streamFrame := Mod(streamFrame+1,jump.Length)
        SetTimer(NextJump,-delay)
    } catch as err {
        streaming := false
        try SetTimer(NextJump,0)
        try TraySetIcon(AssetRoot() "\Icons\Idle.ico",1,true)
        if streamDemo
            ShowStatus(false)
        TrayFailure(stage,icon,err)
    } finally {
        Critical(prior)
    }
}
DemoJump(*) {
    global job
    if !job
        ShowStatus(true,true)
}
TrayFailure(stage,icon,err) {
    path := AssetRoot() "\Icons\" icon ".ico"
    present := !!FileExist(path)
    detail := "stage=" stage " file=" icon ".ico exists=" present " type=" Type(err) " line=" err.Line " fn=" err.What
    if err is OSError
        detail .= " os=" err.Number
    if stage="timer" || stage="reset"
        msg := UiText("動畫計時器異常，語音偵測仍可使用。", "Animation timer failed. Voice monitoring remains active.")
    else if !present
        msg := UiText("缺少 ", "Missing ") icon UiText(".ico，請確認 Icons 資料夾內的圖示檔案完整。", ".ico. Check the files in the Icons folder.")
    else
        msg := UiText("無法顯示 ", "Cannot display ") icon UiText(".ico，請確認圖示檔案可正常讀取。", ".ico. Check that the icon file is readable.")
    Warn("W405",msg,detail)
}
