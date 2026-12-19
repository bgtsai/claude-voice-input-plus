; Files used by the compiled edition. Launch from source uses the originals.
DeployAssets(dst) {
    if !FileExist(dst "\ClaudeVoiceInputPlus.ico") || FileGetSize(dst "\ClaudeVoiceInputPlus.ico")!=103016
        FileInstall("ClaudeVoiceInputPlus.ico",dst "\ClaudeVoiceInputPlus.ico",1)
    if !FileExist(dst "\Digits.bmp") || FileGetSize(dst "\Digits.bmp")!=5068854
        FileInstall("Digits.bmp",dst "\Digits.bmp",1)
    if !FileExist(dst "\DigitsHeavy.bmp") || FileGetSize(dst "\DigitsHeavy.bmp")!=5068854
        FileInstall("DigitsHeavy.bmp",dst "\DigitsHeavy.bmp",1)
    if !FileExist(dst "\Guard.ahk") || FileGetSize(dst "\Guard.ahk")!=1081
        FileInstall("Guard.ahk",dst "\Guard.ahk",1)
    if !FileExist(dst "\Icons\Idle.ico") || FileGetSize(dst "\Icons\Idle.ico")!=1150
        FileInstall("Icons\Idle.ico",dst "\Icons\Idle.ico",1)
    if !FileExist(dst "\Icons\Jump0.ico") || FileGetSize(dst "\Icons\Jump0.ico")!=1150
        FileInstall("Icons\Jump0.ico",dst "\Icons\Jump0.ico",1)
    if !FileExist(dst "\Icons\Jump1.ico") || FileGetSize(dst "\Icons\Jump1.ico")!=1150
        FileInstall("Icons\Jump1.ico",dst "\Icons\Jump1.ico",1)
    if !FileExist(dst "\Icons\Jump10.ico") || FileGetSize(dst "\Icons\Jump10.ico")!=1150
        FileInstall("Icons\Jump10.ico",dst "\Icons\Jump10.ico",1)
    if !FileExist(dst "\Icons\Jump2.ico") || FileGetSize(dst "\Icons\Jump2.ico")!=1150
        FileInstall("Icons\Jump2.ico",dst "\Icons\Jump2.ico",1)
    if !FileExist(dst "\Icons\Jump3.ico") || FileGetSize(dst "\Icons\Jump3.ico")!=1150
        FileInstall("Icons\Jump3.ico",dst "\Icons\Jump3.ico",1)
    if !FileExist(dst "\Icons\Jump4.ico") || FileGetSize(dst "\Icons\Jump4.ico")!=1150
        FileInstall("Icons\Jump4.ico",dst "\Icons\Jump4.ico",1)
    if !FileExist(dst "\Icons\Jump5.ico") || FileGetSize(dst "\Icons\Jump5.ico")!=1150
        FileInstall("Icons\Jump5.ico",dst "\Icons\Jump5.ico",1)
    if !FileExist(dst "\Icons\Jump6.ico") || FileGetSize(dst "\Icons\Jump6.ico")!=1150
        FileInstall("Icons\Jump6.ico",dst "\Icons\Jump6.ico",1)
    if !FileExist(dst "\Icons\Jump7.ico") || FileGetSize(dst "\Icons\Jump7.ico")!=1150
        FileInstall("Icons\Jump7.ico",dst "\Icons\Jump7.ico",1)
    if !FileExist(dst "\Icons\Jump8.ico") || FileGetSize(dst "\Icons\Jump8.ico")!=1150
        FileInstall("Icons\Jump8.ico",dst "\Icons\Jump8.ico",1)
    if !FileExist(dst "\Icons\Jump9.ico") || FileGetSize(dst "\Icons\Jump9.ico")!=1150
        FileInstall("Icons\Jump9.ico",dst "\Icons\Jump9.ico",1)
    if !FileExist(dst "\Licenses\AutoHotkey.txt") || FileGetSize(dst "\Licenses\AutoHotkey.txt")!=18120
        FileInstall("Licenses\AutoHotkey.txt",dst "\Licenses\AutoHotkey.txt",1)
    if !FileExist(dst "\ReplaceApp.ahk") || FileGetSize(dst "\ReplaceApp.ahk")!=3518
        FileInstall("ReplaceApp.ahk",dst "\ReplaceApp.ahk",1)
    if !FileExist(dst "\UI\Settings.html") || FileGetSize(dst "\UI\Settings.html")!=415011
        FileInstall("UI\Settings.html",dst "\UI\Settings.html",1)
    if !FileExist(dst "\UI\WebView2-LICENSE.txt") || FileGetSize(dst "\UI\WebView2-LICENSE.txt")!=1487
        FileInstall("UI\WebView2-LICENSE.txt",dst "\UI\WebView2-LICENSE.txt",1)
    if !FileExist(dst "\UI\x64\WebView2Loader.dll") || FileGetSize(dst "\UI\x64\WebView2Loader.dll")!=165968
        FileInstall("UI\x64\WebView2Loader.dll",dst "\UI\x64\WebView2Loader.dll",1)
    if !FileExist(dst "\UI\x86\WebView2Loader.dll") || FileGetSize(dst "\UI\x86\WebView2Loader.dll")!=116288
        FileInstall("UI\x86\WebView2Loader.dll",dst "\UI\x86\WebView2Loader.dll",1)
    if !FileExist(dst "\cue_end.wav") || FileGetSize(dst "\cue_end.wav")!=27034
        FileInstall("cue_end.wav",dst "\cue_end.wav",1)
    if !FileExist(dst "\cue_start.wav") || FileGetSize(dst "\cue_start.wav")!=29856
        FileInstall("cue_start.wav",dst "\cue_start.wav",1)
}
