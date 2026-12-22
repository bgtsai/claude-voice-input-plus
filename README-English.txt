Claude Voice Input Plus 5.4.1 | Windows 10/11 | AutoHotkey v2.0.2+ for source only

Code license and asset rights

The MIT License (LICENSE) covers the project's original code only. It does not cover the sound effects, mascot artwork or animations described below, including copies embedded in the executable, settings page, screenshots and documentation. Third-party components retain their own licenses (THIRD_PARTY.md).

- Voice input sounds. We imitated the start and end cues on the Claude website. We studied their pitch, rhythm and decay, then synthesized (build/synthesize.py) cue_start.wav and cue_end.wav from scratch without sampling, splicing or editing the original recordings. The script is MIT-licensed. Its rendered audio is excluded.
- Mascot artwork and animation. We adapted the Claude mascot into pixel art and created the jumping animation used in the app icon, system tray, startup notification and documentation. The code that displays the mascot is MIT-licensed. The character design, artwork and animated poses are excluded.

Before using or sharing these assets  
Redrawing a character or synthesizing a similar sound may still involve copyright, trademark or other rights held by Anthropic or others. This independent project has no affiliation with or endorsement from Anthropic. We grant no rights to third-party names, trademarks or protected material. Anyone using, modifying, publishing, redistributing or commercializing the assets, including the project publisher, must assess their own use under applicable law and obtain any required permissions. This notice does not itself provide permission or guarantee that a particular use is lawful.

See the asset inventory (NOTICE.txt) and Anthropic’s trademark guidelines (https://www.anthropic.com/legal).

Requires Claude Desktop for Windows. Install from https://claude.com/download and sign in.
Settings → Desktop app → Quick write → Dictate anywhere. Match the Dictate key in both apps.
To hide the timer, switch off Show flip clock under Flip clock and save.
W510 indicates fallback. Use Ctrl + Alt + F9 to check the WebView2 version and stage. Save changes before retrying the dark UI.

Keep Claude Desktop running. Run only one copy of Claude Voice Input Plus.
Extract the Windows x64 ZIP to a permanent folder and run ClaudeVoiceInputPlus.exe. AutoHotkey is included.
Settings and diagnostic data are stored in %LOCALAPPDATA%\ClaudeVoiceInputPlus.
Right-click the tray icon and select Position clock. Drag and release to save. Esc cancels.
General controls optional launch at Windows sign-in (off by default), delay and notification.
If you move the executable, run it once from its new location to refresh the sign-in shortcut.

To run from source, install AutoHotkey v2.0.2 or later and extract the full source archive.
Keep the folder structure intact and run only ClaudeVoiceInputPlus.ahk.

The dark panel uses Microsoft Edge WebView2 Runtime.
The x86 and x64 loaders from Microsoft.Web.WebView2 1.0.2903.40 are included with their
license. The runtime itself is not bundled. Data: %LOCALAPPDATA%\ClaudeVoiceInputPlus\WebView2.
If startup fails, classic settings open instead. You can also select Classic settings
from the tray menu. Both panels share Settings.ini. Do not run the HTML file separately.
Select Save to apply changes. Cancel, Esc or the close button discards unsaved edits.
The wave is decorative. Desktop Preview shows the actual clock and Windows font rendering.

Double-click the tray icon to open Settings. Use Language at the top right, then Save.
Auto follows the current Windows user interface language at startup and when saving.
Traditional Chinese (Taiwan, Hong Kong, Macao or neutral Traditional) selects Traditional Chinese.
All other languages select English. A manual selection overrides Auto. This setting has no
effect on transcription. Standard Windows dialog buttons follow Windows.

Set the trigger to match Claude (default Right Ctrl). Test in a blank document first.
Keep the cursor in place. The tool checks Claude audio capture after the trigger and can send
one paste shortcut for new Claude clipboard text. No new text means no paste. If Claude both
types and copies text, duplicates are possible. Use Notify only or Off if needed. Avoid
passwords and sensitive fields. Verify the destination before pasting manually.
The countdown is a reminder only. It does not stop audio capture or control billing.

Clock: choose frame color, opacity, size and card theme separately. Set opacity to 100 for a
solid frame. Blur depends on Windows support. Preview pauses monitoring for about 5 seconds.
Choose Position and start dragging the clock at your convenience. Release, then select
Save. The clock stays click-through during normal capture. Select a screen corner to dock again.
Overtime followed by Preview simulates a two-second limit. Moving diagonal stripes mark overtime immediately.
01 means the first second past the limit. Three digits appear when needed. No automatic stop.
Monitoring resets after three minutes of capture.
Digits: choose custom (default), extra bold or a Windows font. Keep Digits.bmp and DigitsHeavy.bmp. The two raster sets use JetBrains Mono 700 and 800 respectively. Unavailable fonts fall back to custom digits.
Tray & sound: the icon jumps during capture and rests when idle. Preview the alert from the tray menu.

Ctrl+Alt+F8 checks focus. Ctrl+Alt+F9 shows status and the Windows UI language ID.
W405 indicates an issue with the tray animation. Check the icon files and the diagnostic report.
Diagnostics defaults to Errors only. Wait 10 seconds after a warning, then right-click the
tray icon and locate the latest report. Logs contain status, app names and timing, not
clipboard text or audio. Review reports before sharing. Turning logging off preserves existing reports.

Paste and clipboard settings

Smart is the default for a new configuration. It can pick up an input field selected during capture in the original window and try once on a stable target if editability is uncertain. Strict requires the original field to be confirmed. Force can send Ctrl+V even when no input field is identified. This can overwrite a selection or paste into the wrong field. A detected window change, a manual paste shortcut or overlapping results still cancels automatic paste. Avoid sensitive fields and terminals.

Choose Notify only with paste notifications on for a manual reminder, or Off to disable automatic paste. Paste notifications, error notifications and logging under General are independent.

Clipboard cleanup runs independently of paste mode. At confirmed capture start, the default clears plain text owned by Claude, including text you copied manually. Select Keep clipboard to disable clearing, Last dictation only for the previous tracked result in this session, or All plain text for any source. Mixed formats and content changed after key-down are preserved. The helper cannot restore cleared text.

Focus alert

A coral glow appears when a field is identified as unsuitable. Turn on Include unknown focus for uncertain cases. Choose Steady, Breathing, Single-color flow, Dual-color flow or Aurora. Change colors, intensity, width, timing and displays. Preview glow pauses monitoring until you stop the preview or leave the page. Reset colors or the whole page, then save.


Help & support includes setup, diagnostics and reporting. Copy system info replaces your clipboard. About links to releases and licenses. Advanced lighting controls require the WebView2 interface.

Updates and restart

Open About in the WebView2 settings panel.

- Check for updates compares the latest stable GitHub release with this app.
- Download latest lets you choose where to save the Windows x64 ZIP. It checks the GitHub SHA-256 digest and leaves the installed app alone.
- Update to latest shows the version and download size. Choose Update and restart the app to download, verify the signed manifest and package, and replace the EXE. Windows does not restart.


Save your edits and finish dictation first. The updater needs the Windows x64 EXE, a writable app folder and Windows tar. Keep Publisher.sha256 with the EXE and only use a trusted distribution. If the key is missing, verify its fingerprint independently with the publisher before accepting. A signed update manifest is separate from Windows Authenticode. The EXE is unsigned.

Configuration stays in %LOCALAPPDATA%\ClaudeVoiceInputPlus\Settings.ini. The helper backs it up, waits for the previous app to exit and checks for a startup acknowledgment. If startup fails, it attempts to restore the previous EXE and settings. If recovery fails, keep the backup paths shown in the error dialog. Only the EXE is replaced. For updated documentation, download the full ZIP.

Under General, automatic checks default to daily. You can disable them or choose launch, daily or weekly checks. This sends a request to GitHub when idle. It never initiates installation, and does not send your clipboard or recordings. Source users should update manually.
