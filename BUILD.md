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

## Automated releases · 自動發布

Since v5.4.0 releases are built and signed by `.github/workflows/release.yml` on GitHub Actions. The private key is the `RELEASE_SIGNING_KEY` repository secret (unencrypted PKCS#8 PEM of the same RSA-3072 key); `build/sign.mjs` produces the same bytes as Publisher.html and refuses any key whose fingerprint differs from `build/publisher.sha256`. Every push to main rebuilds everything and re-signs the latest release to prove the secret still works. To release: `python3 build/version.py set X.Y.Z`, add `release-notes/vX.Y.Z.md`, push to main.

自 v5.4.0 之後改由 GitHub Actions 打包與簽署。私鑰只存在 repo 的 Actions Secret `RELEASE_SIGNING_KEY`。每次推送 main 都會完整重建，並用 Secret 重簽最新版、要求簽章逐位元組相同。發新版：執行 `python3 build/version.py set X.Y.Z`，新增 `release-notes/vX.Y.Z.md`，推送 main。Publisher.html 仍可在本機離線使用。

## Signed releases · 發布簽署

Use a unique three-part version in the release tag, EXE version resource, app, asset directory, updater, UI and package names. Include ReplaceApp.ahk via refresh_assets.py. Build a standard, single-volume ZIP (deflate or stored) with ClaudeVoiceInputPlus.exe, SHA256SUMS.txt and ClaudeVoiceInputPlus-vX.Y.Z-README.html at the root. Use the exact filename ClaudeVoiceInputPlus-vX.Y.Z-Windows-x64.zip.

1. Open build/Publisher.html locally in a current desktop Chrome or Edge. There are no network requests.
2. Once per project, generate a password-protected .private key and back it up offline. Never commit or distribute it. Keep the password separately.
3. Select that same key and the original Windows ZIP on every release. Extract the outer Release-vX.Y.Z.zip. Publish the three inner files together under the stable vX.Y.Z tag. The inner Windows ZIP contains Publisher.sha256. Do not publish the unsigned input ZIP. Keep the publisher fingerprint available through a separate trusted channel.
4. Test an update on a disposable Windows account before distribution. Reject a wrong signature, altered package or key mismatch. Check both rollback and normal startup. If the private key is lost, distribute a new trusted build manually.

用本機 Chrome 或 Edge 開啟 build/Publisher.html。第一次建立加密私鑰並離線備份，之後每版都要用同一把。私鑰和密碼分開保管，切勿放進專案、GitHub 或聊天。選原始 Windows ZIP 簽署後，解開外層 Release-vX.Y.Z.zip，把裡面的 Windows ZIP、update.json、update.json.sig 一起上傳到同一個正式 Release。請另外保留公開指紋供核對。遺失私鑰需要手動重新部署可信任的新版本。

The offline publisher signs the exact UTF-8 update.json bytes with RSA-3072, PKCS#1 v1.5 and SHA-256. Publisher.sha256 is the lowercase SHA-256 of the 384-byte big-endian public modulus. Starting trust depends on the first distribution. The signature covers the version and SHA-256 digests of both the final ZIP and embedded EXE. This is independent of Authenticode.

### Isolated recovery check · 隔離復原測試

From the source directory in Windows PowerShell 5.1 run the following with the matching EXE. The fixture uses a temporary LOCALAPPDATA and dummy executable files. It deliberately fails the second startup and checks the original EXE and Settings.ini hashes after rollback. Dismiss the expected rollback dialog. This does not exercise network downloads or Claude.

在原始碼目錄以 Windows PowerShell 5.1 執行下列測試，路徑換成同版執行檔。測試在暫存目錄使用模擬程式，第二輪刻意啟動失敗，看到復原訊息時按確定。兩輪應各顯示 PASS。這項測試不會連線至 GitHub 或啟動 Claude。

```powershell
.\build\Test-Recovery.ps1 -AppExe "C:\path\ClaudeVoiceInputPlus.exe"
```
