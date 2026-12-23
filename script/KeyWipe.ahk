#Requires AutoHotkey v2.0
;@Ahk2Exe-SetName KeyWipe
;@Ahk2Exe-SetDescription KeyWipe
;@Ahk2Exe-SetVersion 1.0.0
;@Ahk2Exe-SetProductVersion 1.0.0
#SingleInstance Force
Persistent

; KeyWipe 1.0.0: locks the keyboard for 2 minutes while you wipe it clean.

; Remove entries left by pre-release builds
try RegDeleteKey "HKCU\Software\Classes\kblock"
try RegDeleteKey "HKCU\Software\Google\Chrome\NativeMessagingHosts\com.tatsat.kblock"
try FileDelete A_ScriptDir "\kblock-host.bat"
try FileDelete A_ScriptDir "\kblock-host.json"

; Compiled .exe runs itself; the plain script runs through AutoHotkey
launch := A_IsCompiled ? '"' A_ScriptFullPath '"' : '"' A_AhkPath '" "' A_ScriptFullPath '"'
cmd := launch ' "%1"'
RegWrite "URL:KeyWipe", "REG_SZ", "HKCU\Software\Classes\keywipe"
RegWrite "", "REG_SZ", "HKCU\Software\Classes\keywipe", "URL Protocol"
RegWrite cmd, "REG_SZ", "HKCU\Software\Classes\keywipe\shell\open\command"

; Chrome native messaging host, so the toolbar button starts this with no prompt
batPath := A_ScriptDir "\keywipe-host.bat"
jsonPath := A_ScriptDir "\keywipe-host.json"
try FileDelete batPath
FileAppend '@' launch '`r`n', batPath
try FileDelete jsonPath
FileAppend '{"name":"com.tatsat.keywipe","description":"KeyWipe","path":"' StrReplace(batPath, "\", "\\") '","type":"stdio","allowed_origins":["chrome-extension://edjdkghneeehlahcddegiiihefgmgcdf/"]}', jsonPath
RegWrite jsonPath, "REG_SZ", "HKCU\Software\Google\Chrome\NativeMessagingHosts\com.tatsat.keywipe"

lockSeconds := 120

ih := InputHook("L0 I")
ih.KeyOpt("{All}", "S")
ih.Start()

startTime := A_TickCount
endTime := startTime + lockSeconds * 1000

d := Round(A_ScreenDPI * 1.1)     ; circle about 1 inch
ci := Round(d * 0.36)             ; inner unlock circle
cy := Round(d * 0.56)             ; inner circle top

DllCall("LoadLibrary", "str", "gdiplus", "ptr")
si := Buffer(A_PtrSize * 2 + 8, 0)
NumPut("uint", 1, si, 0)
pToken := 0
DllCall("gdiplus\GdiplusStartup", "ptr*", &pToken, "ptr", si, "ptr", 0)

g := Gui("+AlwaysOnTop -Caption +ToolWindow -DPIScale +E0x80000")
g.Show("x" (A_ScreenWidth - d - 40) " y40 w" d " h" d " NoActivate")
Draw(120)

OnMessage(0x201, OnClick)
SetTimer(Tick, 250)

Tick() {
    left := Ceil((endTime - A_TickCount) / 1000)
    if (left <= 0) {
        Unlock()
        return
    }
    Draw(left)
}

OnClick(wParam, lParam, msg, hwnd) {
    if (hwnd != g.Hwnd)
        return
    x := lParam & 0xFFFF
    y := (lParam >> 16) & 0xFFFF
    dx := x - d / 2, dy := y - (cy + ci / 2)
    if (dx * dx + dy * dy <= (ci / 2) ** 2) {
        Unlock()
        return 0
    }
    PostMessage(0xA1, 2, 0, , "ahk_id " g.Hwnd)   ; drag
    return 0
}

Draw(left) {
    p := (A_TickCount - startTime) / (lockSeconds * 1000)
    p := p < 0 ? 0 : p > 1 ? 1 : p
    a  := Round(0x30 + (0x70 - 0x30) * p)
    r  := Round(255 + (211 - 255) * p)
    gg := Round(255 + (51 - 255) * p)
    b  := Round(255 + (51 - 255) * p)
    tint := (a << 24) | (r << 16) | (gg << 8) | b

    hdc := DllCall("CreateCompatibleDC", "ptr", 0, "ptr")
    bi := Buffer(40, 0)
    NumPut("uint", 40, bi, 0), NumPut("int", d, bi, 4), NumPut("int", -d, bi, 8)
    NumPut("ushort", 1, bi, 12), NumPut("ushort", 32, bi, 14)
    bits := 0
    hbm := DllCall("CreateDIBSection", "ptr", hdc, "ptr", bi, "uint", 0, "ptr*", &bits, "ptr", 0, "uint", 0, "ptr")
    obm := DllCall("SelectObject", "ptr", hdc, "ptr", hbm, "ptr")
    gr := 0
    DllCall("gdiplus\GdipCreateFromHDC", "ptr", hdc, "ptr*", &gr)
    DllCall("gdiplus\GdipSetSmoothingMode", "ptr", gr, "int", 4)
    DllCall("gdiplus\GdipSetTextRenderingHint", "ptr", gr, "int", 4)

    ; glass body
    GFill(gr, tint, 1, 1, d - 2, d - 2)
    ; soft gloss on the top half
    GGloss(gr, d * 0.16, d * 0.05, d * 0.68, d * 0.42)
    ; rims: dark outer edge for contrast, bright inner edge like glass
    GRing(gr, 0x40000000, 1, 0.5, 0.5, d - 1, d - 1)
    GRing(gr, 0xB0FFFFFF, 1.5, 2, 2, d - 4, d - 4)

    ; timer
    t := Format("{}:{:02}", left // 60, Mod(left, 60))
    GText(gr, t, "Segoe UI Semibold", d * 0.25, 0x50000000, 1, d * 0.13 + 1, d, d * 0.38)
    GText(gr, t, "Segoe UI Semibold", d * 0.25, 0xFFFFFFFF, 0, d * 0.13, d, d * 0.38)

    ; inner unlock circle
    ix := (d - ci) / 2
    GFill(gr, 0x30FFFFFF, ix, cy, ci, ci)
    GRing(gr, 0x90FFFFFF, 1, ix, cy, ci, ci)
    GText(gr, Chr(0xE785), "Segoe MDL2 Assets", ci * 0.34, 0xFFFFFFFF, ix, cy + ci * 0.1, ci, ci * 0.45)
    GText(gr, "UNLOCK", "Segoe UI Semibold", ci * 0.17, 0xFFFFFFFF, ix, cy + ci * 0.52, ci, ci * 0.3)

    sz := Buffer(8), NumPut("int", d, sz, 0), NumPut("int", d, sz, 4)
    src := Buffer(8, 0)
    blend := 0x01FF0000
    DllCall("UpdateLayeredWindow", "ptr", g.Hwnd, "ptr", 0, "ptr", 0, "ptr", sz, "ptr", hdc, "ptr", src, "uint", 0, "uint*", &blend, "uint", 2)

    DllCall("gdiplus\GdipDeleteGraphics", "ptr", gr)
    DllCall("SelectObject", "ptr", hdc, "ptr", obm)
    DllCall("DeleteObject", "ptr", hbm)
    DllCall("DeleteDC", "ptr", hdc)
}

GFill(gr, argb, x, y, w, h) {
    br := 0
    DllCall("gdiplus\GdipCreateSolidFill", "uint", argb, "ptr*", &br)
    DllCall("gdiplus\GdipFillEllipse", "ptr", gr, "ptr", br, "float", x, "float", y, "float", w, "float", h)
    DllCall("gdiplus\GdipDeleteBrush", "ptr", br)
}

GRing(gr, argb, width, x, y, w, h) {
    pen := 0
    DllCall("gdiplus\GdipCreatePen1", "uint", argb, "float", width, "int", 2, "ptr*", &pen)
    DllCall("gdiplus\GdipDrawEllipse", "ptr", gr, "ptr", pen, "float", x, "float", y, "float", w, "float", h)
    DllCall("gdiplus\GdipDeletePen", "ptr", pen)
}

GGloss(gr, x, y, w, h) {
    p1 := Buffer(8), p2 := Buffer(8)
    NumPut("float", x, p1, 0), NumPut("float", y, p1, 4)
    NumPut("float", x, p2, 0), NumPut("float", y + h, p2, 4)
    br := 0
    DllCall("gdiplus\GdipCreateLineBrush", "ptr", p1, "ptr", p2, "uint", 0x60FFFFFF, "uint", 0x00FFFFFF, "int", 0, "ptr*", &br)
    DllCall("gdiplus\GdipFillEllipse", "ptr", gr, "ptr", br, "float", x, "float", y, "float", w, "float", h)
    DllCall("gdiplus\GdipDeleteBrush", "ptr", br)
}

GText(gr, str, fontName, px, argb, x, y, w, h) {
    fam := 0, font := 0, fmt := 0, br := 0
    DllCall("gdiplus\GdipCreateFontFamilyFromName", "wstr", fontName, "ptr", 0, "ptr*", &fam)
    DllCall("gdiplus\GdipCreateFont", "ptr", fam, "float", px, "int", 0, "int", 2, "ptr*", &font)
    DllCall("gdiplus\GdipCreateStringFormat", "int", 0, "ushort", 0, "ptr*", &fmt)
    DllCall("gdiplus\GdipSetStringFormatAlign", "ptr", fmt, "int", 1)
    DllCall("gdiplus\GdipSetStringFormatLineAlign", "ptr", fmt, "int", 1)
    DllCall("gdiplus\GdipCreateSolidFill", "uint", argb, "ptr*", &br)
    rc := Buffer(16)
    NumPut("float", x, rc, 0), NumPut("float", y, rc, 4), NumPut("float", w, rc, 8), NumPut("float", h, rc, 12)
    DllCall("gdiplus\GdipDrawString", "ptr", gr, "wstr", str, "int", -1, "ptr", font, "ptr", rc, "ptr", fmt, "ptr", br)
    DllCall("gdiplus\GdipDeleteBrush", "ptr", br)
    DllCall("gdiplus\GdipDeleteStringFormat", "ptr", fmt)
    DllCall("gdiplus\GdipDeleteFont", "ptr", font)
    DllCall("gdiplus\GdipDeleteFontFamily", "ptr", fam)
}

Unlock() {
    SetTimer(Tick, 0)
    ih.Stop()
    ExitApp()
}
