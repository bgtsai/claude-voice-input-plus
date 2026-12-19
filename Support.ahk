SupportAction(cmd) {
    global webVersion,updateReq,traditionalUI,modern
    repo := "https://github.com/bgtsai/claude-voice-input-plus"
    urls := Map("home",repo,"releases",repo "/releases/latest","issues",repo "/issues","claude","https://claude.com/download","license",repo "/blob/main/LICENSE","rights",repo "/blob/main/NOTICE.txt","third",repo "/blob/main/THIRD_PARTY.md")
    if urls.Has(cmd)
        Run(urls[cmd])
    else if cmd="health"
        Health()
    else if cmd="logs"
        Run('explorer.exe "' UserRoot() '"')
    else if cmd="copyinfo" {
        A_Clipboard := "Claude Voice Input Plus 5.4.0 | Windows " A_OSVersion " | " (A_PtrSize*8) " bit | AutoHotkey " A_AhkVersion " | WebView2 " webVersion " | " (traditionalUI ? "zh-TW" : "en") " | DPI " A_ScreenDPI
        modern.Send("copied")
    } else if cmd="updates" || cmd="download" || cmd="install"
        QueryUpdate(cmd)
}
