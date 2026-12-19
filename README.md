<p align="right"><b>English</b>　·　<a href="README.zh-TW.md">切換至繁體中文</a></p>

<p align="center"><img src="docs/tray.gif" width="80" height="80" alt="Animated tray icon"></p>
<h1 align="center">Claude Voice Input Plus</h1>
<p align="center">See when Claude is listening. Keep track of time. Paste a transcript when it lands on the clipboard.</p>
<p align="center"><b>Windows x64　 ·　 v5.4.0　 ·　 Unofficial companion</b></p>

<p align="center"><a href="https://github.com/bgtsai/claude-voice-input-plus/releases/latest"><b>Download for Windows x64</b></a></p>

> **Requires [Claude Desktop for Windows](https://claude.com/download) with Dictate anywhere turned on.** Claude handles speech recognition. The web app alone cannot drive this tool.

MIT covers original code only. [See sound and mascot rights](NOTICE.txt).

| While you dictate | What happens |
| :--- | :--- |
| Claude starts listening | The tray icon jumps. An optional flip clock counts down from 20 seconds by default. |
| You pass the target | Moving stripes appear and the clock counts up. It cannot stop recording or limit charges. |
| Claude finishes | If Claude supplies new clipboard text, the helper can paste once. Without new text it sends no paste command. |

## 1 · Set up Claude Desktop first

1. [Download Claude Desktop](https://claude.com/download), choose **Windows**, run the installer, sign in and leave the app running. Allow microphone access if prompted.
2. In Claude, open **Settings → Desktop app**. If you cannot find it, check **This computer → System**.
3. Find **Quick write** and enable **Dictate anywhere**. Read the notice and select **Got it** if it appears.
4. Under **Dictate**, check your key. This guide uses **Right Ctrl**. The **Speak** and **Type** shortcuts for writing assistance are separate.

![Setup diagram showing Desktop app, Dictate anywhere and the Dictate key](docs/guide-en.png)

*Setup diagram based on the [official Quick write guide](https://support.claude.com/en/articles/18981055-use-quick-write-in-claude-desktop). Menu placement can vary by version.*

**Test Claude by itself.** Click in a blank Notepad document, hold Right Ctrl, say a short phrase and release. Look for the text in the document or on the clipboard. If neither appears, check Claude's settings, account availability and microphone access before continuing.

## 2 · Match the key in Claude Voice Input Plus

1. Download the Windows x64 ZIP from the release assets and extract it to a permanent folder and open `ClaudeVoiceInputPlus.exe`. The executable is unsigned. It includes AutoHotkey.
2. Double-click the orange tray icon. Select **Voice input → Trigger key** and match the key you set in Claude. Choose **Save**.
3. Try another phrase without moving the cursor. If text appears twice, change **Paste mode** to **Notify only** or **Off**. Avoid password fields.

![English voice input settings showing Right Ctrl](docs/voice-en.png)

**Startup preview** · When startup notifications are enabled under **General**, this appears only when the app launches. The mascot jumps for three seconds in the notification. This animation does not indicate microphone use.

![Animated startup notification preview](docs/startup-en.gif)

## 3 · Make the clock your own

- **Hide it** under **Flip clock → Show flip clock → Off → Save**. The tray animation, sound settings and paste mode remain independent.
- **Move it** with Settings closed and dictation idle. Right-click the tray icon, choose **Position clock (release to save)**, then drag the desktop clock. Release to save or press Esc to cancel. No Ctrl needed.
- **Start at sign-in** is optional under **General**. It starts this helper only.

![English Flip clock settings with the visibility switch at the upper right](docs/settings-en.png)

*These previews use the app's settings page rendered in a browser. The dark interface requires Microsoft Edge WebView2 Runtime.*

## Paste and clipboard settings

**Smart** is the default for a new configuration. It can pick up an input field selected during capture in the original window and try once on a stable target if editability is uncertain. **Strict** requires the original field to be confirmed. **Force** can send Ctrl+V even when no input field is identified. This can overwrite a selection or paste into the wrong field. A detected window change, a manual paste shortcut or overlapping results still cancels automatic paste. Avoid sensitive fields and terminals.

Choose **Notify only** with paste notifications on for a manual reminder, or **Off** to disable automatic paste. Paste notifications, error notifications and logging under **General** are independent.

> **Clipboard cleanup runs independently of paste mode.** At confirmed capture start, the default clears plain text owned by Claude, including text you copied manually. Select **Keep clipboard** to disable clearing, **Last dictation only** for the previous tracked result in this session, or **All plain text** for any source. Mixed formats and content changed after key-down are preserved. The helper cannot restore cleared text.

## Focus alert

A coral glow appears when a field is identified as unsuitable. Turn on **Include unknown focus** for uncertain cases. Choose Steady, Breathing, Single-color flow, Dual-color flow or Aurora. Change colors, intensity, width, timing and displays. **Preview glow** pauses monitoring until you stop the preview or leave the page. Reset colors or the whole page, then save.

![Focus alert controls](docs/glow-en.png)

**Help & support** includes setup, diagnostics and reporting. Copy system info replaces your clipboard. **About** links to releases and licenses. Advanced lighting controls require the WebView2 interface.

## Updates and restart

Open **About** in the WebView2 settings panel.

- **Check for updates** compares the latest stable GitHub release with this app.
- **Download latest** lets you choose where to save the Windows x64 ZIP. It checks the GitHub SHA-256 digest and leaves the installed app alone.
- **Update to latest** shows the version and download size. Choose **Update and restart the app** to download, verify the signed manifest and package, and replace the EXE. **Windows does not restart.**

![About and update controls](docs/about-en.png)

Save your edits and finish dictation first. The updater needs the Windows x64 EXE, a writable app folder and Windows tar. Keep Publisher.sha256 with the EXE and only use a trusted distribution. If the key is missing, verify its fingerprint independently with the publisher before accepting. A signed update manifest is separate from Windows Authenticode. The EXE is unsigned.

Configuration stays in `%LOCALAPPDATA%\ClaudeVoiceInputPlus\Settings.ini`. The helper backs it up, waits for the previous app to exit and checks for a startup acknowledgment. If startup fails, it attempts to restore the previous EXE and settings. If recovery fails, keep the backup paths shown in the error dialog. Only the EXE is replaced. For updated documentation, download the full ZIP.

Under **General**, automatic checks default to daily. You can disable them or choose launch, daily or weekly checks. This sends a request to GitHub when idle. It never initiates installation, and does not send your clipboard or recordings. Source users should update manually.

## Code license and asset rights

**The [MIT License](LICENSE) covers the project's original code only.** It does not cover the sound effects, mascot artwork or animations described below, including copies embedded in the executable, settings page, screenshots and documentation. Third-party components retain [their own licenses](THIRD_PARTY.md).

- **Voice input sounds.** We imitated the start and end cues on the Claude website. We studied their pitch, rhythm and decay, then [synthesized](build/synthesize.py) `cue_start.wav` and `cue_end.wav` from scratch without sampling, splicing or editing the original recordings. The script is MIT-licensed. Its rendered audio is excluded.
- **Mascot artwork and animation.** We adapted the Claude mascot into pixel art and created the jumping animation used in the app icon, system tray, startup notification and documentation. The code that displays the mascot is MIT-licensed. The character design, artwork and animated poses are excluded.

> **Before using or sharing these assets**  
> Redrawing a character or synthesizing a similar sound may still involve copyright, trademark or other rights held by Anthropic or others. This independent project has no affiliation with or endorsement from Anthropic. We grant no rights to third-party names, trademarks or protected material. Anyone using, modifying, publishing, redistributing or commercializing the assets, including the project publisher, must assess their own use under applicable law and obtain any required permissions. This notice does not itself provide permission or guarantee that a particular use is lawful.

See the [asset inventory](NOTICE.txt) and [Anthropic’s trademark guidelines](https://www.anthropic.com/legal).

## If the window looks different

| Symptom | What to check |
| :--- | :--- |
| A white window with tabs | This is **Classic settings**. It shares the same preferences. Under **Clock**, clear **Show clock** and save to hide the timer. |
| The dark interface fails to open | Save any edits. Check the [WebView2 Runtime](https://developer.microsoft.com/en-us/microsoft-edge/webview2/). If missing, install the Evergreen Runtime. Reopen the helper and use **Settings**. |
| W510 | Press **Ctrl + Alt + F9** after the failure. Note the WebView2 version, stage and error. With logging enabled, check the newest W510 report under `%LOCALAPPDATA%\ClaudeVoiceInputPlus\Diagnostics`. |
| Unexpected paste destination | Check focus with **Ctrl + Alt + F8**. Keep the same field active or use **Notify only**. |

Settings and reports stay under `%LOCALAPPDATA%\ClaudeVoiceInputPlus`. The helper's logs omit speech and clipboard contents but may contain app names and timing. Review before sharing. Claude's own data handling is separate.

**From source** · Install AutoHotkey v2.0.2 or newer, keep all folders together and run only `ClaudeVoiceInputPlus.ahk`. Do not run the EXE at the same time.

[User guide](README-English.txt) · [Build instructions](BUILD.md) · [Third-party components](THIRD_PARTY.md)

Independent project. Not affiliated with or endorsed by Anthropic.
