UserRoot() => EnvGet("LOCALAPPDATA") "\ClaudeVoiceInputPlus"
AssetRoot() => A_IsCompiled ? UserRoot() "\Assets\5.4.2" : A_ScriptDir
LoginLink() => A_Startup "\Claude Voice Input Plus.lnk"
LoginLaunch() => A_Args.Length=1 && A_Args[1]="--login"
PrepareApp() {
    root := UserRoot()
    DirCreate(root)
    if A_IsCompiled {
        dst := AssetRoot()
        DirCreate(dst)
        for sub in ["UI","UI\x64","UI\x86","Icons","Licenses"]
            DirCreate(dst "\" sub)
        DeployAssets(dst)
    }
    config := root "\Settings.ini"
    legacy := A_ScriptDir "\Settings.ini"
    if !FileExist(legacy)
        legacy := EnvGet("LOCALAPPDATA") "\ClaudeVoicePlus\Settings.ini"
    if !FileExist(config) && FileExist(legacy) {
        FileCopy(legacy,config,0)
        IniWrite(0,config,"Options","AutoStart")
    }
    return config
}
LoginShortcut(enabled) {
    link := LoginLink()
    label := "Claude Voice Input Plus | Windows login"
    if FileExist(link) {
        FileGetShortcut(link,&oldTarget,&oldDir,&oldArgs,&oldDesc)
        if oldDesc!=label
            throw Error("Shortcut name already in use")
        if !enabled {
            FileDelete(link)
            return
        }
    } else if !enabled
        return
    target := A_IsCompiled ? A_ScriptFullPath : A_AhkPath
    args := A_IsCompiled ? "--login" : '"' A_ScriptFullPath '" --login'
    if IsSet(oldTarget) && oldTarget=target && oldDir=A_ScriptDir && oldArgs=args
        return
    ico := A_IsCompiled ? A_ScriptFullPath : A_ScriptDir "\ClaudeVoiceInputPlus.ico"
    FileCreateShortcut(target,link,A_ScriptDir,args,label,ico)
}
SyncLogin(requested,oldValue) {
    if requested=oldValue && !requested
        return true
    try {
        LoginShortcut(requested)
        return true
    } catch {
        MsgBox(UiText("無法更新登入捷徑。請檢查啟動資料夾權限或同名捷徑。","Could not update the login shortcut. Check Startup folder permissions and existing shortcuts."),"Claude Voice Input Plus")
        return false
    }
}
PositionFromTray(*) {
    global cfg,job,modern,panel,flip,previewAt
    if previewAt && flip && flip.edit {
        StopFlip()
        return
    }
    if job {
        Notify(UiText("請稍候","Please wait"),UiText("請等這次語音輸入結束再定位。","Finish voice input before positioning the clock."))
        return
    }
    if modern || panel {
        Notify(UiText("設定已開啟","Settings open"),UiText("請在翻頁鐘分頁按「顯示鐘面並拖曳」，或先關閉設定。","Use Position on the Clock tab, or close Settings first."))
        return
    }
    opt := cfg.Clone()
    opt["EditPosition"] := true
    opt["QuickPosition"] := true
    Preview(opt)
}
Positioning() {
    global previewAt,flip
    return previewAt && flip && flip.edit
}
