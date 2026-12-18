<p align="right"><b>English</b>　·　<a href="README.zh-TW.md">切換至繁體中文</a></p>

<p align="center"><img src="docs/tray.gif" width="72" alt="Animated tray icon"></p>
<h1 align="center">Claude Voice Plus</h1>
<p align="center">See when Claude is listening. Keep track of time. Paste a transcript when it lands on the clipboard.</p>
<p align="center"><b>Windows x64　 ·　 v5.1.2　 ·　 Unofficial companion</b></p>

> **Requires [Claude Desktop for Windows](https://claude.com/download) with Dictate anywhere turned on.** Claude handles speech recognition. The web app alone cannot drive this tool.

| While you dictate | What happens |
| --- | --- |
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

## 2 · Match the key in Claude Voice Plus

1. Extract the Windows x64 package to a permanent folder and open `ClaudeVoicePlus.exe`. The executable is unsigned. It includes AutoHotkey.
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

## If the window looks different

| Symptom | What to check |
| --- | --- |
| A white window with tabs | This is **Classic settings**. It shares the same preferences. Under **Clock**, clear **Show clock** and save to hide the timer. |
| The dark interface fails to open | Save any edits. Check the [WebView2 Runtime](https://developer.microsoft.com/en-us/microsoft-edge/webview2/). If missing, install the Evergreen Runtime. Reopen the helper and use **Settings**. |
| W510 | Press **Ctrl + Alt + F9** after the failure. Note the WebView2 version, stage and error. With logging enabled, check the newest W510 report under `%LOCALAPPDATA%\ClaudeVoicePlus\Diagnostics`. |
| Unexpected paste destination | Check focus with **Ctrl + Alt + F8**. Keep the same field active or use **Notify only**. |

Settings and reports stay under `%LOCALAPPDATA%\ClaudeVoicePlus`. The helper's logs omit speech and clipboard contents but may contain app names and timing. Review before sharing. Claude's own data handling is separate.

**From source** · Install AutoHotkey v2.0.2 or newer, keep all folders together and run only `ClaudeVoicePlus.ahk`. Do not run the EXE at the same time.

[User guide](README-English.txt) · [Build instructions](BUILD.md) · [Third-party components](THIRD_PARTY.md)

Independent project. Not affiliated with or endorsed by Anthropic.
