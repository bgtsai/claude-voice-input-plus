# Build · 建置

Use Ahk2Exe with an AutoHotkey v2 x64 EXE base, or use the Node.js packaging commands below. The latter checks the official v2.0.34 x64 base hash. Regenerate Assets.ahk with Python 3.10+ using build/refresh_assets.py after editing resources. Bump the asset directory version for each release.


可使用 Ahk2Exe，選擇 AutoHotkey v2 x64 的 EXE 作為基底，保留背景守護功能所用的 /script 支援。若有修改或新增內嵌資源，先以 Python 3.10 以上執行 build/refresh_assets.py，並調整版本號及資源目錄。

本次發行使用 Node.js 和官方 AutoHotkey v2.0.34 x64 基底重新封裝，未簽章。在原始碼目錄中執行下列指令，將基底路徑換成實際位置。

```powershell
cd build
npm ci --ignore-scripts
node package.mjs "C:\AutoHotkey\v2\AutoHotkey64.exe" "..\ClaudeVoiceInputPlus.exe"
```

封裝工具會檢查基底 SHA-256。請參閱 [第三方元件](THIRD_PARTY.md)。

## Audio · 提示音

Run `python build/synthesize.py` from the repository root to generate both PCM sounds from oscillators. No audio files are read. Then run `python build/refresh_assets.py` before packaging.

在專案根目錄執行 `python build/synthesize.py`，即可從零合成收音開始及結束音效。程式不會讀取音訊檔案。封裝前執行 `python build/refresh_assets.py`。
