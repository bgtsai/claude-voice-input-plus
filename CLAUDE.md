# Claude Voice Input Plus — 給 Claude 的專案總覽

Windows x64 的 AutoHotkey v2 程式，輔助 Claude 桌面版的「隨處聽寫」（系統匣小克動畫、翻頁鐘、文字補貼、簽章更新）。
2026-12-22 起由 Claude 維護（之前由另一個 AI 撰寫，交付流程見 `legacy-tools/`）。

## 目前狀態

- 最新版 v5.4.2（2026-12-22，更新完成提示卡加小克）。v5.4.1（2026-12-22，設計 token 改寫；第一次由 workflow 簽署發布）。v5.4.0（2026-12-19）。
- 發布已改成 GitHub Actions 全自動（`.github/workflows/release.yml`），簽署私鑰只在 Actions Secret `RELEASE_SIGNING_KEY`。
- 2026-12-22 驗證：用 repo 原始碼重建的 EXE、README.html 與 v5.4.0 線上檔逐位元組相同；簽署格式（Publisher.sha256 附加、update.json）逐位元組相同；Secret 重簽 v5.4.0 的結果見首次 workflow run。

## 結構

完整設計（模組、收音狀態機、補貼判斷、設定、更新協定）見 [docs/設計說明.md](docs/設計說明.md)。

- 主程式 `ClaudeVoiceInputPlus.ahk`（#Include 其他 .ahk）。Sensors／Focus／Glow：偵測與邊緣提示；Flip／ClockFont：計時；Modern.ahk＋UI/Settings.html：WebView2 設定頁，Panel.ahk 是備援介面；Desktop.ahk：使用者目錄（`%LOCALAPPDATA%\ClaudeVoiceInputPlus`）；Journal.ahk：記錄；Update.ahk＋ReplaceApp.ahk：更新、啟動確認、失敗還原。
- 內嵌資源改了要跑 `python3 build/refresh_assets.py`（重產 Assets.ahk）。
- 顏色只寫在 `Theme.ahk`（AHK）與 Settings.html 的 `:root`／`CANVAS_COLORS`；`python3 build/check_design_tokens.py` 檢查。

## 版號

- 唯一來源：`Update.ahk` 的 `AppVersion()`。`python3 build/version.py set X.Y.Z` 一次改完所有地方（托盤提示、視窗標題、Desktop.ahk 的資源目錄、README…），`check` 檢查一致。`build/package.mjs` 從 AppVersion() 讀版號。
- `build/Test-Recovery.ps1` 裡的 5.4.0 只是傳給 ReplaceApp、再由假 EXE 寫回的字串，兩邊一致即可，不必跟著改版。

## 發新版（全自動）

1. 改程式 → `python3 build/version.py set X.Y.Z`
2. 新增 `release-notes/vX.Y.Z.md`（英文在前、繁中在後；寫實際改動、相容性、安裝檔名、Claude Desktop 先決條件）
3. 推送 main。workflow 會：檢查版號 → 下載官方 AutoHotkey v2.0.34（雜湊核對）打包 EXE → 產生 README.html（pandoc）→ 組 Windows ZIP → 用 Secret 重簽最新已發布版並要求逐位元組相同 → 簽署 → 建草稿、上傳、核對 digest → 公開。
- 版號沒有大於最新版時只做「檢查模式」（全部重建＋Secret 驗證，不發布）。每次推送都會驗 Secret。
- 雲端工作環境不能建 tag／Release，只能靠這個 workflow。

## 待辦（下一個對話串）

用量：舊串開場 26.2 萬、交接時約 51 萬（2026-12-22）。

1. ~~整理設計系統文件~~：2026-12-22 完成，見 [docs/設計說明.md](docs/設計說明.md) 第 11 節，正本收在知識庫 03 號方案庫 C。
2. 設計 token 改寫：2026-12-22 完成，使用者實測無問題，發布為 v5.4.1。設定頁 `:root`／`CANVAS_COLORS`、AHK `Theme.ahk`、`build/check_design_tokens.py`（workflow 會跑）。合併了三組相近色、間距改到 4 的格線、加 reduced-motion。見設計說明第 11 節。**等使用者實測**：檢查模式 workflow 的 artifact 裡有 EXE。
3. 小地方（沒改）：`Update.ahk` 下載功能找不到 ZIP 時改找 `-Code-MIT.zip`，現在的 Release 已沒有這種檔名；`Panel.ahk` 傳統設定有一行被註解掉的舊說明。
4. ~~發布流程第一次實跑~~：v5.4.1 一次成功（Secret 重簽 v5.4.0 MATCH → 簽署 → 公開），使用者從 v5.4.0 用內建更新升上去也成功。
5. 「更新完成」提示卡加小克動畫（Update.ahk `ConfirmRestart` 的 Notify 帶 hello）：已發布為 v5.4.2，**等使用者從 5.4.1 更新上去實測**。

## 做之前先問

- 更新清單格式、簽章演算法、ZIP 結構、檔名、設定位置、版本比較、重啟握手：已安裝的舊版要靠這些驗證新版，改之前先列出對舊版更新器的影響。
- 換簽署金鑰：所有已安裝版本都會拒絕更新（`build/publisher.sha256` 是 v5.4.0 起的指紋）。

## 注意

- 私鑰、Token 不進 repo、不進對話、不進知識庫。
- MIT 只涵蓋自寫程式碼；提示音、小克、字型、第三方元件的權利說明見 NOTICE.txt、THIRD_PARTY.md。
- 中英介面與說明要同步；GitHub 預設英文 README.md，README.zh-TW.md 互連。
- 只有使用者的 Windows 能實測（更新流程、聽寫）。
