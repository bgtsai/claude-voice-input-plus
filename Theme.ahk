; 設計 token（AHK 端）：自己畫的視窗只從這裡取顏色，對照表見 docs/設計說明.md 第 11 節（03 方案庫 C、2026-12-22）。
; 除了 NotifyText，值都跟改寫前一樣。注意三種寫法：GDI 是 0xBBGGRR、GDI+ 是 0xAARRGGBB、Gui.BackColor 與 SetFont 的 c 是 RRGGBB。
; 設定頁 UI/Settings.html 的同名 CSS 變數要一起改（--cv-bg、--cv-text、--gold）。
class Theme {
    ; 提示卡 Notify（GDI，BGR）
    static NotifyBg := 0x1D1A19          ; #191A1D ＝ --cv-bg
    static NotifyTitle := 0xFFFFFF       ; #FFFFFF
    static NotifyWarn := 0x65C5FF        ; #FFC565 ＝ --gold
    static NotifyText := 0xF1F3F4        ; #F4F3F1 ＝ --cv-text（2026-12-22 起與設定頁相同，原本 #F0F1F4）
    static NotifyClose := 0xFF41444B     ; GDI+ ARGB，關閉圓
    static NotifyCloseMark := 0xFFF7F8FA ; GDI+ ARGB，×
    ; 小克（GDI，BGR）
    static MascotInk := 0x4778F4         ; #F47847
    static MascotEye := 0x1C1817         ; #17181C
    ; 翻頁鐘
    static FrameDark := 0xFF000000       ; GDI+ ARGB，FrameColor 1
    static FrameLight := 0xFFFFFFFF      ; GDI+ ARGB，FrameColor 2
    static BlurDark := "000000"          ; Gui.BackColor
    static BlurLight := "FFFFFF"
    static StripeDark := 0xFF505054      ; GDI+ ARGB，超時斜紋
    static StripeLight := 0xFFB2B2B6
    static DigitCanvas := 0x0C0A0A       ; GDI，數字合成底
    static SimpleBg := "131313"          ; 簡易模式
    static SimpleText := "FFFFFF"
    ; 數字字圖四組 [底, 字]（GDI，BGR）
    static DigitTiles := [[0xF5F5F5,0x1E1C1C],[0xE5E3E3,0x363333],[0x1E1C1C,0xF5F5F5],[0x282626,0xE8E8E8]]
    ; 設定視窗
    static WebViewBg := "191A1D"         ; ＝ --cv-bg，WebView2 載入前的底色
    static PanelBg := "F6F7F9"           ; 傳統設定（淺色）
    static PanelNote := "526070"         ; 傳統設定說明字
}
