Claude Voice Plus 5.1.2 | Windows 10/11 | AutoHotkey v2.0.2+ for source only

Requires Claude Desktop for Windows. Install from https://claude.com/download and sign in.
Settings → Desktop app → Quick write → Dictate anywhere. Match the Dictate key in both apps.
To hide the timer, switch off Show flip clock under Flip clock and save.
W510 indicates fallback. Use Ctrl + Alt + F9 to check the WebView2 version and stage. Save changes before retrying the dark UI.

Keep Claude Desktop running. Run only one copy of Claude Voice Plus.
Extract the Windows x64 ZIP to a permanent folder and run ClaudeVoicePlus.exe. AutoHotkey is included.
Settings and diagnostic data are stored in %LOCALAPPDATA%\ClaudeVoicePlus.
Right-click the tray icon and select Position clock. Drag and release to save. Esc cancels.
General controls optional launch at Windows sign-in (off by default), delay and notification.
If you move the executable, run it once from its new location to refresh the sign-in shortcut.

To run from source, install AutoHotkey v2.0.2 or later and extract the full source archive.
Keep the folder structure intact and run only ClaudeVoicePlus.ahk.

The dark panel uses Microsoft Edge WebView2 Runtime.
The x86 and x64 loaders from Microsoft.Web.WebView2 1.0.2903.40 are included with their
license. The runtime itself is not bundled. Data: %LOCALAPPDATA%\ClaudeVoicePlus\WebView2.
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
