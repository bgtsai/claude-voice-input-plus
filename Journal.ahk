Header() {
    global cfg
    return "Claude Voice Input Plus 5.4.1 | " A_OSVersion " | AHK " A_AhkVersion " | " A_PtrSize*8 " bit | DPI " A_ScreenDPI " | monitors " MonitorGetCount() " | trigger " cfg["Trigger"] " paste " cfg["PasteMode"] " wait " cfg["Wait"] " confirm " cfg["Confirm"] " log " cfg["LogMode"] "`r`n"
}
Folder(name) => UserRoot() "\" name
Daily() => Folder("Logs") "\CVIP-" SubStr(A_Now,1,8) ".txt"
JournalFail() {
    global logBroken,cfg
    if logBroken
        return
    logBroken := true
    if cfg["ErrorAlert"]
        try Notify(UiText("E501   無法寫入診斷紀錄", "E501   Cannot write diagnostics"),UiText("請確認資料夾權限及磁碟空間。已暫停寫檔。", "Check folder permissions and free space. Logging paused."),true)
}
InitJournal() {
    global cfg,logBroken,lastClean
    logBroken := false
    if cfg["LogMode"]=1
        return
    try {
        DirCreate(Folder("Logs"))
        DirCreate(Folder("Diagnostics"))
        if cfg["LogMode"]=3 {
            marker := Folder("Logs") "\CVIP-open.tmp"
            if FileExist(marker) {
                FileDelete(marker)
                Warn("W502",UiText("上次任務未正常結束，已重設監聽。", "Last session ended unexpectedly. Monitoring reset."))
            }
            FileAppend(Header(),Daily(),"UTF-8")
        }
        Prune()
        lastClean := NowMs()
    } catch {
        JournalFail()
    }
}
Trace(msg) {
    global job,cfg,ring,logBroken,pending
    if cfg["LogMode"]=1 || logBroken
        return
    t := NowMs()
    line := FormatTime(,"HH:mm:ss") "." A_MSec " " (job ? job.id " +" (t-job.at) "ms " : "- ") msg "`r`n"
    ring.Push({time:t,line:line})
    while ring.Length>2500 || (ring.Length && t-ring[1].time>60000)
        ring.RemoveAt(1)
    try {
        if cfg["LogMode"]=3
            FileAppend(line,Daily(),"UTF-8")
        for item in pending
            if t<=item.untilMs
                FileAppend(line,item.path,"UTF-8")
    } catch {
        JournalFail()
    }
}
Snapshot(id:="") {
    global ring
    body := Header()
    for item in ring
        if id!="" ? InStr(item.line,id " ") : NowMs()-item.time<=60000
            body .= item.line
    return body
}
MarkRun() {
    global job,cfg,logBroken
    job.marked := true
    if cfg["LogMode"]=3 && !logBroken {
        try FileAppend(job.id,Folder("Logs") "\CVIP-open.tmp","UTF-8")
        catch
            JournalFail()
    }
}
CloseRun(j) {
    global cfg,lastRun,logBroken
    if cfg["LogMode"]=1
        return
    lastRun := Snapshot(j.id)
    if cfg["LogMode"]=3 && !logBroken {
        try FileDelete(Folder("Logs") "\CVIP-open.tmp")
    }
}
Warn(code,msg,detail:="") {
    global cfg,latestError,logBroken,pending,job
    Trace(code " " msg " " detail)
    if job {
        if job.notices.Has(code)
            return
        job.notices[code] := true
    }
    if cfg["LogMode"]!=1 && !logBroken {
        try {
            path := Folder("Diagnostics") "\CVIP-" A_Now "-" NowMs() "-" code ".txt"
            FileAppend(Snapshot(),path,"UTF-8")
            latestError := path
            pending.Push({path:path,untilMs:NowMs()+10000})
        } catch {
            JournalFail()
        }
    }
    if cfg[RegExMatch(code,"^W30[14567]$") ? "PasteAlert" : "ErrorAlert"]
        Notify(code "   Claude Voice Input Plus",msg,true)
}
FlushErrors(force:=false) {
    global pending,cfg,logBroken
    while pending.Length && (force || NowMs()>=pending[1].untilMs) {
        item := pending.RemoveAt(1)
        if cfg["LogMode"]!=1 && !logBroken {
            try FileAppend("END DIAGNOSTIC " A_Now "`r`n",item.path,"UTF-8")
            catch
                JournalFail()
        }
    }
}
Prune() {
    global cfg,pending
    if cfg["LogMode"]=1 || pending.Length
        return
    total := 0
    items := ""
    for d in ["Logs","Diagnostics"] {
        days := cfg[d="Logs" ? "Days" : "ErrorDays"]
        Loop Files Folder(d) "\CVIP-*.txt","F" {
            if !RegExMatch(A_LoopFileName,"^CVIP-\d{8}(?:\d{6}-\d+-(?:[WE]\d+|session))?[.]txt$")
                continue
            if DateDiff(A_Now,A_LoopFileTimeModified,"Days")>=days {
                FileDelete(A_LoopFileFullPath)
                continue
            }
            total += A_LoopFileSize
            items .= A_LoopFileTimeModified "|" A_LoopFileFullPath "`n"
        }
    }
    for row in StrSplit(Sort(items),"`n") {
        if total<=cfg["Limit"]*1048576
            break
        if row="" 
            continue
        path := SubStr(row,16)
        total -= FileGetSize(path)
        FileDelete(path)
    }
}
Maintain() {
    global cfg,lastClean,job,lastBeat,logBroken
    FlushErrors()
    if NowMs()-lastBeat>4500 {
        lastBeat := NowMs()
        SetTimer(Pulse,45)
        if job {
            Warn("E109",UiText("監聽延遲，已重設本次任務。", "Monitoring stalled. Session reset."))
            EndJob("watch")
        }
    }
    if !job && cfg["LogMode"]!=1 && !logBroken && NowMs()-lastClean>60000 {
        lastClean := NowMs()
        try Prune()
        catch
            JournalFail()
    }
}
ExportReport(which) {
    global cfg,lastRun,latestError,logBroken
    if cfg["LogMode"]=1 || logBroken {
        MsgBox(UiText("記錄目前已關閉或無法寫入。", "Logging is disabled or unavailable."))
        return
    }
    if which="error" {
        path := latestError
        if !FileExist(path) {
            best := 0
            Loop Files Folder("Diagnostics") "\CVIP-*.txt","F" {
                if RegExMatch(A_LoopFileName,"-[WE]\d+[.]txt$") && A_LoopFileTimeModified>best {
                    path := A_LoopFileFullPath
                    best := A_LoopFileTimeModified
                }
            }
        }
        if !FileExist(path) {
            MsgBox(UiText("找不到異常報告。", "No error report found."))
            return
        }
    } else {
        if !lastRun {
            MsgBox(UiText("目前沒有可匯出的已完成錄音。", "No completed session to export."))
            return
        }
        path := Folder("Diagnostics") "\CVIP-" A_Now "-" NowMs() "-session.txt"
        FileAppend(lastRun,path,"UTF-8")
    }
    Run('explorer.exe /select,"' path '"')
}
