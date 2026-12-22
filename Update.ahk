; Release downloads are restricted to the project and exact versioned ZIP name.
ReleaseRoot() => "https://github.com/bgtsai/claude-voice-input-plus/releases/download/"
AppVersion() => "5.4.2"
UpdateFolder() => UserRoot() "\Updates"
ScheduleUpdate() {
    global cfg,job,modern,panel,updateReq,checkedLaunch,checkAfter,previewAt
    if !cfg["AutoCheck"] || job || modern || panel || updateReq || previewAt || NowMs()<checkAfter
        return
    freq := cfg["CheckRate"]
    if freq=1 && checkedLaunch
        return
    try {
        last := IniRead(UserRoot() "\Update.ini","Check","UTC","")
        if freq>1 && last!="" && DateDiff(A_NowUTC,last,"Seconds")>=0 && DateDiff(A_NowUTC,last,"Seconds")<(freq=2 ? 86400 : 604800)
            return
    }
    checkAfter := NowMs()+3600000
    QueryUpdate("background")
}
UpdateMessage(s) {
    global modern
    if modern && modern.ready
        try modern.Send(s)
}
QueryUpdate(cmd) {
    global updateReq
    if updateReq {
        if updateReq.cmd="background"
            CancelRelease()
        else {
            UpdateMessage("release=busy")
            return
        }
    }
    item := {cmd:cmd,dir:"",req:0,transferred:false,savePath:""}
    updateReq := item
    try UpdateFetch(item,"api","https://api.github.com/repos/bgtsai/claude-voice-input-plus/releases/latest")
    catch as e
        UpdateFailure(item,e)
}
UpdateFetch(item,phase,url) {
    global updateReq
    if !updateReq || updateReq!=item
        return
    req := ComObject("MSXML2.ServerXMLHTTP.6.0")
    req.setTimeouts(5000,7000,7000,20000)
    req.open("GET",url,true)
    req.setRequestHeader("User-Agent","ClaudeVoiceInputPlus/" AppVersion())
    req.setRequestHeader("Cache-Control","no-cache")
    item.req := req, item.at := NowMs(), item.phase := phase
    req.send()
    if phase!="api"
        UpdateMessage("progress=" phase)
    SetTimer(PollRelease,180)
}
CancelRelease() {
    global updateReq
    SetTimer(PollRelease,0)
    if !updateReq
        return
    item := updateReq
    updateReq := 0
    if item.req
        try item.req.abort()
    if item.dir!="" && !item.transferred
        try DirDelete(item.dir,1)
}
UpdateFinish(item,result) {
    global updateReq
    if !updateReq || updateReq!=item
        return
    CancelRelease()
    if item.cmd!="background"
        UpdateMessage("release=" result)
}
UpdateFailure(item,e) {
    Trace("UPDATE " item.cmd " " e.What " L" e.Line " " Type(e))
    reason := e.Message
    if !RegExMatch(reason,"^(missing|verify|save|timeout|extract|permission|network|key|active|unsupported|unsigned)$")
        reason := "error"
    UpdateFinish(item,reason)
}
PollRelease() {
    global updateReq
    if !updateReq
        return
    item := updateReq
    try {
        if item.req.readyState!=4 {
            if NowMs()-item.at>(item.phase="zip" ? 120000 : 25000)
                throw Error("timeout")
            return
        }
        SetTimer(PollRelease,0)
        if item.req.status!=200 {
            Trace("UPDATE " item.phase " HTTP " item.req.status)
            throw Error(item.phase="api" ? "network" : "missing")
        }
        if item.phase="api"
            ReleaseInfo(item,item.req.responseText)
        else
            UpdatePayload(item)
    } catch as e
        UpdateFailure(item,e)
}
ReleaseInfo(item,json) {
    global checkedLaunch,job,updateReq
    if !RegExMatch(json,'"tag_name"\s*:\s*"(v?(\d{1,6}\.\d{1,6}\.\d{1,6}))"',&tag)
        throw Error("unsupported")
    item.version := tag[2]
    newer := VerCompare(tag[2],AppVersion())>0
    checkedLaunch := true
    try IniWrite(A_NowUTC,UserRoot() "\Update.ini","Check","UTC")
    if item.cmd="background" {
        if newer && !job
            Notify("Claude Voice Input Plus  " tag[1],UiText("發現新版，請到「關於」查看。","Update available. See About for details."),false)
        UpdateFinish(item,"")
        return
    }
    if item.cmd="updates" || (!newer && item.cmd="install") {
        UpdateFinish(item,newer ? tag[2] : "current")
        return
    }
    item.assetRoot := ReleaseRoot() tag[1] "/"
    item.file := "ClaudeVoiceInputPlus-v" tag[2] "-Windows-x64.zip"
    item.url := item.assetRoot item.file
    ; Asset metadata precedes browser_download_url in GitHub's REST response.
    if !InStr(json,'"' item.url '"',true) {
        if item.cmd!="download"
            throw Error("missing")
        item.file := StrReplace(item.file,".zip","-Code-MIT.zip")
        item.url := item.assetRoot item.file
        if !InStr(json,'"' item.url '"',true)
            throw Error("missing")
    }
    matched := false, found := false
    for part in StrSplit(json,'"browser_download_url"') {
        if found {
            if RegExMatch(part,'^\s*:\s*"([^"]+)"',&url) && url[1]==item.url {
                matched := true
                break
            }
            found := false
        }
        if InStr(part,'"' item.file '"',true) && RegExMatch(part,'"size"\s*:\s*(\d+)',&sz) && RegExMatch(part,'"digest"\s*:\s*"sha256:([0-9a-fA-F]{64})"',&dg) {
            item.bytes := Integer(sz[1]), item.hash := StrLower(dg[1])
            found := true
        }
    }
    if !matched || !item.bytes || item.bytes>104857600
        throw Error("verify")
    if item.cmd="download" {
        dest := FileSelect("S2",item.file,UiText("另存最新版 ZIP","Save the latest ZIP"),"ZIP (*.zip)")
        if !dest {
            UpdateFinish(item,"cancel")
            return
        }
        if !RegExMatch(dest,"i)\.zip$")
            dest .= ".zip"
        if FileExist(dest) && MsgBox(UiText("要取代現有 ZIP 嗎？","Replace the existing ZIP?"),"Claude Voice Input Plus","YesNo Default2")!="Yes" {
            UpdateFinish(item,"cancel")
            return
        }
        item.savePath := dest
    } else {
        if !A_IsCompiled || A_PtrSize!=8
            throw Error("unsupported")
        if !InStr(json,'"' item.assetRoot 'update.json"') || !InStr(json,'"' item.assetRoot 'update.json.sig"')
            throw Error("unsigned")
        item.phase := "confirm"
        UpdateMessage("confirm=" item.version "|" item.bytes)
        return
    }
    BeginTransfer(item)
}
BeginTransfer(item) {
    global updateReq,job
    if !updateReq || updateReq!=item
        return
    if job && item.cmd="install"
        throw Error("active")
    item.dir := UpdateFolder() "\" A_Now "-" NowMs() "-" Random(100000,999999)
    DirCreate(item.dir)
    if item.cmd="install"
        UpdateFetch(item,"manifest",item.assetRoot "update.json")
    else
        UpdateFetch(item,"zip",item.url)
}
AcceptUpdate() {
    global updateReq
    if !updateReq || updateReq.cmd!="install" || updateReq.phase!="confirm"
        return
    item := updateReq
    try BeginTransfer(item)
    catch as e
        UpdateFailure(item,e)
}
UpdatePayload(item) {
    global updateReq
    phase := item.phase
    stream := ComObject("ADODB.Stream")
    stream.Type := 1
    stream.Open()
    stream.Write(item.req.responseBody)
    try {
        if !stream.Size || stream.Size>(phase="zip" ? item.bytes : 4096)
            throw Error("verify")
        path := item.dir "\" phase
        stream.SaveToFile(path,1)
    } finally {
        stream.Close()
    }
    if phase="manifest" {
        UpdateFetch(item,"signature",item.assetRoot "update.json.sig")
        return
    }
    if phase="signature" {
        VerifyPublisher(item)
        UpdateFetch(item,"zip",item.url)
        return
    }
    UpdateMessage("progress=verify")
    if FileGetSize(path)!=item.bytes || HashFile(path)!=item.hash
        throw Error("verify")
    if !updateReq || updateReq!=item
        return
    if item.cmd="download" {
        temp := item.savePath "." NowMs() ".part"
        try {
            FileCopy(path,temp,0)
            if HashFile(temp)!=item.hash
                throw Error("verify")
            FileMove(temp,item.savePath,1)
        } catch {
            try FileDelete(temp)
            throw Error("save")
        }
        UpdateFinish(item,"saved")
        return
    }
    StageUpdate(item)
}
HashBytes(raw) {
    alg := 0
    if DllCall("bcrypt\BCryptOpenAlgorithmProvider","Ptr*",&alg,"WStr","SHA256","Ptr",0,"UInt",0)
        throw Error("verify")
    try {
        digest := Buffer(32)
        if DllCall("bcrypt\BCryptHash","Ptr",alg,"Ptr",0,"UInt",0,"Ptr",raw,"UInt",raw.Size,"Ptr",digest,"UInt",32)
            throw Error("verify")
        return digest
    } finally {
        DllCall("bcrypt\BCryptCloseAlgorithmProvider","Ptr",alg,"UInt",0)
    }
}
HexBytes(raw) {
    s := ""
    Loop raw.Size
        s .= Format("{:02x}",NumGet(raw,A_Index-1,"UChar"))
    return s
}
HashFile(path) => HexBytes(HashBytes(FileRead(path,"RAW")))
VerifyPublisher(item) {
    path := item.dir "\manifest"
    if !RegExMatch(FileRead(path,"UTF-8"),'^\{"app":"ClaudeVoiceInputPlus","version":"([0-9.]+)","sha256":"([0-9a-f]{64})","exe":"([0-9a-f]{64})","key":"([0-9a-f]{768})"\}$',&m)
        throw Error("verify")
    if m[1]!=item.version || m[2]!=item.hash
        throw Error("verify")
    sig := FileRead(item.dir "\signature","RAW")
    if sig.Size!=384
        throw Error("verify")
    blob := Buffer(411,0)
    NumPut("UInt",0x31415352,"UInt",3072,"UInt",3,"UInt",384,blob)
    NumPut("UChar",1,"UChar",0,"UChar",1,blob,24)
    Loop 384
        NumPut("UChar",Integer("0x" SubStr(m[4],2*A_Index-1,2)),blob,26+A_Index)
    pin := HashFileKey(blob)
    trusted := A_ScriptDir "\Publisher.sha256"
    if !FileExist(trusted)
        trusted := UserRoot() "\Publisher.sha256"
    if FileExist(trusted) {
        if Trim(FileRead(trusted,"UTF-8")," `r`n`t")!=pin
            throw Error("key")
    } else {
        ; Raw development builds require an explicit first-use trust decision.
        if MsgBox(UiText("首次更新。請先透過發布者核對下列公鑰指紋，確認相符後才信任。","First update. Verify this key fingerprint with the publisher before trusting it.") "`n`n" pin "`n`n" UiText("信任這把更新金鑰？","Trust this update key?"),"Claude Voice Input Plus","YesNo Default2 Icon!")!="Yes"
            throw Error("key")
    }
    alg := keyPtr := 0
    try {
        if DllCall("bcrypt\BCryptOpenAlgorithmProvider","Ptr*",&alg,"WStr","RSA","Ptr",0,"UInt",0)
            throw Error("verify")
        if DllCall("bcrypt\BCryptImportKeyPair","Ptr",alg,"Ptr",0,"WStr","RSAPUBLICBLOB","Ptr*",&keyPtr,"Ptr",blob,"UInt",blob.Size,"UInt",0)
            throw Error("verify")
        name := Buffer(14,0)
        StrPut("SHA256",name,"UTF-16")
        pad := Buffer(A_PtrSize)
        NumPut("Ptr",name.Ptr,pad)
        digest := HashBytes(FileRead(path,"RAW"))
        if DllCall("bcrypt\BCryptVerifySignature","Ptr",keyPtr,"Ptr",pad,"Ptr",digest,"UInt",32,"Ptr",sig,"UInt",sig.Size,"UInt",2)
            throw Error("verify")
    } finally {
        if keyPtr
            DllCall("bcrypt\BCryptDestroyKey","Ptr",keyPtr)
        if alg
            DllCall("bcrypt\BCryptCloseAlgorithmProvider","Ptr",alg,"UInt",0)
    }
    item.exeHash := m[3], item.pin := pin
}
HashFileKey(blob) {
    modulus := Buffer(384)
    DllCall("ntdll\RtlMoveMemory","Ptr",modulus,"Ptr",blob.Ptr+27,"UPtr",384)
    return HexBytes(HashBytes(modulus))
}
StageUpdate(item) {
    global updateReq,job,previewAt,modern,paused
    if !updateReq || updateReq!=item
        return
    UpdateMessage("progress=extract")
    tar := A_WinDir "\System32\tar.exe"
    if !FileExist(tar)
        throw Error("unsupported")
    work := item.dir
    if RunWait('"' tar '" -xf zip ClaudeVoiceInputPlus.exe',work,"Hide")!=0
        throw Error("extract")
    exe := work "\ClaudeVoiceInputPlus.exe"
    if !FileExist(exe) || HashFile(exe)!=item.exeHash
        throw Error("verify")
    if VerCompare(FileGetVersion(exe),item.version ".0")!=0
        throw Error("verify")
    if !updateReq || updateReq!=item
        return
    if job || previewAt || !modern || GlowPreview()
        throw Error("active")
    ; Copy to the destination volume before closing the app.
    staged := A_ScriptFullPath ".cvip-" NowMs() ".new"
    try {
        FileCopy(exe,staged,0)
        if HashFile(staged)!=item.exeHash
            throw Error("verify")
        FileCopy(A_ScriptFullPath,work "\Runner.exe",0)
        FileCopy(AssetRoot() "\ReplaceApp.ahk",work "\ReplaceApp.ahk",0)
        FileAppend(item.pin,work "\pin","UTF-8-RAW")
        pid := DllCall("GetCurrentProcessId")
        args := '"' work '\Runner.exe" /script "' work '\ReplaceApp.ahk" ' pid ' "' A_ScriptFullPath '" "' staged '" ' (UseTraditionalFromCfg() ? "zh" : "en") " " item.version
        Critical("On")
        if job || previewAt || !modern || !updateReq || updateReq!=item
            throw Error("active")
        UpdateMessage("progress=install")
        item.staged := staged, item.wasPaused := paused
        Run(args,work,"Hide",&worker)
        item.transferred := true
        paused := true
        SetTimer(WaitForUpdater.Bind(item,worker,NowMs()),-100)
    } catch {
        try FileDelete(staged)
        throw Error("permission")
    }
}
UseTraditionalFromCfg() {
    global traditionalUI
    return traditionalUI
}
WaitForUpdater(item,worker,at) {
    global updateReq,paused
    if !updateReq || updateReq!=item || !ProcessExist(worker) || NowMs()-at>10000 {
        paused := item.wasPaused
        try FileAppend("abort",item.dir "\cancel")
        try FileDelete(item.staged)
        item.transferred := false
        UpdateFinish(item,"permission")
        return
    }
    if FileExist(item.dir "\waiting") {
        FileAppend("ok",item.dir "\approved")
        ExitApp()
    }
    SetTimer(WaitForUpdater.Bind(item,worker,at),-100)
}
UpdateStartup() {
    global cfg
    if A_Args.Length=2 && A_Args[1]="--updated" && RegExMatch(A_Args[2],"^\d{14}-\d+-\d{6}$") {
        path := UpdateFolder() "\" A_Args[2]
        if FileExist(path "\approved") {
            SetTimer(AcknowledgeUpdate.Bind(path),-2000)
            return
        }
    }
    if cfg["StartNotice"] && CanShowStartup()
        StartupNotice()
}
AcknowledgeUpdate(path) {
    global lastBeat
    if NowMs()-lastBeat>1000 || !FileExist(path "\approved")
        return
    FileAppend(AppVersion(),path "\ready","UTF-8-RAW")
    SetTimer(ConfirmRestart.Bind(path,NowMs()),-500)
}
ConfirmRestart(path,at) {
    if FileExist(path "\done") {
        SetGuard()
        ; 帶小克動畫（第 4 個參數 hello）：更新後重啟等於重新啟動，跳動的小克是「程式已就定位」的訊號，要跟啟動通知一致（使用者定，2026-12-22）
        Notify("Claude Voice Input Plus " AppVersion(),UiText("更新完成，程式已重新啟動。","Update complete. The app has restarted."),false,true)
        SetTimer(CleanUpdates,-6000)
    } else if NowMs()-at<35000
        SetTimer(ConfirmRestart.Bind(path,at),-500)
}
CanShowStartup() {
    global logBroken,latestError
    return !logBroken && !latestError
}
CleanUpdates() {
    root := UpdateFolder()
    Loop Files root "\*", "D" {
        if RegExMatch(A_LoopFileName,"^\d{14}-\d+-\d{6}$") && FileExist(A_LoopFileFullPath "\done")
            try DirDelete(A_LoopFileFullPath,1)
    }
}
