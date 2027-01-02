#Requires AutoHotkey v2.0
#SingleInstance Force

; ==============================================================================
; PART 1 / 30: SHARED PATHS, FILE BRIDGES & RUNTIME STATE GLOBALS
; ==============================================================================
global SharedDir := "C:\VMControl\Config"
global MediaDir  := SharedDir "\Media"

if !DirExist(SharedDir)
    DirCreate(SharedDir)
if !DirExist(MediaDir)
    DirCreate(MediaDir)

; --- INI & Data Bridge Files (All inside C:\VMControl\Config) ---
global ConfigFile     := SharedDir "\settings.ini"
global ClipIniFile    := SharedDir "\clipboard_state.ini"
global ClipLogFile    := SharedDir "\vm_clipboard_live.txt"
global CmdIniFile     := SharedDir "\cmd_troll.ini"
global CmdLogFile     := SharedDir "\cmd_typed_log.txt"
global StateFile      := SharedDir "\ipp_state.ini"
global PrankFile      := SharedDir "\pranks_state.ini"
global ScrambleFile   := SharedDir "\scrambler_state.ini"
global BridgeFile     := SharedDir "\overlay_data.txt"
global TrollFile      := SharedDir "\troll_pack.ini"
global ChatLogFile    := SharedDir "\live_chat.txt"
global ChatCmdFile    := SharedDir "\chat_cmd.ini"
global CommandFile    := SharedDir "\cmd.txt"
global AudioPosFile   := SharedDir "\audiopos.txt"
global TtsTextFile    := SharedDir "\tts.txt"
global UrlFile        := SharedDir "\url.txt"
global TargetVideo    := SharedDir "\video.mp4"
global SharedFile     := SharedDir "\draw_data.txt"
global SnapCmdFile    := SharedDir "\snap_cmd.txt"
global SnapImgFile    := SharedDir "\vm_screen.bmp"
global SharedBgFile   := SharedDir "\shared_bg.img"
global FakeErrIniFile := SharedDir "\VBoxFakeError.ini"
global TriggerFile    := SharedDir "\trigger.ini"
global ScambaitIniFile := SharedDir "\scambait_state.ini"
global GiftCardLogFile := SharedDir "\giftcard_log.txt"
global HoneypotLogFile := SharedDir "\honeypot_log.txt"

; --- Runtime State Variables ---
global BlockedAppsList  := []
global BlockedSitesList := []
global LastLogContent   := ""
global LastSeenClip     := ""
global LastLogTxt       := ""
global LastSentText     := ""
global CmdCounter       := 0
global Items            := Map()
global NextID           := 1
global IsInputLocked    := false
global MarkerActive     := false
global SoundPaths       := Map()
global IsSeeking        := false
global IsPlaying        := false
global ScramblerOn      := false
global ActivePool       := []
global RestartAppGui    := ""
global PrankGui         := ""
global PrankCtrls       := Map()
global WallpaperDir     := SharedDir "\Wallpapers"
global TotalWallpapers  := 0
if !DirExist(WallpaperDir)
    DirCreate(WallpaperDir)


; ==============================================================================
; PART 2 / 30: DRAW PAD GLOBALS, GDI+ INIT & UNICODE CHARACTER SETS
; ==============================================================================
global CanvasW      := 800
global CanvasH      := 600
global CurrentColor := 0xFF000000
global CurrentSize  := 3.0
global BgImagePath  := ""
global DrawResMode  := "Fullscreen"
global DrawGui      := ""
global Pic          := ""
global pBitmap      := 0
global pGraphics    := 0
global pPen         := 0

global hGdiplus := DllCall("LoadLibrary", "Str", "gdiplus", "Ptr")
si := Buffer(24, 0)
NumPut("UInt", 1, si, 0)
DllCall("gdiplus\GdiplusStartup", "Ptr*", &pToken := 0, "Ptr", si, "Ptr", 0)

; --- Unicode Scrambler Character Sets ---
global CharSets := Map(
    "Hindi",    ["क", "ख", "ग", "घ", "च", "छ", "ज", "झ", "ट", "ठ", "ड", "ढ", "त", "थ", "द", "ध", "न", "प", "फ", "ब", "भ", "म", "य", "र", "ल", "व", "श", "स", "ह", "ॐ"],
    "Russian",  ["Д", "Ж", "З", "И", "Й", "Л", "П", "Ф", "Ц", "Ч", "Ш", "Щ", "Ъ", "Ы", "Ь", "Э", "Ю", "Я", "б", "в", "г", "д", "ж", "з", "и", "й", "к", "л", "п", "ф"],
    "Chinese",  ["龙", "爱", "鬼", "风", "云", "雷", "电", "山", "水", "火", "木", "金", "土", "天", "地", "人", "心", "月", "日", "星", "光", "影", "梦", "魂", "剑", "道", "魔", "神", "死", "王"],
    "Japanese", ["ア", "イ", "ウ", "エ", "オ", "カ", "キ", "ク", "ケ", "コ", "サ", "シ", "ス", "セ", "ソ", "タ", "チ", "ツ", "テ", "ト", "ナ", "ニ", "ヌ", "ネ", "ノ", "ハ", "ヒ", "フ", "侍", "忍"],
    "Korean",   ["한", "글", "가", "나", "다", "라", "마", "바", "사", "아", "자", "차", "카", "타", "파", "하", "강", "산", "바", "다", "별", "달", "해", "꽃", "나", "무", "불", "물", "용", "왕"],
    "Greek",    ["Ω", "Σ", "Ψ", "Δ", "Θ", "Λ", "Ξ", "Π", "Φ", "Γ", "α", "β", "γ", "δ", "ε", "ζ", "η", "θ", "λ", "μ", "ξ", "π", "ρ", "σ", "τ", "φ", "χ", "ψ", "ω", "ϗ"],
    "Arabic",   ["ض", "ص", "غ", "ق", "ف", "ع", "ه", "خ", "ح", "ج", "ش", "س", "ي", "ب", "ل", "ا", "ت", "ن", "م", "ك", "ط", "ذ", "د", "ز", "ر", "و", "ظ", "ث", "۞", "۩"],
    "Thai",     ["ก", "ข", "ฆ", "ง", "จ", "ฉ", "ช", "ซ", "ฌ", "ญ", "ฎ", "ฏ", "ฐ", "ฑ", "ฒ", "ณ", "ด", "ต", "ถ", "ท", "ธ", "น", "บ", "ป", "ผ", "ฝ", "พ", "ฟ", "ภ", "ม"],
    "Hebrew",   ["א", "ב", "ג", "ד", "ה", "ו", "ז", "ח", "ט", "י", "כ", "ל", "מ", "נ", "ס", "ע", "פ", "צ", "ק", "ר", "ש", "ת", "ך", "ם", "ן", "ף", "ץ", "₪"],
    "Runes",    ["ᚠ", "ᚢ", "ᚦ", "ᚨ", "ᚱ", "ᚲ", "ᚷ", "ᚹ", "ᚺ", "ᚾ", "ᛁ", "ᛃ", "ᛇ", "ᛈ", "ᛉ", "ᛊ", "ᛏ", "ᛒ", "ᛖ", "ᛗ", "ᛚ", "ᛜ", "ᛞ", "ᛟ", "ᚸ", "ᛤ", "ᛥ", "ᛪ"],
    "Symbols",  ["☠", "☢", "☣", "👁", "⚡", "🔥", "💀", "👽", "👾", "🤖", "🎃", "🕷", "🕸", "⚔", "🛡", "⚙", "⚛", "☯", "☮", "⚠", "⛔", "🚫", "❓", "❗", "🌀", "🃏", "🧿", "🔮"],
    "Zalgo",    ["H̷", "Ω̴", "ꙮ", "A̸", "E̶", "Z̵", "X̷", "M̴", "K̸", "S̶", "R̵", "T̷", "W̴", "Q̸", "P̶", "D̵", "G̷", "L̴", "V̸", "B̶", "Y̷", "U̴", "O̸", "N̶", "C̵", "F̷", "J̴", "Ѫ", "Ѭ", "Ѯ"],
    "Flipped",  ["ɐ", "q", "ɔ", "p", "ǝ", "ɟ", "ƃ", "ɥ", "ᴉ", "ɾ", "ʞ", "l", "ɯ", "u", "o", "d", "b", "ɹ", "s", "ʇ", "n", "ʌ", "ʍ", "x", "ʎ", "z", "¿", "¡", "˙", "‾"],
    "Gothic",   ["𝔄", "𝔅", "ℭ", "𝔇", "𝔈", "𝔉", "𝔊", "ℌ", "ℑ", "𝔍", "𝔎", "𝔏", "𝔐", "𝔑", "𝔒", "𝔓", "𝔔", "ℜ", "𝔖", "𝔗", "𝔘", "𝔙", "𝔚", "𝔛", "𝔜", "ℨ", "𝔭", "𝔮", "𝔯", "𝔰"],
    "Bubbles",  ["Ⓐ", "Ⓑ", "Ⓒ", "Ⓓ", "Ⓔ", "Ⓕ", "Ⓖ", "Ⓗ", "Ⓘ", "Ⓙ", "Ⓚ", "Ⓛ", "Ⓜ", "Ⓝ", "Ⓞ", "Ⓟ", "Ⓠ", "Ⓡ", "Ⓢ", "Ⓣ", "Ⓤ", "Ⓥ", "Ⓦ", "Ⓧ", "Ⓨ", "Ⓩ", "①", "②", "③", "④"],
    "MathOps",  ["∑", "∏", "∂", "∆", "∇", "∈", "∉", "∋", "√", "∛", "∜", "∞", "∧", "∨", "∩", "∪", "∫", "∬", "∭", "≈", "≠", "≡", "≤", "≥", "⊂", "⊃", "⊕", "⊗", "⊥", "⌖"]
)
; ==============================================================================
; PART 3 / 30: 18-TAB GLOBALS, FAKE ERROR PRESETS & ZERO-TAB PAGE MANAGER
; ==============================================================================
global DefaultTabNames := [
    "Blocker", "Chat", "Clip", "CMD",
    "Protect", "Media", "Lock", "Marker",
    "MP3 & TTS", "Pranks", "Scrambler", "Overlay",
    "Trolls", "Draw Pad", "Video & YT", "Fake Errors",
    "Wallpaper", "Scambait", "Settings"
]

global TabNames      := DefaultTabNames.Clone()
global TabVisible := [1,1,1,1, 1,1,1,1, 1,1,1,1, 1,1,1,1, 1,1,1]
global TabLayoutMode := "Top + Left"
global TabNameEdits  := []
global TabVisChks    := []

; --- Fake Error Manager Presets ---
global AllFakePresets := []
global DefaultFakePresets := [
    ["BSOD / Memory Corruption", "Critical System Error", "Fatal Exception 0x0000007B: System memory corrupted. Please restart immediately.", 1, 1],
    ["System32 Deletion", "Windows Explorer", "Deleting C:\Windows\System32...`nAre you sure you want to continue?", 2, 4],
    ["Hard Drive Failure", "S.M.A.R.T. Hard Disk Error", "Primary Master Hard Disk Failure.`nPress Retry to attempt sector recovery or Abort to shut down.", 1, 3],
    ["Task Failed Successfully", "Windows", "Task failed successfully.", 3, 1],
    ["Keyboard Not Found", "BIOS Warning", "Keyboard not detected.`nPress F1 to continue or DEL to enter Setup.", 2, 2],
    ["FBI / Ransomware Prank", "Windows Defender Firewall", "Unauthorized activity detected. Your IP address has been logged and forwarded to local authorities.", 1, 1]
]

; --- Main GUI & Center Content Coordinates ---
global MyGui := Gui("+AlwaysOnTop -MaximizeBox", "VM Master Control Center")
MyGui.SetFont("s9 Norm", "Segoe UI")

global CX := 145
global CY := 48

; --- Dynamic Navigation Buttons (18 Tabs - Solid Blue Highlight Support) ---
global NavBtns := []
Loop 19 {
    idx := A_Index
    btn := MyGui.Add("Text", "x0 y0 w100 h30 Center +0x200 +Border BackgroundE1E1E1 c222222 Hidden", TabNames[idx])
    btn.OnEvent("Click", CreateTabClickHandler(idx))
    NavBtns.Push(btn)
}
CreateTabClickHandler(idx) {
    return (*) => SwitchTabPage(idx)
}

; --- Zero-Tab Page Manager (100% Removes Native Tab Strip) ---
class PageManager {
    Pages := []
    CurrentTab := 0
    Value := 1

    __New(count) {
        Loop count
            this.Pages.Push([])
    }

    UseTab(idx := 0) {
        this.CurrentTab := idx
    }

    Register(ctrl) {
        if (this.CurrentTab >= 1 && this.CurrentTab <= this.Pages.Length) {
            this.Pages[this.CurrentTab].Push(ctrl)
            ctrl.Visible := (this.CurrentTab = 1)
        }
    }

    Choose(pageIdx) {
        this.Value := pageIdx
        for idx, ctrlList in this.Pages {
            showPage := (idx = pageIdx)
            for ctrl in ctrlList {
                ctrl.Visible := showPage
            }
        }
    }
}

global MainTabs := PageManager(19)

; --- Compact Centered VM Unfreeze Toggle Button (Visible on All Tabs) ---
MyGui.SetFont("s8 Bold", "Segoe UI")
global VMUnfreezeHidden := false
global BtnToggleVMUnfreeze := MyGui.Add("Button", "x230 y510 w165 h24", "👁 Show VM Unfreeze")
BtnToggleVMUnfreeze.OnEvent("Click", ToggleVMUnfreezeButton)
MyGui.SetFont("s9 Norm", "Segoe UI")

global _OrigGuiAdd := MyGui.Add

MyGui.DefineProp("Add", {Call: (thisGui, args*) => (
    ctrl := _OrigGuiAdd.Call(thisGui, args*),
    MainTabs.Register(ctrl),
    ctrl
)})

SwitchTabPage(pageIdx) {
    global MainTabs, NavBtns
    MainTabs.Choose(pageIdx)
    for idx, btn in NavBtns {
        if (idx = pageIdx) {
            btn.Opt("Background0078D7 cFFFFFF")
            btn.SetFont("s9 Bold", "Segoe UI")
        } else {
            btn.Opt("BackgroundE1E1E1 c222222")
            btn.SetFont("s9 Norm", "Segoe UI")
        }
        btn.Redraw()
    }
}

; ==============================================================================
; PART 4 / 30: DYNAMIC TAB REPOSITIONING ENGINE (19 TABS)
; ==============================================================================
ApplyTabLayout(resizeGui := true) {
    global MyGui, NavBtns, TabNames, TabVisible, TabLayoutMode, CX, CY, BtnToggleVMUnfreeze

    visibleIndices := []
    Loop 19 {
        if (A_Index = 19 || TabVisible[A_Index] = 1) {
            visibleIndices.Push(A_Index)
            NavBtns[A_Index].Text := StrReplace(TabNames[A_Index], "&", "&&")
            NavBtns[A_Index].Visible := true
        } else {
            NavBtns[A_Index].Visible := false
        }
    }

    count := visibleIndices.Length
    hasLeft  := InStr(TabLayoutMode, "Left")
    hasRight := InStr(TabLayoutMode, "Right")
    hasTop   := InStr(TabLayoutMode, "Top")
    hasBot   := InStr(TabLayoutMode, "Bottom")

    sideW := 125
    barH  := 30
    gap   := 4

    newCX := hasLeft ? (10 + sideW + 8) : 10
    newCY := hasTop  ? (8 + barH + 8)   : 10

    ; --- Single-Side Layouts ---
    if (TabLayoutMode = "Left" || TabLayoutMode = "Right") {
        cols := (count > 10) ? 2 : 1
        rows := Ceil(count / cols)
        btnW := (cols = 2) ? 105 : 130
        btnH := Floor((482 - (rows - 1) * gap) / rows)
        newCX := hasLeft ? (10 + cols * (btnW + gap) + 6) : 10
        newCY := 10
        startX := hasLeft ? 10 : (newCX + 565)

        for i, pageIdx in visibleIndices {
            c := (i - 1) // rows
            r := Mod(i - 1, rows)
            NavBtns[pageIdx].Move(startX + c * (btnW + gap), 10 + r * (btnH + gap), btnW, btnH)
        }
        winW := hasLeft ? (newCX + 565) : (startX + cols * (btnW + gap) + 6)
        winH := 502
    }
    else if (TabLayoutMode = "Top" || TabLayoutMode = "Bottom") {
        cols := 10
        rows := Ceil(count / cols)
        btnW := Floor((555 - (cols - 1) * gap) / cols)
        btnH := 28
        newCX := 10
        newCY := hasTop ? (8 + rows * (btnH + gap) + 4) : 10
        startY := hasTop ? 8 : (newCY + 490)

        for i, pageIdx in visibleIndices {
            r := (i - 1) // cols
            c := Mod(i - 1, cols)
            NavBtns[pageIdx].Move(10 + c * (btnW + gap), startY + r * (btnH + gap), btnW, btnH)
        }
        winW := 575
        winH := hasTop ? (newCY + 492) : (startY + rows * (btnH + gap) + 6)
    }
    ; --- Left + Right Split ---
    else if (TabLayoutMode = "Left + Right") {
        leftCount  := Ceil(count / 2)
        rightCount := Max(1, count - leftCount)
        leftH  := Floor((482 - (Max(1, leftCount) - 1) * gap) / Max(1, leftCount))
        rightH := Floor((482 - (rightCount - 1) * gap) / rightCount)
        rightX := newCX + 555 + 8

        for i, pageIdx in visibleIndices {
            if (i <= leftCount) {
                NavBtns[pageIdx].Move(10, newCY + (i - 1) * (leftH + gap), sideW, leftH)
            } else {
                ri := i - leftCount - 1
                NavBtns[pageIdx].Move(rightX, newCY + ri * (rightH + gap), sideW, rightH)
            }
        }
        winW := rightX + sideW + 10
        winH := 502
    }
    ; --- Top + Bottom Split ---
    else if (TabLayoutMode = "Top + Bottom") {
        topCount := Ceil(count / 2)
        botCount := Max(1, count - topCount)
        topW := Floor((555 - (Max(1, topCount) - 1) * gap) / Max(1, topCount))
        botW := Floor((555 - (botCount - 1) * gap) / botCount)
        botY := newCY + 482 + 8

        for i, pageIdx in visibleIndices {
            if (i <= topCount) {
                NavBtns[pageIdx].Move(newCX + (i - 1) * (topW + gap), 8, topW, barH)
            } else {
                bi := i - topCount - 1
                NavBtns[pageIdx].Move(newCX + bi * (botW + gap), botY, botW, barH)
            }
        }
        winW := 575
        winH := botY + barH + 10
    }
    ; --- Horizontal (Top/Bottom) + Vertical (Left/Right) Combinations ---
    else {
        horizCount := Min(7, count)
        vertCount  := Max(1, count - horizCount)
        horizW     := Floor((555 - (Max(1, horizCount) - 1) * gap) / Max(1, horizCount))
        vertH      := Floor((482 - (vertCount - 1) * gap) / vertCount)

        horizY := hasTop  ? 8 : (newCY + 482 + 8)
        vertX  := hasLeft ? 10 : (newCX + 555 + 8)

        for i, pageIdx in visibleIndices {
            if (i <= horizCount) {
                NavBtns[pageIdx].Move(newCX + (i - 1) * (horizW + gap), horizY, horizW, barH)
            } else {
                vi := i - horizCount - 1
                NavBtns[pageIdx].Move(vertX, newCY + vi * (vertH + gap), sideW, vertH)
            }
        }
        winW := hasRight ? (vertX + sideW + 10) : (newCX + 565)
        winH := hasBot   ? (horizY + barH + 10) : (newCY + 492)
    }

    ; Shift every child control inside Pages 1-19 to the new center coordinates
    dx := newCX - CX
    dy := newCY - CY
    if (dx != 0 || dy != 0) {
        for hwnd, ctrl in MyGui {
            isFixed := (IsSet(BtnToggleVMUnfreeze) && hwnd = BtnToggleVMUnfreeze.Hwnd)
            for b in NavBtns {
                if (b.Hwnd = hwnd)
                    isFixed := true
            }
            if (!isFixed) {
                ctrl.GetPos(&ctrlX, &ctrlY)
                ctrl.Move(ctrlX + dx, ctrlY + dy)
            }
        }
        CX := newCX
        CY := newCY
    }

    ; Keep the compact VM Unfreeze toggle button centered at the bottom
    winH += 32
    if IsSet(BtnToggleVMUnfreeze) {
        togW   := 165
        startX := (winW - togW) // 2
        btnY   := winH - 30
        BtnToggleVMUnfreeze.Move(startX, btnY, togW, 24)
    }

    if (resizeGui)
        MyGui.Show("w" winW " h" winH)
}



; ==============================================================================
; PART 5 / 30: PAGE 1 - APP & WEBSITE BLOCKER UI
; ==============================================================================
MainTabs.UseTab(1)

; --- Left Side: Program (.exe) Blocker ---
MyGui.Add("GroupBox", "x" CX " y" CY " w270 h415", "Program (.exe) Blocker")
global ChkBlockApps := MyGui.Add("Checkbox", "x" CX+14 " y" CY+25, "Enable App Blocker")
ChkBlockApps.OnEvent("Click", SaveBlockerSettings)

global EdtAppInput := MyGui.Add("Edit", "x" CX+14 " y" CY+54 " w175 h24", "chrome.exe")
BtnAddApp := MyGui.Add("Button", "x" CX+195 " y" CY+53 " w62 h26", "Add")
BtnAddApp.OnEvent("Click", AddBlockedApp)

global DdlAppPresets := MyGui.Add("DropDownList", "x" CX+14 " y" CY+86 " w243 Choose1", [
    "Quick Add Single App...",
    "chrome.exe", "msedge.exe", "firefox.exe", "brave.exe", "opera.exe",
    "discord.exe", "cmd.exe", "powershell.exe", "taskmgr.exe", "regedit.exe"
])
DdlAppPresets.OnEvent("Change", PickAppPreset)

BtnPresetBrowsers := MyGui.Add("Button", "x" CX+14 " y" CY+118 " w118 h26", "+ All Browsers")
BtnPresetTools    := MyGui.Add("Button", "x" CX+139 " y" CY+118 " w118 h26", "+ System Tools")
BtnPresetBrowsers.OnEvent("Click", (*) => AddAppGroup(["chrome.exe", "msedge.exe", "firefox.exe", "brave.exe", "opera.exe"]))
BtnPresetTools.OnEvent("Click", (*) => AddAppGroup(["cmd.exe", "powershell.exe", "taskmgr.exe", "regedit.exe"]))

global LbBlockedApps := MyGui.Add("ListBox", "x" CX+14 " y" CY+152 " w243 h215", [])
BtnRemApp  := MyGui.Add("Button", "x" CX+14 " y" CY+376 " w118 h28", "Remove")
BtnClrApps := MyGui.Add("Button", "x" CX+139 " y" CY+376 " w118 h28", "Clear All")
BtnRemApp.OnEvent("Click", RemoveSelectedApp)
BtnClrApps.OnEvent("Click", ClearAllBlockedApps)

; --- Right Side: Website Blocker ---
MyGui.Add("GroupBox", "x" CX+280 " y" CY " w275 h415", "Website Blocker (Hosts)")
global ChkBlockSites := MyGui.Add("Checkbox", "x" CX+294 " y" CY+25, "Enable Website Blocker")
ChkBlockSites.OnEvent("Click", SaveBlockerSettings)

global EdtSiteInput := MyGui.Add("Edit", "x" CX+294 " y" CY+54 " w180 h24", "youtube.com")
BtnAddSite := MyGui.Add("Button", "x" CX+480 " y" CY+53 " w62 h26", "Add")
BtnAddSite.OnEvent("Click", AddBlockedSite)

global DdlSitePresets := MyGui.Add("DropDownList", "x" CX+294 " y" CY+86 " w248 Choose1", [
    "Quick Add Single Website...",
    "youtube.com", "tiktok.com", "instagram.com", "discord.com",
    "reddit.com", "roblox.com", "poki.com"
])
DdlSitePresets.OnEvent("Change", PickSitePreset)

BtnPresetSocial := MyGui.Add("Button", "x" CX+294 " y" CY+118 " w120 h26", "+ Social Media")
BtnPresetGames  := MyGui.Add("Button", "x" CX+422 " y" CY+118 " w120 h26", "+ Game Sites")
BtnPresetSocial.OnEvent("Click", (*) => AddSiteGroup(["youtube.com", "tiktok.com", "instagram.com", "discord.com", "reddit.com"]))
BtnPresetGames.OnEvent("Click", (*) => AddSiteGroup(["roblox.com", "poki.com"]))

global LbBlockedSites := MyGui.Add("ListBox", "x" CX+294 " y" CY+152 " w248 h215", [])
BtnRemSite  := MyGui.Add("Button", "x" CX+294 " y" CY+376 " w120 h28", "Remove")
BtnClrSites := MyGui.Add("Button", "x" CX+422 " y" CY+376 " w120 h28", "Clear All")
BtnRemSite.OnEvent("Click", RemoveSelectedSite)
BtnClrSites.OnEvent("Click", ClearAllBlockedSites)

; --- Bottom Apply Button ---
BtnApplyBlocker := MyGui.Add("Button", "x" CX " y" CY+428 " w555 h36", "Apply App && Website Blocker to VM")
BtnApplyBlocker.OnEvent("Click", SaveBlockerSettings)
; ==============================================================================
; PART 6 / 30: PAGE 2 - HOST <-> VIRTUALBOX LIVE CHAT UI
; ==============================================================================
MainTabs.UseTab(2)

; --- 1. VM Window Remote Controls ---
MyGui.Add("GroupBox", "x" CX " y" CY " w555 h70", "1. VirtualBox Chat Window Remote Control")
BtnOpenVM := MyGui.Add("Button", "x" CX+15 " y" CY+22 " w175 h36", "💬 Open Chat in VM")
BtnHideVM := MyGui.Add("Button", "x" CX+200 " y" CY+22 " w125 h36", "Hide VM Chat")
BtnRingVM := MyGui.Add("Button", "x" CX+335 " y" CY+22 " w105 h36", "🔔 Buzz VM")
global ChkChatAutoPop := MyGui.Add("Checkbox", "x" CX+450 " y" CY+31 " Checked", "Auto-Open")

BtnOpenVM.OnEvent("Click", (*) => SendChatCmd("OPEN"))
BtnHideVM.OnEvent("Click", (*) => SendChatCmd("HIDE"))
BtnRingVM.OnEvent("Click", (*) => SendChatCmd("BUZZ"))

; --- 2. Chat Display & Log Tools ---
MyGui.Add("GroupBox", "x" CX " y" CY+80 " w555 h250", "2. Live Conversation (Host <-> VM)")
global ChatBox := MyGui.Add("Edit", "x" CX+15 " y" CY+102 " w525 h182 ReadOnly", "--- Ready to Chat with VM ---`r`n")

BtnClearChatLog := MyGui.Add("Button", "x" CX+15 " y" CY+292 " w110 h26", "Clear Chat")
BtnSaveChatLog  := MyGui.Add("Button", "x" CX+135 " y" CY+292 " w110 h26", "Save Log")
global ChkChatSound := MyGui.Add("Checkbox", "x" CX+260 " y" CY+297 " Checked", "Sound on Reply")

MyGui.Add("Text", "x" CX+395 " y" CY+297, "Font:")
global DdlChatFont := MyGui.Add("DropDownList", "x" CX+435 " y" CY+293 " w105 Choose2", ["9pt", "10pt", "12pt", "14pt"])
DdlChatFont.OnEvent("Change", ChangeHostFont)

BtnClearChatLog.OnEvent("Click", ClearChatHistory)
BtnSaveChatLog.OnEvent("Click", SaveChatHistory)

; --- 3. Quick Replies & Message Input ---
MyGui.Add("GroupBox", "x" CX " y" CY+340 " w555 h130", "3. Send Message to VM")
global DdlChatQuick := MyGui.Add("DropDownList", "x" CX+15 " y" CY+362 " w415 Choose1", [
    "Quick Replies...",
    "Hello! Can you see this chat?",
    "Please wait a moment while I check...",
    "What are you trying to do right now?",
    "Please stop clicking and wait for instructions.",
    "You have 5 minutes remaining.",
    "All done! You can continue now."
])
BtnSendQuick := MyGui.Add("Button", "x" CX+438 " y" CY+361 " w102 h25", "Send Quick")
BtnSendQuick.OnEvent("Click", SendQuickReply)

global EdtChatMsg := MyGui.Add("Edit", "x" CX+15 " y" CY+394 " w415 h64")
BtnSendChat := MyGui.Add("Button", "x" CX+438 " y" CY+394 " w102 h64", "Send")
BtnSendChat.OnEvent("Click", SendHostMessage)
; ==============================================================================
; PART 7 / 30: PAGE 3 - LIVE CLIPBOARD VIEWER & BLOCKER UI
; ==============================================================================
MainTabs.UseTab(3)

; --- 1. Block / Replace Options ---
MyGui.Add("GroupBox", "x" CX " y" CY " w555 h190", "1. VM Clipboard Protection && Replacement Options")

global ChkClipProtect := MyGui.Add("Checkbox", "x" CX+15 " y" CY+26, "Enable Clipboard Blocker / Replacer in VM")
ChkClipProtect.OnEvent("Click", (*) => SyncClipSettings())

global ChkOnlyNotepad := MyGui.Add("Checkbox", "x" CX+15 " y" CY+52, "Only Block/Replace When Copying Inside Notepad")
ChkOnlyNotepad.OnEvent("Click", (*) => SyncClipSettings())

MyGui.Add("Text", "x" CX+15 " y" CY+84, "Action on Copy:")
global DdlClipMode := MyGui.Add("DropDownList", "x" CX+115 " y" CY+80 " w425 Choose1", [
    "Clear Clipboard (Make Empty / Cannot Paste)",
    "Replace with Custom Text Below",
    "Reverse Copied Text Backwards (e.g. olleH)",
    "Scramble Copied Text into Random Symbols",
    "Replace with Fake Windows Clipboard Error"
])
DdlClipMode.OnEvent("Change", (*) => SyncClipSettings())

MyGui.Add("Text", "x" CX+15 " y" CY+118, "Custom Text:")
global EdtReplaceText := MyGui.Add("Edit", "x" CX+115 " y" CY+115 " w425 h24", "Copying text is disabled on this computer!")
EdtReplaceText.OnEvent("Change", (*) => SyncClipSettings())

BtnPushClip := MyGui.Add("Button", "x" CX+15 " y" CY+150 " w255 h30", "Push Custom Text to VM Clipboard")
BtnPushClip.OnEvent("Click", (*) => SyncClipSettings("push_custom"))

BtnWipeVMClip := MyGui.Add("Button", "x" CX+285 " y" CY+150 " w255 h30", "Wipe VM Clipboard Now")
BtnWipeVMClip.OnEvent("Click", (*) => SyncClipSettings("wipe_now"))

; --- 2. Live Viewer of Copied Text in VM ---
MyGui.Add("GroupBox", "x" CX " y" CY+202 " w555 h268", "2. Live View: Text Copied Inside VM")

global EdtLiveClip := MyGui.Add("Edit", "x" CX+15 " y" CY+226 " w525 h195 ReadOnly", "Waiting for text to be copied in VM...`r`n")

BtnCopyToHost := MyGui.Add("Button", "x" CX+15 " y" CY+430 " w160 h28", "Copy Latest to Host")
BtnClearClipLog := MyGui.Add("Button", "x" CX+185 " y" CY+430 " w160 h28", "Clear Viewer Log")
global ChkBeepOnCopy := MyGui.Add("Checkbox", "x" CX+365 " y" CY+435 " Checked", "Beep on Copy")

BtnCopyToHost.OnEvent("Click", CopyLatestToHost)
BtnClearClipLog.OnEvent("Click", ClearViewerLog)
; ==============================================================================
; PART 8 / 30: PAGE 4 - COMMAND PROMPT (CMD) TROLL & INTERCEPTOR UI
; ==============================================================================
MainTabs.UseTab(4)

; --- 1. CMD Interception & Trigger Rules ---
MyGui.Add("GroupBox", "x" CX " y" CY " w555 h150", "1. CMD Fake-Virus Speech Interceptor")

global ChkCmdActive := MyGui.Add("Checkbox", "x" CX+15 " y" CY+26 " Checked", "Enable CMD Typing Interceptor in VM")
ChkCmdActive.OnEvent("Click", (*) => SyncCmdSettings())

global ChkOnlyAfterTree := MyGui.Add("Checkbox", "x" CX+15 " y" CY+52 " Checked", "Only Activate After Scammer Runs 'tree' (or 'dir /s')")
ChkOnlyAfterTree.OnEvent("Click", (*) => SyncCmdSettings())

MyGui.Add("Text", "x" CX+15 " y" CY+84, "Replace Mode:")
global DdlCmdMode := MyGui.Add("DropDownList", "x" CX+115 " y" CY+80 " w425 Choose1", [
    "Swap Line on Enter (Wipe Their Text -> Print Your Message)",
    "Live Overwrite (Replace Every Letter as They Type)",
    "Mocking SpongeBob Case (yOuR cOmPuTeR hAs A vIrUs)",
    "Block Typing Completely After 'tree' Command"
])
DdlCmdMode.OnEvent("Change", (*) => SyncCmdSettings())

BtnResetTrigger := MyGui.Add("Button", "x" CX+15 " y" CY+114 " w255 h28", "Re-Arm 'tree' Trigger Now")
BtnResetTrigger.OnEvent("Click", (*) => SyncCmdSettings("rearm"))

BtnClearCmdScreen := MyGui.Add("Button", "x" CX+285 " y" CY+114 " w255 h28", "Send 'cls' (Clear VM CMD)")
BtnClearCmdScreen.OnEvent("Click", (*) => SyncCmdSettings("clear_cmd"))

; --- 2. Custom Replacement Message ---
MyGui.Add("GroupBox", "x" CX " y" CY+160 " w555 h122", "2. Your Custom Message (Shown Instead of Their Fake Warning)")

global DdlCmdPresets := MyGui.Add("DropDownList", "x" CX+15 " y" CY+184 " w525 Choose1", [
    "Select a Preset Troll Output...",
    "echo [WINDOWS DEFENDER]: 0 Viruses Found. Nice try scammer!",
    "echo ERROR 404: Fake virus script not found. Please hang up.",
    "echo SYSTEM ALERT: Remote scammer detected on this virtual machine!",
    "echo Scanning C:\Users\Scammer... 100% Clown Detected.",
    "color 0A && echo ACCESS DENIED: Nice tree command buddy!"
])
DdlCmdPresets.OnEvent("Change", PickCmdPreset)

MyGui.Add("Text", "x" CX+15 " y" CY+220, "Custom Text:")
global EdtCmdReply := MyGui.Add("Edit", "x" CX+100 " y" CY+217 " w440 h24", "echo [SECURITY]: 0 Viruses Found. Nice try scammer!")
EdtCmdReply.OnEvent("Change", (*) => SyncCmdSettings())

BtnInjectNow := MyGui.Add("Button", "x" CX+15 " y" CY+248 " w525 h26", "Type Custom Message into VM CMD Right Now")
BtnInjectNow.OnEvent("Click", (*) => SyncCmdSettings("inject_now"))

; --- 3. Live Log of CMD Activity ---
MyGui.Add("GroupBox", "x" CX " y" CY+292 " w555 h178", "3. Live Log: What the Scammer Typed in CMD")

global EdtCmdLog := MyGui.Add("Edit", "x" CX+15 " y" CY+315 " w525 h115 ReadOnly", "Waiting for CMD activity in VM...`r`n")

BtnClearCmdLog := MyGui.Add("Button", "x" CX+15 " y" CY+436 " w150 h26", "Clear Log")
BtnClearCmdLog.OnEvent("Click", ClearCmdLog)

; ==============================================================================
; PART 9 / 30: PAGE 5 - VM FILE PROTECTION UI
; ==============================================================================
MainTabs.UseTab(5)

MyGui.Add("GroupBox", "x" CX " y" CY " w555 h235", "Protected Actions in VM (Prompts Password)")

global ChkMaster := MyGui.Add("Checkbox", "x" CX+20 " y" CY+30 " Checked", "Enable Master Protection")
ChkMaster.OnEvent("Click", SaveProtectionSettings)

global ChkCopyCut := MyGui.Add("Checkbox", "x" CX+38 " y" CY+62 " Checked", "Protect Copy && Cut (Ctrl+C / Ctrl+X / Right-Click)")
ChkCopyCut.OnEvent("Click", SaveProtectionSettings)

global ChkRename := MyGui.Add("Checkbox", "x" CX+38 " y" CY+92 " Checked", "Protect Rename (F2 / Slow-Click / Right-Click)")
ChkRename.OnEvent("Click", SaveProtectionSettings)

global ChkDelete := MyGui.Add("Checkbox", "x" CX+38 " y" CY+122 " Checked", "Protect Delete (Del / Shift+Del / Right-Click)")
ChkDelete.OnEvent("Click", SaveProtectionSettings)

global ChkRecycleBin := MyGui.Add("Checkbox", "x" CX+38 " y" CY+152 " Checked", "Protect Empty Recycle Bin (Right-Click)")
ChkRecycleBin.OnEvent("Click", SaveProtectionSettings)

global ChkClassicMenu := MyGui.Add("Checkbox", "x" CX+20 " y" CY+190 " Checked", "Use Classic Windows 10 Right-Click Menu in VM")
ChkClassicMenu.OnEvent("Click", SaveProtectionSettings)

MyGui.Add("GroupBox", "x" CX " y" CY+250 " w555 h115", "Password && Unlock Timer")

global ChkAskPin := MyGui.Add("Checkbox", "x" CX+20 " y" CY+274 " Checked", "Ask Password / PIN Pop-Up (Uncheck = Block Silently)")
ChkAskPin.OnEvent("Click", SaveProtectionSettings)

MyGui.Add("Text", "x" CX+20 " y" CY+304, "Admin Password / PIN:")
global EdtPin := MyGui.Add("Edit", "x" CX+165 " y" CY+301 " w130 Password", "1234")
EdtPin.OnEvent("Change", SaveProtectionSettings)

global ChkShowPin := MyGui.Add("Checkbox", "x" CX+310 " y" CY+304, "Show")
ChkShowPin.OnEvent("Click", TogglePinVisibility)

MyGui.Add("Text", "x" CX+20 " y" CY+334, "Unlock Duration (sec):")
global EdtDuration := MyGui.Add("Edit", "x" CX+165 " y" CY+331 " w130 Number", "60")
EdtDuration.OnEvent("Change", SaveProtectionSettings)

BtnApplyProtect := MyGui.Add("Button", "x" CX " y" CY+378 " w270 h40", "Apply Settings to VM")
BtnApplyProtect.OnEvent("Click", SaveProtectionSettings)

BtnRelock := MyGui.Add("Button", "x" CX+285 " y" CY+378 " w270 h40", "Force Re-Lock VM Now")
BtnRelock.OnEvent("Click", ForceRelockVM)

; ==============================================================================
; PART 10 / 30: PAGE 6 - MULTI-MEDIA VM PING-PONG UI
; ==============================================================================
MainTabs.UseTab(6)

; --- Section 1: Add Media ---
MyGui.Add("GroupBox", "x" CX " y" CY " w555 h65", "1. Add Images or Videos to VM Screen")
BtnAddMedia := MyGui.Add("Button", "x" CX+15 " y" CY+22 " w165 h32", "+ Add Image / Video...")
BtnAddMedia.OnEvent("Click", AddMediaFiles)

BtnClearAllMedia := MyGui.Add("Button", "x" CX+190 " y" CY+22 " w135 h32", "Clear All Media")
BtnClearAllMedia.OnEvent("Click", ClearAllMedia)

MyGui.SetFont("s9 Bold", "Segoe UI")
global TxtGlobalStatus := MyGui.Add("Text", "x" CX+340 " y" CY+29 " w200 c00AA00 Right", "ACTIVE ITEMS: 0")
MyGui.SetFont("s9 Norm", "Segoe UI")

; --- Section 2: Active Media List ---
MyGui.Add("GroupBox", "x" CX " y" CY+74 " w555 h185", "2. Active Items on VM (Select an item to customize)")
global LvItems := MyGui.Add("ListView", "x" CX+15 " y" CY+96 " w525 h120 -Multi Grid", ["ID", "File Name", "Type", "State", "Mode", "Speed", "Size"])
LvItems.ModifyCol(1, 35)
LvItems.ModifyCol(2, 205)
LvItems.ModifyCol(3, 55)
LvItems.ModifyCol(4, 65)
LvItems.ModifyCol(5, 65)
LvItems.ModifyCol(6, 48)
LvItems.ModifyCol(7, 48)
LvItems.OnEvent("ItemSelect", OnListSelect)

BtnPauseSel := MyGui.Add("Button", "x" CX+15 " y" CY+222 " w125 h28", "Pause / Resume")
BtnPauseSel.OnEvent("Click", ToggleSelectedPause)

BtnRemoveSel := MyGui.Add("Button", "x" CX+148 " y" CY+222 " w125 h28", "Remove Selected")
BtnRemoveSel.OnEvent("Click", RemoveSelectedItem)

BtnPauseAll := MyGui.Add("Button", "x" CX+281 " y" CY+222 " w125 h28", "Pause / Play All")
BtnPauseAll.OnEvent("Click", ToggleAllPause)

BtnRandomAll := MyGui.Add("Button", "x" CX+414 " y" CY+222 " w125 h28", "Randomize All")
BtnRandomAll.OnEvent("Click", (*) => SyncAllToVM("randomize_all"))

; --- Section 3: Per-Item Properties & Effects ---
MyGui.Add("GroupBox", "x" CX " y" CY+268 " w555 h202", "3. Selected Item Settings && Visual Effects")

MyGui.Add("Text", "x" CX+15 " y" CY+295, "Movement:")
global DdlMediaMode := MyGui.Add("DropDownList", "x" CX+85 " y" CY+291 " w160 Choose1", ["Diagonal (Ping-Pong)", "Left & Right Only", "Up & Down Only", "DVD Corner Hunt", "Random Teleport", "Static / Stationary"])
DdlMediaMode.OnEvent("Change", UpdateSelectedFromControls)

MyGui.Add("Text", "x" CX+265 " y" CY+295, "Speed:")
global TxtMediaSpeed := MyGui.Add("Text", "x" CX+310 " y" CY+295 " w25", "6")
global SldMediaSpeed := MyGui.Add("Slider", "x" CX+338 " y" CY+292 " w200 Range0-60 ToolTip", 6)
SldMediaSpeed.OnEvent("Change", UpdateSelectedFromControls)

MyGui.Add("Text", "x" CX+15 " y" CY+332, "Width (px):")
global TxtMediaSize := MyGui.Add("Text", "x" CX+85 " y" CY+332 " w30", "180")
global SldMediaSize := MyGui.Add("Slider", "x" CX+120 " y" CY+329 " w135 Range50-600 ToolTip", 180)
SldMediaSize.OnEvent("Change", UpdateSelectedFromControls)

MyGui.Add("Text", "x" CX+265 " y" CY+332, "Opacity:")
global TxtMediaAlpha := MyGui.Add("Text", "x" CX+315 " y" CY+332 " w35", "100%")
global SldMediaAlpha := MyGui.Add("Slider", "x" CX+355 " y" CY+329 " w183 Range20-100 ToolTip", 100)
SldMediaAlpha.OnEvent("Change", UpdateSelectedFromControls)

global ChkMediaMute := MyGui.Add("Checkbox", "x" CX+15 " y" CY+374 " w130 Checked", "Mute Video Audio")
ChkMediaMute.OnEvent("Click", UpdateSelectedFromControls)

global ChkClickThrough := MyGui.Add("Checkbox", "x" CX+160 " y" CY+374 " w160 Checked", "Click-Through (Ghost)")
ChkClickThrough.OnEvent("Click", UpdateSelectedFromControls)

global ChkMediaTop := MyGui.Add("Checkbox", "x" CX+335 " y" CY+374 " w150 Checked", "Always On Top")
ChkMediaTop.OnEvent("Click", UpdateSelectedFromControls)

global ChkWobble := MyGui.Add("Checkbox", "x" CX+15 " y" CY+406 " w155", "Sine-Wave Wobble")
ChkWobble.OnEvent("Click", UpdateSelectedFromControls)

global ChkChaosSpeed := MyGui.Add("Checkbox", "x" CX+180 " y" CY+406 " w175", "Random Speed on Bounce")
ChkChaosSpeed.OnEvent("Click", UpdateSelectedFromControls)

BtnCloneMedia := MyGui.Add("Button", "x" CX+375 " y" CY+402 " w165 h28", "Duplicate Selected")
BtnCloneMedia.OnEvent("Click", DuplicateSelectedItem)
; ==============================================================================
; PART 11 / 30: PAGE 7 - VM INPUT LOCK, BROWSER RESTRICTIONS & LOG VIEWER UI
; ==============================================================================
MainTabs.UseTab(7)

; --- Top Section: VM Keyboard & Mouse Block Control ---
MyGui.Add("GroupBox", "x" CX " y" CY " w555 h240", "VM Keyboard && Mouse Block Control")

MyGui.SetFont("s12 Bold", "Segoe UI")
global TxtLockStatus := MyGui.Add("Text", "x" CX+20 " y" CY+35 " w515 c00AA00", "STATUS: VM INPUT UNLOCKED")
MyGui.SetFont("s9 Norm", "Segoe UI")

global BtnTabLockToggle := MyGui.Add("Button", "x" CX+20 " y" CY+78 " w240 h44", "Block VM Input Now")
BtnTabLockToggle.OnEvent("Click", ToggleInputLock)

MyGui.Add("Text", "x" CX+20 " y" CY+145, "Timed Lock (Auto-Unlock):")
global DdlLockTimer := MyGui.Add("DropDownList", "x" CX+180 " y" CY+141 " w155 Choose1", ["Manual Unlock", "5 Seconds", "10 Seconds", "30 Seconds", "60 Seconds"])
BtnTimedLock := MyGui.Add("Button", "x" CX+345 " y" CY+140 " w190 h28", "Start Timed Lock")
BtnTimedLock.OnEvent("Click", StartTimedInputLock)

MyGui.Add("Text", "x" CX+20 " y" CY+195 " c666666", "Global Hotkey: Ctrl + Alt + L  |  Sync Folder: " SharedDir)

global BtnQuickLock := MyGui.Add("Button", "x" CX " y" CY+252 " w555 h42", "LOCK VM INPUT (OFF)")
BtnQuickLock.OnEvent("Click", ToggleInputLock)

; --- Bottom Section: Browser Downloads & Inspect Mode (command.txt Bridge) ---
MyGui.Add("GroupBox", "x" CX " y" CY+304 " w555 h172", "Browser Restrictions (Downloads && Inspect Mode)")

MyGui.Add("Text", "x" CX+15 " y" CY+328, "Command Folder:")
global EditBrowserFolder := MyGui.Add("Edit", "x" CX+118 " y" CY+325 " w345 h24", "")
BtnBrowseBrowser := MyGui.Add("Button", "x" CX+470 " y" CY+324 " w70 h26", "Browse")
BtnBrowseBrowser.OnEvent("Click", BrowseBrowserFolder)

; Left Sub-Group: File Downloads
MyGui.Add("GroupBox", "x" CX+15 " y" CY+358 " w258 h68", "File Downloads (AnyDesk / Payloads)")
global BtnBlockDL := MyGui.Add("Button", "x" CX+25 " y" CY+382 " w115 h34", "Disable Downloads")
global BtnAllowDL := MyGui.Add("Button", "x" CX+148 " y" CY+382 " w115 h34", "Enable Downloads")

; Right Sub-Group: Inspect Mode / DevTools
MyGui.Add("GroupBox", "x" CX+282 " y" CY+358 " w258 h68", "Inspect Mode / DevTools (F12)")
global BtnBlockDev := MyGui.Add("Button", "x" CX+292 " y" CY+382 " w115 h34", "Disable Inspection")
global BtnAllowDev := MyGui.Add("Button", "x" CX+415 " y" CY+382 " w115 h34", "Enable Inspection")

global BrowserCmdStatus := MyGui.Add("Text", "x" CX+15 " y" CY+438 " w380 Center cGray", "Status: Ready")
BtnCloseBrowsers := MyGui.Add("Button", "x" CX+405 " y" CY+433 " w135 h28", "Close All Browsers")

BtnBlockDL.OnEvent("Click", (*) => SendBrowserCommand("BLOCK_DL"))
BtnAllowDL.OnEvent("Click", (*) => SendBrowserCommand("ALLOW_DL"))
BtnBlockDev.OnEvent("Click", (*) => SendBrowserCommand("BLOCK_DEV"))
BtnAllowDev.OnEvent("Click", (*) => SendBrowserCommand("ALLOW_DEV"))
BtnCloseBrowsers.OnEvent("Click", (*) => SendBrowserCommand("CLOSE_BROWSERS"))

; ==============================================================================
; LOG VIEWER POPUP FUNCTIONS
; ==============================================================================
global LogViewerGui    := ""
global LogViewerBox    := ""
global LogLastSize     := -1
global KeylogActive    := false
global BtnToggleKeylog := ""

OpenLogViewer(*) {
    global ConfigFile, LogViewerGui, LogViewerBox, LogLastSize, KeylogActive, BtnToggleKeylog

    if IsObject(LogViewerGui) {
        try {
            LogViewerGui.Show()
            return
        }
    }

    LogLastSize := -1
    KeylogActive := (IniRead(ConfigFile, "Keylogger", "Active", "0") = "1")

    LogViewerGui := Gui("+Resize +AlwaysOnTop", "Log History Viewer")
    LogViewerGui.SetFont("s10", "Segoe UI")

    LogViewerBox := LogViewerGui.Add("Edit", "w430 h300 ReadOnly Multi vLogHistory")

    clearBtn := LogViewerGui.Add("Button", "x+8 yp w95", "Clear")
    clearBtn.OnEvent("Click", ClearLogViewerFile)

    LogViewerGui.OnEvent("Close", CloseLogViewer)
    LogViewerGui.Show("x100 y100")

    CheckLogViewerUpdates()
    SetTimer(CheckLogViewerUpdates, 1000)
}

ToggleKeyloggerState(*) {
    global ConfigFile, KeylogActive, BtnToggleKeylog
    KeylogActive := !KeylogActive
    try IniWrite(KeylogActive ? "1" : "0", ConfigFile, "Keylogger", "Active")
    if IsObject(BtnToggleKeylog)
        BtnToggleKeylog.Text := KeylogActive ? "⏹ Stop Log" : "▶ Start Log"
}

CloseLogViewer(*) {
    global LogViewerGui, LogViewerBox, BtnToggleKeylog
    SetTimer(CheckLogViewerUpdates, 0)
    if IsObject(LogViewerGui) {
        LogViewerGui.Destroy()
        LogViewerGui := ""
        LogViewerBox := ""
        BtnToggleKeylog := ""
    }
}

CheckLogViewerUpdates() {
    global SharedDir, LogViewerBox, LogLastSize
    if !IsObject(LogViewerBox)
        return

    logPath := SharedDir "\keylog.txt"
    if !FileExist(logPath) {
        LogViewerBox.Value := ""
        LogLastSize := -1
        return
    }

    currentSize := FileGetSize(logPath)
    if (currentSize != LogLastSize) {
        try {
            LogViewerBox.Value := FileRead(logPath, "UTF-8")
            LogLastSize := currentSize
            SendMessage(0x0115, 7, 0, LogViewerBox.Hwnd)
        }
    }
}

ClearLogViewerFile(*) {
    global SharedDir
    logPath := SharedDir "\keylog.txt"
    try {
        FileOpen(logPath, "w", "UTF-8").Close()
        CheckLogViewerUpdates()
    } catch as err {
        MsgBox("Could not clear file:`n" err.Message)
    }
}

; ==============================================================================
; PART 12 / 30: PAGE 8 - VM STEALTH CURSOR MARKER UI
; ==============================================================================
MainTabs.UseTab(8)

MyGui.Add("GroupBox", "x" CX " y" CY " w555 h265", "VM Stealth Cursor Marker (Hidden from Remote Access)")

MyGui.SetFont("s11 Bold", "Segoe UI")
global TxtMarkerStatus := MyGui.Add("Text", "x" CX+20 " y" CY+34 " w515 cDD0000", "STATUS: MARKER OFF")
MyGui.SetFont("s9 Norm", "Segoe UI")

global BtnToggleMarker := MyGui.Add("Button", "x" CX+20 " y" CY+72 " w220 h42", "Turn Marker ON")
BtnToggleMarker.OnEvent("Click", ToggleMarker)

global ChkMarkerOnlyMove := MyGui.Add("Checkbox", "x" CX+265 " y" CY+84, "Auto-Hide When Idle (1.5s)")
ChkMarkerOnlyMove.OnEvent("Click", (*) => SyncMarkerSettings())

MyGui.Add("Text", "x" CX+20 " y" CY+136, "Marker Style:")
global DdlMarkerStyle := MyGui.Add("DropDownList", "x" CX+115 " y" CY+132 " w420 Choose1", [
    "1 - Red Target Box + Crosshair",
    "2 - Neon Green Hollow Frame",
    "3 - Bright Yellow Hollow Frame",
    "4 - Solid Red Center Dot"
])
DdlMarkerStyle.OnEvent("Change", (*) => SyncMarkerSettings())

MyGui.Add("Text", "x" CX+20 " y" CY+178, "Marker Size:")
global TxtMarkerSize := MyGui.Add("Text", "x" CX+115 " y" CY+178 " w45", "56px")
global SldMarkerSize := MyGui.Add("Slider", "x" CX+165 " y" CY+175 " w370 Range24-120 ToolTip", 56)
SldMarkerSize.OnEvent("Change", (*) => (TxtMarkerSize.Text := SldMarkerSize.Value "px", SyncMarkerSettings()))

MyGui.Add("Text", "x" CX+20 " y" CY+224 " c666666", "Global Host Hotkey: Ctrl + Alt + M  |  Sync: " ConfigFile)
; ==============================================================================
; PART 13 / 30: PAGE 9 - MP3 REMOTE PLAYER & VM TTS UI
; ==============================================================================
MainTabs.UseTab(9)

; --- Section 1: MP3 / Audio Player ---
MyGui.Add("GroupBox", "x" CX " y" CY " w555 h112", "1. VM MP3 / Audio Player")

global EdtMp3File := MyGui.Add("Edit", "x" CX+15 " y" CY+26 " w425 h24 ReadOnly", "No audio file selected...")
BtnBrowseMp3 := MyGui.Add("Button", "x" CX+448 " y" CY+25 " w92 h26", "Load MP3")

BtnPlayMp3  := MyGui.Add("Button", "x" CX+15 " y" CY+62 " w85 h32", "▶ Play")
BtnPauseMp3 := MyGui.Add("Button", "x" CX+108 " y" CY+62 " w85 h32", "⏸ Pause")
BtnStopMp3  := MyGui.Add("Button", "x" CX+201 " y" CY+62 " w85 h32", "⏹ Stop")

MyGui.Add("Text", "x" CX+305 " y" CY+70 " w35", "Vol:")
global SldMp3Vol := MyGui.Add("Slider", "x" CX+340 " y" CY+66 " w200 Range0-100 TickInterval20 ToolTip", 80)

BtnBrowseMp3.OnEvent("Click", LoadMp3)
BtnPlayMp3.OnEvent("Click", (*) => SendMp3Cmd("PLAY"))
BtnPauseMp3.OnEvent("Click", (*) => SendMp3Cmd("PAUSE"))
BtnStopMp3.OnEvent("Click", (*) => SendMp3Cmd("STOP"))
SldMp3Vol.OnEvent("Change", (*) => SendMp3Cmd("VOL"))

; --- Section 2: VM Text-to-Speech (TTS) ---
MyGui.Add("GroupBox", "x" CX " y" CY+124 " w555 h310", "2. VM Text-to-Speech (TTS)")

global EdtTtsText := MyGui.Add("Edit", "x" CX+15 " y" CY+150 " w525 r4", "Hello from the host! This voice is playing inside VirtualBox.")

MyGui.Add("Text", "x" CX+15 " y" CY+235 " w55", "Pitch:")
global SldTtsPitch := MyGui.Add("Slider", "x" CX+75 " y" CY+232 " w410 Range-10-10 TickInterval2 ToolTip", 0)
global TxtTtsPitch := MyGui.Add("Text", "x" CX+490 " y" CY+235 " w50 Right", "0")

MyGui.Add("Text", "x" CX+15 " y" CY+270 " w55", "Speed:")
global SldTtsSpeed := MyGui.Add("Slider", "x" CX+75 " y" CY+267 " w410 Range-10-10 TickInterval2 ToolTip", 0)
global TxtTtsSpeed := MyGui.Add("Text", "x" CX+490 " y" CY+270 " w50 Right", "0")

MyGui.Add("Text", "x" CX+15 " y" CY+305 " w55", "Volume:")
global SldTtsVol := MyGui.Add("Slider", "x" CX+75 " y" CY+302 " w410 Range0-100 TickInterval10 ToolTip", 100)
global TxtTtsVol := MyGui.Add("Text", "x" CX+490 " y" CY+305 " w50 Right", "100%")

BtnSpeakTts := MyGui.Add("Button", "x" CX+15 " y" CY+348 " w170 h34", "🗣️ Speak in VM")
BtnStopTts  := MyGui.Add("Button", "x" CX+195 " y" CY+348 " w165 h34", "🔇 Stop TTS")
BtnResetTts := MyGui.Add("Button", "x" CX+370 " y" CY+348 " w170 h34", "↺ Reset Sliders")

SldTtsPitch.OnEvent("Change", UpdateTtsLabels)
SldTtsSpeed.OnEvent("Change", UpdateTtsLabels)
SldTtsVol.OnEvent("Change", UpdateTtsLabels)

BtnSpeakTts.OnEvent("Click", SendTtsToVm)
BtnStopTts.OnEvent("Click", StopTtsInVm)
BtnResetTts.OnEvent("Click", ResetTtsSliders)

; --- Bottom Status ---
global AudioStatusText := MyGui.Add("Text", "x" CX " y" CY+446 " w555 cBlue", "Ready.")

; ==============================================================================
; PART 14 / 30: PAGE 10 - PRANKS & CHAOS LAUNCHER UI
; ==============================================================================
MainTabs.UseTab(10)

MyGui.Add("GroupBox", "x" CX " y" CY " w555 h210", "VM Chaos && Pranks Controller")
MyGui.Add("Text", "x" CX+20 " y" CY+34 " w515", "Open the dedicated Dark-Mode Pranks & Chaos Suite (Screen Cracks, Gravity Mouse, Auto-Correct Gaslighter, Win 11 Update/BSOD overlays, and more).")

MyGui.SetFont("s10 Bold", "Segoe UI")
BtnOpenPrankSuite := MyGui.Add("Button", "x" CX+20 " y" CY+80 " w515 h52", "🎭 Open Chaos && Pranks Controller Window")
BtnOpenPrankSuite.OnEvent("Click", OpenPrankControllerGui)

BtnStopPrankSuite := MyGui.Add("Button", "x" CX+20 " y" CY+145 " w515 h42", "🛑 Stop && Clear All Pranks on VM")
BtnStopPrankSuite.OnEvent("Click", StopAllPranks)
MyGui.SetFont("s9 Norm", "Segoe UI")

; ==============================================================================
; PART 15 / 30: PAGE 11 - VIRTUALBOX UNICODE SCRAMBLER UI
; ==============================================================================
MainTabs.UseTab(11)

; --- 1. Master VM Toggle ---
MyGui.Add("GroupBox", "x" CX " y" CY " w555 h64", "1. VirtualBox Remote Scrambler Switch")
global BtnToggleScramble := MyGui.Add("Button", "x" CX+15 " y" CY+20 " w195 h34", "ENABLE VM SCRAMBLER")
BtnToggleScramble.OnEvent("Click", ToggleVmScrambler)

MyGui.SetFont("s10 Bold")
global TxtScrambleStatus := MyGui.Add("Text", "x" CX+222 " y" CY+28 " w320 h24 cRed", "VM STATUS: OFF (Normal Typing)")
MyGui.SetFont("s9 Norm")

; --- 2. Quick Presets ---
MyGui.Add("GroupBox", "x" CX " y" CY+70 " w555 h54", "2. Quick Presets")
MyGui.Add("Button", "x" CX+15 " y" CY+90 " w85 h26", "Select All").OnEvent("Click", (*) => SetAllChecks(1))
MyGui.Add("Button", "x" CX+106 " y" CY+90 " w85 h26", "Clear All").OnEvent("Click", (*) => SetAllChecks(0))
MyGui.Add("Button", "x" CX+197 " y" CY+90 " w115 h26", "Asia + Russia").OnEvent("Click", (*) => ApplyPreset(["Hindi", "Russian", "Chinese", "Japanese", "Korean"]))
MyGui.Add("Button", "x" CX+318 " y" CY+90 " w115 h26", "Cursed / Runes").OnEvent("Click", (*) => ApplyPreset(["Runes", "Symbols", "Zalgo", "Gothic"]))
MyGui.Add("Button", "x" CX+439 " y" CY+90 " w102 h26", "Ancient World").OnEvent("Click", (*) => ApplyPreset(["Greek", "Arabic", "Hebrew", "Runes"]))

; --- 3. 16 Character Sets ---
MyGui.Add("GroupBox", "x" CX " y" CY+130 " w555 h156", "3. Character Sets && Live Examples")
global ChkMap := Map()
ChkMap["Hindi"]    := MyGui.Add("Checkbox", "x" CX+15 " y" CY+150 " Checked", "Hindi (क, ख, ग, ॐ)")
ChkMap["Russian"]  := MyGui.Add("Checkbox", "x" CX+195 " y" CY+150 " Checked", "Russian (Д, Ж, З, Я)")
ChkMap["Chinese"]  := MyGui.Add("Checkbox", "x" CX+375 " y" CY+150 " Checked", "Chinese (龙, 爱, 鬼, 雷)")

ChkMap["Japanese"] := MyGui.Add("Checkbox", "x" CX+15 " y" CY+172 " Checked", "Japanese (ア, イ, ウ, 侍)")
ChkMap["Korean"]   := MyGui.Add("Checkbox", "x" CX+195 " y" CY+172, "Korean (한, 글, 가, 별)")
ChkMap["Greek"]    := MyGui.Add("Checkbox", "x" CX+375 " y" CY+172, "Greek (Ω, Σ, Ψ, Δ)")

ChkMap["Arabic"]   := MyGui.Add("Checkbox", "x" CX+15 " y" CY+194, "Arabic (ض, ص, غ, ۞)")
ChkMap["Thai"]     := MyGui.Add("Checkbox", "x" CX+195 " y" CY+194, "Thai (ก, ข, ฆ, ญ)")
ChkMap["Hebrew"]   := MyGui.Add("Checkbox", "x" CX+375 " y" CY+194, "Hebrew (א, ב, ש, ₪)")

ChkMap["Runes"]    := MyGui.Add("Checkbox", "x" CX+15 " y" CY+216 " Checked", "Ancient Runes (ᚠ, ᚢ, ᚦ)")
ChkMap["Symbols"]  := MyGui.Add("Checkbox", "x" CX+195 " y" CY+216 " Checked", "Weird Symbols (☠, ☢, 👁)")
ChkMap["Zalgo"]    := MyGui.Add("Checkbox", "x" CX+375 " y" CY+216 " Checked", "Cursed Glitch (H̷, Ω̴, ꙮ)")

ChkMap["Flipped"]  := MyGui.Add("Checkbox", "x" CX+15 " y" CY+238, "Upside Down (ɐ, ǝ, ɯ, ¿)")
ChkMap["Gothic"]   := MyGui.Add("Checkbox", "x" CX+195 " y" CY+238, "Dark Gothic (𝔄, 𝔅, ℭ, 𝔎)")
ChkMap["Bubbles"]  := MyGui.Add("Checkbox", "x" CX+375 " y" CY+238, "Bubbles (Ⓐ, Ⓑ, Ⓒ, ①)")

ChkMap["MathOps"]  := MyGui.Add("Checkbox", "x" CX+15 " y" CY+260, "Math Chaos (∑, ∆, ∞, ⊗)")

for _, ctrl in ChkMap
    ctrl.OnEvent("Click", (*) => (RebuildPool(), UpdatePreview(), SyncScrambleToVM()))

; --- 4. Scramble Rules & Options ---
MyGui.Add("GroupBox", "x" CX " y" CY+292 " w555 h84", "4. VM Scramble Targets && Behavior Options")

global ChkLetters := MyGui.Add("Checkbox", "x" CX+15 " y" CY+312 " Checked", "Letters (A-Z)")
global ChkNumbers := MyGui.Add("Checkbox", "x" CX+135 " y" CY+312 " Checked", "Numbers (0-9)")
global ChkPunct   := MyGui.Add("Checkbox", "x" CX+255 " y" CY+312, "Punctuation (!?.,)")
global ChkSpace   := MyGui.Add("Checkbox", "x" CX+390 " y" CY+312, "Randomize Spaces")

MyGui.Add("Text", "x" CX+15 " y" CY+342, "Chaos Chance (%):")
global SldChance := MyGui.Add("Slider", "x" CX+120 " y" CY+339 " w135 Range10-100 ToolTip", 100)
global TxtChance := MyGui.Add("Text", "x" CX+260 " y" CY+342 " w38", "100%")
SldChance.OnEvent("Change", (*) => (TxtChance.Text := SldChance.Value . "%", UpdatePreview(), SyncScrambleToVM()))

global ChkDouble := MyGui.Add("Checkbox", "x" CX+310 " y" CY+342, "Double Burst (2x)")
global ChkBeep   := MyGui.Add("Checkbox", "x" CX+455 " y" CY+342, "VM Beep")

for ctrl in [ChkLetters, ChkNumbers, ChkPunct, ChkSpace, ChkDouble, ChkBeep]
    ctrl.OnEvent("Click", (*) => (UpdatePreview(), SyncScrambleToVM()))

; --- 5. Live Preview ---
MyGui.Add("GroupBox", "x" CX " y" CY+382 " w555 h88", "5. Host Test Preview")
MyGui.Add("Text", "x" CX+15 " y" CY+404, "Sample:")
global EdtSample  := MyGui.Add("Edit", "x" CX+68 " y" CY+401 " w275 h24", "Hello World 123!")
BtnRefresh := MyGui.Add("Button", "x" CX+350 " y" CY+400 " w92 h26", "Re-Scramble")
BtnSyncNow := MyGui.Add("Button", "x" CX+448 " y" CY+400 " w92 h26", "Force Sync")

MyGui.Add("Text", "x" CX+15 " y" CY+436, "Preview:")
global EdtResult := MyGui.Add("Edit", "x" CX+68 " y" CY+433 " w472 h24 ReadOnly", "")

EdtSample.OnEvent("Change", UpdatePreview)
BtnRefresh.OnEvent("Click", UpdatePreview)
BtnSyncNow.OnEvent("Click", (*) => SyncScrambleToVM())
; ==============================================================================
; PART 16 / 30: PAGE 12 - SCREEN OVERLAY & CHAT SENDER UI
; ==============================================================================
MainTabs.UseTab(12)

; --- 1. Appearance & Position Controls ---
MyGui.Add("GroupBox", "x" CX " y" CY " w555 h92", "1. Overlay Style && Position")

MyGui.Add("Text", "x" CX+15 " y" CY+26, "Color:")
global ColorDrop := MyGui.Add("DropDownList", "x" CX+58 " y" CY+23 " w135 Choose1", [
    "Neon Green", "Bright Red", "Electric Yellow", "Cyan", "Pure White",
    "Magenta", "Hot Orange", "Sky Blue", "Lime", "Gold", "Hot Pink", "Violet"
])

MyGui.Add("Text", "x" CX+208 " y" CY+26, "Size:")
global SizeEdit := MyGui.Add("Edit", "x" CX+242 " y" CY+23 " w50 Number", "48")

MyGui.Add("Text", "x" CX+310 " y" CY+26, "Position:")
global PosDrop := MyGui.Add("DropDownList", "x" CX+365 " y" CY+23 " w175 Choose1", ["Top", "Center", "Bottom"])

MyGui.Add("Text", "x" CX+15 " y" CY+60, "Auto-Clear:")
global TimerDrop := MyGui.Add("DropDownList", "x" CX+85 " y" CY+57 " w130 Choose1", [
    "Never (Stay)", "3 Seconds", "5 Seconds", "10 Seconds", "15 Seconds", "30 Seconds", "60 Seconds"
])

global ChkOvlBeep  := MyGui.Add("Checkbox", "x" CX+232 " y" CY+60, "Play Beep")
global ChkOvlFlash := MyGui.Add("Checkbox", "x" CX+328 " y" CY+60, "Flash Text")
global ChkOvlBold  := MyGui.Add("Checkbox", "x" CX+425 " y" CY+60 " Checked", "Bold")

; --- 2. Quick Presets & Action Templates ---
MyGui.Add("GroupBox", "x" CX " y" CY+100 " w555 h88", "2. Quick Chat && Overlay Presets")

global PresetDrop := MyGui.Add("DropDownList", "x" CX+15 " y" CY+124 " w410 Choose1", [
    "Select a Quick Message...",
    "Look at the screen!",
    "Please wait a moment...",
    "5 minutes remaining!",
    "1 minute remaining!",
    "Time is up! Session ending now.",
    "Stop what you are doing!",
    "Do not close this window.",
    "System maintenance in progress...",
    "Need help? Type in the chat box.",
    "Access Denied — Unauthorized Action!",
    "Connection check: Are you there?",
    "Great job! You are all set."
])
BtnUsePreset := MyGui.Add("Button", "x" CX+435 " y" CY+123 " w105 h25", "Send Preset")
BtnUsePreset.OnEvent("Click", SendSelectedPreset)

BtnWarnRed    := MyGui.Add("Button", "x" CX+15 " y" CY+155 " w125 h25", "⚠ Red Alert")
BtnInfoCyan   := MyGui.Add("Button", "x" CX+148 " y" CY+155 " w125 h25", "ℹ Info Banner")
BtnSuccessGrn := MyGui.Add("Button", "x" CX+281 " y" CY+155 " w125 h25", "✔ All Clear")
BtnCountdown  := MyGui.Add("Button", "x" CX+414 " y" CY+155 " w126 h25", "⏳ 10s Warning")

BtnWarnRed.OnEvent("Click",    (*) => QuickSend("FF0000", "54", "Center", "10 Seconds", 1, 1, "WARNING: STOP IMMEDIATELY!"))
BtnInfoCyan.OnEvent("Click",   (*) => QuickSend("00FFFF", "42", "Top",    "Never (Stay)", 1, 0, "Notice: Please follow instructions on screen."))
BtnSuccessGrn.OnEvent("Click", (*) => QuickSend("00FF00", "44", "Top",    "5 Seconds", 0, 0, "Everything is good to go!"))
BtnCountdown.OnEvent("Click",  (*) => QuickSend("FFFF00", "52", "Center", "10 Seconds", 1, 1, "10 SECONDS REMAINING!"))

; --- 3. Sent History Log & Message Input ---
MyGui.Add("GroupBox", "x" CX " y" CY+196 " w555 h218", "3. Sent History Log")

global OverlayLog := MyGui.Add("Edit", "x" CX+15 " y" CY+218 " w525 h154 ReadOnly", "--- Connected to " SharedDir " ---`r`n")

BtnCopyLastOvl := MyGui.Add("Button", "x" CX+15 " y" CY+380 " w125 h26", "Copy Last Msg")
BtnSaveOvlLog  := MyGui.Add("Button", "x" CX+148 " y" CY+380 " w125 h26", "Save Log (.txt)")
BtnClearOvlLog := MyGui.Add("Button", "x" CX+281 " y" CY+380 " w125 h26", "Clear Log")
BtnClearVMOvl  := MyGui.Add("Button", "x" CX+414 " y" CY+380 " w126 h26", "Clear VM Screen")
BtnCopyLastOvl.OnEvent("Click", CopyLastOverlaySent)
BtnSaveOvlLog.OnEvent("Click",  SaveOverlayHistory)
BtnClearOvlLog.OnEvent("Click", (*) => (OverlayLog.Value := "--- Log Cleared ---`r`n"))
BtnClearVMOvl.OnEvent("Click",  ClearVMOverlay)

global OverlayInput := MyGui.Add("Edit", "x" CX " y" CY+424 " w365 r2")
BtnSendOvl   := MyGui.Add("Button", "x" CX+375 " y" CY+424 " w85 h46", "Send")
BtnFlashOvl  := MyGui.Add("Button", "x" CX+468 " y" CY+424 " w87 h46", "Flash Send")
BtnSendOvl.OnEvent("Click",  (*) => SendOverlayMessage(false))
BtnFlashOvl.OnEvent("Click", (*) => SendOverlayMessage(true))
; ==============================================================================
; PART 17 / 30: PAGES 13, 14 & 15 - TROLLS, DRAW PAD & VIDEO/YT UI
; ==============================================================================

; --- PAGE 13: EXTRA TROLL PACK ---
MainTabs.UseTab(13)
MyGui.Add("GroupBox", "x" CX " y" CY " w555 h125", "1. Troll Pack Quick Voice Speaker")
global EdtTrollSpeech := MyGui.Add("Edit", "x" CX+15 " y" CY+25 " w525 h24", "Warning! Unauthorized remote technician detected.")
BtnTrollSpeak := MyGui.Add("Button", "x" CX+15 " y" CY+58 " w210 h30", "🔊 Speak Text in VM")
BtnTrollSpeak.OnEvent("Click", (*) => SyncTrollState("speak"))
global DdlTrollPresets := MyGui.Add("DropDownList", "x" CX+235 " y" CY+59 " w305 Choose1", [
    "Voice Presets...",
    "Nice try scammer, we know what you are doing.",
    "Error 404. Brain not found.",
    "Please stop clicking my files.",
    "Why are you redeeming the gift card?"
])
DdlTrollPresets.OnEvent("Change", (*) => (DdlTrollPresets.Value > 1 ? EdtTrollSpeech.Value := DdlTrollPresets.Text : ""))
MyGui.Add("Text", "x" CX+15 " y" CY+96, "Voice Speed:")
global SldTrollRate := MyGui.Add("Slider", "x" CX+100 " y" CY+94 " w220 Range-5-5 ToolTip", 0)

MyGui.Add("GroupBox", "x" CX " y" CY+138 " w555 h145", "2. Live VM Trolls")
global ChkTrollDodge := MyGui.Add("Checkbox", "x" CX+15 " y" CY+166, "Runaway Windows (Windows Jump Away When Mouse Gets Close)")
ChkTrollDodge.OnEvent("Click", (*) => SyncTrollState())
global ChkTrollFakeBar := MyGui.Add("Checkbox", "x" CX+15 " y" CY+198, "Fake 99% Stuck 'Account Verification' Progress Bar")
ChkTrollFakeBar.OnEvent("Click", (*) => SyncTrollState())
global ChkTrollSounds := MyGui.Add("Checkbox", "x" CX+15 " y" CY+230, "Random Windows Error & USB Disconnect Sounds (Every 5s)")
ChkTrollSounds.OnEvent("Click", (*) => SyncTrollState())
BtnStopTrolls := MyGui.Add("Button", "x" CX " y" CY+298 " w555 h40", "STOP ALL TROLLS NOW")
BtnStopTrolls.OnEvent("Click", StopAllTrolls)

; --- PAGE 14: VM DRAW PAD CONTROL ---
MainTabs.UseTab(14)
MyGui.Add("GroupBox", "x" CX " y" CY " w555 h215", "Live Drawing Overlay Pad (Syncs to VM Screen)")
MyGui.Add("Text", "x" CX+20 " y" CY+30 " w515", "Select a canvas resolution below, then open the drawing pad to sketch directly over the VM screen.")

MyGui.Add("Text", "x" CX+20 " y" CY+68, "Canvas Resolution:")
global DdlDrawResMain := MyGui.Add("DropDownList", "x" CX+140 " y" CY+64 " w220 Choose1", [
    "Fullscreen",
    "2560x1315",
    "1600x1200",
    "1400x1050",
    "1280x1025",
    "1280x960",
    "1280x720",
    "1152x864",
    "1024x768",
    "800x600"
])
DdlDrawResMain.OnEvent("Change", (*) => ChangeDrawResolution(DdlDrawResMain.Text))

BtnStartDraw := MyGui.Add("Button", "x" CX+20 " y" CY+105 " w250 h44", "🎨 Open Drawing Pad Window")
BtnStartDraw.OnEvent("Click", (*) => OpenDrawWindow())
BtnClearDraw := MyGui.Add("Button", "x" CX+285 " y" CY+105 " w250 h44", "🧹 Clear VM Drawing Overlay")
BtnClearDraw.OnEvent("Click", (*) => ClearAllDraw())
MyGui.Add("Text", "x" CX+20 " y" CY+168 " c666666", "Sync Files: " SharedDir "\draw_data.txt  |  vm_screen.bmp")

; --- PAGE 15: VIDEO & YOUTUBE CONTROLLER ---
MainTabs.UseTab(15)
MyGui.Add("GroupBox", "x" CX " y" CY " w555 h125", "Option 1: Play YouTube Fullscreen in VM")
MyGui.Add("Text", "x" CX+20 " y" CY+28, "Paste YouTube Link:")
global UrlInput := MyGui.Add("Edit", "x" CX+20 " y" CY+48 " w515", "")
BtnPlayYT := MyGui.Add("Button", "x" CX+20 " y" CY+78 " w515 h36", "▶ Play YouTube Fullscreen")
BtnPlayYT.OnEvent("Click", PlayYoutubeLink)

MyGui.Add("GroupBox", "x" CX " y" CY+138 " w555 h100", "Option 2: Play Local Video File in VM")
BtnSelectVideoFile := MyGui.Add("Button", "x" CX+20 " y" CY+168 " w515 h42", "📂 Select Local Video && Play")
BtnSelectVideoFile.OnEvent("Click", SelectAndPlayVideo)

MyGui.Add("GroupBox", "x" CX " y" CY+250 " w555 h115", "VM Screen && Mouse Recovery")
BtnUnfreezeMouse := MyGui.Add("Button", "x" CX+20 " y" CY+280 " w250 h42", "🖱 Unfreeze VM Mouse")
BtnUnlockScreen  := MyGui.Add("Button", "x" CX+285 " y" CY+280 " w250 h42", "🔓 Exit / Unlock VM Screen")
BtnUnfreezeMouse.OnEvent("Click", (*) => SendCmdTxt("UNFREEZE_MOUSE"))
BtnUnlockScreen.OnEvent("Click", (*) => SendCmdTxt("UNLOCK"))
global VideoStatusText := MyGui.Add("Text", "x" CX " y" CY+380 " w555 cGray", "Status: Ready")
; ==============================================================================
; PART 18 / 30: PAGES 16, 17, 18 & 19 - FAKE ERRORS, WALLPAPER, SCAMBAIT & SETTINGS
; ==============================================================================

; --- PAGE 16: HOST -> VM FAKE ERROR MANAGER ---
MainTabs.UseTab(16)

MyGui.Add("GroupBox", "x" CX " y" CY " w255 h470", "Saved Errors (Double-Click to Send)")

global DdlFakeSearchBy := MyGui.Add("DropDownList", "x" CX+12 " y" CY+22 " w231 Choose1", [
    "Search: All Fields",
    "Search: Preset Name",
    "Search: Window Title",
    "Search: Error Message"
])
DdlFakeSearchBy.OnEvent("Change", FilterFakeErrorList)

global EdtFakeSearch := MyGui.Add("Edit", "x" CX+12 " y" CY+50 " w200 h22", "")
EdtFakeSearch.OnEvent("Change", FilterFakeErrorList)

BtnExpandFakeList := MyGui.Add("Button", "x" CX+215 " y" CY+49 " w28 h24", "⤢")
BtnExpandFakeList.OnEvent("Click", OpenExpandedFakeErrorList)

global LvFakeErrors := MyGui.Add("ListView", "x" CX+12 " y" CY+78 " w231 h338 Grid -Multi NoSortHdr", ["Preset Name", "Type"])
LvFakeErrors.ModifyCol(1, 155)
LvFakeErrors.ModifyCol(2, 70)
LvFakeErrors.OnEvent("Click", OnFakeErrorSelect)
LvFakeErrors.OnEvent("DoubleClick", (*) => SendCurrentFakeError())

BtnSendSelectedErr := MyGui.Add("Button", "x" CX+12 " y" CY+424 " w148 h34", "Send Selected Error")
BtnSendSelectedErr.OnEvent("Click", (*) => SendCurrentFakeError())

BtnDelFakePreset := MyGui.Add("Button", "x" CX+166 " y" CY+424 " w77 h34", "Delete")
BtnDelFakePreset.OnEvent("Click", DeleteCustomFakePreset)

MyGui.Add("GroupBox", "x" CX+265 " y" CY " w290 h470", "Create or Edit Fake Error")

MyGui.Add("Text", "x" CX+280 " y" CY+28, "Preset List Name (for your list):")
global EdtFakePresetName := MyGui.Add("Edit", "x" CX+280 " y" CY+48 " w260 h24", "My Custom Error")

MyGui.Add("Text", "x" CX+280 " y" CY+82, "Error Window Title:")
global EdtFakeTitle := MyGui.Add("Edit", "x" CX+280 " y" CY+102 " w260 h24")

MyGui.Add("Text", "x" CX+280 " y" CY+136, "Error Message:")
global EdtFakeMsg := MyGui.Add("Edit", "x" CX+280 " y" CY+156 " w260 h135 Multi")

MyGui.Add("Text", "x" CX+280 " y" CY+304, "Icon Type:")
global DdlFakeIcon := MyGui.Add("DropDownList", "x" CX+280 " y" CY+324 " w260 Choose1", [
    "Critical Stop (Red X)",
    "Warning (Yellow !)",
    "Information (Blue i)",
    "Question Mark (?)"
])

MyGui.Add("Text", "x" CX+280 " y" CY+360, "Popup Buttons:")
global DdlFakeBtns := MyGui.Add("DropDownList", "x" CX+280 " y" CY+380 " w260 Choose1", [
    "OK",
    "OK / Cancel",
    "Abort / Retry / Ignore",
    "Yes / No",
    "Yes / No / Cancel",
    "Retry / Cancel"
])

BtnSaveFakeToList := MyGui.Add("Button", "x" CX+280 " y" CY+424 " w125 h34", "+ Add to List")
BtnSaveFakeToList.OnEvent("Click", SaveCustomFakePreset)

BtnSendFakeCustom := MyGui.Add("Button", "x" CX+415 " y" CY+424 " w125 h34", "Send Now")
BtnSendFakeCustom.OnEvent("Click", (*) => SendCurrentFakeError())


; --- PAGE 17: VM WALLPAPER CHANGER ---
MainTabs.UseTab(17)

MyGui.Add("GroupBox", "x" CX " y" CY " w555 h470", "VM Wallpaper && Live Video Background")

global EdtWpFolder := MyGui.Add("Edit", "x" CX+15 " y" CY+24 " w425 h24 ReadOnly", WallpaperDir)
BtnWpBrowse := MyGui.Add("Button", "x" CX+448 " y" CY+23 " w92 h26", "Browse Folder")

global LbWallpapers := MyGui.Add("ListBox", "x" CX+15 " y" CY+58 " w215 h305")
BtnWpApply   := MyGui.Add("Button", "x" CX+15 " y" CY+370 " w130 h34 Default", "Set Wallpaper")
BtnWpRefresh := MyGui.Add("Button", "x" CX+152 " y" CY+370 " w78 h34", "Refresh")
global TxtWpStatus := MyGui.Add("Text", "x" CX+15 " y" CY+412 " w215 h45 cBlue +Wrap", "Supports Images & Videos (.mp4/.wmv/.avi)")

MyGui.SetFont("s9 Bold", "Segoe UI")
global TxtWpTitle := MyGui.Add("Text", "x" CX+242 " y" CY+58 " w298 h32 +Wrap", "No file selected")
MyGui.SetFont("s8 Norm", "Segoe UI")
global TxtWpInfo  := MyGui.Add("Text", "x" CX+242 " y" CY+92 " w298 h18 cGray", "")
global PicWpPreview := MyGui.Add("Picture", "x" CX+242 " y" CY+114 " w298 h170 +Border +Center", "")

MyGui.SetFont("s9 Bold", "Segoe UI")
global ChkWpAuto := MyGui.Add("CheckBox", "x" CX+242 " y" CY+296 " w155", "Auto-Cycle Wallpapers")
MyGui.SetFont("s9 Norm", "Segoe UI")
global TxtWpSpeed := MyGui.Add("Text", "x" CX+400 " y" CY+297 " w140 Right", "Speed: 5 / 10 (1.0s)")
global SldWpSpeed := MyGui.Add("Slider", "x" CX+242 " y" CY+322 " w298 Range1-10 TickInterval1 ToolTip", 5)

global ChkWpVidMute := MyGui.Add("Checkbox", "x" CX+242 " y" CY+355 " Checked", "Mute Video Wallpaper")
BtnWpStopVid := MyGui.Add("Button", "x" CX+242 " y" CY+382 " w298 h32", "⏹ Stop Video Wallpaper")

BtnWpBrowse.OnEvent("Click", BrowseWallpaperFolder)
BtnWpApply.OnEvent("Click", ApplySelectedWallpaper)
BtnWpRefresh.OnEvent("Click", (*) => LoadWallpapers())
LbWallpapers.OnEvent("Change", UpdateWallpaperPreview)
LbWallpapers.OnEvent("DoubleClick", ApplySelectedWallpaper)
ChkWpAuto.OnEvent("Click", ToggleWallpaperSlideshow)
SldWpSpeed.OnEvent("Change", UpdateWallpaperSpeed)
BtnWpStopVid.OnEvent("Click", StopVideoWallpaper)

; --- PAGE 18: SCAMBAIT SUITE (BANK OF AMERICA / ING, LAG, HONEYPOT & GIFT CARD) ---
MainTabs.UseTab(18)

MyGui.Add("GroupBox", "x" CX " y" CY " w272 h215", "1. Mock Bank Account (Live Balance)")

MyGui.Add("Text", "x" CX+12 " y" CY+24, "Bank Theme:")
global DdlBankTheme := MyGui.Add("DropDownList", "x" CX+95 " y" CY+21 " w165 Choose1", ["Bank of America", "ING Bank"])
DdlBankTheme.OnEvent("Change", OnBankThemeChanged)

MyGui.Add("Text", "x" CX+12 " y" CY+52, "Account Holder:")
global EdtBankHolder := MyGui.Add("Edit", "x" CX+110 " y" CY+49 " w150 h22", "Michael R. Davis")

MyGui.Add("Text", "x" CX+12 " y" CY+80, "Balance:")
global EdtBankBalance := MyGui.Add("Edit", "x" CX+95 " y" CY+77 " w165 h22", "$24,680.50")

global ChkBankFreeze := MyGui.Add("Checkbox", "x" CX+12 " y" CY+108, "Freeze Account (Block Transfers)")
ChkBankFreeze.OnEvent("Click", (*) => SyncScambaitState("update_bank"))

BtnOpenBank := MyGui.Add("Button", "x" CX+12 " y" CY+136 " w120 h30", "🏦 Open Bank")
BtnZeroBank := MyGui.Add("Button", "x" CX+140 " y" CY+136 " w120 h30", "💸 Balance -> $0.04")
BtnUpdBank  := MyGui.Add("Button", "x" CX+12 " y" CY+172 " w248 h30", "🔄 Update Live Balance in VM")

BtnOpenBank.OnEvent("Click", (*) => SyncScambaitState("open_bank"))
BtnZeroBank.OnEvent("Click", (*) => (EdtBankBalance.Value := (DdlBankTheme.Text = "Bank of America") ? "$0.04" : "€0.04", SyncScambaitState("update_bank")))
BtnUpdBank.OnEvent("Click", (*) => SyncScambaitState("update_bank"))

MyGui.Add("GroupBox", "x" CX+282 " y" CY " w273 h118", "2. Subtle Network-Lag Simulator")
global ChkNetLag := MyGui.Add("Checkbox", "x" CX+294 " y" CY+24, "Enable Click && Input Delay")
ChkNetLag.OnEvent("Click", (*) => SyncScambaitState())

MyGui.Add("Text", "x" CX+294 " y" CY+54, "Lag (ms):")
global SldNetLag := MyGui.Add("Slider", "x" CX+352 " y" CY+50 " w145 Range150-1500 TickInterval250 ToolTip", 500)
global TxtNetLag := MyGui.Add("Text", "x" CX+500 " y" CY+54 " w45", "500ms")
SldNetLag.OnEvent("Change", (*) => (TxtNetLag.Text := SldNetLag.Value "ms", SyncScambaitState()))

global ChkDropClicks := MyGui.Add("Checkbox", "x" CX+294 " y" CY+84, "Drop 1 in 4 Mouse Clicks (Packet Loss)")
ChkDropClicks.OnEvent("Click", (*) => SyncScambaitState())

MyGui.Add("GroupBox", "x" CX+282 " y" CY+124 " w273 h91", "3. Honeypot Trap Files (Desktop)")
BtnDropHoneypot := MyGui.Add("Button", "x" CX+294 " y" CY+148 " w249 h28", "🍯 Place Bait Files on VM Desktop")
BtnDropHoneypot.OnEvent("Click", (*) => SyncScambaitState("drop_honeypot"))
MyGui.Add("Text", "x" CX+294 " y" CY+182 " w249 cGray", "Bank_Passwords.txt & Crypto_Keys.txt")

MyGui.Add("GroupBox", "x" CX " y" CY+224 " w555 h246", "4. Fake Gift Card Portal && Live Scambait Log")
BtnOpenGift := MyGui.Add("Button", "x" CX+12 " y" CY+248 " w185 h30", "🎁 Open GiftCard Portal in VM")
BtnClrSbLog := MyGui.Add("Button", "x" CX+205 " y" CY+248 " w125 h30", "Clear Log")
global ChkSbBeep := MyGui.Add("Checkbox", "x" CX+345 " y" CY+254 " Checked", "Beep on Code / Trap")

BtnOpenGift.OnEvent("Click", (*) => SyncScambaitState("open_giftcard"))
BtnClrSbLog.OnEvent("Click", ClearScambaitLogs)

global EdtScambaitLog := MyGui.Add("Edit", "x" CX+12 " y" CY+286 " w531 h172 ReadOnly Multi", "Waiting for gift card codes or honeypot triggers...`r`n")

; --- PAGE 19: MENU & TAB CUSTOMIZATION SETTINGS ---
MainTabs.UseTab(19)

MyGui.Add("GroupBox", "x" CX " y" CY " w555 h70", "1. Tab Bar Position Around Center Menu")
MyGui.Add("Text", "x" CX+15 " y" CY+31, "Menu Tab Position:")
global DdlTabLayout := MyGui.Add("DropDownList", "x" CX+140 " y" CY+27 " w210 Choose1", [
    "Top + Left",
    "Top + Right",
    "Bottom + Left",
    "Bottom + Right",
    "Left + Right",
    "Top + Bottom"
])
DdlTabLayout.OnEvent("Change", OnTabLayoutChanged)

BtnResetTabs := MyGui.Add("Button", "x" CX+370 " y" CY+26 " w168 h28", "↺ Reset Default Tabs")
BtnResetTabs.OnEvent("Click", ResetTabSettings)

MyGui.Add("GroupBox", "x" CX " y" CY+78 " w555 h346", "2. Show / Hide && Rename Tabs (Uncheck to Hide)")

TabVisChks   := []
TabNameEdits := []
Loop 19 {
    idx := A_Index
    col := (idx <= 10) ? 0 : 1
    row := (idx <= 10) ? (idx - 1) : (idx - 11)
    bx  := CX + 15 + (col * 268)
    by  := CY + 98 + (row * 28)

    chk := MyGui.Add("Checkbox", "x" bx " y" by + 3 " w22 Checked", "")
    if (idx = 19)
        chk.Enabled := false
    TabVisChks.Push(chk)

    edt := MyGui.Add("Edit", "x" bx + 24 " y" by " w225 h22", TabNames[idx])
    TabNameEdits.Push(edt)
}

BtnSaveTabs := MyGui.Add("Button", "x" CX+187 " y" CY+382 " w180 h32", "💾 Save && Apply")
BtnSaveTabs.OnEvent("Click", SaveAndApplyTabSettings)

BtnMenuSetting := MyGui.Add("Button", "x" CX " y" CY+432 " w115 h36", "⚙ Menu Setting")
BtnMenuSetting.OnEvent("Click", OpenMenuSettingPopup)

BtnFileBrowser := MyGui.Add("Button", "x" CX+120 " y" CY+432 " w110 h36", "📂 File Browser")
BtnFileBrowser.OnEvent("Click", OpenVmFileBrowser)

BtnTaskMgr := MyGui.Add("Button", "x" CX+235 " y" CY+432 " w100 h36", "📊 Task Mgr")
BtnTaskMgr.OnEvent("Click", OpenVmTaskManager)

BtnRestartAppPopup := MyGui.Add("Button", "x" CX+340 " y" CY+432 " w110 h36", "💻 COMMAND")
BtnRestartAppPopup.OnEvent("Click", OpenRestartAppGui)

BtnLog := MyGui.Add("Button", "x" CX+455 " y" CY+432 " w100 h36", "Keylogger")
BtnLog.OnEvent("Click", OpenLogViewer)


; ==============================================================================
; PART 19 / 30: INITIALIZATION, TIMERS, HOTKEYS & EMERGENCY UNFREEZE
; ==============================================================================

; --- Initialize Settings & States on Startup ---
LoadBlockerSettings()
LoadProtectionSettings()
LoadTabSettings()
InitFakeErrorManager()
LoadWallpapers()
SyncClipSettings()
SyncCmdSettings()
SyncAllToVM("init")
SetInputLockState(false)
InitBrowserCmdControl()
SetMarkerState(false)
RebuildPool()
UpdatePreview()
SyncScrambleToVM()
SyncTrollState()

; --- Show Dynamic Control Center (Starts on Page 1) ---
SwitchTabPage(1)
ApplyTabLayout(true)
MyGui.OnEvent("Close", MasterExitCleanup)
MyGui.Show("Center")

; --- Background Polling Timers (Anti-Freeze Intervals) ---
SetTimer(PollChatLog, 500)
SetTimer(PollVMClipboard, 500)
SetTimer(PollCmdLog, 500)
SetTimer(CheckVMConfirmation, 1000)
SetTimer(PollScambaitLogs, 600)

; --- Global Hotkeys ---
^!l::ToggleInputLock()
^!m::ToggleMarker()
^!k:: {
    global SharedDir, RestartAppGui
    tmp := SharedDir "\command.tmp"
    try {
        if FileExist(tmp)
            FileDelete(tmp)
        FileAppend("KILL_BRIDGE", tmp, "UTF-8")
        FileMove(tmp, SharedDir "\command.txt", 1)
    }
    if IsSet(RestartAppGui) && IsObject(RestartAppGui) {
        try RestartAppGui.Destroy()
        RestartAppGui := ""
    }
}

; --- Context-Sensitive Hotkeys ---
#HotIf WinActive("ahk_id " MyGui.Hwnd) && MainTabs.Value = 2 && ControlGetFocus("A") = EdtChatMsg.Hwnd && !GetKeyState("Shift", "P")
Enter::SendHostMessage()
#HotIf

; --- Safe Shutdown Cleanup ---
MasterExitCleanup(*) {
    SetTimer(NextWallpaper, 0)
    SetInputLockState(false)
    SetMarkerState(false)
    ClearAllMedia()
    StopAllPranks()
    StopAllTrolls()
    global ScramblerOn := false
    SyncScrambleToVM()
    CloseDrawWindow()
    ClosePrankControllerGui()
    ExitApp()
}

F12::EmergencyUnfreezeAll()

EmergencyUnfreezeAll(*) {
    global ScramblerOn, ChkClipProtect, ChkCmdActive, ChkBlockApps, ChkBlockSites
    global ChkWpAuto, ChkNetLag, ChkDropClicks

    ; 0. Stop Wallpaper Auto-Cycler & Network Lag
    SetTimer(NextWallpaper, 0)
    if IsSet(ChkWpAuto)
        ChkWpAuto.Value := 0
    if IsSet(ChkNetLag)
        ChkNetLag.Value := 0
    if IsSet(ChkDropClicks)
        ChkDropClicks.Value := 0
    SyncScambaitState("stop_all")

    ; 1. Unlock VM Mouse, Keyboard & Fullscreen Video/YouTube
    SetInputLockState(false)
    SendBrowserCommand("ALLOW_DL")
    Sleep(50)
    SendBrowserCommand("ALLOW_DEV")
    SendCmdTxt("UNFREEZE_MOUSE")
    Sleep(50)
    SendCmdTxt("UNLOCK")

    ; 2. Stop All Pranks & Trolls
    StopAllPranks()
    StopAllTrolls()

    ; 3. Disable Unicode Scrambler & CMD/Clipboard Interceptors
    if (ScramblerOn)
        ToggleVmScrambler()
    ChkClipProtect.Value := 0
    SyncClipSettings("wipe_now")
    ChkCmdActive.Value := 0
    SyncCmdSettings("rearm")

    ; 4. Clear Overlays, Drawings & Bouncing Media
    ClearVMOverlay()
    ClearAllDraw()
    ClearAllMedia()

    ; 5. Disable App & Website Blockers
    ChkBlockApps.Value  := 0
    ChkBlockSites.Value := 0
    SaveBlockerSettings()

    ; 6. Reset Window Buttons, Taskbar, Icons & Right-Click Menus
    for key in ["DisableClose", "DisableMax", "DisableMin", "DisableSysMenu", "DisableAppRightClick", "HideDesktopIcons", "HideTaskbar"]
        try IniWrite(0, ConfigFile, "Restrictions", key)
    for key in ["GreyView", "GreySort", "GreyRefresh", "GreyNew", "GreyExpBg", "GreyNewBg", "GreyDisplay", "GreyPersonal", "GreyTerminal", "GreyMoreOpts"]
        try IniWrite(0, ConfigFile, "DesktopMenu", key)



    ToolTip("🚨 EMERGENCY UNFREEZE SENT TO VM!")
    SetTimer(() => ToolTip(), -2500)
}

; ==============================================================================
; PART 20 / 30: PAGE 19 FUNCTIONS - TAB CUSTOMIZATION (19 TABS)
; ==============================================================================
LoadTabSettings() {
    global ConfigFile, DefaultTabNames, TabNames, TabVisible, TabLayoutMode
    global DdlTabLayout, TabNameEdits, TabVisChks

    if FileExist(ConfigFile) {
        TabLayoutMode := IniRead(ConfigFile, "MenuTabs", "Layout", "Top + Left")
        Loop 19 {
            TabNames[A_Index]   := IniRead(ConfigFile, "MenuTabs", "Name_" A_Index, DefaultTabNames[A_Index])
            TabVisible[A_Index] := (A_Index = 19) ? 1 : Integer(IniRead(ConfigFile, "MenuTabs", "Vis_" A_Index, "1"))
        }
    }

    try DdlTabLayout.Text := TabLayoutMode
    catch {
        TabLayoutMode := "Top + Left"
        DdlTabLayout.Choose(1)
    }

    Loop 19 {
        TabNameEdits[A_Index].Value := TabNames[A_Index]
        TabVisChks[A_Index].Value   := TabVisible[A_Index]
    }
}

OnTabLayoutChanged(*) {
    global TabLayoutMode, DdlTabLayout
    TabLayoutMode := DdlTabLayout.Text
    SaveAndApplyTabSettings()
}

SaveAndApplyTabSettings(*) {
    global ConfigFile, TabNames, TabVisible, TabLayoutMode
    global DdlTabLayout, TabNameEdits, TabVisChks

    TabLayoutMode := DdlTabLayout.Text
    try {
        IniWrite(TabLayoutMode, ConfigFile, "MenuTabs", "Layout")
    }

    Loop 19 {
        newName := Trim(TabNameEdits[A_Index].Value)
        if (newName = "")
            newName := DefaultTabNames[A_Index]
        TabNames[A_Index]   := newName
        TabVisible[A_Index] := (A_Index = 19) ? 1 : TabVisChks[A_Index].Value

        try {
            IniWrite(TabNames[A_Index],   ConfigFile, "MenuTabs", "Name_" A_Index)
            IniWrite(TabVisible[A_Index], ConfigFile, "MenuTabs", "Vis_" A_Index)
        }
    }
    ApplyTabLayout(true)
}

ResetTabSettings(*) {
    global DefaultTabNames, TabNames, TabVisible, TabLayoutMode
    global DdlTabLayout, TabNameEdits, TabVisChks

    TabLayoutMode := "Top + Left"
    DdlTabLayout.Choose(1)
    Loop 19 {
        TabNames[A_Index]           := DefaultTabNames[A_Index]
        TabVisible[A_Index]         := 1
        TabNameEdits[A_Index].Value := DefaultTabNames[A_Index]
        TabVisChks[A_Index].Value   := 1
    }
    SaveAndApplyTabSettings()
}

global MenuSettingGui := ""

OpenMenuSettingPopup(*) {
    global MenuSettingGui, MyGui, ConfigFile

    if IsSet(MenuSettingGui) && IsObject(MenuSettingGui) {
        try {
            MenuSettingGui.Show()
            return
        }
    }

    MenuSettingGui := Gui("+AlwaysOnTop +Owner" MyGui.Hwnd, "VM Window & Menu Controller")
    MenuSettingGui.MarginX := 16
    MenuSettingGui.MarginY := 14

    ; --- SECTION 1: WINDOW BUTTONS, TASKBAR & ICONS ---
    MenuSettingGui.SetFont("s10 Bold", "Segoe UI")
    MenuSettingGui.Add("Text", "x16 y14 w430", "1. Window Buttons, Taskbar & Desktop:")
    MenuSettingGui.SetFont("s9 Norm", "Segoe UI")

    ChkClose := MenuSettingGui.Add("Checkbox", "x16 y+8 w210 vDisableClose Checked", "Grey out Close (X) & Alt+F4")
    ChkMax   := MenuSettingGui.Add("Checkbox", "x16 y+6 w210 vDisableMax Checked", "Grey out Maximize & Win+Up")
    ChkMin   := MenuSettingGui.Add("Checkbox", "x16 y+6 w210 vDisableMin Checked", "Grey out Minimize & Win+Down")
    ChkSys   := MenuSettingGui.Add("Checkbox", "x16 y+6 w210 vDisableSysMenu Checked", "Grey out Titlebar System Menu")

    ChkAppRC   := MenuSettingGui.Add("Checkbox", "x236 yp-69 w210 vDisableAppRightClick Checked", "Grey out App Right-Click Menus")
    ChkHideIco := MenuSettingGui.Add("Checkbox", "x236 y+6 w210 vHideDesktopIcons Checked", "Hide All Desktop Icons")
    ChkHideTB  := MenuSettingGui.Add("Checkbox", "x236 y+6 w210 vHideTaskbar Checked", "Hide Taskbar & Block Win Key")

    ; --- SECTION 2: DESKTOP / EXPLORER RIGHT-CLICK MENU ---
    MenuSettingGui.SetFont("s10 Bold", "Segoe UI")
    MenuSettingGui.Add("Text", "x16 y+32 w430", "2. Desktop / Explorer Right-Click Menu Items:")
    MenuSettingGui.SetFont("s9 Norm", "Segoe UI")

    ChkView    := MenuSettingGui.Add("Checkbox", "x16 y+8 w210 vGreyView Checked", "View (+ all sub-options)")
    ChkSort    := MenuSettingGui.Add("Checkbox", "x16 y+6 w210 vGreySort Checked", "Sort by (+ all sub-options)")
    ChkRefresh := MenuSettingGui.Add("Checkbox", "x16 y+6 w210 vGreyRefresh Checked", "Refresh")
    ChkNew     := MenuSettingGui.Add("Checkbox", "x16 y+6 w210 vGreyNew Checked", "New (+ Folder, Shortcut, etc.)")
    ChkExpBg   := MenuSettingGui.Add("Checkbox", "x16 y+6 w210 vGreyExpBg Checked", "Explore Background")

    ChkNewBg    := MenuSettingGui.Add("Checkbox", "x236 yp-92 w210 vGreyNewBg Checked", "New Background")
    ChkDisplay  := MenuSettingGui.Add("Checkbox", "x236 y+6 w210 vGreyDisplay Checked", "Display settings")
    ChkPersonal := MenuSettingGui.Add("Checkbox", "x236 y+6 w210 vGreyPersonal Checked", "Personalize")
    ChkTerminal := MenuSettingGui.Add("Checkbox", "x236 y+6 w210 vGreyTerminal Checked", "Open in Terminal")
    ChkMoreOpts := MenuSettingGui.Add("Checkbox", "x236 y+6 w210 vGreyMoreOpts Checked", "Show more options")

    ; --- QUICK TOGGLE BUTTONS ---
    BtnAllOn  := MenuSettingGui.Add("Button", "x16 y+18 w210 h30", "Grey Out / Hide EVERYTHING")
    BtnAllOff := MenuSettingGui.Add("Button", "x236 yp w210 h30", "Enable / Show EVERYTHING")
    BtnAllOn.OnEvent("Click", (*) => ToggleMenuSettingAll(1))
    BtnAllOff.OnEvent("Click", (*) => ToggleMenuSettingAll(0))

    ; --- TARGET EXE FILTER ---
    MenuSettingGui.Add("Text", "x16 y+16 w430 cGray", "Target .exe for Window Locks (leave blank for ALL windows):")
    EdtTarget := MenuSettingGui.Add("Edit", "x16 y+4 w430 vTargetExe", "")

    SaveBtn := MenuSettingGui.Add("Button", "Default x16 y+10 w430 h34", "Apply Target .exe / Force Sync")
    SaveBtn.OnEvent("Click", SaveMenuSettingValues)

    ; --- STATUS BAR ---
    StatusText := MenuSettingGui.Add("Text", "x16 y+10 w430 cGreen", "Ready: " ConfigFile)

    AllChecks := [ChkClose, ChkMax, ChkMin, ChkSys, ChkAppRC, ChkHideIco, ChkHideTB, ChkView, ChkSort, ChkRefresh, ChkNew, ChkExpBg, ChkNewBg, ChkDisplay, ChkPersonal, ChkTerminal, ChkMoreOpts]
    for ctrl in AllChecks {
        ctrl.OnEvent("Click", SaveMenuSettingValues)
    }

    MenuSettingGui.OnEvent("Close", (*) => (MenuSettingGui.Destroy(), MenuSettingGui := ""))

    LoadMenuSettingValues()
    MenuSettingGui.Show("w462")

    ToggleMenuSettingAll(state) {
        for ctrl in AllChecks {
            ctrl.Value := state
        }
        SaveMenuSettingValues()
    }

    SaveMenuSettingValues(*) {
        Saved := MenuSettingGui.Submit(false)
        try {
            IniWrite(Saved.DisableClose, ConfigFile, "Restrictions", "DisableClose")
            IniWrite(Saved.DisableMax, ConfigFile, "Restrictions", "DisableMax")
            IniWrite(Saved.DisableMin, ConfigFile, "Restrictions", "DisableMin")
            IniWrite(Saved.DisableSysMenu, ConfigFile, "Restrictions", "DisableSysMenu")
            IniWrite(Saved.DisableAppRightClick, ConfigFile, "Restrictions", "DisableAppRightClick")
            IniWrite(Saved.HideDesktopIcons, ConfigFile, "Restrictions", "HideDesktopIcons")
            IniWrite(Saved.HideTaskbar, ConfigFile, "Restrictions", "HideTaskbar")

            IniWrite(Saved.GreyView, ConfigFile, "DesktopMenu", "GreyView")
            IniWrite(Saved.GreySort, ConfigFile, "DesktopMenu", "GreySort")
            IniWrite(Saved.GreyRefresh, ConfigFile, "DesktopMenu", "GreyRefresh")
            IniWrite(Saved.GreyNew, ConfigFile, "DesktopMenu", "GreyNew")
            IniWrite(Saved.GreyExpBg, ConfigFile, "DesktopMenu", "GreyExpBg")
            IniWrite(Saved.GreyNewBg, ConfigFile, "DesktopMenu", "GreyNewBg")
            IniWrite(Saved.GreyDisplay, ConfigFile, "DesktopMenu", "GreyDisplay")
            IniWrite(Saved.GreyPersonal, ConfigFile, "DesktopMenu", "GreyPersonal")
            IniWrite(Saved.GreyTerminal, ConfigFile, "DesktopMenu", "GreyTerminal")
            IniWrite(Saved.GreyMoreOpts, ConfigFile, "DesktopMenu", "GreyMoreOpts")

            IniWrite(Trim(Saved.TargetExe), ConfigFile, "Restrictions", "TargetExe")

            StatusText.Opt("cGreen")
            StatusText.Value := "Synced at " FormatTime(, "HH:mm:ss") " -> VM updated!"
        } catch {
            StatusText.Opt("cRed")
            StatusText.Value := "Error writing to " ConfigFile
        }
    }

    LoadMenuSettingValues() {
        if FileExist(ConfigFile) {
            ChkClose.Value    := Integer(IniRead(ConfigFile, "Restrictions", "DisableClose", 1))
            ChkMax.Value      := Integer(IniRead(ConfigFile, "Restrictions", "DisableMax", 1))
            ChkMin.Value      := Integer(IniRead(ConfigFile, "Restrictions", "DisableMin", 1))
            ChkSys.Value      := Integer(IniRead(ConfigFile, "Restrictions", "DisableSysMenu", 1))
            ChkAppRC.Value    := Integer(IniRead(ConfigFile, "Restrictions", "DisableAppRightClick", 1))
            ChkHideIco.Value  := Integer(IniRead(ConfigFile, "Restrictions", "HideDesktopIcons", 1))
            ChkHideTB.Value   := Integer(IniRead(ConfigFile, "Restrictions", "HideTaskbar", 1))

            ChkView.Value     := Integer(IniRead(ConfigFile, "DesktopMenu", "GreyView", 1))
            ChkSort.Value     := Integer(IniRead(ConfigFile, "DesktopMenu", "GreySort", 1))
            ChkRefresh.Value  := Integer(IniRead(ConfigFile, "DesktopMenu", "GreyRefresh", 1))
            ChkNew.Value      := Integer(IniRead(ConfigFile, "DesktopMenu", "GreyNew", 1))
            ChkExpBg.Value    := Integer(IniRead(ConfigFile, "DesktopMenu", "GreyExpBg", 1))
            ChkNewBg.Value    := Integer(IniRead(ConfigFile, "DesktopMenu", "GreyNewBg", 1))
            ChkDisplay.Value  := Integer(IniRead(ConfigFile, "DesktopMenu", "GreyDisplay", 1))
            ChkPersonal.Value := Integer(IniRead(ConfigFile, "DesktopMenu", "GreyPersonal", 1))
            ChkTerminal.Value := Integer(IniRead(ConfigFile, "DesktopMenu", "GreyTerminal", 1))
            ChkMoreOpts.Value := Integer(IniRead(ConfigFile, "DesktopMenu", "GreyMoreOpts", 1))

            EdtTarget.Value   := IniRead(ConfigFile, "Restrictions", "TargetExe", "")
        } else {
            SaveMenuSettingValues()
        }
    }
}


; ==============================================================================
; log123 VIEWER POPUP FUNCTIONS
; ==============================================================================
global log123Gui      := ""
global log123Box      := ""
global log123LastSize := -1

Openlog123Viewer(*) {
    global log123Gui, log123Box, log123LastSize

    if IsObject(log123Gui) {
        try {
            log123Gui.Show()
            return
        }
    }

    log123LastSize := -1
    log123Gui := Gui("+Resize +AlwaysOnTop", "Chat History Viewer")
    log123Gui.SetFont("s10", "Segoe UI")

    log123Box := log123Gui.Add("Edit", "w400 h300 ReadOnly Multi vChatHistory")
    clearBtn  := log123Gui.Add("Button", "xm y+10 w100", "Clear")
    clearBtn.OnEvent("Click", Clearlog123File)

    log123Gui.OnEvent("Close", Closelog123Viewer)
    log123Gui.Show("x100 y100")

    Checklog123Updates()
    SetTimer(Checklog123Updates, 1000)
}

Closelog123Viewer(*) {
    global log123Gui, log123Box
    SetTimer(Checklog123Updates, 0)
    if IsObject(log123Gui) {
        log123Gui.Destroy()
        log123Gui := ""
        log123Box := ""
    }
}

Checklog123Updates() {
    global SharedDir, log123Box, log123LastSize
    if !IsObject(log123Box)
        return

    logPath := SharedDir "\log.txt"
    if !FileExist(logPath) {
        log123Box.Value := ""
        log123LastSize := -1
        return
    }

    currentSize := FileGetSize(logPath)
    if (currentSize != log123LastSize) {
        try {
            log123Box.Value := FileRead(logPath, "UTF-8")
            log123LastSize := currentSize
            SendMessage(0x0115, 7, 0, log123Box.Hwnd)
        }
    }
}

Clearlog123File(*) {
    global SharedDir
    logPath := SharedDir "\log.txt"
    try {
        FileOpen(logPath, "w", "UTF-8").Close()
        Checklog123Updates()
    } catch as err {
        MsgBox("Could not clear file:`n" err.Message)
    }
}
; ==============================================================================
; PART 21 / 30: PAGE 1 FUNCTIONS - APP & WEBSITE BLOCKER
; ==============================================================================
LoadBlockerSettings() {
    global ConfigFile, BlockedAppsList, BlockedSitesList
    global ChkBlockApps, LbBlockedApps, ChkBlockSites, LbBlockedSites

    if !FileExist(ConfigFile) {
        SaveBlockerSettings()
        return
    }

    try {
        appsActive   := IniRead(ConfigFile, "Blocker", "AppsActive", "0")
        appsListStr  := IniRead(ConfigFile, "Blocker", "AppsList", "")
        sitesActive  := IniRead(ConfigFile, "Blocker", "SitesActive", "0")
        sitesListStr := IniRead(ConfigFile, "Blocker", "SitesList", "")

        ChkBlockApps.Value  := (appsActive = "1") ? 1 : 0
        ChkBlockSites.Value := (sitesActive = "1") ? 1 : 0

        BlockedAppsList := []
        LbBlockedApps.Delete()
        if (appsListStr != "") {
            for item in StrSplit(appsListStr, "|") {
                item := Trim(item)
                if (item != "") {
                    BlockedAppsList.Push(item)
                    LbBlockedApps.Add([item])
                }
            }
        }

        BlockedSitesList := []
        LbBlockedSites.Delete()
        if (sitesListStr != "") {
            for item in StrSplit(sitesListStr, "|") {
                item := Trim(item)
                if (item != "") {
                    BlockedSitesList.Push(item)
                    LbBlockedSites.Add([item])
                }
            }
        }
    } catch as err {
        MsgBox("Could not load saved settings from " ConfigFile ":`n" err.Message)
    }
}

SaveBlockerSettings(*) {
    global ConfigFile, BlockedAppsList, BlockedSitesList, ChkBlockApps, ChkBlockSites

    appStr := ""
    for item in BlockedAppsList
        appStr .= (appStr = "" ? "" : "|") . item

    siteStr := ""
    for item in BlockedSitesList
        siteStr .= (siteStr = "" ? "" : "|") . item

    try {
        IniWrite(ChkBlockApps.Value,  ConfigFile, "Blocker", "AppsActive")
        IniWrite(appStr,              ConfigFile, "Blocker", "AppsList")
        IniWrite(ChkBlockSites.Value, ConfigFile, "Blocker", "SitesActive")
        IniWrite(siteStr,             ConfigFile, "Blocker", "SitesList")
    } catch as err {
        MsgBox("Could not write to " ConfigFile ":`n" err.Message)
    }
}

PickAppPreset(*) {
    global DdlAppPresets, EdtAppInput
    if (DdlAppPresets.Value > 1) {
        EdtAppInput.Value := DdlAppPresets.Text
        DdlAppPresets.Choose(1)
        AddBlockedApp()
    }
}

AddBlockedApp(*) {
    global EdtAppInput
    AddSingleApp(EdtAppInput.Value)
    EdtAppInput.Value := ""
    SaveBlockerSettings()
}

AddAppGroup(items) {
    for item in items
        AddSingleApp(item)
    SaveBlockerSettings()
}

AddSingleApp(rawName) {
    global BlockedAppsList, LbBlockedApps
    exeName := Trim(StrLower(rawName))
    if (exeName = "")
        return
    if !InStr(exeName, ".exe")
        exeName .= ".exe"
    for existing in BlockedAppsList {
        if (existing = exeName)
            return
    }
    BlockedAppsList.Push(exeName)
    LbBlockedApps.Add([exeName])
}

RemoveSelectedApp(*) {
    global BlockedAppsList, LbBlockedApps
    idx := LbBlockedApps.Value
    if (idx > 0 && idx <= BlockedAppsList.Length) {
        BlockedAppsList.RemoveAt(idx)
        LbBlockedApps.Delete(idx)
        SaveBlockerSettings()
    }
}

ClearAllBlockedApps(*) {
    global BlockedAppsList, LbBlockedApps
    BlockedAppsList := []
    LbBlockedApps.Delete()
    SaveBlockerSettings()
}

PickSitePreset(*) {
    global DdlSitePresets, EdtSiteInput
    if (DdlSitePresets.Value > 1) {
        EdtSiteInput.Value := DdlSitePresets.Text
        DdlSitePresets.Choose(1)
        AddBlockedSite()
    }
}

AddBlockedSite(*) {
    global EdtSiteInput
    AddSingleSite(EdtSiteInput.Value)
    EdtSiteInput.Value := ""
    SaveBlockerSettings()
}

AddSiteGroup(items) {
    for item in items
        AddSingleSite(item)
    SaveBlockerSettings()
}

AddSingleSite(rawDomain) {
    global BlockedSitesList, LbBlockedSites
    domain := Trim(StrLower(rawDomain))
    domain := RegExReplace(domain, "^https?://", "")
    domain := RegExReplace(domain, "^www\.", "")
    domain := StrSplit(domain, "/")[1]
    if (domain = "")
        return
    for existing in BlockedSitesList {
        if (existing = domain)
            return
    }
    BlockedSitesList.Push(domain)
    LbBlockedSites.Add([domain])
}

RemoveSelectedSite(*) {
    global BlockedSitesList, LbBlockedSites
    idx := LbBlockedSites.Value
    if (idx > 0 && idx <= BlockedSitesList.Length) {
        BlockedSitesList.RemoveAt(idx)
        LbBlockedSites.Delete(idx)
        SaveBlockerSettings()
    }
}

ClearAllBlockedSites(*) {
    global BlockedSitesList, LbBlockedSites
    BlockedSitesList := []
    LbBlockedSites.Delete()
    SaveBlockerSettings()
}
; ==============================================================================
; PART 22 / 30: PAGE 2 FUNCTIONS - HOST <-> VIRTUALBOX LIVE CHAT
; ==============================================================================
SendChatCmd(cmd) {
    global ChatCmdFile
    try {
        IniWrite(cmd, ChatCmdFile, "Command", "Action")
        IniWrite(A_TickCount, ChatCmdFile, "Command", "ID")
    }
}

SendHostMessage(*) {
    global EdtChatMsg, ChatLogFile, ChkChatAutoPop
    txt := Trim(EdtChatMsg.Value, "`r`n ")
    if (txt = "")
        return

    EdtChatMsg.Value := ""
    ts := FormatTime(, "HH:mm:ss")
    line := "[" ts "] HOST: " StrReplace(txt, "`r`n", " ") "`r`n"

    try {
        FileAppend(line, ChatLogFile, "UTF-8")
        if (ChkChatAutoPop.Value = 1)
            SendChatCmd("OPEN")
        PollChatLog()
    }
}

SendQuickReply(*) {
    global DdlChatQuick, EdtChatMsg
    if (DdlChatQuick.Value <= 1)
        return
    EdtChatMsg.Value := DdlChatQuick.Text
    SendHostMessage()
}

PollChatLog() {
    global ChatLogFile, ChatBox, LastLogContent, ChkChatSound
    if !FileExist(ChatLogFile)
        return

    try content := FileRead(ChatLogFile, "UTF-8")
    catch
        return

    if (content = LastLogContent)
        return

    if (LastLogContent != "" && StrLen(content) > StrLen(LastLogContent)) {
        newPart := SubStr(content, StrLen(LastLogContent) + 1)
        if InStr(newPart, "] VM:") && (ChkChatSound.Value = 1)
            SoundBeep(880, 180)
    }

    LastLogContent := content
    ChatBox.Value := content
    ControlSend("{End}", ChatBox)
}

ClearChatHistory(*) {
    global ChatLogFile, ChatBox, LastLogContent
    try {
        if FileExist(ChatLogFile)
            FileDelete(ChatLogFile)
        LastLogContent := ""
        ChatBox.Value := "--- Chat Cleared ---`r`n"
        SendChatCmd("CLEAR")
    }
}

SaveChatHistory(*) {
    global ChatBox
    path := FileSelect("S16", A_ScriptDir "\VM_Chat_Transcript.txt", "Save Chat Log", "Text Files (*.txt)")
    if (path != "") {
        if FileExist(path)
            FileDelete(path)
        FileAppend(ChatBox.Value, path, "UTF-8")
    }
}

ChangeHostFont(*) {
    global DdlChatFont, ChatBox
    sz := Integer(StrReplace(DdlChatFont.Text, "pt", ""))
    ChatBox.SetFont("s" sz)
}
; ==============================================================================
; PART 23 / 30: PAGE 3 & PAGE 4 FUNCTIONS - CLIPBOARD & CMD INTERCEPTOR
; ==============================================================================

; --- Page 3: Live Clipboard Viewer & Blocker ---
SyncClipSettings(cmd := "update") {
    global ClipIniFile, ChkClipProtect, ChkOnlyNotepad, DdlClipMode, EdtReplaceText
    try {
        IniWrite(ChkClipProtect.Value, ClipIniFile, "Clipboard", "Active")
        IniWrite(ChkOnlyNotepad.Value, ClipIniFile, "Clipboard", "OnlyNotepad")
        IniWrite(DdlClipMode.Value,    ClipIniFile, "Clipboard", "Mode")
        IniWrite(EdtReplaceText.Value, ClipIniFile, "Clipboard", "ReplaceText")
        IniWrite(cmd,                  ClipIniFile, "Clipboard", "Action")
        IniWrite(A_TickCount,          ClipIniFile, "Clipboard", "CmdID")
    } catch as err {
        MsgBox("Could not write to " ClipIniFile ":`n" err.Message)
    }
}

PollVMClipboard() {
    global ClipLogFile, LastSeenClip, EdtLiveClip, ChkBeepOnCopy
    if !FileExist(ClipLogFile)
        return

    try content := FileRead(ClipLogFile, "UTF-8")
    catch
        return

    if (content != "" && content != LastSeenClip) {
        if (LastSeenClip != "" && ChkBeepOnCopy.Value = 1)
            SoundBeep(900, 120)
        LastSeenClip := content
        EdtLiveClip.Value := content
        ControlSend("{End}", EdtLiveClip)
    }
}

CopyLatestToHost(*) {
    global ClipIniFile
    try {
        latest := IniRead(ClipIniFile, "Clipboard", "LatestCaptured", "")
        if (latest != "") {
            A_Clipboard := StrReplace(latest, "||NL||", "`r`n")
            ToolTip("Copied VM text to your Host clipboard!")
            SetTimer(() => ToolTip(), -1500)
        }
    }
}

ClearViewerLog(*) {
    global ClipLogFile, LastSeenClip, EdtLiveClip
    try {
        if FileExist(ClipLogFile)
            FileDelete(ClipLogFile)
    }
    LastSeenClip := ""
    EdtLiveClip.Value := "--- Log Cleared ---`r`n"
}

; --- Page 4: Command Prompt (CMD) Troll & Interceptor ---
PickCmdPreset(*) {
    global DdlCmdPresets, EdtCmdReply
    if (DdlCmdPresets.Value > 1) {
        EdtCmdReply.Value := DdlCmdPresets.Text
        SyncCmdSettings()
    }
}

SyncCmdSettings(cmd := "update") {
    global CmdIniFile, ChkCmdActive, ChkOnlyAfterTree, DdlCmdMode, EdtCmdReply
    try {
        IniWrite(ChkCmdActive.Value,     CmdIniFile, "CmdTroll", "Active")
        IniWrite(ChkOnlyAfterTree.Value, CmdIniFile, "CmdTroll", "OnlyAfterTree")
        IniWrite(DdlCmdMode.Value,       CmdIniFile, "CmdTroll", "Mode")
        IniWrite(EdtCmdReply.Value,      CmdIniFile, "CmdTroll", "ReplyText")
        IniWrite(cmd,                    CmdIniFile, "CmdTroll", "Action")
        IniWrite(A_TickCount,            CmdIniFile, "CmdTroll", "CmdID")
    } catch as err {
        MsgBox("Could not write to " CmdIniFile ":`n" err.Message)
    }
}

PollCmdLog() {
    global CmdLogFile, LastLogTxt, EdtCmdLog
    if !FileExist(CmdLogFile)
        return
    try content := FileRead(CmdLogFile, "UTF-8")
    catch
        return
    if (content != "" && content != LastLogTxt) {
        LastLogTxt := content
        EdtCmdLog.Value := content
        ControlSend("{End}", EdtCmdLog)
    }
}

ClearCmdLog(*) {
    global CmdLogFile, LastLogTxt, EdtCmdLog
    try {
        if FileExist(CmdLogFile)
            FileDelete(CmdLogFile)
    }
    LastLogTxt := ""
    EdtCmdLog.Value := "--- Log Cleared ---`r`n"
}

; ==============================================================================
; PART 24 / 30: PAGE 5 & PAGE 6 FUNCTIONS - FILE PROTECTION & MEDIA PING-PONG
; ==============================================================================

; --- Page 5: VM File Protection ---
TogglePinVisibility(*) {
    global EdtPin, ChkShowPin
    EdtPin.Opt(ChkShowPin.Value ? "-Password" : "+Password")
}

LoadProtectionSettings() {
    global ConfigFile, ChkMaster, ChkCopyCut, ChkRename, ChkDelete, ChkRecycleBin, ChkClassicMenu, ChkAskPin, EdtPin, EdtDuration
    if !FileExist(ConfigFile) {
        SaveProtectionSettings()
        return
    }

    try {
        ChkMaster.Value      := Integer(IniRead(ConfigFile, "Protection", "MasterActive", "1"))
        ChkCopyCut.Value     := Integer(IniRead(ConfigFile, "Protection", "ProtectCopyCut", "1"))
        ChkRename.Value      := Integer(IniRead(ConfigFile, "Protection", "ProtectRename", "1"))
        ChkDelete.Value      := Integer(IniRead(ConfigFile, "Protection", "ProtectDelete", "1"))
        ChkRecycleBin.Value  := Integer(IniRead(ConfigFile, "Protection", "ProtectRecycleBin", "1"))
        ChkClassicMenu.Value := Integer(IniRead(ConfigFile, "Protection", "ClassicMenu", "1"))
        ChkAskPin.Value      := Integer(IniRead(ConfigFile, "Protection", "AskPinOnProtect", "1"))
        EdtPin.Value         := IniRead(ConfigFile, "Protection", "UnlockPin", "1234")
        EdtDuration.Value    := IniRead(ConfigFile, "Protection", "UnlockDuration", "60")
    } catch as err {
        MsgBox("Error reading settings.ini: " err.Message)
    }
}

SaveProtectionSettings(*) {
    global ConfigFile, ChkMaster, ChkCopyCut, ChkRename, ChkDelete, ChkRecycleBin, ChkClassicMenu, ChkAskPin, EdtPin, EdtDuration
    pinToSave := Trim(EdtPin.Value)
    if (pinToSave = "")
        pinToSave := "1234"

    try {
        IniWrite(ChkMaster.Value,      ConfigFile, "Protection", "MasterActive")
        IniWrite(ChkCopyCut.Value,     ConfigFile, "Protection", "ProtectCopyCut")
        IniWrite(ChkRename.Value,      ConfigFile, "Protection", "ProtectRename")
        IniWrite(ChkDelete.Value,      ConfigFile, "Protection", "ProtectDelete")
        IniWrite(ChkRecycleBin.Value,  ConfigFile, "Protection", "ProtectRecycleBin")
        IniWrite(ChkClassicMenu.Value, ConfigFile, "Protection", "ClassicMenu")
        IniWrite(ChkAskPin.Value,      ConfigFile, "Protection", "AskPinOnProtect")
        IniWrite(pinToSave,            ConfigFile, "Protection", "UnlockPin")
        IniWrite(EdtDuration.Value,    ConfigFile, "Protection", "UnlockDuration")
    } catch as err {
        MsgBox("Could not save settings to " ConfigFile ":`n" err.Message)
    }
}


ForceRelockVM(*) {
    global ConfigFile
    SaveProtectionSettings()
    try {
        IniWrite(A_TickCount, ConfigFile, "Protection", "ForceRelockID")
    }
}

; --- Page 6: Multi-Media VM Ping-Pong ---
AddMediaFiles(*) {
    global MediaDir, Items, NextID
    filter := "Media (*.png; *.jpg; *.jpeg; *.gif; *.bmp; *.mp4; *.webm; *.avi; *.mov; *.wmv)"
    chosenList := FileSelect("M1", , "Select One or More Images / Videos", filter)
    if (chosenList.Length = 0)
        return

    for chosen in chosenList {
        SplitPath(chosen, &fileName, , &ext)
        ext := StrLower(ext)
        mediaType := (ext = "mp4" || ext = "webm" || ext = "avi" || ext = "mov" || ext = "wmv") ? "video" : "image"
        destPath := MediaDir "\" fileName

        try {
            FileCopy(chosen, destPath, 1)
            item := Map(
                "id", NextID,
                "file", fileName,
                "type", mediaType,
                "active", 1,
                "mode", "diag",
                "speed", 6,
                "width", 200,
                "alpha", 100,
                "mute", 1,
                "ghost", 1,
                "top", 1,
                "wobble", 0,
                "chaos", 0
            )
            Items[NextID] := item
            NextID += 1
        } catch as err {
            MsgBox("Failed to copy " fileName ":`n" err.Message)
        }
    }
    RefreshListView()
    SyncAllToVM("update")
}

DuplicateSelectedItem(*) {
    global Items, NextID
    id := GetSelectedID()
    if (!id || !Items.Has(id))
        return
    src := Items[id]
    copy := src.Clone()
    copy["id"] := NextID
    Items[NextID] := copy
    NextID += 1
    RefreshListView()
    SyncAllToVM("update")
}

RefreshListView() {
    global LvItems, Items, TxtGlobalStatus
    selID := GetSelectedID()
    LvItems.Delete()
    for id, item in Items {
        row := LvItems.Add(, item["id"], item["file"], item["type"], item["active"] ? "Playing" : "Paused", item["mode"], item["speed"], item["width"])
        if (id = selID)
            LvItems.Modify(row, "Select Focus")
    }
    TxtGlobalStatus.Value := "ACTIVE ITEMS: " Items.Count
}

GetSelectedID() {
    global LvItems
    row := LvItems.GetNext(0, "F")
    if (!row)
        return 0
    return Integer(LvItems.GetText(row, 1))
}

OnListSelect(*) {
    global Items, DdlMediaMode, SldMediaSpeed, TxtMediaSpeed, SldMediaSize, TxtMediaSize, SldMediaAlpha, TxtMediaAlpha
    global ChkMediaMute, ChkClickThrough, ChkMediaTop, ChkWobble, ChkChaosSpeed
    id := GetSelectedID()
    if (!id || !Items.Has(id))
        return

    item := Items[id]
    modeMap := Map("diag", 1, "lr", 2, "ud", 3, "dvd", 4, "teleport", 5, "static", 6)
    DdlMediaMode.Value := modeMap.Has(item["mode"]) ? modeMap[item["mode"]] : 1

    SldMediaSpeed.Value := item["speed"]
    TxtMediaSpeed.Value := item["speed"]
    SldMediaSize.Value  := item["width"]
    TxtMediaSize.Value  := item["width"]
    SldMediaAlpha.Value := item["alpha"]
    TxtMediaAlpha.Value := item["alpha"] "%"

    ChkMediaMute.Value    := item["mute"]
    ChkClickThrough.Value := item["ghost"]
    ChkMediaTop.Value     := item["top"]
    ChkWobble.Value       := item["wobble"]
    ChkChaosSpeed.Value   := item["chaos"]
}

UpdateSelectedFromControls(*) {
    global Items, DdlMediaMode, SldMediaSpeed, TxtMediaSpeed, SldMediaSize, TxtMediaSize, SldMediaAlpha, TxtMediaAlpha
    global ChkMediaMute, ChkClickThrough, ChkMediaTop, ChkWobble, ChkChaosSpeed
    id := GetSelectedID()
    if (!id || !Items.Has(id))
        return

    modes := ["diag", "lr", "ud", "dvd", "teleport", "static"]
    item := Items[id]
    item["mode"]   := modes[DdlMediaMode.Value]
    item["speed"]  := SldMediaSpeed.Value
    item["width"]  := SldMediaSize.Value
    item["alpha"]  := SldMediaAlpha.Value
    item["mute"]   := ChkMediaMute.Value
    item["ghost"]  := ChkClickThrough.Value
    item["top"]    := ChkMediaTop.Value
    item["wobble"] := ChkWobble.Value
    item["chaos"]  := ChkChaosSpeed.Value

    TxtMediaSpeed.Value := item["speed"]
    TxtMediaSize.Value  := item["width"]
    TxtMediaAlpha.Value := item["alpha"] "%"

    RefreshListView()
    SetTimer(() => SyncAllToVM("update"), -60)
}

ToggleSelectedPause(*) {
    global Items
    id := GetSelectedID()
    if (!id || !Items.Has(id))
        return
    Items[id]["active"] := !Items[id]["active"]
    RefreshListView()
    SyncAllToVM("update")
}

ToggleAllPause(*) {
    global Items
    if (Items.Count = 0)
        return
    anyActive := false
    for _, item in Items {
        if (item["active"])
            anyActive := true
    }
    newState := anyActive ? 0 : 1
    for _, item in Items
        item["active"] := newState
    RefreshListView()
    SyncAllToVM("update")
}

RemoveSelectedItem(*) {
    global Items
    id := GetSelectedID()
    if (!id || !Items.Has(id))
        return
    Items.Delete(id)
    RefreshListView()
    SyncAllToVM("update")
}

ClearAllMedia(*) {
    global Items
    Items.Clear()
    RefreshListView()
    SyncAllToVM("clear")
}

SyncAllToVM(action := "update") {
    global StateFile, Items, CmdCounter
    CmdCounter += 1
    try {
        if FileExist(StateFile)
            FileDelete(StateFile)

        idList := ""
        for id, item in Items {
            idList .= (idList = "" ? "" : ",") id
            sec := "Item_" id
            IniWrite(item["file"],   StateFile, sec, "File")
            IniWrite(item["type"],   StateFile, sec, "Type")
            IniWrite(item["active"], StateFile, sec, "Active")
            IniWrite(item["mode"],   StateFile, sec, "Mode")
            IniWrite(item["speed"],  StateFile, sec, "Speed")
            IniWrite(item["width"],  StateFile, sec, "Width")
            IniWrite(item["alpha"],  StateFile, sec, "Alpha")
            IniWrite(item["mute"],   StateFile, sec, "Mute")
            IniWrite(item["ghost"],  StateFile, sec, "Ghost")
            IniWrite(item["top"],    StateFile, sec, "Top")
            IniWrite(item["wobble"], StateFile, sec, "Wobble")
            IniWrite(item["chaos"],  StateFile, sec, "Chaos")
        }
        IniWrite(idList,     StateFile, "Global", "IDs")
        IniWrite(action,     StateFile, "Global", "Action")
        IniWrite(CmdCounter, StateFile, "Global", "CmdID")
    } catch {
    }
}
; ==============================================================================
; PART 25 / 30: PAGES 7 & 8 FUNCTIONS - INPUT LOCK, BROWSER & CURSOR MARKER
; ==============================================================================
global VmBrowserGui := ""

OpenVmFileBrowser(*) {
    global VmBrowserGui, MyGui, SharedDir

    if IsSet(VmBrowserGui) && IsObject(VmBrowserGui) {
        try {
            VmBrowserGui.Show()
            return
        }
    }

    if !DirExist(SharedDir)
        DirCreate(SharedDir)

    CmdFile     := SharedDir "\command.txt"
    DirListFile := SharedDir "\dir_list.txt"
    ContentFile := SharedDir "\file_content.txt"
    StatusFile  := SharedDir "\status.txt"
    CurrentPath := "DRIVES"

    VmBrowserGui := Gui("+AlwaysOnTop +Resize +Owner" MyGui.Hwnd, "Stealth VM File Browser (Invisible to AnyDesk)")
    VmBrowserGui.SetFont("s9", "Segoe UI")
    VmBrowserGui.BackColor := "1E1E1E"

    ; --- Top Navigation Bar ---
    BtnDrives := VmBrowserGui.Add("Button", "x12 y10 w75 h26", "💾 Drives")
    BtnUp     := VmBrowserGui.Add("Button", "x93 y10 w65 h26", "⬆ Up")
    EdtPath   := VmBrowserGui.Add("Edit", "x164 y11 w435 h24 Background2D2D2D cFFFFFF", "DRIVES")
    BtnGo     := VmBrowserGui.Add("Button", "x605 y10 w65 h26 Default", "Go")
    BtnRef    := VmBrowserGui.Add("Button", "x676 y10 w75 h26", "🔄 Refresh")

    ; --- Quick Shortcut Buttons ---
    BtnDesk := VmBrowserGui.Add("Button", "x12 y42 w95 h24", "Desktop")
    BtnDown := VmBrowserGui.Add("Button", "x113 y42 w95 h24", "Downloads")
    BtnDocs := VmBrowserGui.Add("Button", "x214 y42 w95 h24", "Documents")
    BtnC    := VmBrowserGui.Add("Button", "x315 y42 w75 h24", "C:\")
    BtnZ    := VmBrowserGui.Add("Button", "x396 y42 w75 h24", "Z:\")

    ; --- Main File ListView ---
    LvFiles := VmBrowserGui.Add("ListView", "x12 y74 w739 h330 Grid -Multi Background252526 cFFFFFF", ["Type", "Name", "Size"])
    LvFiles.ModifyCol(1, 70)
    LvFiles.ModifyCol(2, 520)
    LvFiles.ModifyCol(3, 125)

    ; --- Action Buttons (Bottom) ---
    VmBrowserGui.SetFont("s9 Bold", "Segoe UI")
    BtnRun    := VmBrowserGui.Add("Button", "x12 y414 w185 h34", "▶ Run / Open Invisibly")
    BtnRead   := VmBrowserGui.Add("Button", "x205 y414 w175 h34", "📄 View Text File")
    BtnDelete := VmBrowserGui.Add("Button", "x388 y414 w175 h34", "🗑️ Delete Item")
    BtnCopyIn := VmBrowserGui.Add("Button", "x571 y414 w180 h34", "📥 Copy Host File -> VM")
    VmBrowserGui.SetFont("s9 Norm", "Segoe UI")

    TxtStatus := VmBrowserGui.Add("Text", "x12 y456 w739 c00FF88", "Ready — Connected to " SharedDir)

    ; --- Events ---
    BtnDrives.OnEvent("Click", (*) => NavigateTo("DRIVES"))
    BtnUp.OnEvent("Click", GoParentFolder)
    BtnGo.OnEvent("Click", (*) => NavigateTo(Trim(EdtPath.Value)))
    BtnRef.OnEvent("Click", (*) => NavigateTo(CurrentPath))

    BtnDesk.OnEvent("Click", (*) => NavigateTo("C:\Users\Desktop\Desktop"))
    BtnDown.OnEvent("Click", (*) => NavigateTo("C:\Users\Desktop\Downloads"))
    BtnDocs.OnEvent("Click", (*) => NavigateTo("C:\Users\Desktop\Documents"))
    BtnC.OnEvent("Click",    (*) => NavigateTo("C:\"))
    BtnZ.OnEvent("Click",    (*) => NavigateTo("Z:\"))

    LvFiles.OnEvent("DoubleClick", OnItemDoubleClick)
    BtnRun.OnEvent("Click", RunSelectedItem)
    BtnRead.OnEvent("Click", ReadSelectedItem)
    BtnDelete.OnEvent("Click", DeleteSelectedItem)
    BtnCopyIn.OnEvent("Click", CopyHostFileToVmFolder)
    VmBrowserGui.OnEvent("Close", CloseVmFileBrowser)

    VmBrowserGui.Show("w763 h482")
    SetTimer(WatchVmBrowserResponses, 150)
    NavigateTo("DRIVES")

    ; --- Internal Bridge & Navigation Functions ---
    SendBrowserBridge(payload) {
        tmp := CmdFile ".tmp"
        try {
            if FileExist(tmp)
                FileDelete(tmp)
            FileAppend(payload, tmp, "UTF-8")
            FileMove(tmp, CmdFile, 1)
        } catch as err {
            TxtStatus.Text := "Bridge Error: " err.Message
        }
    }

    NavigateTo(targetPath) {
        if (targetPath = "")
            targetPath := "DRIVES"

        CurrentPath := targetPath
        EdtPath.Value := CurrentPath
        TxtStatus.Text := "Listing: " CurrentPath "..."
        try FileDelete(DirListFile)
        SendBrowserBridge("LIST_DIR|" CurrentPath)
    }

    GoParentFolder(*) {
        if (CurrentPath = "DRIVES" || StrLen(CurrentPath) <= 3) {
            NavigateTo("DRIVES")
            return
        }
        clean := RTrim(CurrentPath, "\")
        pos := InStr(clean, "\", , -1)
        if (pos <= 3)
            NavigateTo(SubStr(clean, 1, 3))
        else
            NavigateTo(SubStr(clean, 1, pos - 1))
    }

    OnItemDoubleClick(LV, row) {
        if (row = 0)
            return

        itemType := LV.GetText(row, 1)
        itemName := LV.GetText(row, 2)

        if (itemType = "DRIVE") {
            NavigateTo(itemName)
        } else if (itemType = "FOLDER") {
            base := RTrim(CurrentPath, "\")
            NavigateTo(base "\" itemName)
        } else {
            RunSelectedItem()
        }
    }

    GetSelectedFullPath(&itemType := "") {
        row := LvFiles.GetNext(0)
        if (row = 0)
            return ""

        itemType := LvFiles.GetText(row, 1)
        itemName := LvFiles.GetText(row, 2)
        if (itemType = "DRIVE")
            return itemName
        return RTrim(CurrentPath, "\") "\" itemName
    }

    RunSelectedItem(*) {
        fullPath := GetSelectedFullPath(&itemType)
        if (fullPath = "") {
            MsgBox("Select a file or program first.", "Nothing Selected", "Icon!")
            return
        }
        if (itemType = "FOLDER" || itemType = "DRIVE") {
            NavigateTo(fullPath)
            return
        }
        TxtStatus.Text := "Launching invisibly in VM: " fullPath
        SendBrowserBridge("START_APP|" fullPath)
    }

    ReadSelectedItem(*) {
        fullPath := GetSelectedFullPath(&itemType)
        if (fullPath = "" || itemType != "FILE") {
            MsgBox("Select a file to read first.", "Select a File", "Icon!")
            return
        }
        try FileDelete(ContentFile)
        TxtStatus.Text := "Reading file from VM: " fullPath
        SendBrowserBridge("READ_FILE|" fullPath)
    }

    DeleteSelectedItem(*) {
        fullPath := GetSelectedFullPath(&itemType)
        if (fullPath = "" || itemType = "DRIVE") {
            MsgBox("Select a file or folder to delete.", "Nothing Selected", "Icon!")
            return
        }
        res := MsgBox("Permanently delete inside VM?`n`n" fullPath, "Confirm VM Delete", "YesNo Icon! 0x40000")
        if (res != "Yes")
            return

        TxtStatus.Text := "Deleting: " fullPath
        SendBrowserBridge("DELETE_PATH|" fullPath)
        SetTimer(() => NavigateTo(CurrentPath), -500)
    }

    CopyHostFileToVmFolder(*) {
        if (CurrentPath = "DRIVES") {
            MsgBox("Open a destination folder (like C:\ or Desktop) first.", "Select Folder", "Icon!")
            return
        }
        srcFile := FileSelect(1, , "Select File on Host to Copy into VM")
        if (srcFile = "")
            return

        SplitPath(srcFile, &fName)
        stagePath := SharedDir "\_upload_" fName
        destPath  := RTrim(CurrentPath, "\") "\" fName

        try {
            FileCopy(srcFile, stagePath, 1)
            SendBrowserBridge('RUN_CMD|copy /Y "Z:\Config\_upload_' fName '" "' destPath '" && del "Z:\Config\_upload_' fName '"')
            TxtStatus.Text := "Uploaded " fName " -> " destPath
            SetTimer(() => NavigateTo(CurrentPath), -700)
        } catch as err {
            MsgBox("Upload failed: " err.Message)
        }
    }

    WatchVmBrowserResponses() {
        if !IsObject(VmBrowserGui)
            return

        if FileExist(DirListFile) {
            try {
                raw := FileRead(DirListFile, "UTF-8")
                FileDelete(DirListFile)
                ParseDirectoryListing(raw)
            }
        }

        if FileExist(ContentFile) {
            try {
                txt := FileRead(ContentFile, "UTF-8")
                FileDelete(ContentFile)
                ShowFileViewerPopup(txt)
            }
        }

        if FileExist(StatusFile) {
            try {
                st := Trim(FileRead(StatusFile, "UTF-8"))
                FileDelete(StatusFile)
                if (st != "")
                    TxtStatus.Text := "VM: " st
            }
        }
    }

    ParseDirectoryListing(raw) {
        LvFiles.Opt("-Redraw")
        LvFiles.Delete()
        count := 0

        Loop Parse, raw, "`n", "`r" {
            line := Trim(A_LoopField)
            if (line = "" || SubStr(line, 1, 3) = "===" || line = "(Folder is empty)")
                continue

            if RegExMatch(line, "^([A-Z]:\\)\s+\[(.*)\]$", &m) {
                LvFiles.Add(, "DRIVE", m[1], m[2])
                count += 1
            } else if RegExMatch(line, "^<DIR>\s+\|\s+(.+)$", &m) {
                LvFiles.Add(, "FOLDER", Trim(m[1]), "<DIR>")
                count += 1
            } else if RegExMatch(line, "^([\d\s]+B)\s+\|\s+(.+)$", &m) {
                LvFiles.Add(, "FILE", Trim(m[2]), Trim(m[1]))
                count += 1
            }
        }

        LvFiles.Opt("+Redraw")
        TxtStatus.Text := "Loaded " count " item(s) in " CurrentPath
    }

    ShowFileViewerPopup(content) {
        vGui := Gui("+AlwaysOnTop +Resize +Owner" VmBrowserGui.Hwnd, "VM File Content Viewer")
        vGui.SetFont("s10", "Consolas")
        vGui.Add("Edit", "w620 h400 ReadOnly Multi", content)
        vGui.Show()
    }

    CloseVmFileBrowser(*) {
        SetTimer(WatchVmBrowserResponses, 0)
        if IsObject(VmBrowserGui) {
            VmBrowserGui.Destroy()
            VmBrowserGui := ""
        }
    }
}


; --- Popup GUI: Host <-> VirtualBox Bridge (Opened via 💻 COMMAND Button) ---
; --- Popup GUI: Host <-> VirtualBox Bridge (Opened via 💻 COMMAND Button in Settings) ---
OpenRestartAppGui(*) {
    global RestartAppGui, MyGui, SharedDir

    if IsSet(RestartAppGui) && IsObject(RestartAppGui) {
        try {
            RestartAppGui.Show()
            return
        }
    }

    if !DirExist(SharedDir)
        DirCreate(SharedDir)

    CmdFile      := SharedDir "\command.txt"
    StatusFile   := SharedDir "\status.txt"
    SavedAppsIni := SharedDir "\saved_apps.ini"
    SavedApps    := []

    RestartAppGui := Gui("+AlwaysOnTop +Owner" MyGui.Hwnd, "Host <-> VirtualBox Bridge")
    RestartAppGui.SetFont("s10", "Segoe UI")

    ; --- Left Side: Command & Log ---
    RestartAppGui.Add("Text", "x15 y15", "Command:")
    DdlCmd := RestartAppGui.Add("DropDownList", "x95 y12 w150 Choose1", ["START_APP", "KILL_APP", "RUN_CMD", "POPUP", "PING"])

    RestartAppGui.Add("Text", "x255 y15", "Argument:")
    EdtArg := RestartAppGui.Add("Edit", "x325 y12 w260", "C:\Windows\System32\Shell.exe")

    BtnSend := RestartAppGui.Add("Button", "x595 y11 w90 h26 Default", "Send")
    BtnSend.OnEvent("Click", SendToVM)

    OutBox := RestartAppGui.Add("Edit", "x15 y50 w670 h240 ReadOnly Multi", "Ready. Watching " SharedDir "...`r`n")

    ; --- Master Kill Switch (Bottom Left) ---
    RestartAppGui.SetFont("s9 Bold", "Segoe UI")
    BtnMasterKill := RestartAppGui.Add("Button", "x15 y298 w670 h30 +BackgroundCC0000 cFFFFFF", "🛑 KILL SWITCH (Ctrl+Alt+K) — Stop VM Bridge && Close")
    BtnMasterKill.OnEvent("Click", (*) => TriggerMasterKillSwitch(true))
    RestartAppGui.SetFont("s10 Norm", "Segoe UI")

    ; --- Right Side: Saved Apps / Files List ---
    RestartAppGui.Add("GroupBox", "x700 y6 w310 h322", "Saved Apps && Files")

    LvApps := RestartAppGui.Add("ListView", "x712 y28 w286 h218 Grid -Multi", ["Name", "Path"])
    LvApps.ModifyCol(1, 105)
    LvApps.ModifyCol(2, 175)
    LvApps.OnEvent("Click", OnAppSelected)
    LvApps.OnEvent("DoubleClick", RunSelectedApp)

    BtnRunApp := RestartAppGui.Add("Button", "x712 y254 w139 h30", "▶ Run Selected")
    BtnRunApp.OnEvent("Click", RunSelectedApp)

    BtnKillApp := RestartAppGui.Add("Button", "x859 y254 w139 h30", "⏹ Kill Selected")
    BtnKillApp.OnEvent("Click", KillSelectedApp)

    BtnAddApp := RestartAppGui.Add("Button", "x712 y290 w90 h28", "+ Add")
    BtnAddApp.OnEvent("Click", AddNewAppToList)

    BtnEditApp := RestartAppGui.Add("Button", "x810 y290 w90 h28", "Edit")
    BtnEditApp.OnEvent("Click", EditSelectedApp)

    BtnDelApp := RestartAppGui.Add("Button", "x908 y290 w90 h28", "Remove")
    BtnDelApp.OnEvent("Click", RemoveSelectedApp)

    RestartAppGui.OnEvent("Close", CloseRestartAppGui)
    LoadSavedApps()
    RestartAppGui.Show("w1025 h342")

    SetTimer(ReadVMReply, 250)

    ; --- Bridge Functions ---
    SendToVM(*) {
        cmd := DdlCmd.Text
        arg := Trim(EdtArg.Value)
        SendRawPayload((arg != "") ? (cmd "|" arg) : cmd)
    }

    SendRawPayload(payload) {
        tmp := CmdFile ".tmp"
        try {
            if FileExist(tmp)
                FileDelete(tmp)
            FileAppend(payload, tmp, "UTF-8")
            FileMove(tmp, CmdFile, 1)
            OutBox.Value .= "[HOST -> VM] Sent: " payload "`r`n"
            SendMessage(0x0115, 7, 0, OutBox.Hwnd)
        } catch as err {
            OutBox.Value .= "[ERROR] Could not write command: " err.Message "`r`n"
        }
    }

    ReadVMReply() {
        if !IsObject(RestartAppGui) || !FileExist(StatusFile)
            return
        try {
            reply := FileRead(StatusFile, "UTF-8")
            FileDelete(StatusFile)
            OutBox.Value .= "[VM -> HOST] " reply "`r`n"
            SendMessage(0x0115, 7, 0, OutBox.Hwnd)
        }
    }

    TriggerMasterKillSwitch(askConfirm := true) {
        if (askConfirm) {
            res := MsgBox("Close VM Bridge inside the Virtual Machine and close this window?", "Confirm Kill Switch", "YesNo Icon! 0x40000")
            if (res != "Yes")
                return
        }
        SendRawPayload("KILL_BRIDGE")
        Sleep(200)
        CloseRestartAppGui()
    }

    CloseRestartAppGui(*) {
        SetTimer(ReadVMReply, 0)
        if IsObject(RestartAppGui) {
            RestartAppGui.Destroy()
            RestartAppGui := ""
        }
    }

    ; --- Saved Apps List Functions ---
    LoadSavedApps() {
        SavedApps := []
        LvApps.Delete()

        if !FileExist(SavedAppsIni) {
            SavedApps.Push({Name: "Shell.exe", Path: "C:\Windows\System32\Shell.exe"})
            SaveAppsToIni()
        } else {
            count := Integer(IniRead(SavedAppsIni, "Apps", "Count", "0"))
            Loop count {
                raw := IniRead(SavedAppsIni, "Apps", "Item_" A_Index, "")
                if (raw != "") {
                    parts := StrSplit(raw, "|", , 2)
                    if (parts.Length = 2)
                        SavedApps.Push({Name: parts[1], Path: parts[2]})
                }
            }
        }

        for item in SavedApps
            LvApps.Add(, item.Name, item.Path)
    }

    SaveAppsToIni() {
        try {
            if FileExist(SavedAppsIni)
                FileDelete(SavedAppsIni)
            IniWrite(SavedApps.Length, SavedAppsIni, "Apps", "Count")
            for i, item in SavedApps
                IniWrite(item.Name "|" item.Path, SavedAppsIni, "Apps", "Item_" i)
        }
    }

    OnAppSelected(LVObj, row) {
        if (row > 0 && row <= SavedApps.Length) {
            DdlCmd.Choose(1) ; START_APP
            EdtArg.Value := SavedApps[row].Path
        }
    }

    RunSelectedApp(*) {
        row := LvApps.GetNext(0, "F")
        if (row = 0 || row > SavedApps.Length) {
            MsgBox("Please select an item from the Saved Apps list first.", "Nothing Selected", "Icon!")
            return
        }
        DdlCmd.Choose(1) ; START_APP
        EdtArg.Value := SavedApps[row].Path
        SendToVM()
    }

    KillSelectedApp(*) {
        row := LvApps.GetNext(0, "F")
        if (row = 0 || row > SavedApps.Length) {
            MsgBox("Please select an item from the Saved Apps list to kill.", "Nothing Selected", "Icon!")
            return
        }
        SplitPath(SavedApps[row].Path, &exeName)
        if (exeName = "")
            exeName := SavedApps[row].Path

        DdlCmd.Choose(2) ; KILL_APP
        EdtArg.Value := exeName
        SendToVM()
    }

    AddNewAppToList(*) {
        AddGui := Gui("+AlwaysOnTop +Owner" RestartAppGui.Hwnd, "Add App / File to List")
        AddGui.SetFont("s10", "Segoe UI")

        AddGui.Add("Text", "x15 y15", "Display Name:")
        EdtName := AddGui.Add("Edit", "x115 y12 w260", "")

        AddGui.Add("Text", "x15 y50", "VM File Path:")
        EdtPath := AddGui.Add("Edit", "x115 y47 w260", Trim(EdtArg.Value))

        BtnSave := AddGui.Add("Button", "x115 y85 w125 h28 Default", "Save")
        BtnCancel := AddGui.Add("Button", "x250 y85 w125 h28", "Cancel")

        BtnSave.OnEvent("Click", SaveEntry)
        BtnCancel.OnEvent("Click", (*) => AddGui.Destroy())
        AddGui.Show("w395 h128")

        SaveEntry(*) {
            appName := StrReplace(Trim(EdtName.Value), "|", "-")
            appPath := Trim(EdtPath.Value)
            if (appName = "" || appPath = "") {
                MsgBox("Please enter both a Name and a VM File Path.", "Missing Info", "Icon!")
                return
            }
            SavedApps.Push({Name: appName, Path: appPath})
            LvApps.Add(, appName, appPath)
            SaveAppsToIni()
            AddGui.Destroy()
        }
    }

    EditSelectedApp(*) {
        row := LvApps.GetNext(0, "F")
        if (row = 0 || row > SavedApps.Length) {
            MsgBox("Select an item to edit first.", "Nothing Selected", "Icon!")
            return
        }

        currItem := SavedApps[row]

        EditGui := Gui("+AlwaysOnTop +Owner" RestartAppGui.Hwnd, "Edit App / File")
        EditGui.SetFont("s10", "Segoe UI")

        EditGui.Add("Text", "x15 y15", "Display Name:")
        EdtName := EditGui.Add("Edit", "x115 y12 w260", currItem.Name)

        EditGui.Add("Text", "x15 y50", "VM File Path:")
        EdtPath := EditGui.Add("Edit", "x115 y47 w260", currItem.Path)

        BtnSave := EditGui.Add("Button", "x115 y85 w125 h28 Default", "Update")
        BtnCancel := EditGui.Add("Button", "x250 y85 w125 h28", "Cancel")

        BtnSave.OnEvent("Click", UpdateEntry)
        BtnCancel.OnEvent("Click", (*) => EditGui.Destroy())
        EditGui.Show("w395 h128")

        UpdateEntry(*) {
            newName := StrReplace(Trim(EdtName.Value), "|", "-")
            newPath := Trim(EdtPath.Value)
            if (newName = "" || newPath = "") {
                MsgBox("Please enter both a Name and a VM File Path.", "Missing Info", "Icon!")
                return
            }
            SavedApps[row] := {Name: newName, Path: newPath}
            LvApps.Modify(row, , newName, newPath)
            EdtArg.Value := newPath
            SaveAppsToIni()
            EditGui.Destroy()
        }
    }

    RemoveSelectedApp(*) {
        row := LvApps.GetNext(0, "F")
        if (row = 0 || row > SavedApps.Length) {
            MsgBox("Select an item to remove first.", "Nothing Selected", "Icon!")
            return
        }
        SavedApps.RemoveAt(row)
        LvApps.Delete(row)
        SaveAppsToIni()
    }
}

global VmTaskGui := ""

OpenVmTaskManager(*) {
    global VmTaskGui, MyGui, SharedDir

    if IsSet(VmTaskGui) && IsObject(VmTaskGui) {
        try {
            VmTaskGui.Show()
            return
        }
    }

    CmdFile      := SharedDir "\command.txt"
    TaskListFile := SharedDir "\vm_tasks.txt"
    AllWindows   := []
    AllProcs     := []
    AutoRefresh  := true

    VmTaskGui := Gui("+Resize +AlwaysOnTop +Owner" MyGui.Hwnd, "VirtualBox Live Window & Task Manager")
    VmTaskGui.SetFont("s9", "Segoe UI")

    VmTaskGui.Add("Text", "x12 y14", "Search:")
    EdtFilter := VmTaskGui.Add("Edit", "x60 y10 w240 h24", "")
    EdtFilter.OnEvent("Change", RenderFilteredLists)

    BtnRefresh := VmTaskGui.Add("Button", "x310 y9 w95 h26", "🔄 Refresh")
    BtnRefresh.OnEvent("Click", RequestVmTasks)

    ChkAuto := VmTaskGui.Add("Checkbox", "x415 y14 Checked", "Auto-Refresh (2s)")
    ChkAuto.OnEvent("Click", (*) => (AutoRefresh := !!ChkAuto.Value))

    TxtCount := VmTaskGui.Add("Text", "x545 y14 w150 Right cGray", "Windows: 0 | Procs: 0")

    Tabs := VmTaskGui.Add("Tab3", "x12 y44 w685 h370", ["🪟 Open Windows (Visible Apps)", "⚙️ All Background Processes (.exe)"])

    Tabs.UseTab(1)
    LvWin := VmTaskGui.Add("ListView", "x24 y76 w660 h326 Grid -Multi Sort", ["Window Title (What is on VM Screen)", "Program (.exe)", "PID"])
    LvWin.ModifyCol(1, 390)
    LvWin.ModifyCol(2, 175)
    LvWin.ModifyCol(3, 70)
    LvWin.OnEvent("DoubleClick", EndSelectedItem)

    Tabs.UseTab(2)
    LvProc := VmTaskGui.Add("ListView", "x24 y76 w660 h326 Grid -Multi Sort", ["Process Name (.exe)", "PID", "Memory Usage"])
    LvProc.ModifyCol(1, 340)
    LvProc.ModifyCol(2, 110)
    LvProc.ModifyCol(3, 180)
    LvProc.OnEvent("DoubleClick", EndSelectedItem)

    Tabs.UseTab()

    VmTaskGui.SetFont("s9 Bold", "Segoe UI")
    BtnEndTask := VmTaskGui.Add("Button", "x12 y424 w225 h34 +BackgroundCC0000 cFFFFFF", "⏹ End Selected Program")
    BtnEndTask.OnEvent("Click", EndSelectedItem)
    VmTaskGui.SetFont("s9 Norm", "Segoe UI")

    TxtTaskStatus := VmTaskGui.Add("Text", "x250 y433 w445 Right c0078D7", "Ready — Connecting to VM...")

    VmTaskGui.OnEvent("Close", CloseVmTaskManager)
    VmTaskGui.Show("w710 h470")

    RequestVmTasks()
    SetTimer(AutoRefreshLoop, 2000)
    SetTimer(WatchTaskOutput, 250)

    AutoRefreshLoop() {
        if (AutoRefresh && IsObject(VmTaskGui))
            RequestVmTasks()
    }

    RequestVmTasks(*) {
        SendVmBridgeCmd("GET_TASKS")
    }

    SendVmBridgeCmd(payload) {
        tmp := CmdFile ".tmp"
        try {
            if FileExist(tmp)
                FileDelete(tmp)
            FileAppend(payload, tmp, "UTF-8")
            FileMove(tmp, CmdFile, 1)
        }
    }

    WatchTaskOutput() {
        if !IsObject(VmTaskGui) || !FileExist(TaskListFile)
            return

        try {
            raw := FileRead(TaskListFile, "UTF-8")
            FileDelete(TaskListFile)
        } catch {
            return
        }

        AllWindows := []
        AllProcs   := []

        Loop Parse, raw, "`n", "`r" {
            line := Trim(A_LoopField)
            if (line = "")
                continue
            parts := StrSplit(line, "|")
            if (parts[1] = "WINDOW" && parts.Length >= 4)
                AllWindows.Push({Title: parts[2], Proc: parts[3], PID: parts[4]})
            else if (parts[1] = "PROC" && parts.Length >= 4)
                AllProcs.Push({Name: parts[2], PID: parts[3], Mem: parts[4]})
        }

        RenderFilteredLists()
        TxtTaskStatus.Text := "Updated: " FormatTime(, "HH:mm:ss")
    }

    RenderFilteredLists(*) {
        filterTxt := StrLower(Trim(EdtFilter.Value))

        selWinPID := ""
        r1 := LvWin.GetNext(0)
        if (r1 > 0)
            selWinPID := LvWin.GetText(r1, 3)

        LvWin.Opt("-Redraw")
        LvWin.Delete()
        winShown := 0
        for w in AllWindows {
            if (filterTxt != "" && !InStr(StrLower(w.Title), filterTxt) && !InStr(StrLower(w.Proc), filterTxt))
                continue
            idx := LvWin.Add(, w.Title, w.Proc, w.PID)
            if (selWinPID != "" && w.PID = selWinPID)
                LvWin.Modify(idx, "Select Focus")
            winShown += 1
        }
        LvWin.Opt("+Redraw")

        selProcPID := ""
        r2 := LvProc.GetNext(0)
        if (r2 > 0)
            selProcPID := LvProc.GetText(r2, 2)

        LvProc.Opt("-Redraw")
        LvProc.Delete()
        procShown := 0
        for p in AllProcs {
            if (filterTxt != "" && !InStr(StrLower(p.Name), filterTxt) && !InStr(p.PID, filterTxt))
                continue
            idx := LvProc.Add(, p.Name, p.PID, p.Mem)
            if (selProcPID != "" && p.PID = selProcPID)
                LvProc.Modify(idx, "Select Focus")
            procShown += 1
        }
        LvProc.Opt("+Redraw")

        TxtCount.Text := "Windows: " winShown " | Procs: " procShown
    }

    EndSelectedItem(*) {
        exeToKill := ""
        pidToKill := ""
        if (Tabs.Value = 1) {
            row := LvWin.GetNext(0)
            if (row = 0) {
                MsgBox("Select an open window from the list first.", "Nothing Selected", "Icon!")
                return
            }
            exeToKill := Trim(LvWin.GetText(row, 2))
            pidToKill := Trim(LvWin.GetText(row, 3))
        } else {
            row := LvProc.GetNext(0)
            if (row = 0) {
                MsgBox("Select a process from the list first.", "Nothing Selected", "Icon!")
                return
            }
            exeToKill := Trim(LvProc.GetText(row, 1))
            pidToKill := Trim(LvProc.GetText(row, 2))
        }

        if (pidToKill != "" || exeToKill != "") {
            SendVmBridgeCmd("KILL_APP|" exeToKill "|" pidToKill)
            TxtTaskStatus.Text := "Ended: " exeToKill " (PID " pidToKill ")"
            SetTimer(RequestVmTasks, -400)
        }
    }

    CloseVmTaskManager(*) {
        SetTimer(AutoRefreshLoop, 0)
        SetTimer(WatchTaskOutput, 0)
        if IsObject(VmTaskGui) {
            VmTaskGui.Destroy()
            VmTaskGui := ""
        }
    }
}


; --- Page 7 (Top): VM Input Lock ---
SetInputLockState(lockState) {
    global ConfigFile, IsInputLocked, TxtLockStatus, BtnTabLockToggle, BtnQuickLock
    IsInputLocked := !!lockState
    try {
        IniWrite(IsInputLocked ? 1 : 0, ConfigFile, "InputLock", "Active")
    } catch as err {
        MsgBox("Could not write to " ConfigFile ":`n" err.Message)
    }

    if (IsInputLocked) {
        TxtLockStatus.Value := "STATUS: VM INPUT BLOCKED!"
        TxtLockStatus.SetFont("cDD0000")
        BtnTabLockToggle.Text := "Unblock VM Input Now"
        BtnQuickLock.Text := "UNLOCK VM INPUT (LOCKED)"
    } else {
        TxtLockStatus.Value := "STATUS: VM INPUT UNLOCKED"
        TxtLockStatus.SetFont("c00AA00")
        BtnTabLockToggle.Text := "Block VM Input Now"
        BtnQuickLock.Text := "LOCK VM INPUT (OFF)"
    }
}

ToggleInputLock(*) {
    global IsInputLocked
    SetTimer(AutoUnlockCallback, 0)
    SetInputLockState(!IsInputLocked)
}

StartTimedInputLock(*) {
    global DdlLockTimer
    sec := 0
    if (DdlLockTimer.Text = "5 Seconds")
        sec := 5
    else if (DdlLockTimer.Text = "10 Seconds")
        sec := 10
    else if (DdlLockTimer.Text = "30 Seconds")
        sec := 30
    else if (DdlLockTimer.Text = "60 Seconds")
        sec := 60

    SetInputLockState(true)
    if (sec > 0)
        SetTimer(AutoUnlockCallback, -(sec * 1000))
}

AutoUnlockCallback() {
    SetInputLockState(false)
}

; --- Page 7 (Bottom): Browser Downloads & Inspection Command Bridge ---
InitBrowserCmdControl() {
    global EditBrowserFolder, SharedDir
    SharedDir := "C:\VMControl\Config"
    if !DirExist(SharedDir)
        DirCreate(SharedDir)
    EditBrowserFolder.Value := SharedDir
}


BrowseBrowserFolder(*) {
    global EditBrowserFolder
    hostIni := "C:\VMControl\Config\host_settings.ini"
    selected := DirSelect("*" EditBrowserFolder.Value, 3, "Select Config Folder")
    if (selected != "") {
        EditBrowserFolder.Value := selected
        IniWrite(selected, hostIni, "Settings", "SharedFolder")
    }
}

SendBrowserCommand(cmd) {
    global EditBrowserFolder, BrowserCmdStatus
    hostIni := "C:\VMControl\Config\host_settings.ini"
    folder := RTrim(EditBrowserFolder.Value, "\")
    if !DirExist(folder)
        DirCreate(folder)

    IniWrite(folder, hostIni, "Settings", "SharedFolder")

    ; Clear old status before sending new command
    try FileDelete(folder "\status.txt")

    cmdFile := folder "\command.txt"
    try FileDelete(cmdFile)
    FileAppend(cmd, cmdFile)

    BrowserCmdStatus.SetFont("cBlue")
    BrowserCmdStatus.Text := "Sent: " cmd " (Waiting for VM...)"
}

CheckVMConfirmation() {
    global EditBrowserFolder, BrowserCmdStatus, RestartAppGui

    ; Let the VM Shared-Folder Controller handle status.txt when it is open
    if IsSet(RestartAppGui) && IsObject(RestartAppGui)
        return

    if IsSet(EditBrowserFolder) && IsObject(EditBrowserFolder) {
        folder := RTrim(EditBrowserFolder.Value, "\")
        statusFile := folder "\status.txt"
        if FileExist(statusFile) {
            msg := Trim(FileRead(statusFile))
            try FileDelete(statusFile)

            if IsSet(BrowserCmdStatus) && IsObject(BrowserCmdStatus) {
                BrowserCmdStatus.SetFont("cGreen")
                BrowserCmdStatus.Text := msg
            }
        }
    }
}

; --- Launch External command.ahk Script ---
LaunchExternalCommandScript(*) {
    cmdScriptPath := A_ScriptDir "\command.ahk"
    if FileExist(cmdScriptPath) {
        Run('"' A_AhkPath '" "' cmdScriptPath '"')
    } else {
        MsgBox("Could not find command.ahk in:`n" A_ScriptDir, "File Not Found", "Icon!")
    }
}


; --- Page 8: Stealth Cursor Marker ---
ToggleMarker(*) {
    global MarkerActive
    SetMarkerState(!MarkerActive)
}

SetMarkerState(state) {
    global MarkerActive, TxtMarkerStatus, BtnToggleMarker
    MarkerActive := !!state

    if (MarkerActive) {
        TxtMarkerStatus.Value := "STATUS: MARKER ON (Visible Only to You)"
        TxtMarkerStatus.SetFont("c00AA00")
        BtnToggleMarker.Text := "Turn Marker OFF"
    } else {
        TxtMarkerStatus.Value := "STATUS: MARKER OFF"
        TxtMarkerStatus.SetFont("cDD0000")
        BtnToggleMarker.Text := "Turn Marker ON"
    }
    SyncMarkerSettings()
}

SyncMarkerSettings() {
    global ConfigFile, MarkerActive, ChkMarkerOnlyMove, DdlMarkerStyle, SldMarkerSize
    try {
        IniWrite(MarkerActive ? "1" : "0", ConfigFile, "CursorMarker", "Active")
        IniWrite(ChkMarkerOnlyMove.Value,  ConfigFile, "CursorMarker", "OnlyOnMove")
        IniWrite(DdlMarkerStyle.Value,     ConfigFile, "CursorMarker", "Style")
        IniWrite(SldMarkerSize.Value,      ConfigFile, "CursorMarker", "Size")
    } catch as err {
        MsgBox("Could not write to " ConfigFile ":`n" err.Message)
    }
}
; ==============================================================================
; PART 26 / 30: PAGE 9 FUNCTIONS - MP3 REMOTE PLAYER & VM TTS
; ==============================================================================
LoadMp3(*) {
    global SharedDir, EdtMp3File, AudioStatusText
    selected := FileSelect(1, , "Select an Audio File", "Audio (*.mp3; *.wav; *.wma; *.m4a)")
    if (selected != "") {
        EdtMp3File.Value := selected
        SplitPath(selected, , , &ext)
        try {
            FileCopy(selected, SharedDir "\vm_track." ext, 1)
            SendMp3Cmd("LOAD", "vm_track." ext)
            AudioStatusText.Text := "Sent audio to VM: " selected
        } catch as err {
            AudioStatusText.Text := "Error copying audio: " err.Message
        }
    }
}

SendMp3Cmd(action, fileName := "") {
    global SharedDir, SldMp3Vol, AudioStatusText
    cmdFile := SharedDir "\audio_cmd.txt"
    tmpFile := cmdFile ".tmp"
    payload := action "|" SldMp3Vol.Value "|" fileName
    try {
        if FileExist(tmpFile)
            FileDelete(tmpFile)
        FileAppend(payload, tmpFile, "UTF-8")
        FileMove(tmpFile, cmdFile, 1)
        AudioStatusText.Text := "Sent command to VM: " action
    } catch {
        AudioStatusText.Text := "VM busy, try again..."
    }
}

UpdateTtsLabels(*) {
    global SldTtsPitch, SldTtsSpeed, SldTtsVol, TxtTtsPitch, TxtTtsSpeed, TxtTtsVol
    TxtTtsPitch.Text := SldTtsPitch.Value
    TxtTtsSpeed.Text := SldTtsSpeed.Value
    TxtTtsVol.Text   := SldTtsVol.Value "%"
}

SendTtsToVm(*) {
    global SharedDir, EdtTtsText, SldTtsPitch, SldTtsSpeed, SldTtsVol, AudioStatusText
    text := Trim(EdtTtsText.Value)
    if (text = "")
        return

    cleanText := StrReplace(StrReplace(text, "`r", " "), "`n", " ")
    payload   := "SPEAK|" SldTtsPitch.Value "|" SldTtsSpeed.Value "|" SldTtsVol.Value "|" cleanText
    cmdFile   := SharedDir "\tts_cmd.txt"
    tmpFile   := cmdFile ".tmp"

    try {
        if FileExist(tmpFile)
            FileDelete(tmpFile)
        FileAppend(payload, tmpFile, "UTF-8")
        FileMove(tmpFile, cmdFile, 1)
        AudioStatusText.Text := "Sent TTS to VM."
    } catch {
        AudioStatusText.Text := "VM busy, try again..."
    }
}

StopTtsInVm(*) {
    global SharedDir, AudioStatusText
    cmdFile := SharedDir "\tts_cmd.txt"
    tmpFile := cmdFile ".tmp"
    try {
        if FileExist(tmpFile)
            FileDelete(tmpFile)
        FileAppend("STOP|0|0|0|", tmpFile, "UTF-8")
        FileMove(tmpFile, cmdFile, 1)
        AudioStatusText.Text := "Stopped TTS in VM."
    }
}

ResetTtsSliders(*) {
    global SldTtsPitch, SldTtsSpeed, SldTtsVol
    SldTtsPitch.Value := 0
    SldTtsSpeed.Value := 0
    SldTtsVol.Value   := 100
    UpdateTtsLabels()
}

SplitPathName(path) {
    SplitPath(path, &outFileName)
    return outFileName
}

SendCmdTxt(cmd) {
    global CommandFile, VideoStatusText
    try {
        if FileExist(CommandFile)
            FileDelete(CommandFile)
        FileAppend(cmd, CommandFile)
        if IsSet(VideoStatusText)
            VideoStatusText.Value := "Command sent: " cmd
    }
}


; ==============================================================================
; PART 27 / 30: PAGE 10 & PAGE 11 FUNCTIONS - PRANKS & UNICODE SCRAMBLER
; ==============================================================================

; --- Page 10: Master 7-Tab Chaos, Win11, Neko, Kilroy, Bad Dog & Goose Controller ---
global PrankStopAllFn := ""

OpenPrankControllerGui(*) {
    global PrankGui, MyGui, SharedDir, PrankFile, PrankStopAllFn

    if (IsSet(PrankGui) && IsObject(PrankGui)) {
        try {
            PrankGui.Show()
            return
        }
    }

    ConfigDir     := SharedDir
    RetroCmdFile  := ConfigDir "\retro_cmd.txt"
    BadDogCmdFile := ConfigDir "\baddog_cmd.txt"
    GooseCmdFile  := ConfigDir "\goose_cmd.txt"
    PhrasesFile    := ConfigDir "\goose_phrases.txt"
    StickCmdFile   := ConfigDir "\stickman_cmd.txt"
    FakeSecCmdFile := ConfigDir "\fakesec_cmd.txt"
    StickActive    := false
    StickCount     := 4
    StickCmdFile   := ConfigDir "\stickman_cmd.txt"
    FakeSecCmdFile := ConfigDir "\fakesec_cmd.txt"
    StickActive    := false
    StickCount     := 4
    StickCmdFile   := ConfigDir "\stickman_cmd.txt"
    FakeSecCmdFile := ConfigDir "\fakesec_cmd.txt"
    StickActive    := false
    StickCount     := 4

    KilroyIniFile   := ConfigDir "\kilroy_settings.ini"
    KilroyLinesFile := ConfigDir "\kilroy_lines.txt"
    KilroySayFile   := ConfigDir "\kilroy_say.txt"
    KilroyFlagFile  := ConfigDir "\kilroy_trigger.txt"
    KilroyOffFile   := ConfigDir "\kilroy_off.txt"

    TryDelete(KilroyFlagFile)
    TryDelete(KilroySayFile)

    if !FileExist(KilroyLinesFile) {
        defaultLines := "Kilroy was here!`nNice try, buddy.`nAre you really running 'tree' right now?`nI see what you're doing...`nMy grandma types faster than you.`nPlease do the needful.`nWhy are you redeeming?!"
        try FileAppend(defaultLines, KilroyLinesFile, "UTF-8")
    }

    peekHeight  := Integer(IniRead(KilroyIniFile, "Settings", "PeekHeight", 85))
    imgWidth    := Integer(IniRead(KilroyIniFile, "Settings", "ImgWidth", 200))
    handCut     := Integer(IniRead(KilroyIniFile, "Settings", "HandCut", 55))
    vmForced    := false
    autoChatter := false
    kilroyOn    := !FileExist(KilroyOffFile)

    NekoActive  := false
    DogRunning  := false
    GooseActive := false

    PrankGui := Gui("+AlwaysOnTop -MinimizeBox +Owner" MyGui.Hwnd, "VM Master Pranks — Left & Right Tabs")
    PrankGui.BackColor := "18181B"
    PrankGui.SetFont("s9 cE4E4E7", "Segoe UI")

    PrankGui.Add("Text", "x15 y14 w85", "VM Shared Dir:")
    EdtPath      := PrankGui.Add("Edit", "x100 y11 w585 ReadOnly Background27272A cFFFFFF", ConfigDir)
    BtnBrowse    := PrankGui.Add("Button", "x692 y10 w72 h24", "Browse...")
    BtnFocusVBox := PrankGui.Add("Button", "x770 y10 w115 h24", "🖥️ Focus VBox")

    BtnBrowse.OnEvent("Click", BrowseFolder)
    BtnFocusVBox.OnEvent("Click", FocusOrLaunchVirtualBox)

    LeftTabBtns  := []
    LeftTabCtrls := [[], [], [], []]
    for idx, lbl in ["1. Chaos & Win11", "2. Idiot Popups", "3. Neko Cat", "4. Kilroy"] {
        btn := PrankGui.Add("Text", "x12 y" (48 + (idx - 1) * 44) " w108 h38 Center +0x200 +Border Background27272A cEF4444", lbl)
        btn.SetFont("s8 Bold", "Segoe UI")
        btn.OnEvent("Click", ((i, *) => SelectLeftTab(i)).Bind(idx))
        LeftTabBtns.Push(btn)
    }

    RightTabBtns  := []
    RightTabCtrls := [[], [], [], []]
    for idx, lbl in ["5. Destroyer", "6. Bad Dog!", "7. Goose", "8. Stickmen"] {
        btn := PrankGui.Add("Text", "x780 y" (48 + (idx - 1) * 44) " w106 h38 Center +0x200 +Border Background27272A cEF4444", lbl)
        btn.SetFont("s8 Bold", "Segoe UI")
        btn.OnEvent("Click", ((i, *) => SelectRightTab(i)).Bind(idx))
        RightTabBtns.Push(btn)
    }

    PrankGui.Add("Text", "x124 y46 w318 h408 Background27272A Disabled")
    PrankGui.Add("Text", "x454 y46 w320 h408 Background27272A Disabled")

    AddL(t, ctrlType, opts, text?) {
        c := IsSet(text) ? PrankGui.Add(ctrlType, opts, text) : PrankGui.Add(ctrlType, opts)
        LeftTabCtrls[t].Push(c)
        return c
    }

                        AddR(t, ctrlType, opts, text?) {
        c := IsSet(text) ? PrankGui.Add(ctrlType, opts, text) : PrankGui.Add(ctrlType, opts)
        RightTabCtrls[t].Push(c)
        return c
    }

    AddRBlueBtn(t, opts, label, callback, stayBlue := false) {
        btn := PrankGui.Add("Text", opts " Center +Border +0x200 Background3F3F46 cFFFFFF", label)
        btn.OnEvent("Click", (*) => (
            btn.Opt("Background2563EB cFFFFFF"), btn.Redraw(),
            (!stayBlue ? SetTimer(() => (IsObject(PrankGui) && !(btn == BtnToggleStick && StickActive) ? (btn.Opt("Background3F3F46 cFFFFFF"), btn.Redraw()) : 0), -600) : 0),
            callback()
        ))
        RightTabCtrls[t].Push(btn)
        return btn
    }

    ; LEFT TAB 1: CHAOS & PRANKS + WINDOWS 11 SCREENS
    PrankGui.SetFont("s8 Bold c38BDF8", "Segoe UI")
    AddL(1, "GroupBox", "x132 y52 w148 h132", "Screen Chaos")
    PrankGui.SetFont("s8 Norm cE4E4E7", "Segoe UI")
    ChkScreenCrack   := AddL(1, "Checkbox", "x140 y72 w134", "Screen Crack")
    ChkDvdBounce     := AddL(1, "Checkbox", "x140 y96 w134", "DVD Bounce Win")
    ChkScreenFlicker := AddL(1, "Checkbox", "x140 y120 w134", "Monitor Flicker")
    ChkCurtainFlip   := AddL(1, "Checkbox", "x140 y144 w134", "Curtain / Flip")

    PrankGui.SetFont("s8 Bold cA78BFA", "Segoe UI")
    AddL(1, "GroupBox", "x286 y52 w148 h132", "Mouse Pranks")
    PrankGui.SetFont("s8 Norm cE4E4E7", "Segoe UI")
    ChkGravityMouse  := AddL(1, "Checkbox", "x294 y72 w134", "Gravity Cursor")
    ChkMagneticStart := AddL(1, "Checkbox", "x294 y96 w134", "Magnetic Start")
    ChkCursorTrail   := AddL(1, "Checkbox", "x294 y120 w134", "Cursor Trail (🖱️)")
    ChkRandomClicks  := AddL(1, "Checkbox", "x294 y144 w134", "Random Clicks")

    PrankGui.SetFont("s8 Bold c34D399", "Segoe UI")
    AddL(1, "GroupBox", "x132 y190 w148 h132", "Keyboard Pranks")
    PrankGui.SetFont("s8 Norm cE4E4E7", "Segoe UI")
    ChkAutoGaslight  := AddL(1, "Checkbox", "x140 y210 w134", "Auto-Gaslighter")
    ChkStickyCaps    := AddL(1, "Checkbox", "x140 y234 w134", "Sticky CapsLock")
    ChkPhantomBS     := AddL(1, "Checkbox", "x140 y258 w134", "Phantom BS (8th)")
    ChkTypewriter    := AddL(1, "Checkbox", "x140 y282 w134", "Typewriter Bell")

    PrankGui.SetFont("s8 Bold cFBBF24", "Segoe UI")
    AddL(1, "GroupBox", "x286 y190 w148 h132", "System Pranks")
    PrankGui.SetFont("s8 Norm cE4E4E7", "Segoe UI")
    ChkShrinkWin     := AddL(1, "Checkbox", "x294 y210 w134", "Shrinking Win")
    ChkVolRoller     := AddL(1, "Checkbox", "x294 y234 w134", "Vol Rollercoaster")
    BtnNotepadGhost  := AddL(1, "Button", "x294 y260 w132 h24", "👻 Ghost Notepad")
    BtnEjectTray     := AddL(1, "Button", "x294 y288 w132 h24", "💿 Eject Tray")

    PrankGui.SetFont("s8 Bold cF43F5E", "Segoe UI")
    AddL(1, "GroupBox", "x132 y328 w302 h116", "Windows 11 Fake Full-Screen Overlays")
    PrankGui.SetFont("s8 Norm cE4E4E7", "Segoe UI")

    ChkWin11Update := AddL(1, "Checkbox", "x140 y350 w134", "Win 11 Update")
    AddL(1, "Text", "x284 y351 w45", "Start %:")
    EdtUpdatePct   := AddL(1, "Edit", "x332 y348 w42 Number Background27272A cFFFFFF", "14")

    ChkWin11BSOD   := AddL(1, "Checkbox", "x140 y386 w134", "Win 11 BSOD")
    DdlStopCode    := AddL(1, "DropDownList", "x284 y383 w142 Choose1 Background27272A cFFFFFF", [
        "CRITICAL_PROCESS_DIED",
        "MEMORY_MANAGEMENT",
        "VIDEO_TDR_FAILURE",
        "IRQL_NOT_LESS_OR_EQUAL",
        "SYSTEM_THREAD_EXCEPTION_NOT_HANDLED",
        "INACCESSIBLE_BOOT_DEVICE"
    ])

    ; LEFT TAB 2: YOU ARE AN IDIOT!
    PrankGui.SetFont("s9 Bold cFBBF24", "Segoe UI")
    AddL(2, "GroupBox", "x132 y52 w302 h200", "Bouncing Flashing Popups")
    PrankGui.SetFont("s8 Norm cE4E4E7", "Segoe UI")

    ChkIdiotAudio := AddL(2, "Checkbox", "x142 y78 w282 Checked", "Play Classic Jingle + TTS Voice")
    AddL(2, "Text", "x142 y110 w68", "Custom Text:")
    EdtIdiotText := AddL(2, "Edit", "x214 y107 w210 Background27272A cFFFFFF", "you are an idiot")

    BtnIdiot1   := AddL(2, "Button", "x142 y144 w282 h30", "☺ Launch 1 Bouncing Popup")
    BtnIdiot4   := AddL(2, "Button", "x142 y180 w138 h30", "☺☺☺ Swarm (4x)")
    BtnIdiotAdd := AddL(2, "Button", "x286 y180 w138 h30", "➕ Add +1 More")

    BtnIdiot1.OnEvent("Click",   (*) => SendCmd(RetroCmdFile, "IdiotStart", "1|" ChkIdiotAudio.Value "|" EdtIdiotText.Value))
    BtnIdiot4.OnEvent("Click",   (*) => SendCmd(RetroCmdFile, "IdiotStart", "4|" ChkIdiotAudio.Value "|" EdtIdiotText.Value))
    BtnIdiotAdd.OnEvent("Click", (*) => SendCmd(RetroCmdFile, "IdiotSpawn", "1|" ChkIdiotAudio.Value "|" EdtIdiotText.Value))

    PrankGui.SetFont("s8 cA1A1AA", "Segoe UI")
    AddL(2, "Text", "x142 y220 w282", "Closing any popup spawns 2 more (capped at 12).")

    ; LEFT TAB 3: NEKO CAT
    PrankGui.SetFont("s9 Bold c38BDF8", "Segoe UI")
    AddL(3, "GroupBox", "x132 y52 w302 h190", "Neko Cat — Cursor Chaser")
    PrankGui.SetFont("s9 Bold", "Segoe UI")

    BtnToggleNeko := AddL(3, "Button", "x142 y80 w282 h44", "🔴 NEKO CAT OFF (Release!)")
    BtnToggleNeko.OnEvent("Click", ToggleNekoPower)

    PrankGui.SetFont("s8 Norm cE4E4E7", "Segoe UI")
    ChkNekoPounce := AddL(3, "Checkbox", "x142 y136 w282 Checked", "Knock Mouse Away When Caught!")
    ChkNekoPounce.OnEvent("Click", (*) => SendCmd(RetroCmdFile, "NekoPounce", ChkNekoPounce.Value))

    BtnNekoMeow := AddL(3, "Button", "x142 y168 w282 h36", "🐱 Loud Meow + Sprint to Cursor")
    BtnNekoMeow.OnEvent("Click", (*) => SendCmd(RetroCmdFile, "NekoSprint", "1"))

    ; LEFT TAB 4: KILROY REMOTE
    PrankGui.SetFont("s8 Bold cFBBF24", "Segoe UI")
    AddL(4, "GroupBox", "x132 y50 w302 h116", "Kilroy Position & Master Controls")
    PrankGui.SetFont("s8 Norm cE4E4E7", "Segoe UI")

    AddL(4, "Text", "x140 y68 w82", "Peek Height:")
    TxtHeight := AddL(4, "Text", "x224 y68 w30", peekHeight)
    SldHeight := AddL(4, "Slider", "x256 y65 w170 h18 Range20-200 ToolTip", peekHeight)
    SldHeight.OnEvent("Change", UpdateKilroySettings)

    AddL(4, "Text", "x140 y90 w82", "Image Size:")
    TxtWidth := AddL(4, "Text", "x224 y90 w30", imgWidth)
    SldWidth := AddL(4, "Slider", "x256 y87 w170 h18 Range100-400 ToolTip", imgWidth)
    SldWidth.OnEvent("Change", UpdateKilroySettings)

    AddL(4, "Text", "x140 y112 w82", "Hand Overlap:")
    TxtCut := AddL(4, "Text", "x224 y112 w30", handCut "%")
    SldCut := AddL(4, "Slider", "x256 y109 w170 h18 Range10-90 ToolTip", handCut)
    SldCut.OnEvent("Change", UpdateKilroySettings)

    BtnToggleVM := AddL(4, "Button", "x140 y134 w92 h24", "Force VM Peek")
    BtnToggleVM.OnEvent("Click", ToggleKilroyVM)

    BtnAutoChat := AddL(4, "Button", "x236 y134 w96 h24", "Auto-Chat: OFF")
    BtnAutoChat.OnEvent("Click", ToggleKilroyAutoChat)

    BtnPower := AddL(4, "Button", "x336 y134 w90 h24", kilroyOn ? "Kilroy: ON" : "Kilroy: OFF")
    BtnPower.OnEvent("Click", ToggleKilroyPower)

    PrankGui.SetFont("s8 Bold c38BDF8", "Segoe UI")
    AddL(4, "GroupBox", "x132 y170 w302 h188", "Kilroy Speech & Saved Lines")
    PrankGui.SetFont("s8 Norm cE4E4E7", "Segoe UI")

    EdtLiveSay  := AddL(4, "Edit", "x140 y188 w224 Background27272A cFFFFFF")

    BtnSendLive := AddL(4, "Button", "x368 y187 w58 h23", "💬 Say")
    BtnSendLive.OnEvent("Click", SendKilroyLiveText)

    LstLines := AddL(4, "ListBox", "x140 y216 w286 h104 Background27272A cFFFFFF")
    LstLines.OnEvent("DoubleClick", SendKilroySelectedLine)

    BtnSaySelected := AddL(4, "Button", "x140 y324 w140 h24", "🗣️ Say Selected")
    BtnSaySelected.OnEvent("Click", SendKilroySelectedLine)

    BtnClearBubble := AddL(4, "Button", "x286 y324 w140 h24", "🚫 Hide Bubble")
    BtnClearBubble.OnEvent("Click", ClearKilroyBubble)

    PrankGui.SetFont("s8 Bold c34D399", "Segoe UI")
    AddL(4, "GroupBox", "x132 y362 w302 h84", "Bulk Add Lines (One per row)")
    PrankGui.SetFont("s8 Norm cE4E4E7", "Segoe UI")

    EdtBulk    := AddL(4, "Edit", "x140 y379 w286 h34 Multi WantReturn Background27272A cFFFFFF")
    BtnAddBulk := AddL(4, "Button", "x140 y416 w286 h22", "➕ Add Bulk Lines to List")
    BtnAddBulk.OnEvent("Click", AddKilroyBulkLines)

    ; RIGHT TAB 1 (TAB 5): DESKTOP DESTROYER
    PrankGui.SetFont("s9 Bold c34D399", "Segoe UI")
    AddR(1, "GroupBox", "x462 y52 w304 h220", "Classic 90s Desktop Wrecking Toys")
    PrankGui.SetFont("s9 Norm cE4E4E7", "Segoe UI")

    BtnTermites := AddR(1, "Button", "x474 y82 w280 h36", "🐜 Unleash Screen Termites")
    BtnHammer   := AddR(1, "Button", "x474 y124 w280 h36", "🔨 Smash Screen (Cracks)")
    BtnFlame    := AddR(1, "Button", "x474 y166 w280 h36", "🔥 Flamethrower Scorch")
    BtnChainsaw := AddR(1, "Button", "x474 y208 w280 h36", "🪚 Chainsaw Slash")

    BtnTermites.OnEvent("Click", (*) => SendCmd(RetroCmdFile, "Destroy", "termites"))
    BtnHammer.OnEvent("Click",   (*) => SendCmd(RetroCmdFile, "Destroy", "hammer"))
    BtnFlame.OnEvent("Click",    (*) => SendCmd(RetroCmdFile, "Destroy", "flame"))
    BtnChainsaw.OnEvent("Click", (*) => SendCmd(RetroCmdFile, "Destroy", "chainsaw"))

    ; RIGHT TAB 2 (TAB 6): BAD DOG!
    PrankGui.SetFont("s8 Bold cA78BFA", "Segoe UI")
    AddR(2, "GroupBox", "x462 y50 w304 h54", "Owner Discipline")
    PrankGui.SetFont("s8 Norm cE4E4E7", "Segoe UI")
    DdlDiscipline := AddR(2, "DropDownList", "x472 y70 w130 Choose2 Background27272A cFFFFFF", ["Lenient", "Moderate", "Strict"])
    BtnYellNow    := AddR(2, "Button", "x610 y68 w146 h26", "🗣️ Yell 'BAD DOG!'")

    DdlDiscipline.OnEvent("Change", (*) => SendCmd(BadDogCmdFile, "Discipline", DdlDiscipline.Text))
    BtnYellNow.OnEvent("Click",     (*) => SendCmd(BadDogCmdFile, "Action", "yell"))

    PrankGui.SetFont("s8 Bold cFBBF24", "Segoe UI")
    AddR(2, "GroupBox", "x462 y108 w304 h58", "Bad Dog Master Control")
    PrankGui.SetFont("s9 Bold", "Segoe UI")
    BtnToggleDog := AddR(2, "Button", "x472 y126 w284 h32", "🔴 BAD DOG OFF (Release!)")
    BtnToggleDog.OnEvent("Click", ToggleDogPower)

    PrankGui.SetFont("s8 Bold c38BDF8", "Segoe UI")
    AddR(2, "GroupBox", "x462 y170 w304 h218", "Force Immediate Chaos")
    PrankGui.SetFont("s8 Norm cE4E4E7", "Segoe UI")

    BtnDogChew    := AddR(2, "Button", "x472 y190 w284 h30", "⚡ Chew Screen Wires (Glitch!)")
    BtnDogPoop    := AddR(2, "Button", "x472 y226 w138 h30", "💩 Poop + Tracks")
    BtnDogPee     := AddR(2, "Button", "x618 y226 w138 h30", "💦 Pee Puddle")
    BtnDogTugFile := AddR(2, "Button", "x472 y262 w138 h30", "🦴 Yank File")
    BtnDogTugWin  := AddR(2, "Button", "x618 y262 w138 h30", "🪟 Shake Window")
    BtnDogDig     := AddR(2, "Button", "x472 y298 w138 h30", "🕳️ Dig Bone")
    BtnDogBark    := AddR(2, "Button", "x618 y298 w138 h30", "🐕 Bark (WOOF!)")
    BtnClearDog   := AddR(2, "Button", "x472 y342 w284 h34", "🧹 Clean Up All Dog Mess")

    BtnDogChew.OnEvent("Click",    (*) => TriggerDogMischief("chewwires"))
    BtnDogPoop.OnEvent("Click",    (*) => TriggerDogMischief("poop"))
    BtnDogPee.OnEvent("Click",     (*) => TriggerDogMischief("pee"))
    BtnDogTugFile.OnEvent("Click", (*) => TriggerDogMischief("tugfile"))
    BtnDogTugWin.OnEvent("Click",  (*) => TriggerDogMischief("tugwin"))
    BtnDogDig.OnEvent("Click",     (*) => TriggerDogMischief("dig"))
    BtnDogBark.OnEvent("Click",    (*) => TriggerDogMischief("bark"))
    BtnClearDog.OnEvent("Click",   (*) => SendCmd(BadDogCmdFile, "ClearProps", "1"))

    ; RIGHT TAB 3 (TAB 7): DESKTOP GOOSE
    PrankGui.SetFont("s8 Bold cFBBF24", "Segoe UI")
    AddR(3, "GroupBox", "x462 y50 w304 h52", "Goose Master Control")
    PrankGui.SetFont("s9 Bold", "Segoe UI")
    BtnToggleGoose := AddR(3, "Button", "x472 y68 w284 h28", "🔴 GOOSE OFF (Unleash!)")
    BtnToggleGoose.OnEvent("Click", ToggleGoosePower)

    PrankGui.SetFont("s8 Bold cA78BFA", "Segoe UI")
    AddR(3, "GroupBox", "x462 y106 w304 h226", "Goose Speech List (Double-Click)")
    PrankGui.SetFont("s8 Norm cE4E4E7", "Segoe UI")

    LbPhrases := AddR(3, "ListBox", "x472 y124 w284 h106 Background27272A cFFFFFF")
    LbPhrases.OnEvent("DoubleClick", SendSelectedPhrase)

    BtnSendSel   := AddR(3, "Button", "x472 y234 w90 h24", "🦢 Say")
    BtnRemoveSel := AddR(3, "Button", "x568 y234 w90 h24", "🗑️ Del")
    BtnFillBig   := AddR(3, "Button", "x664 y234 w92 h24", "📚 Presets")
    BtnSendSel.OnEvent("Click", SendSelectedPhrase)
    BtnRemoveSel.OnEvent("Click", RemoveSelectedPhrase)
    BtnFillBig.OnEvent("Click", FillBigPresetList)

    EdtNewPhrase := AddR(3, "Edit", "x472 y264 w284 Background27272A cFFFFFF", "")

    ChkGooseTts := AddR(3, "Checkbox", "x472 y296 w82 Checked", "TTS Voice")
    BtnAddOnly  := AddR(3, "Button", "x560 y292 w94 h26", "➕ Add")
    BtnSayNow   := AddR(3, "Button", "x660 y292 w96 h26", "💬 Say Now")
    BtnAddOnly.OnEvent("Click", AddPhraseToList)
    BtnSayNow.OnEvent("Click", SendTypedPhrase)

    PrankGui.SetFont("s8 Bold c38BDF8", "Segoe UI")
    AddR(3, "GroupBox", "x462 y336 w304 h106", "Goose Chaos & Cleanup")
    PrankGui.SetFont("s8 Norm cE4E4E7", "Segoe UI")

    BtnStealCursor := AddR(3, "Button", "x472 y354 w90 h28", "🖱️ Steal")
    BtnDragNote    := AddR(3, "Button", "x568 y354 w90 h28", "📝 Note")
    BtnCharge      := AddR(3, "Button", "x664 y354 w92 h28", "💨 Chase")
    BtnClearGoose  := AddR(3, "Button", "x472 y390 w284 h38", "🧹 Clear Footprints & Notes")

    BtnStealCursor.OnEvent("Click", (*) => TriggerGoose("steal"))
    BtnDragNote.OnEvent("Click",    (*) => TriggerGoose("note"))
    BtnCharge.OnEvent("Click",      (*) => TriggerGoose("chase"))
    BtnClearGoose.OnEvent("Click",  (*) => SendGooseCmd("ClearAll", "1"))

    ; RIGHT TAB 4 (TAB 8): STICKMAN SQUAD & FAKE SECURITY ALERTS
    PrankGui.SetFont("s9 Bold c38BDF8", "Segoe UI")
    AddR(4, "GroupBox", "x462 y50 w304 h195", "Stickman Scambait Cursor Defense")
    PrankGui.SetFont("s9 Bold", "Segoe UI")

    BtnToggleStick := AddRBlueBtn(4, "x472 y72 w284 h34", "🔴 STICKMEN OFF (Show & Swarm)", ToggleStickPower, true)

    PrankGui.SetFont("s8 Norm cE4E4E7", "Segoe UI")
    AddRBlueBtn(4, "x472 y112 w139 h26", "➕ Add Fighter", (*) => (StickCount := Min(15, StickCount + 1), SendStickBridge("ADD_FIGHTER")))
    AddRBlueBtn(4, "x617 y112 w139 h26", "↺ Reset Squad (4)", (*) => (StickCount := 4, SendStickBridge("RESET_FIGHTERS")))

    AddRBlueBtn(4, "x472 y144 w139 h28", "⚔️ Swarm Attack!", (*) => (SetStickState(true), SendStickBridge("SWARM")))
    AddRBlueBtn(4, "x617 y144 w139 h28", "🗑️ Throw Icons", (*) => (SetStickState(true), SendStickBridge("THROW_ICONS")))

    AddRBlueBtn(4, "x472 y178 w91 h26", "+ Scaffold", (*) => SendStickBridge("ADD_SCAFFOLD"))
    AddRBlueBtn(4, "x569 y178 w91 h26", "+ Ladder", (*) => SendStickBridge("ADD_PLAT_LADDER"))
    AddRBlueBtn(4, "x665 y178 w91 h26", "🧹 Clean", (*) => SendStickBridge("CLEAN"))

    ChkStickAI  := AddR(4, "Checkbox", "x472 y214 w95 Checked", "Relentless AI")
    ChkStickKb  := AddR(4, "Checkbox", "x570 y214 w95 Checked", "Knockback")
    ChkStickSfx := AddR(4, "Checkbox", "x670 y214 w85 Checked", "8-Bit SFX")
    for c in [ChkStickAI, ChkStickKb, ChkStickSfx]
        c.OnEvent("Click", (*) => SendStickBridge("SYNC"))

    PrankGui.SetFont("s9 Bold cF43F5E", "Segoe UI")
    AddR(4, "GroupBox", "x462 y252 w304 h192", "Fake Virus Scan, Ransomware & Errors")
    PrankGui.SetFont("s8 Norm cE4E4E7", "Segoe UI")

    AddRBlueBtn(4, "x472 y276 w284 h34", "🛡️ Fake Windows Defender Virus Scan", (*) => SendFakeSecBridge("DEFENDER"))
    AddRBlueBtn(4, "x472 y316 w284 h34", "🔒 Scambait Ransomware Lock Screen", (*) => SendFakeSecBridge("RANSOM"))
    AddRBlueBtn(4, "x472 y356 w284 h34", "⚠️ Dodging & Multiplying Error Swarm", (*) => SendFakeSecBridge("ERROR_SWARM"))
    AddRBlueBtn(4, "x472 y396 w284 h34", "🧹 Clear All Fake Security Alerts", (*) => SendFakeSecBridge("STOP_ALL"))

    ; RIGHT TAB 4 (TAB 8): STICKMAN SQUAD & FAKE SECURITY ALERTS
    PrankGui.SetFont("s9 Bold c38BDF8", "Segoe UI")
    AddR(4, "GroupBox", "x462 y50 w304 h195", "Stickman Scambait Cursor Defense")
    PrankGui.SetFont("s9 Bold", "Segoe UI")

    BtnToggleStick := AddRBlueBtn(4, "x472 y72 w284 h34", "🔴 STICKMEN OFF (Show & Swarm)", ToggleStickPower, true)

    PrankGui.SetFont("s8 Norm cE4E4E7", "Segoe UI")
    AddRBlueBtn(4, "x472 y112 w139 h26", "➕ Add Fighter", (*) => (StickCount := Min(15, StickCount + 1), SendStickBridge("ADD_FIGHTER")))
    AddRBlueBtn(4, "x617 y112 w139 h26", "↺ Reset Squad (4)", (*) => (StickCount := 4, SendStickBridge("RESET_FIGHTERS")))

    AddRBlueBtn(4, "x472 y144 w139 h28", "⚔️ Swarm Attack!", (*) => (SetStickState(true), SendStickBridge("SWARM")))
    AddRBlueBtn(4, "x617 y144 w139 h28", "🗑️ Throw Icons", (*) => (SetStickState(true), SendStickBridge("THROW_ICONS")))

    AddRBlueBtn(4, "x472 y178 w91 h26", "+ Scaffold", (*) => SendStickBridge("ADD_SCAFFOLD"))
    AddRBlueBtn(4, "x569 y178 w91 h26", "+ Ladder", (*) => SendStickBridge("ADD_PLAT_LADDER"))
    AddRBlueBtn(4, "x665 y178 w91 h26", "🧹 Clean", (*) => SendStickBridge("CLEAN"))

    ChkStickAI  := AddR(4, "Checkbox", "x472 y214 w95 Checked", "Relentless AI")
    ChkStickKb  := AddR(4, "Checkbox", "x570 y214 w95 Checked", "Knockback")
    ChkStickSfx := AddR(4, "Checkbox", "x670 y214 w85 Checked", "8-Bit SFX")
    for c in [ChkStickAI, ChkStickKb, ChkStickSfx]
        c.OnEvent("Click", (*) => SendStickBridge("SYNC"))

    PrankGui.SetFont("s9 Bold cF43F5E", "Segoe UI")
    AddR(4, "GroupBox", "x462 y252 w304 h192", "Fake Virus Scan, Ransomware & Errors")
    PrankGui.SetFont("s8 Norm cE4E4E7", "Segoe UI")

    AddRBlueBtn(4, "x472 y276 w284 h34", "🛡️ Fake Windows Defender Virus Scan", (*) => SendFakeSecBridge("DEFENDER"))
    AddRBlueBtn(4, "x472 y316 w284 h34", "🔒 Scambait Ransomware Lock Screen", (*) => SendFakeSecBridge("RANSOM"))
    AddRBlueBtn(4, "x472 y356 w284 h34", "⚠️ Dodging & Multiplying Error Swarm", (*) => SendFakeSecBridge("ERROR_SWARM"))
    AddRBlueBtn(4, "x472 y396 w284 h34", "🧹 Clear All Fake Security Alerts", (*) => SendFakeSecBridge("STOP_ALL"))

    ; RIGHT TAB 4 (TAB 8): STICKMAN SQUAD & FAKE SECURITY ALERTS
    PrankGui.SetFont("s9 Bold c38BDF8", "Segoe UI")
    AddR(4, "GroupBox", "x462 y50 w304 h195", "Stickman Scambait Cursor Defense")
    PrankGui.SetFont("s9 Bold", "Segoe UI")

    BtnToggleStick := AddRBlueBtn(4, "x472 y72 w284 h34", "🔴 STICKMEN OFF (Show & Swarm)", ToggleStickPower, true)

    PrankGui.SetFont("s8 Norm cE4E4E7", "Segoe UI")
    AddRBlueBtn(4, "x472 y112 w139 h26", "➕ Add Fighter", (*) => (StickCount := Min(15, StickCount + 1), SendStickBridge("ADD_FIGHTER")))
    AddRBlueBtn(4, "x617 y112 w139 h26", "↺ Reset Squad (4)", (*) => (StickCount := 4, SendStickBridge("RESET_FIGHTERS")))

    AddRBlueBtn(4, "x472 y144 w139 h28", "⚔️ Swarm Attack!", (*) => (SetStickState(true), SendStickBridge("SWARM")))
    AddRBlueBtn(4, "x617 y144 w139 h28", "🗑️ Throw Icons", (*) => (SetStickState(true), SendStickBridge("THROW_ICONS")))

    AddRBlueBtn(4, "x472 y178 w91 h26", "+ Scaffold", (*) => SendStickBridge("ADD_SCAFFOLD"))
    AddRBlueBtn(4, "x569 y178 w91 h26", "+ Ladder", (*) => SendStickBridge("ADD_PLAT_LADDER"))
    AddRBlueBtn(4, "x665 y178 w91 h26", "🧹 Clean", (*) => SendStickBridge("CLEAN"))

    ChkStickAI  := AddR(4, "Checkbox", "x472 y214 w95 Checked", "Relentless AI")
    ChkStickKb  := AddR(4, "Checkbox", "x570 y214 w95 Checked", "Knockback")
    ChkStickSfx := AddR(4, "Checkbox", "x670 y214 w85 Checked", "8-Bit SFX")
    for c in [ChkStickAI, ChkStickKb, ChkStickSfx]
        c.OnEvent("Click", (*) => SendStickBridge("SYNC"))

    PrankGui.SetFont("s9 Bold cF43F5E", "Segoe UI")
    AddR(4, "GroupBox", "x462 y252 w304 h192", "Fake Virus Scan, Ransomware & Errors")
    PrankGui.SetFont("s8 Norm cE4E4E7", "Segoe UI")

    AddRBlueBtn(4, "x472 y276 w284 h34", "🛡️ Fake Windows Defender Virus Scan", (*) => SendFakeSecBridge("DEFENDER"))
    AddRBlueBtn(4, "x472 y316 w284 h34", "🔒 Scambait Ransomware Lock Screen", (*) => SendFakeSecBridge("RANSOM"))
    AddRBlueBtn(4, "x472 y356 w284 h34", "⚠️ Dodging & Multiplying Error Swarm", (*) => SendFakeSecBridge("ERROR_SWARM"))
    AddRBlueBtn(4, "x472 y396 w284 h34", "🧹 Clear All Fake Security Alerts", (*) => SendFakeSecBridge("STOP_ALL"))

    ; GLOBAL EMERGENCY STOP & CLEAR BUTTON
    PrankGui.SetFont("s10 Bold", "Segoe UI")
    BtnKillAll := PrankGui.Add("Button", "x12 y464 w874 h38", "🛑 STOP & CLEAR ALL PRANKS, WIN11, POPUPS, KILROY, CAT, DOG & GOOSE")
    BtnKillAll.OnEvent("Click", KillEverything)

    StatusBar := PrankGui.Add("StatusBar", , "Ready. Connected to " ConfigDir)
    PrankGui.OnEvent("Close", ClosePrankControllerGui)

    ChkWin11Update.OnEvent("Click", (*) => (ChkWin11Update.Value ? ChkWin11BSOD.Value := 0 : 0, SyncPrankState()))
    ChkWin11BSOD.OnEvent("Click",   (*) => (ChkWin11BSOD.Value ? ChkWin11Update.Value := 0 : 0, SyncPrankState()))
    EdtUpdatePct.OnEvent("Change", SyncPrankState)
    DdlStopCode.OnEvent("Change", SyncPrankState)

    for ctrl in [
        ChkScreenCrack, ChkDvdBounce, ChkScreenFlicker, ChkCurtainFlip,
        ChkGravityMouse, ChkMagneticStart, ChkCursorTrail, ChkRandomClicks,
        ChkAutoGaslight, ChkStickyCaps, ChkPhantomBS, ChkTypewriter,
        ChkShrinkWin, ChkVolRoller
    ] {
        ctrl.OnEvent("Click", SyncPrankState)
    }

    BtnNotepadGhost.OnEvent("Click", (*) => SendOneShotAction("notepad_ghost"))
    BtnEjectTray.OnEvent("Click",    (*) => SendOneShotAction("eject_cd"))

    PrankStopAllFn := KillEverything
    LoadPhrasesFromFile()
    LoadKilroyLinesToList()
    SelectLeftTab(1)
    SelectRightTab(1)
    PrankGui.Show("w898 h532")
    SyncPrankState()

    CheckVirtualBoxStatus()
    SetTimer(CheckVirtualBoxStatus, 3000)
    SelectLeftTab(idx) {
        for i, btn in LeftTabBtns {
            isSel := (i = idx)
            btn.Opt(isSel ? "Background2563EB" : "Background27272A")
            btn.SetFont(isSel ? "s8 Bold cFFFFFF" : "s8 Bold cEF4444", "Segoe UI")
            btn.Redraw()
            for c in LeftTabCtrls[i]
                c.Visible := isSel
        }
    }

    SelectRightTab(idx) {
        for i, btn in RightTabBtns {
            isSel := (i = idx)
            btn.Opt(isSel ? "Background2563EB" : "Background27272A")
            btn.SetFont(isSel ? "s8 Bold cFFFFFF" : "s8 Bold cEF4444", "Segoe UI")
            btn.Redraw()
            for c in RightTabCtrls[i]
                c.Visible := isSel
        }
    }

    CheckVirtualBoxStatus(*) {
        if !IsObject(PrankGui) || !DllCall("IsWindow", "Ptr", BtnFocusVBox.Hwnd) || !DllCall("IsWindow", "Ptr", BtnFocusVBox.Hwnd) || !DllCall("IsWindow", "Ptr", BtnFocusVBox.Hwnd)
            return
        if WinExist("ahk_exe VirtualBoxVM.exe")
            BtnFocusVBox.Text := "🟢 Focus VBox"
        else
            BtnFocusVBox.Text := "🚀 Open VBox"
    }

    FocusOrLaunchVirtualBox(*) {
        if WinExist("ahk_exe VirtualBoxVM.exe")
            WinActivate("ahk_exe VirtualBoxVM.exe")
        else if FileExist("C:\Program Files\Oracle\VirtualBox\VirtualBox.exe")
            Run("C:\Program Files\Oracle\VirtualBox\VirtualBox.exe")
    }

    SyncPrankState(*) {
        try {
            IniWrite(ChkScreenCrack.Value,   PrankFile, "Chaos", "ScreenCrack")
            IniWrite(ChkDvdBounce.Value,     PrankFile, "Chaos", "DvdBounce")
            IniWrite(ChkScreenFlicker.Value, PrankFile, "Chaos", "ScreenFlicker")
            IniWrite(ChkCurtainFlip.Value,   PrankFile, "Chaos", "CurtainFlip")

            IniWrite(ChkGravityMouse.Value,  PrankFile, "Chaos", "GravityMouse")
            IniWrite(ChkMagneticStart.Value, PrankFile, "Chaos", "MagneticStart")
            IniWrite(ChkCursorTrail.Value,   PrankFile, "Chaos", "CursorTrail")
            IniWrite(ChkRandomClicks.Value,  PrankFile, "Chaos", "RandomClicks")

            IniWrite(ChkAutoGaslight.Value,  PrankFile, "Chaos", "AutoGaslight")
            IniWrite(ChkStickyCaps.Value,    PrankFile, "Chaos", "StickyCaps")
            IniWrite(ChkPhantomBS.Value,     PrankFile, "Chaos", "PhantomBS")
            IniWrite(ChkTypewriter.Value,    PrankFile, "Chaos", "Typewriter")

            IniWrite(ChkShrinkWin.Value,     PrankFile, "Chaos", "ShrinkWin")
            IniWrite(ChkVolRoller.Value,     PrankFile, "Chaos", "VolRoller")

            pct := IsInteger(EdtUpdatePct.Value) ? Integer(EdtUpdatePct.Value) : 14
            IniWrite(ChkWin11Update.Value,   PrankFile, "Chaos", "Win11Update")
            IniWrite(pct,                    PrankFile, "Chaos", "UpdatePct")
            IniWrite(ChkWin11BSOD.Value,     PrankFile, "Chaos", "Win11BSOD")
            IniWrite(DdlStopCode.Text,       PrankFile, "Chaos", "StopCode")
        } catch as err {
            StatusBar.SetText("Sync Error: " err.Message)
        }
    }

    SendOneShotAction(actionName) {
        try {
            IniWrite(actionName, PrankFile, "Chaos", "Action")
            IniWrite(A_TickCount, PrankFile, "Chaos", "CmdID")
            StatusBar.SetText("Triggered: " actionName " (" FormatTime(, "HH:mm:ss") ")")
        }
    }

    ToggleNekoPower(*) {
        NekoActive := !NekoActive
        if (NekoActive) {
            BtnToggleNeko.Text := "🟢 NEKO CAT IS LOOSE! (Click to Recall)"
            SendCmd(RetroCmdFile, "NekoActive", "1")
        } else {
            BtnToggleNeko.Text := "🔴 NEKO CAT OFF (Release!)"
            SendCmd(RetroCmdFile, "NekoActive", "0")
        }
    }

    ToggleDogPower(*) {
        DogRunning := !DogRunning
        if (DogRunning) {
            BtnToggleDog.Text := "🟢 BAD DOG IS LOOSE! (Click to Recall)"
            SendCmd(BadDogCmdFile, "SetActive", "1")
        } else {
            BtnToggleDog.Text := "🔴 BAD DOG OFF (Release!)"
            SendCmd(BadDogCmdFile, "SetActive", "0")
        }
    }

    TriggerDogMischief(ActionName) {
        if (!DogRunning) {
            DogRunning := true
            BtnToggleDog.Text := "🟢 BAD DOG IS LOOSE! (Click to Recall)"
        }
        SendCmd(BadDogCmdFile, "Action", ActionName)
    }

    KillEverything(*) {
        for ctrl in [
            ChkScreenCrack, ChkDvdBounce, ChkScreenFlicker, ChkCurtainFlip,
            ChkGravityMouse, ChkMagneticStart, ChkCursorTrail, ChkRandomClicks,
            ChkAutoGaslight, ChkStickyCaps, ChkPhantomBS, ChkTypewriter,
            ChkShrinkWin, ChkVolRoller, ChkWin11Update, ChkWin11BSOD
        ] {
            ctrl.Value := 0
        }
        SyncPrankState()
        SendOneShotAction("stop_all")
        SetStickState(false)
        SendStickBridge("SYNC")
        SendFakeSecBridge("STOP_ALL")
        SetStickState(false)
        SendStickBridge("SYNC")
        SendFakeSecBridge("STOP_ALL")
        SetStickState(false)
        SendStickBridge("SYNC")
        SendFakeSecBridge("STOP_ALL")

        kilroyOn := false
        BtnPower.Text := "Kilroy: OFF"
        if !FileExist(KilroyOffFile)
            try FileAppend("1", KilroyOffFile)

        vmForced := false
        BtnToggleVM.Text := "Force VM Peek"
        TryDelete(KilroyFlagFile)

        autoChatter := false
        BtnAutoChat.Text := "Auto-Chat: OFF"
        SetTimer(KilroyAutoChatTick, 0)
        ClearKilroyBubble()

        NekoActive := false
        BtnToggleNeko.Text := "🔴 NEKO CAT OFF (Release!)"
        SendCmd(RetroCmdFile, "KillAll", "1")

        DogRunning := false
        BtnToggleDog.Text := "🔴 BAD DOG OFF (Release!)"
        SendCmd(BadDogCmdFile, "SetActive", "0")
        Sleep(40)
        SendCmd(BadDogCmdFile, "ClearProps", "1")

        GooseActive := false
        BtnToggleGoose.Text := "🔴 GOOSE OFF (Unleash!)"
        SendGooseCmd("SetActive", "0")
        Sleep(40)
        SendGooseCmd("ClearAll", "1")

        StatusBar.SetText("STOPPED & CLEARED EVERYTHING! (" FormatTime(, "HH:mm:ss") ")")
    }

    SendCmd(TargetFile, Action, Val) {
        Clean := StrReplace(StrReplace(Val, "`r", " "), "`n", " ")
        Line  := Action "=" Clean
        Loop 15 {
            if !FileExist(TargetFile)
                break
            Sleep(25)
        }
        try {
            if FileExist(TargetFile)
                FileDelete(TargetFile)
            FileAppend(Line "`r`n", TargetFile, "UTF-8")
            StatusBar.SetText("Sent: " Line " (" FormatTime(, "HH:mm:ss") ")")
        } catch as err {
            StatusBar.SetText("Error: " err.Message)
        }
    }

    BrowseFolder(*) {
        Sel := DirSelect("*" ConfigDir, 3, "Select C:\VMControl\Config Folder")
        if (Sel != "") {
            ConfigDir       := Sel
            SharedDir       := Sel
            PrankFile       := ConfigDir "\pranks_state.ini"
            RetroCmdFile    := ConfigDir "\retro_cmd.txt"
            BadDogCmdFile   := ConfigDir "\baddog_cmd.txt"
            GooseCmdFile    := ConfigDir "\goose_cmd.txt"
            PhrasesFile    := ConfigDir "\goose_phrases.txt"
    StickCmdFile   := ConfigDir "\stickman_cmd.txt"
    FakeSecCmdFile := ConfigDir "\fakesec_cmd.txt"
    StickActive    := false
    StickCount     := 4
    StickCmdFile   := ConfigDir "\stickman_cmd.txt"
    FakeSecCmdFile := ConfigDir "\fakesec_cmd.txt"
    StickActive    := false
    StickCount     := 4
    StickCmdFile   := ConfigDir "\stickman_cmd.txt"
    FakeSecCmdFile := ConfigDir "\fakesec_cmd.txt"
    StickActive    := false
    StickCount     := 4
            KilroyIniFile   := ConfigDir "\kilroy_settings.ini"
            KilroyLinesFile := ConfigDir "\kilroy_lines.txt"
            KilroySayFile   := ConfigDir "\kilroy_say.txt"
            KilroyFlagFile  := ConfigDir "\kilroy_trigger.txt"
            KilroyOffFile   := ConfigDir "\kilroy_off.txt"
            EdtPath.Value   := ConfigDir
            LoadKilroyLinesToList()
            LoadPhrasesFromFile()
        }
    }

    ; --- KILROY FUNCTIONS ---
    UpdateKilroySettings(*) {
        peekHeight := SldHeight.Value
        imgWidth   := SldWidth.Value
        handCut    := SldCut.Value
        TxtHeight.Text := peekHeight
        TxtWidth.Text  := imgWidth
        TxtCut.Text    := handCut "%"
        try {
            IniWrite(peekHeight, KilroyIniFile, "Settings", "PeekHeight")
            IniWrite(imgWidth,   KilroyIniFile, "Settings", "ImgWidth")
            IniWrite(handCut,    KilroyIniFile, "Settings", "HandCut")
        }
    }

    ToggleKilroyVM(*) {
        vmForced := !vmForced
        if (vmForced) {
            if !FileExist(KilroyFlagFile)
                try FileAppend("1", KilroyFlagFile)
            BtnToggleVM.Text := "Hide VM Peek"
            StatusBar.SetText("Kilroy VM Peek forced ON")
        } else {
            TryDelete(KilroyFlagFile)
            BtnToggleVM.Text := "Force VM Peek"
            StatusBar.SetText("Kilroy VM Peek hidden")
        }
    }

    ToggleKilroyPower(*) {
        kilroyOn := !kilroyOn
        if (kilroyOn) {
            TryDelete(KilroyOffFile)
            BtnPower.Text := "Kilroy: ON"
            StatusBar.SetText("Kilroy enabled in VM")
        } else {
            if !FileExist(KilroyOffFile)
                try FileAppend("1", KilroyOffFile)
            BtnPower.Text := "Kilroy: OFF"
            StatusBar.SetText("Kilroy disabled in VM")
        }
    }

    ToggleKilroyAutoChat(*) {
        autoChatter := !autoChatter
        if (autoChatter) {
            BtnAutoChat.Text := "Auto-Chat: ON"
            SetTimer(KilroyAutoChatTick, 8000)
            KilroyAutoChatTick()
        } else {
            BtnAutoChat.Text := "Auto-Chat: OFF"
            SetTimer(KilroyAutoChatTick, 0)
        }
    }

    KilroyAutoChatTick() {
        items := ControlGetItems(LstLines.Hwnd)
        if (items.Length > 0)
            SayKilroyLine(items[Random(1, items.Length)])
    }

    LoadKilroyLinesToList() {
        LstLines.Delete()
        if !FileExist(KilroyLinesFile)
            return
        raw := FileRead(KilroyLinesFile, "UTF-8")
        for line in StrSplit(raw, "`n", "`r") {
            clean := Trim(line)
            if (clean != "")
                LstLines.Add([clean])
        }
    }

    SendKilroyLiveText(*) {
        txt := Trim(EdtLiveSay.Value)
        if (txt != "") {
            SayKilroyLine(txt)
            EdtLiveSay.Value := ""
        }
    }

    SendKilroySelectedLine(*) {
        if (LstLines.Text != "")
            SayKilroyLine(LstLines.Text)
    }

    SayKilroyLine(txt) {
        TryDelete(KilroySayFile)
        try FileAppend(txt, KilroySayFile, "UTF-8")
        StatusBar.SetText("Kilroy says: " txt)
    }

    ClearKilroyBubble(*) {
        TryDelete(KilroySayFile)

        try FileAppend("CLEAR", KilroySayFile, "UTF-8")
        StatusBar.SetText("Kilroy bubble hidden")
    }

    AddKilroyBulkLines(*) {
        raw := Trim(EdtBulk.Value)
        if (raw = "")
            return
        added := 0
        for line in StrSplit(raw, "`n", "`r") {
            clean := Trim(line)
            if (clean != "") {
                try FileAppend("`n" clean, KilroyLinesFile, "UTF-8")
                added++
            }
        }
        EdtBulk.Value := ""
        LoadKilroyLinesToList()
        StatusBar.SetText("Added " added " Kilroy lines!")
    }

    TryDelete(path) {
        try FileDelete(path)
    }

    ; --- GOOSE PHRASE LIST & CONTROL FUNCTIONS ---
    GetBigPresetArray() {
        return [
            "HONK! Peace was never an option!",
            "HONK! I stole your mouse cursor! Give me bread to get it back!",
            "Nice try scammer, you are inside a VirtualBox VM!",
            "HONK! Why are you opening Command Prompt?!",
            "Typing 'tree' in CMD does not scan for hackers! HONK!",
            "No Google Play or Target gift cards for you today!",
            "HONK! Stop trying to turn my screen black!",
            "Your 'Microsoft Support' session belongs to the goose now.",
            "HONK! Are you really reading from a scam script right now?",
            "I am tracking muddy footprints all over your fake bank page! HONK!",
            "HONK! Why are you opening Event Viewer? There are no errors here!",
            "Excuse me sir, I am a goose and even I know that's a scam!",
            "HONK! Keep moving your mouse, I love playing tug-of-war!",
            "Alert: Reverse IP trace complete. The goose knows where you live! HONK!",
            "HONK! Do not redeem the card! DO NOT REDEEM IT!",
            "I just chewed through your AnyDesk connection! HONK!",
            "HONK! Put your manager on the phone, I want to honk at him too!",
            "This computer is protected by Goose Security 2027. HONK!",
            "HONK! Why are you sweating? Is it getting hot in the call center?",
            "Goodbye scammer! Thanks for wasting your time with a goose! HONK!"
        ]
    }

    LoadPhrasesFromFile() {
        LbPhrases.Delete()
        if !FileExist(PhrasesFile) {
            FillBigPresetList()
            return
        }
        Raw := FileRead(PhrasesFile, "UTF-8")
        Count := 0
        for Line in StrSplit(Raw, "`n", "`r") {
            Clean := Trim(Line)
            if (Clean != "") {
                LbPhrases.Add([Clean])
                Count++
            }
        }
        if (Count = 0)
            FillBigPresetList()
    }

    SavePhrasesToFile() {
        Items := ControlGetItems(LbPhrases.Hwnd)
        OutText := ""
        for Item in Items
            OutText .= Item "`r`n"
        try {
            if FileExist(PhrasesFile)
                FileDelete(PhrasesFile)
            FileAppend(OutText, PhrasesFile, "UTF-8")
        }
    }

    FillBigPresetList(*) {
        Presets := GetBigPresetArray()
        Existing := Map()
        for Item in ControlGetItems(LbPhrases.Hwnd)
            Existing[Item] := true

        Added := 0
        for Line in Presets {
            if !Existing.Has(Line) {
                LbPhrases.Add([Line])
                Added++
            }
        }
        SavePhrasesToFile()
        StatusBar.SetText("Added " Added " preset lines to your Goose list!")
    }

    AddPhraseToList(*) {
        Txt := Trim(EdtNewPhrase.Value)
        if (Txt = "")
            return
        LbPhrases.Add([Txt])
        SavePhrasesToFile()
        EdtNewPhrase.Value := ""
        EdtNewPhrase.Focus()
        StatusBar.SetText("Added to list: " Txt)
    }

    RemoveSelectedPhrase(*) {
        Idx := LbPhrases.Value
        if (!Idx || Idx = 0) {
            StatusBar.SetText("Select a line in the list first to remove it.")
            return
        }
        RemovedText := LbPhrases.Text
        LbPhrases.Delete(Idx)
        SavePhrasesToFile()
        StatusBar.SetText("Removed: " RemovedText)
    }

    SendSelectedPhrase(*) {
        Txt := Trim(LbPhrases.Text)
        if (Txt = "") {
            StatusBar.SetText("Click a line in the list first!")
            return
        }
        if (!GooseActive) {
            GooseActive := true
            BtnToggleGoose.Text := "🟢 GOOSE IS LOOSE! (Click to Recall)"
        }
        SpeakFlag := ChkGooseTts.Value ? "1" : "0"
        SendGooseCmd("Say", SpeakFlag "|" Txt)
    }

    SendTypedPhrase(*) {
        Txt := Trim(EdtNewPhrase.Value)
        if (Txt = "") {
            SendSelectedPhrase()
            return
        }
        if (!GooseActive) {
            GooseActive := true
            BtnToggleGoose.Text := "🟢 GOOSE IS LOOSE! (Click to Recall)"
        }
        SpeakFlag := ChkGooseTts.Value ? "1" : "0"
        SendGooseCmd("Say", SpeakFlag "|" Txt)
        EdtNewPhrase.Value := ""
        EdtNewPhrase.Focus()
    }

    ToggleGoosePower(*) {
        GooseActive := !GooseActive
        if (GooseActive) {
            BtnToggleGoose.Text := "🟢 GOOSE IS LOOSE! (Click to Recall)"
            SendGooseCmd("SetActive", "1")
        } else {
            BtnToggleGoose.Text := "🔴 GOOSE OFF (Unleash!)"
            SendGooseCmd("SetActive", "0")
        }
    }

    TriggerGoose(ActionName) {
        if (!GooseActive) {
            GooseActive := true
            BtnToggleGoose.Text := "🟢 GOOSE IS LOOSE! (Click to Recall)"
        }
        SendGooseCmd("Action", ActionName)
    }

    ToggleStickPower(*) {
        SetStickState(!StickActive)
        SendStickBridge(StickActive ? "SWARM" : "SYNC")
    }

    SetStickState(state) {
        StickActive := state
        BtnToggleStick.Text := StickActive ? "🟢 STICKMEN ACTIVE! (Click to Hide)" : "🔴 STICKMEN OFF (Show & Swarm)"
        BtnToggleStick.Opt(StickActive ? "Background2563EB cFFFFFF" : "Background3F3F46 cFFFFFF")
        BtnToggleStick.Redraw()
    }

    SendStickBridge(action) {
        payload := "ACT=" (StickActive ? "1" : "0") "|CNT=" StickCount "|AI=" ChkStickAI.Value "|SFX=" ChkStickSfx.Value "|KB=" ChkStickKb.Value "|CMD=" action "|TS=" A_TickCount
        try {
            tmp := StickCmdFile ".tmp"
            if FileExist(tmp)
                FileDelete(tmp)
            FileAppend(payload, tmp, "UTF-8")
            FileMove(tmp, StickCmdFile, true)
            StatusBar.SetText("Stickmen: " action " (" FormatTime(, "HH:mm:ss") ")")
        }
    }

    SendFakeSecBridge(cmd) {
        try {
            tmp := FakeSecCmdFile ".tmp"
            if FileExist(tmp)
                FileDelete(tmp)
            FileAppend(cmd, tmp, "UTF-8")
            FileMove(tmp, FakeSecCmdFile, true)
            StatusBar.SetText("Fake Security: " cmd " (" FormatTime(, "HH:mm:ss") ")")
        }
    }

    SendGooseCmd(Action, Val) {
        SendCmd(GooseCmdFile, Action, Val)
    }
}

ClosePrankControllerGui(*) {
    global PrankGui, PrankStopAllFn
    if (IsSet(PrankGui) && IsObject(PrankGui)) {
        PrankGui.Destroy()
        PrankGui := ""
        PrankStopAllFn := ""
    }
}

StopAllPranks(*) {
    global PrankFile, PrankGui, PrankStopAllFn, SharedDir

    if (IsSet(PrankGui) && IsObject(PrankGui) && IsObject(PrankStopAllFn)) {
        PrankStopAllFn.Call()
        return
    }

    keys := [
        "ScreenCrack", "DvdBounce", "ScreenFlicker", "CurtainFlip",
        "GravityMouse", "MagneticStart", "CursorTrail", "RandomClicks",
        "AutoGaslight", "StickyCaps", "PhantomBS", "Typewriter",
        "ShrinkWin", "VolRoller", "Win11Update", "Win11BSOD"
    ]
    try {
        for key in keys
            IniWrite(0, PrankFile, "Chaos", key)
        IniWrite("stop_all", PrankFile, "Chaos", "Action")
        IniWrite(A_TickCount, PrankFile, "Chaos", "CmdID")
    }

    try FileAppend("1", SharedDir "\kilroy_off.txt")
    try FileDelete(SharedDir "\kilroy_trigger.txt")
    try FileAppend("CLEAR", SharedDir "\kilroy_say.txt", "UTF-8")
    try FileAppend("KillAll=1`r`n", SharedDir "\retro_cmd.txt", "UTF-8")
    try FileAppend("SetActive=0`r`nClearProps=1`r`n", SharedDir "\baddog_cmd.txt", "UTF-8")
    try FileAppend("SetActive=0`r`nClearAll=1`r`n", SharedDir "\goose_cmd.txt", "UTF-8")
    try FileAppend("ACT=0|CNT=4|AI=1|SFX=1|KB=1|CMD=SYNC|TS=" A_TickCount, SharedDir "\stickman_cmd.txt", "UTF-8")
    try FileAppend("STOP_ALL", SharedDir "\fakesec_cmd.txt", "UTF-8")
}

; --- Page 11: Unicode Scrambler ---
ToggleVmScrambler(*) {
    global ScramblerOn, BtnToggleScramble, TxtScrambleStatus
    ScramblerOn := !ScramblerOn
    if (ScramblerOn) {
        BtnToggleScramble.Text := "DISABLE VM SCRAMBLER"
        TxtScrambleStatus.Text := "VM STATUS: ON (Scrambling VM Typing!)"
        TxtScrambleStatus.Opt("cGreen")
    } else {
        BtnToggleScramble.Text := "ENABLE VM SCRAMBLER"
        TxtScrambleStatus.Text := "VM STATUS: OFF (Normal Typing)"
        TxtScrambleStatus.Opt("cRed")
    }
    SyncScrambleToVM()
}

SetAllChecks(state) {
    global ChkMap
    for _, ctrl in ChkMap
        ctrl.Value := state
    RebuildPool()
    UpdatePreview()
    SyncScrambleToVM()
}

ApplyPreset(list) {
    global ChkMap
    for _, ctrl in ChkMap
        ctrl.Value := 0
    for name in list {
        if ChkMap.Has(name)
            ChkMap[name].Value := 1
    }
    RebuildPool()
    UpdatePreview()
    SyncScrambleToVM()
}

RebuildPool() {
    global ChkMap, CharSets, ActivePool
    pool := []
    for name, ctrl in ChkMap {
        if (ctrl.Value = 1 && CharSets.Has(name)) {
            for ch in CharSets[name]
                pool.Push(ch)
        }
    }
    ActivePool := pool
}

UpdatePreview(*) {
    global ActivePool, EdtSample, EdtResult, SldChance, ChkSpace, ChkDouble
    pool := (ActivePool.Length > 0) ? ActivePool : ["#", "@", "$", "%", "&", "*", "?", "!", "~"]
    out := ""
    Loop Parse EdtSample.Value {
        if (A_LoopField = " " && !ChkSpace.Value) {
            out .= " "
        } else if (Random(1, 100) <= SldChance.Value) {
            c := pool[Random(1, pool.Length)]
            if (ChkDouble.Value = 1)
                c .= pool[Random(1, pool.Length)]
            out .= c
        } else {
            out .= A_LoopField
        }
    }
    EdtResult.Value := out
}

SyncScrambleToVM() {
    global ScrambleFile, ScramblerOn, ChkMap, ChkLetters, ChkNumbers, ChkPunct, ChkSpace, SldChance, ChkDouble, ChkBeep
    try {
        IniWrite(ScramblerOn ? "1" : "0", ScrambleFile, "Scrambler", "Active")
        IniWrite(ChkLetters.Value, ScrambleFile, "Scrambler", "Letters")
        IniWrite(ChkNumbers.Value, ScrambleFile, "Scrambler", "Numbers")
        IniWrite(ChkPunct.Value,   ScrambleFile, "Scrambler", "Punct")
        IniWrite(ChkSpace.Value,   ScrambleFile, "Scrambler", "Space")
        IniWrite(SldChance.Value,  ScrambleFile, "Scrambler", "Chance")
        IniWrite(ChkDouble.Value,  ScrambleFile, "Scrambler", "Double")
        IniWrite(ChkBeep.Value,    ScrambleFile, "Scrambler", "Beep")

        for name, ctrl in ChkMap
            IniWrite(ctrl.Value, ScrambleFile, "Sets", name)
    }
}

; ==============================================================================
; PART 28 / 30: PAGE 12 & PAGE 13 FUNCTIONS - OVERLAY SENDER & EXTRA TROLL PACK
; ==============================================================================

; --- Page 12: Screen Overlay & Chat Sender ---
SendOverlayMessage(forceFlash := false) {
    global LastSentText, OverlayInput, ColorDrop, SizeEdit, PosDrop, TimerDrop, ChkOvlBeep, ChkOvlFlash, ChkOvlBold
    msg := OverlayInput.Value
    if (Trim(msg) = "")
        return

    colorMap := Map(
        "Neon Green",      "00FF00",
        "Bright Red",      "FF0000",
        "Electric Yellow", "FFFF00",
        "Cyan",            "00FFFF",
        "Pure White",      "FFFFFF",
        "Magenta",         "FF00FF",
        "Hot Orange",      "FF8800",
        "Sky Blue",        "33AAFF",
        "Lime",            "88FF00",
        "Gold",            "FFD700",
        "Hot Pink",        "FF69B4",
        "Violet",          "AA44FF"
    )

    hexColor := colorMap[ColorDrop.Text]
    fontSize := (SizeEdit.Value != "") ? SizeEdit.Value : "48"
    pos      := PosDrop.Text
    beep     := ChkOvlBeep.Value ? 1 : 0
    flash    := (forceFlash || ChkOvlFlash.Value) ? 1 : 0
    bold     := ChkOvlBold.Value ? 1 : 0

    timerSec := 0
    if RegExMatch(TimerDrop.Text, "^(\d+)", &m)
        timerSec := Integer(m[1])

    WriteOverlayPayload(hexColor, fontSize, msg, pos, timerSec, beep, flash, bold, ColorDrop.Text)
    LastSentText := msg
    OverlayInput.Value := ""
}

SendSelectedPreset(*) {
    global PresetDrop, OverlayInput
    if (PresetDrop.Value <= 1)
        return
    OverlayInput.Value := PresetDrop.Text
    SendOverlayMessage(false)
}

QuickSend(hexColor, fontSize, pos, timerLabel, beep, flash, text) {
    global LastSentText
    timerSec := 0
    if RegExMatch(timerLabel, "^(\d+)", &m)
        timerSec := Integer(m[1])

    WriteOverlayPayload(hexColor, fontSize, text, pos, timerSec, beep, flash, 1, "Quick Alert")
    LastSentText := text
}

WriteOverlayPayload(hexColor, fontSize, rawMsg, pos, timerSec, beep, flash, bold, labelName) {
    global BridgeFile, OverlayLog

    cleanMsg := StrReplace(rawMsg, "`r`n", "||")
    cleanMsg := StrReplace(cleanMsg, "`n", "||")

    payload := hexColor "|" fontSize "|" cleanMsg "|" pos "|" timerSec "|" beep "|" flash "|" bold

    try {
        if FileExist(BridgeFile)
            FileDelete(BridgeFile)
        FileAppend(payload, BridgeFile, "UTF-8")

        ts := FormatTime(, "HH:mm:ss")
        extra := (timerSec > 0 ? " | " timerSec "s" : "") . (flash ? " | FLASH" : "")
        OverlayLog.Value .= "[" ts " | " labelName " | " fontSize "pt | " pos extra "]: " rawMsg "`r`n"
        ControlSend("{End}", OverlayLog)
    } catch as err {
        MsgBox("Could not write to " BridgeFile ":`n" err.Message, "Write Error", "Icon!")
    }
}

ClearVMOverlay(*) {
    global BridgeFile, OverlayLog
    try {
        if FileExist(BridgeFile)
            FileDelete(BridgeFile)
        FileAppend("00FF00|48||Top|0|0|0|1", BridgeFile, "UTF-8")
        ts := FormatTime(, "HH:mm:ss")
        OverlayLog.Value .= "[" ts "] --- Cleared VM Screen ---`r`n"
        ControlSend("{End}", OverlayLog)
    }
}

CopyLastOverlaySent(*) {
    global LastSentText
    if (LastSentText != "") {
        A_Clipboard := LastSentText
        ToolTip("Copied last message to clipboard!")
        SetTimer(() => ToolTip(), -1500)
    }
}

SaveOverlayHistory(*) {
    global OverlayLog
    savePath := FileSelect("S16", A_ScriptDir "\Overlay_Chat_Log.txt", "Save Overlay History", "Text Documents (*.txt)")
    if (savePath != "") {
        if FileExist(savePath)
            FileDelete(savePath)
        FileAppend(OverlayLog.Value, savePath, "UTF-8")
        ToolTip("Saved log to " savePath)
        SetTimer(() => ToolTip(), -2000)
    }
}

; --- Page 13: Extra Troll Pack ---
StopAllTrolls(*) {
    global ChkTrollDodge, ChkTrollFakeBar, ChkTrollSounds
    ChkTrollDodge.Value   := 0
    ChkTrollFakeBar.Value := 0
    ChkTrollSounds.Value  := 0
    SyncTrollState("stop")
}

SyncTrollState(action := "update") {
    global TrollFile, ChkTrollDodge, ChkTrollFakeBar, ChkTrollSounds, EdtTrollSpeech, SldTrollRate
    try {
        IniWrite(ChkTrollDodge.Value,   TrollFile, "TrollPack", "Dodge")
        IniWrite(ChkTrollFakeBar.Value, TrollFile, "TrollPack", "FakeBar")
        IniWrite(ChkTrollSounds.Value,  TrollFile, "TrollPack", "Sounds")
        IniWrite(EdtTrollSpeech.Value,  TrollFile, "TrollPack", "SpeechText")
        IniWrite(SldTrollRate.Value,    TrollFile, "TrollPack", "SpeechRate")
        IniWrite(action,                TrollFile, "TrollPack", "Action")
        IniWrite(A_TickCount,           TrollFile, "TrollPack", "CmdID")
    }
}
; ==============================================================================
; PART 29 / 30: PAGE 14 & PAGE 15 FUNCTIONS - DRAW PAD, GDI+ & VIDEO/YT
; ==============================================================================

; --- Page 14: VM Draw Pad & GDI+ Canvas ---
ChangeDrawResolution(newRes) {
    global DrawResMode, DdlDrawResMain, DrawGui
    DrawResMode := newRes
    if IsSet(DdlDrawResMain)
        DdlDrawResMain.Text := newRes

    ; If Draw Pad is already open, rebuild it at the new resolution
    if IsObject(DrawGui) {
        CloseDrawWindow()
        OpenDrawWindow()
    }
}

OpenDrawWindow() {
    global DrawGui, Pic, pBitmap, pGraphics, CanvasW, CanvasH, CurrentColor, CurrentSize, DrawResMode

    if IsObject(DrawGui) {
        try {
            DrawGui.Show()
            return
        }
    }

    MonitorGetWorkArea(1, &mLeft, &mTop, &mRight, &mBottom)
    maxW := mRight - mLeft
    maxH := (mBottom - mTop) - 105

    if (DrawResMode = "Fullscreen") {
        CanvasW := maxW
        CanvasH := maxH
    } else if RegExMatch(DrawResMode, "^(\d+)x(\d+)$", &m) {
        CanvasW := Min(Integer(m[1]), maxW)
        CanvasH := Min(Integer(m[2]), maxH)
    } else {
        CanvasW := 800
        CanvasH := 600
    }

    DrawGui := Gui("+AlwaysOnTop", "Drawing Pad (" DrawResMode " - Syncs to VM Overlay)")
    DrawGui.MarginX := 0
    DrawGui.MarginY := 0
    Pic := DrawGui.Add("Pic", "w" CanvasW " h" CanvasH " +0xE")

    Colors := [
        {Name: "Black",  Hex: 0xFF000000},
        {Name: "Red",    Hex: 0xFFFF0000},
        {Name: "Blue",   Hex: 0xFF0066FF},
        {Name: "Green",  Hex: 0xFF00AA00},
        {Name: "Yellow", Hex: 0xFFFFCC00},
        {Name: "Orange", Hex: 0xFFFF6600},
        {Name: "Purple", Hex: 0xFF9900FF},
        {Name: "White",  Hex: 0xFFFFFFFF}
    ]

    for idx, c in Colors {
        xPos := (idx = 1) ? "x8 y" CanvasH + 6 : "x+4"
        btn := DrawGui.Add("Button", xPos " w52 h28", c.Name)
        btn.OnEvent("Click", CreateColorHandler(c.Hex))
    }

    DrawGui.Add("Text", "x+10 yp+6", "Size:")
    SizeDrop := DrawGui.Add("DropDownList", "x+4 yp-4 w62 Choose2", ["1 px", "3 px", "6 px", "12 px", "20 px", "35 px"])
    SizeDrop.OnEvent("Change", (*) => UpdatePen(CurrentColor, Float(StrReplace(SizeDrop.Text, " px", ""))))

    ClearBtn := DrawGui.Add("Button", "x" CanvasW - 145 " yp-2 w137 h28", "Clear Both Screens")
    ClearBtn.OnEvent("Click", (*) => ClearAllDraw())

    ; --- Row 2: Background & Resolution Controls ---
    BgFileBtn := DrawGui.Add("Button", "x8 y" CanvasH + 40 " w140 h28", "Load Image (Host+VM)")
    BgFileBtn.OnEvent("Click", (*) => PickBackgroundImage())

    BgVMBtn := DrawGui.Add("Button", "x+6 w150 h28", "Grab VM Screen as BG")
    BgVMBtn.OnEvent("Click", (*) => GrabVMScreen())

    BgResetBtn := DrawGui.Add("Button", "x+6 w130 h28", "Clear Background")
    BgResetBtn.OnEvent("Click", (*) => ResetBackground())

    DrawGui.Add("Text", "x+12 yp+6", "Res:")
    ResDrop := DrawGui.Add("DropDownList", "x+4 yp-4 w110", [
        "Fullscreen", "2560x1315", "1600x1200", "1400x1050",
        "1280x1025", "1280x960", "1280x720", "1152x864", "1024x768", "800x600"
    ])
    ResDrop.Text := DrawResMode
    ResDrop.OnEvent("Change", (*) => ChangeDrawResolution(ResDrop.Text))

    DrawGui.OnEvent("Close", (*) => CloseDrawWindow())

    DllCall("gdiplus\GdipCreateBitmapFromScan0", "Int", CanvasW, "Int", CanvasH, "Int", 0, "Int", 0x26200A, "Ptr", 0, "Ptr*", &pBitmap)
    DllCall("gdiplus\GdipGetImageGraphicsContext", "Ptr", pBitmap, "Ptr*", &pGraphics)
    DllCall("gdiplus\GdipSetSmoothingMode", "Ptr", pGraphics, "Int", 4)

    UpdatePen(CurrentColor, CurrentSize)
    RedrawBackground()

    if (DrawResMode = "Fullscreen")
        DrawGui.Show("x" mLeft " y" mTop " w" CanvasW " h" (CanvasH + 76) " Maximize")
    else
        DrawGui.Show("Center w" CanvasW " h" (CanvasH + 76))
}

CloseDrawWindow() {
    global DrawGui, pBitmap, pGraphics
    if (pGraphics) {
        DllCall("gdiplus\GdipDeleteGraphics", "Ptr", pGraphics)
        pGraphics := 0
    }
    if (pBitmap) {
        DllCall("gdiplus\GdipDisposeImage", "Ptr", pBitmap)
        pBitmap := 0
    }
    if IsObject(DrawGui) {
        DrawGui.Destroy()
        DrawGui := ""
    }
}

#HotIf IsObject(DrawGui) && WinActive("ahk_id " DrawGui.Hwnd)
~LButton:: {
    global CanvasW, CanvasH, CurrentColor, CurrentSize, pGraphics, pPen
    CoordMode "Mouse", "Client"
    MouseGetPos(&startX, &startY)

    if (startX < 0 || startX > CanvasW || startY < 0 || startY > CanvasH) {
        CoordMode "Mouse", "Screen"
        return
    }

    Data := "PEN," CurrentColor "," CurrentSize "`n"
    Data .= Round(startX / CanvasW, 4) "," Round(startY / CanvasH, 4) "`n"
    lastX := startX, lastY := startY

    while GetKeyState("LButton", "P") {
        MouseGetPos(&currX, &currY)
        currX := Max(0, Min(CanvasW, currX))
        currY := Max(0, Min(CanvasH, currY))

        if (currX != lastX || currY != lastY) {
            DllCall("gdiplus\GdipDrawLine", "Ptr", pGraphics, "Ptr", pPen, "Float", lastX, "Float", currY, "Float", currX, "Float", currY)
            UpdateDisplay()

            Data .= Round(currX / CanvasW, 4) "," Round(currY / CanvasH, 4) "`n"
            lastX := currX, lastY := currY
        }
        Sleep 10
    }

    CoordMode "Mouse", "Screen"
    SendDrawToVM(Data)
}
#HotIf

PickBackgroundImage() {
    global BgImagePath, DrawGui, SharedBgFile, SharedDir
    DrawGui.Opt("-AlwaysOnTop")
    Selected := FileSelect(3, , "Select Background Image", "Images (*.png; *.jpg; *.jpeg; *.bmp; *.gif)")
    DrawGui.Opt("+AlwaysOnTop")
    if (Selected != "") {
        try {
            FileCopy(Selected, SharedBgFile, 1)
            BgImagePath := SharedBgFile
            RedrawBackground()
            SendDrawToVM("BG_LOAD`n")
        } catch {
            MsgBox("Failed to copy image to " SharedDir ".", "Error")
        }
    }
}

GrabVMScreen() {
    global SnapCmdFile, SnapImgFile, BgImagePath
    try {
        if FileExist(SnapImgFile)
            FileDelete(SnapImgFile)
        FileAppend("SNAP", SnapCmdFile)
    }
    Loop 50 {
        if FileExist(SnapImgFile) {
            Sleep 100
            localCopy := A_Temp "\host_vm_bg_" A_TickCount ".bmp"
            try {
                FileCopy(SnapImgFile, localCopy, 1)
                BgImagePath := localCopy
                RedrawBackground()
                return
            }
        }
        Sleep 50
    }
    MsgBox("Could not capture VM screen. Make sure VirtualBox VM.ahk is running inside VirtualBox.", "VM Capture")
}

ResetBackground() {
    global BgImagePath
    BgImagePath := ""
    global DrawResMode := "Fullscreen"
    RedrawBackground()
    SendDrawToVM("BG_CLEAR`n")
}

RedrawBackground() {
    global pGraphics, BgImagePath, CanvasW, CanvasH
    if (!pGraphics)
        return

    DllCall("gdiplus\GdipGraphicsClear", "Ptr", pGraphics, "UInt", 0xFFFFFFFF)

    if (BgImagePath != "" && FileExist(BgImagePath)) {
        DllCall("gdiplus\GdipCreateBitmapFromFile", "WStr", BgImagePath, "Ptr*", &pBg := 0)
        if (pBg) {
            DllCall("gdiplus\GdipDrawImageRectI", "Ptr", pGraphics, "Ptr", pBg, "Int", 0, "Int", 0, "Int", CanvasW, "Int", CanvasH)
            DllCall("gdiplus\GdipDisposeImage", "Ptr", pBg)
        }
    }
    UpdateDisplay()
}

CreateColorHandler(HexVal) {
    return (*) => UpdatePen(HexVal, CurrentSize)
}

UpdatePen(NewColor, NewSize) {
    global pPen, CurrentColor, CurrentSize
    CurrentColor := NewColor
    CurrentSize := NewSize

    if (pPen)
        DllCall("gdiplus\GdipDeletePen", "Ptr", pPen)

    DllCall("gdiplus\GdipCreatePen1", "UInt", CurrentColor, "Float", CurrentSize, "Int", 2, "Ptr*", &pPen)
    DllCall("gdiplus\GdipSetPenStartCap", "Ptr", pPen, "Int", 2)
    DllCall("gdiplus\GdipSetPenEndCap", "Ptr", pPen, "Int", 2)
}

ClearAllDraw() {
    global BgImagePath
    BgImagePath := ""
    RedrawBackground()
    SendDrawToVM("CLEAR`n")
}

SendDrawToVM(Payload) {
    global SharedFile
    if (Payload != "") {
        try {
            if FileExist(SharedFile)
                FileDelete(SharedFile)
            FileAppend(Payload, SharedFile)
        }
    }
}

UpdateDisplay() {
    global pBitmap, Pic
    if (pBitmap && IsObject(Pic)) {
        DllCall("gdiplus\GdipCreateHBITMAPFromBitmap", "Ptr", pBitmap, "Ptr*", &hBitmap := 0, "UInt", 0xFFFFFFFF)
        SendMessage(0x0172, 0, hBitmap, Pic.Hwnd)
        DllCall("DeleteObject", "Ptr", hBitmap)
    }
}

; --- Page 15: Video & YouTube Controller ---
PlayYoutubeLink(*) {
    global UrlInput, UrlFile, VideoStatusText
    rawUrl := Trim(UrlInput.Value)
    if (rawUrl = "") {
        MsgBox("Please paste a YouTube link first.", "Missing Link", "Icon!")
        return
    }

    videoId := ExtractYouTubeID(rawUrl)
    if (videoId = "") {
        MsgBox("Could not detect a valid YouTube Video ID from that link.", "Invalid URL", "Icon!")
        return
    }

    s := Chr(47)
    d := Chr(46)
    watchUrl := "https:" . s . s . "www" . d . "youtube" . d . "com" . s . "watch?v=" . videoId

    try {
        SendCmdTxt("UNLOCK")
        Sleep(200)

        if FileExist(UrlFile)
            FileDelete(UrlFile)
        FileAppend(watchUrl, UrlFile)

        SendCmdTxt("PLAY_YOUTUBE")
        VideoStatusText.Value := "Sent YouTube ID: " videoId
    } catch {
        VideoStatusText.Value := "Error sending YouTube link!"
    }
}

ExtractYouTubeID(url) {
    if RegExMatch(url, "(?:v=|\/embed\/|\/shorts\/|youtu\.be\/)([a-zA-Z0-9_-]{11})", &match)
        return match[1]
    return ""
}

SelectAndPlayVideo(*) {
    global TargetVideo, VideoStatusText
    selectedFile := FileSelect(3, , "Choose a video to play in VM", "Videos (*.mp4; *.wmv; *.avi; *.mov; *.mkv)")
    if (selectedFile = "")
        return

    VideoStatusText.Value := "Status: Copying video to Config..."
    try {
        SendCmdTxt("UNLOCK")
        Sleep(300)
        FileCopy(selectedFile, TargetVideo, 1)
        SendCmdTxt("PLAY_VIDEO")
        VideoStatusText.Value := "Playing: " SplitPathName(selectedFile)
    } catch as err {
        VideoStatusText.Value := "Error: Could not copy video!"
        MsgBox("Make sure the video isn't locked.`n`n" err.Message)
    }
}
; ==============================================================================
; PART 30 / 30: PAGE 16, 17 & 18 FUNCTIONS - FAKE ERRORS, WALLPAPER & SCAMBAIT
; ==============================================================================
global FilteredFakeIndices := []
global ExpandedFakeGui     := ""

InitFakeErrorManager() {
    global AllFakePresets, LvFakeErrors
    LoadFakePresets()
    if (LvFakeErrors.GetCount() > 0) {
        LvFakeErrors.Modify(1, "Select Focus")
        OnFakeErrorSelect(LvFakeErrors, 1)
    }
}

LoadFakePresets() {
    global AllFakePresets, DefaultFakePresets, FakeErrIniFile
    AllFakePresets := []

    for P in DefaultFakePresets {
        AllFakePresets.Push([P[1], P[2], P[3], P[4], P[5], true])
    }

    if !FileExist(FakeErrIniFile) {
        FilterFakeErrorList()
        return
    }

    raw := FileRead(FakeErrIniFile, "UTF-8")
    curr := ""

    for line in StrSplit(raw, "`n", "`r") {
        trimmed := Trim(line)
        if (trimmed = "")
            continue

        if RegExMatch(trimmed, "^\[Preset_\d+\]$") {
            if (IsObject(curr) && curr.name != "")
                AllFakePresets.Push([curr.name, curr.title, curr.msg, curr.icon, curr.btns, false])
            curr := {name: "", title: "", msg: "", icon: 1, btns: 1}
        } else if IsObject(curr) {
            if (SubStr(trimmed, 1, 5) = "Name=")
                curr.name := SubStr(trimmed, 6)
            else if (SubStr(trimmed, 1, 6) = "Title=")
                curr.title := SubStr(trimmed, 7)
            else if (SubStr(trimmed, 1, 4) = "Msg=")
                curr.msg := StrReplace(SubStr(trimmed, 5), "\n", "`n")
            else if (SubStr(trimmed, 1, 5) = "Icon=")
                curr.icon := Integer(SubStr(trimmed, 6) || 1)
            else if (SubStr(trimmed, 1, 5) = "Btns=")
                curr.btns := Integer(SubStr(trimmed, 6) || 1)
        }
    }
    if (IsObject(curr) && curr.name != "")
        AllFakePresets.Push([curr.name, curr.title, curr.msg, curr.icon, curr.btns, false])

    FilterFakeErrorList()
}


FilterFakeErrorList(*) {
    global AllFakePresets, FilteredFakeIndices, LvFakeErrors, EdtFakeSearch, DdlFakeSearchBy

    searchTxt := IsSet(EdtFakeSearch) ? StrLower(Trim(EdtFakeSearch.Value)) : ""
    mode      := IsSet(DdlFakeSearchBy) ? DdlFakeSearchBy.Value : 1
    FilteredFakeIndices := []

    LvFakeErrors.Opt("-Redraw")
    LvFakeErrors.Delete()

    for idx, item in AllFakePresets {
        if (searchTxt != "") {
            haystack := (mode = 2) ? StrLower(item[1])
                      : (mode = 3) ? StrLower(item[2])
                      : (mode = 4) ? StrLower(item[3])
                      : StrLower(item[1] " " item[2] " " item[3])
            if !InStr(haystack, searchTxt)
                continue
        }
        FilteredFakeIndices.Push(idx)
        LvFakeErrors.Add(, item[1], item[6] ? "Built-in" : "Custom")
    }

    LvFakeErrors.Opt("+Redraw")
}


OnFakeErrorSelect(LVObj, RowNumber) {
    global AllFakePresets, FilteredFakeIndices
    if (RowNumber > 0 && RowNumber <= FilteredFakeIndices.Length) {
        realIdx := FilteredFakeIndices[RowNumber]
        LoadFakeItemIntoFields(realIdx)
    }
}

LoadFakeItemIntoFields(Row) {
    global AllFakePresets, EdtFakePresetName, EdtFakeTitle, EdtFakeMsg, DdlFakeIcon, DdlFakeBtns
    Item := AllFakePresets[Row]
    EdtFakePresetName.Value := Item[1]
    EdtFakeTitle.Value      := Item[2]
    EdtFakeMsg.Value        := Item[3]
    DdlFakeIcon.Choose(Item[4])
    DdlFakeBtns.Choose(Item[5])
}

SaveCustomFakePreset(*) {
    global FakeErrIniFile, EdtFakePresetName, EdtFakeTitle, EdtFakeMsg, DdlFakeIcon, DdlFakeBtns, LvFakeErrors, EdtFakeSearch
    PName := Trim(EdtFakePresetName.Value)

    if (PName = "") {
        MsgBox("Please enter a 'Preset List Name' before adding it to your list.", "Missing Name", 48)
        return
    }

    Count := Integer(IniRead(FakeErrIniFile, "CustomPresets", "Count", "0")) + 1
    IniWrite(Count, FakeErrIniFile, "CustomPresets", "Count")

    Sec := "Preset_" Count
    IniWrite(PName, FakeErrIniFile, Sec, "Name")
    IniWrite(EdtFakeTitle.Value, FakeErrIniFile, Sec, "Title")
    IniWrite(StrReplace(EdtFakeMsg.Value, "`n", "\n"), FakeErrIniFile, Sec, "Msg")
    IniWrite(DdlFakeIcon.Value, FakeErrIniFile, Sec, "Icon")
    IniWrite(DdlFakeBtns.Value, FakeErrIniFile, Sec, "Btns")

    if IsSet(EdtFakeSearch)
        EdtFakeSearch.Value := ""
    LoadFakePresets()
    NewRow := LvFakeErrors.GetCount()
    if (NewRow > 0)
        LvFakeErrors.Modify(NewRow, "Select Focus Vis")
}

DeleteCustomFakePreset(*) {
    global LvFakeErrors, AllFakePresets, FilteredFakeIndices, DefaultFakePresets, FakeErrIniFile
    Row := LvFakeErrors.GetNext(0, "F")
    if (Row = 0 || Row > FilteredFakeIndices.Length) {
        MsgBox("Select an error from the list first.", "Nothing Selected", 48)
        return
    }

    RealRow := FilteredFakeIndices[Row]
    if (AllFakePresets[RealRow][6] = true) {
        MsgBox("Built-in presets cannot be deleted. Select a 'Custom' item to delete it.", "Cannot Delete", 48)
        return
    }

    CustomIdx := RealRow - DefaultFakePresets.Length
    Count := Integer(IniRead(FakeErrIniFile, "CustomPresets", "Count", "0"))

    Loop (Count - CustomIdx) {
        Curr := CustomIdx + A_Index - 1
        Next := Curr + 1
        IniWrite(IniRead(FakeErrIniFile, "Preset_" Next, "Name", ""),  FakeErrIniFile, "Preset_" Curr, "Name")
        IniWrite(IniRead(FakeErrIniFile, "Preset_" Next, "Title", ""), FakeErrIniFile, "Preset_" Curr, "Title")
        IniWrite(IniRead(FakeErrIniFile, "Preset_" Next, "Msg", ""),   FakeErrIniFile, "Preset_" Curr, "Msg")
        IniWrite(IniRead(FakeErrIniFile, "Preset_" Next, "Icon", "1"), FakeErrIniFile, "Preset_" Curr, "Icon")
        IniWrite(IniRead(FakeErrIniFile, "Preset_" Next, "Btns", "1"), FakeErrIniFile, "Preset_" Curr, "Btns")
    }

    IniDelete(FakeErrIniFile, "Preset_" Count)
    IniWrite(Count - 1, FakeErrIniFile, "CustomPresets", "Count")

    LoadFakePresets()
    if (LvFakeErrors.GetCount() > 0) {
        LvFakeErrors.Modify(1, "Select Focus")
        OnFakeErrorSelect(LvFakeErrors, 1)
    }
}

SendCurrentFakeError() {
    global EdtFakeTitle, EdtFakeMsg, DdlFakeIcon, DdlFakeBtns, TriggerFile

    IconMap := Map(
        "Critical Stop (Red X)", 16,
        "Question Mark (?)",     32,
        "Warning (Yellow !)",    48,
        "Information (Blue i)",  64
    )

    BtnMap := Map(
        "OK",                     0,
        "OK / Cancel",            1,
        "Abort / Retry / Ignore", 2,
        "Yes / No",               4,
        "Yes / No / Cancel",      3,
        "Retry / Cancel",         5
    )

    PopupFlags := IconMap[DdlFakeIcon.Text] + BtnMap[DdlFakeBtns.Text]
    SafeMsg    := StrReplace(EdtFakeMsg.Value, "`n", "\n")

    TempFile := TriggerFile ".tmp"
    if FileExist(TempFile)
        FileDelete(TempFile)

    IniWrite(EdtFakeTitle.Value, TempFile, "Popup", "Title")
    IniWrite(SafeMsg,            TempFile, "Popup", "Msg")
    IniWrite(PopupFlags,         TempFile, "Popup", "Flags")

    FileMove(TempFile, TriggerFile, true)

    ToolTip("Sent Fake Error to VM: " EdtFakeTitle.Value)
    SetTimer(() => ToolTip(), -1500)
}

OpenExpandedFakeErrorList(*) {
    global ExpandedFakeGui, MyGui, AllFakePresets, DefaultFakePresets, FakeErrIniFile, EdtFakeSearch, DdlFakeSearchBy

    if IsSet(ExpandedFakeGui) && IsObject(ExpandedFakeGui) {
        try {
            ExpandedFakeGui.Show()
            return
        }
    }

    expIndices := []

    ExpandedFakeGui := Gui("+AlwaysOnTop +Resize +MaximizeBox +MinSize720x420 +Owner" MyGui.Hwnd, "Fake Errors — Full Resizable List & Importer")
    ExpandedFakeGui.SetFont("s10", "Segoe UI")
    ExpandedFakeGui.BackColor := "1E1E1E"

    DdlExpSearchBy := ExpandedFakeGui.Add("DropDownList", "x14 y11 w165 Choose" (IsSet(DdlFakeSearchBy) ? DdlFakeSearchBy.Value : 1), [
        "All Fields",
        "Preset Name",
        "Window Title",
        "Error Message"
    ])
    EdtExpSearch := ExpandedFakeGui.Add("Edit", "x187 y11 w360 h26 Background2D2D2D cFFFFFF", IsSet(EdtFakeSearch) ? EdtFakeSearch.Value : "")
    BtnExpClear  := ExpandedFakeGui.Add("Button", "x555 y10 w75 h28", "Clear")
    TxtExpCount  := ExpandedFakeGui.Add("Text", "x640 y15 w245 Right cAAAAAA", "0 presets")

    LvExpanded := ExpandedFakeGui.Add("ListView", "x14 y48 w872 h430 Grid -Multi Background252526 cFFFFFF", ["#", "Preset Name", "Window Title", "Error Message", "Type"])
    LvExpanded.ModifyCol(1, 55)
    LvExpanded.ModifyCol(2, 200)
    LvExpanded.ModifyCol(3, 180)
    LvExpanded.ModifyCol(4, 345)
    LvExpanded.ModifyCol(5, 70)

    ExpandedFakeGui.SetFont("s10 Bold", "Segoe UI")
    BtnExpSend   := ExpandedFakeGui.Add("Button", "x14 y488 w220 h38 Default", "🚀 Send Selected to VM")
    ExpandedFakeGui.SetFont("s10 Norm", "Segoe UI")
    BtnExpImport := ExpandedFakeGui.Add("Button", "x242 y488 w155 h38", "📥 Import INI List...")
    BtnExpDelete := ExpandedFakeGui.Add("Button", "x405 y488 w130 h38", "🗑️ Delete Custom")
    BtnExpWipe   := ExpandedFakeGui.Add("Button", "x543 y488 w155 h38", "🧹 Clear All Custom")
    BtnExpClose  := ExpandedFakeGui.Add("Button", "x766 y488 w120 h38", "Close")

    DdlExpSearchBy.OnEvent("Change", RenderExpandedList)
    EdtExpSearch.OnEvent("Change", RenderExpandedList)
    BtnExpClear.OnEvent("Click", (*) => (EdtExpSearch.Value := "", RenderExpandedList()))
    LvExpanded.OnEvent("Click", SelectInExpanded)
    LvExpanded.OnEvent("DoubleClick", SendFromExpanded)
    BtnExpSend.OnEvent("Click", SendFromExpanded)
    BtnExpImport.OnEvent("Click", ImportIntoExpanded)
    BtnExpDelete.OnEvent("Click", DeleteFromExpanded)
    BtnExpWipe.OnEvent("Click", ClearAllCustomFromExpanded)
    BtnExpClose.OnEvent("Click", CloseExpandedFakeList)
    ExpandedFakeGui.OnEvent("Close", CloseExpandedFakeList)
    ExpandedFakeGui.OnEvent("Size", ResizeExpandedFakeList)

    ExpandedFakeGui.Show("w900 h538")
    RenderExpandedList()

    RenderExpandedList(*) {
        q    := StrLower(Trim(EdtExpSearch.Value))
        mode := DdlExpSearchBy.Value
        expIndices := []

        LvExpanded.Opt("-Redraw")
        LvExpanded.Delete()

        for idx, item in AllFakePresets {
            if (q != "") {
                hay := (mode = 2) ? StrLower(item[1])
                     : (mode = 3) ? StrLower(item[2])
                     : (mode = 4) ? StrLower(item[3])
                     : StrLower(idx " " item[1] " " item[2] " " item[3])
                if !InStr(hay, q)
                    continue
            }
            expIndices.Push(idx)
            LvExpanded.Add(, idx, item[1], item[2], StrReplace(item[3], "`n", " "), item[6] ? "Built-in" : "Custom")
        }

        LvExpanded.Opt("+Redraw")
        TxtExpCount.Text := "Showing " expIndices.Length " / " AllFakePresets.Length
    }

    SelectInExpanded(LV, row) {
        if (row > 0 && row <= expIndices.Length)
            LoadFakeItemIntoFields(expIndices[row])
    }

    SendFromExpanded(*) {
        row := LvExpanded.GetNext(0)
        if (row = 0 || row > expIndices.Length) {
            MsgBox("Select an error from the list first.", "Nothing Selected", "Icon!")
            return
        }
        LoadFakeItemIntoFields(expIndices[row])
        SendCurrentFakeError()
    }

    ImportIntoExpanded(*) {
        ExpandedFakeGui.Opt("-AlwaysOnTop")
        selFile := FileSelect(3, A_ScriptDir, "Select Converted Presets INI File", "INI / Text Files (*.ini; *.txt)")
        ExpandedFakeGui.Opt("+AlwaysOnTop")
        if (selFile = "")
            return

        newRaw := FileRead(selFile, "UTF-8")
        existingCount := AllFakePresets.Length - DefaultFakePresets.Length
        outChunks := []
        curr := ""
        added := 0

        for line in StrSplit(newRaw, "`n", "`r") {
            trimmed := Trim(line)
            if (trimmed = "")
                continue

            if RegExMatch(trimmed, "^\[Preset_\d+\]$") {
                if (IsObject(curr) && curr.name != "") {
                    added++
                    idx := existingCount + added
                    outChunks.Push("[Preset_" idx "]`r`nName=" curr.name "`r`nTitle=" curr.title "`r`nMsg=" curr.msg "`r`nIcon=" curr.icon "`r`nBtns=" curr.btns "`r`n`r`n")
                }
                curr := {name: "", title: "", msg: "", icon: 1, btns: 1}
            } else if IsObject(curr) {
                if (SubStr(trimmed, 1, 5) = "Name=")
                    curr.name := SubStr(trimmed, 6)
                else if (SubStr(trimmed, 1, 6) = "Title=")
                    curr.title := SubStr(trimmed, 7)
                else if (SubStr(trimmed, 1, 4) = "Msg=")
                    curr.msg := SubStr(trimmed, 5)
                else if (SubStr(trimmed, 1, 5) = "Icon=")
                    curr.icon := Integer(SubStr(trimmed, 6) || 1)
                else if (SubStr(trimmed, 1, 5) = "Btns=")
                    curr.btns := Integer(SubStr(trimmed, 6) || 1)
            }
        }
        if (IsObject(curr) && curr.name != "") {
            added++
            idx := existingCount + added
            outChunks.Push("[Preset_" idx "]`r`nName=" curr.name "`r`nTitle=" curr.title "`r`nMsg=" curr.msg "`r`nIcon=" curr.icon "`r`nBtns=" curr.btns "`r`n`r`n")
        }

        if (added = 0) {
            MsgBox("No [Preset_X] entries were found in that file.", "Import Failed", "Icon!")
            return
        }

        IniWrite(existingCount + added, FakeErrIniFile, "CustomPresets", "Count")
        mergedStr := "`r`n"
        for c in outChunks
            mergedStr .= c
        FileAppend(mergedStr, FakeErrIniFile, "UTF-8")

        LoadFakePresets()
        RenderExpandedList()
        MsgBox("Added " added " error presets to your list!", "Import Complete", 64)
    }

    DeleteFromExpanded(*) {
        row := LvExpanded.GetNext(0)
        if (row = 0 || row > expIndices.Length) {
            MsgBox("Select a custom error to delete first.", "Nothing Selected", "Icon!")
            return
        }
        realIdx := expIndices[row]
        if (AllFakePresets[realIdx][6] = true) {
            MsgBox("Built-in presets cannot be deleted.", "Cannot Delete", "Icon!")
            return
        }
        AllFakePresets.RemoveAt(realIdx)
        SaveAllCustomBackToIni()
        LoadFakePresets()
        RenderExpandedList()
    }

    ClearAllCustomFromExpanded(*) {
        ExpandedFakeGui.Opt("-AlwaysOnTop")
        res := MsgBox("Delete all imported/custom presets and keep only the 6 built-in ones?", "Confirm Clear", "YesNo Icon!")
        ExpandedFakeGui.Opt("+AlwaysOnTop")
        if (res != "Yes")
            return

        try FileDelete(FakeErrIniFile)
        LoadFakePresets()
        RenderExpandedList()
    }

    SaveAllCustomBackToIni() {
        try FileDelete(FakeErrIniFile)
        cCount := 0
        chunks := []
        for item in AllFakePresets {
            if (!item[6]) {
                cCount++
                chunks.Push("[Preset_" cCount "]`r`nName=" item[1] "`r`nTitle=" item[2] "`r`nMsg=" StrReplace(item[3], "`n", "\n") "`r`nIcon=" item[4] "`r`nBtns=" item[5] "`r`n`r`n")
            }
        }
        if (cCount > 0) {
            IniWrite(cCount, FakeErrIniFile, "CustomPresets", "Count")
            str := "`r`n"
            for c in chunks
                str .= c
            FileAppend(str, FakeErrIniFile, "UTF-8")
        }
    }

    ResizeExpandedFakeList(thisGui, minMax, w, h) {
        if (minMax = -1)
            return
        searchW := Max(180, w - 540)
        EdtExpSearch.Move(187, 11, searchW, 26)
        BtnExpClear.Move(187 + searchW + 8, 10, 75, 28)
        TxtExpCount.Move(w - 259, 15, 245, 24)

        lvW := w - 28
        lvH := h - 108
        LvExpanded.Move(14, 48, lvW, lvH)

        fixedCols := 55 + 200 + 180 + 70 + 25
        if (lvW > fixedCols + 100)
            LvExpanded.ModifyCol(4, lvW - fixedCols)

        btnY := h - 50
        BtnExpSend.Move(14, btnY, 220, 38)
        BtnExpImport.Move(242, btnY, 155, 38)
        BtnExpDelete.Move(405, btnY, 130, 38)
        BtnExpWipe.Move(543, btnY, 155, 38)
        BtnExpClose.Move(w - 134, btnY, 120, 38)
    }

    CloseExpandedFakeList(*) {
        if IsObject(ExpandedFakeGui) {
            ExpandedFakeGui.Destroy()
            ExpandedFakeGui := ""
        }
    }
}


ToggleVMUnfreezeButton(*) {
    global ConfigFile, VMUnfreezeHidden, BtnToggleVMUnfreeze
    VMUnfreezeHidden := !VMUnfreezeHidden
    try IniWrite(VMUnfreezeHidden ? 1 : 0, ConfigFile, "PanicButton", "Visible")
    BtnToggleVMUnfreeze.Text := VMUnfreezeHidden ? "🙈 Hide VM Unfreeze" : "👁 Show VM Unfreeze"
}

StartVMAppFromHost(*) {
    vboxManage := "C:\Program Files\Oracle\VirtualBox\VBoxManage.exe"
    vmName     := "Windows 11"
    vmUser     := "User"
    vmPass     := "1234"
    vmAppPath  := "C:\Windows\System32\Shell.exe"

    if !FileExist(vboxManage) {
        MsgBox("VBoxManage.exe not found at:`n" vboxManage, "Error", "Icon!")
        return
    }

    cmd := Format('"{1}" guestcontrol "{2}" start --username "{3}" --password "{4}" --exe "{5}"',
        vboxManage, vmName, vmUser, vmPass, vmAppPath)

    try {
        Run(cmd, , "Hide")
        ToolTip("🚀 Sent VBoxManage start command for Shell.exe!")
        SetTimer(() => ToolTip(), -2500)
    } catch as err {
        MsgBox("Failed to run VBoxManage:`n" err.Message, "Error", "Icon!")
    }
}

; ==============================================================================
; PAGE 17 FUNCTIONS - VM WALLPAPER & VIDEO BACKGROUND CHANGER
; ==============================================================================
BrowseWallpaperFolder(*) {
    global WallpaperDir, EdtWpFolder
    selectedDir := DirSelect("*" WallpaperDir, 3, "Select a folder containing wallpapers or videos")
    if (selectedDir != "") {
        WallpaperDir := selectedDir
        EdtWpFolder.Value := WallpaperDir
        LoadWallpapers()
    }
}

LoadWallpapers() {
    global WallpaperDir, TotalWallpapers, LbWallpapers, PicWpPreview, TxtWpTitle, TxtWpInfo, TxtWpStatus
    LbWallpapers.Delete()
    PicWpPreview.Value := ""
    TxtWpTitle.Text := "No file selected"
    TxtWpInfo.Text  := ""

    files := []
    Loop Files, WallpaperDir "\*.*" {
        if (A_LoopFileExt ~= "i)^(jpg|jpeg|png|bmp|mp4|wmv|avi|mov|mkv)$")
            files.Push(A_LoopFileName)
    }

    TotalWallpapers := files.Length
    if (TotalWallpapers = 0) {
        TxtWpStatus.Text := "No images or videos found in folder."
    } else {
        LbWallpapers.Add(files)
        LbWallpapers.Choose(1)
        UpdateWallpaperPreview()
        TxtWpStatus.Text := "Loaded " TotalWallpapers " file(s)."
    }
}

UpdateWallpaperPreview(*) {
    global WallpaperDir, LbWallpapers, TxtWpTitle, TxtWpInfo, PicWpPreview
    if (LbWallpapers.Text = "")
        return

    imgPath := WallpaperDir "\" LbWallpapers.Text
    if FileExist(imgPath) {
        SplitPath(imgPath, , , &ext)
        TxtWpTitle.Text := LbWallpapers.Text
        sizeMB := Round(FileGetSize(imgPath) / 1048576, 2)
        if (ext ~= "i)^(mp4|wmv|avi|mov|mkv)$") {
            TxtWpInfo.Text := "🎬 VIDEO WALLPAPER  |  " sizeMB " MB"
            PicWpPreview.Value := ""
        } else {
            dims := GetWallpaperDimensions(WallpaperDir, LbWallpapers.Text)
            sizeKB := Round(FileGetSize(imgPath) / 1024, 1)
            TxtWpInfo.Text := (dims != "" ? dims "  |  " : "") sizeKB " KB"
            try {
                PicWpPreview.Value := "*w298 *h170 " imgPath
            } catch {
                PicWpPreview.Value := ""
                TxtWpInfo.Text := sizeKB " KB (Preview unsupported format)"
            }
        }
    }
}

GetWallpaperDimensions(dir, fileName) {
    try {
        shell := ComObject("Shell.Application")
        folder := shell.NameSpace(dir)
        item := folder.ParseName(fileName)
        rawDims := folder.GetDetailsOf(item, 31)
        return RegExReplace(rawDims, "[^\dx\s]", "")
    }
    return ""
}

ApplySelectedWallpaper(*) {
    global SharedDir, WallpaperDir, LbWallpapers, TxtWpStatus, ChkWpVidMute
    if (LbWallpapers.Text = "")
        return

    SelectedFile := WallpaperDir "\" LbWallpapers.Text
    SplitPath(SelectedFile, , , &ext)
    ext := StrLower(ext)

    if (ext ~= "^(mp4|wmv|avi|mov|mkv)$") {
        TxtWpStatus.Text := "Copying video to VM..."
        tmpVid := SharedDir "\current_bg_vid.tmp"
        dstVid := SharedDir "\current_bg_vid." ext
        try {
            FileCopy(SelectedFile, tmpVid, 1)
            FileMove(tmpVid, dstVid, 1)
            FileOpen(SharedDir "\update.txt", "w").Write("VIDEO|current_bg_vid." ext "|" ChkWpVidMute.Value)
            TxtWpStatus.Text := "Playing Video BG: " LbWallpapers.Text
        } catch {
            TxtWpStatus.Text := "VM busy, retrying..."
        }
    } else {
        tmpImg := SharedDir "\current_bg.tmp"
        dstImg := SharedDir "\current_bg.jpg"
        try {
            FileCopy(SelectedFile, tmpImg, 1)
            FileMove(tmpImg, dstImg, 1)
            FileOpen(SharedDir "\update.txt", "w").Write("IMAGE")
            TxtWpStatus.Text := "Sent Wallpaper: " LbWallpapers.Text
        } catch {
            TxtWpStatus.Text := "VM busy, retrying next..."
        }
    }
}

StopVideoWallpaper(*) {
    global SharedDir, TxtWpStatus
    try {
        FileOpen(SharedDir "\update.txt", "w").Write("STOP_VIDEO")
        TxtWpStatus.Text := "Stopped video wallpaper."
    }
}

GetWallpaperIntervalMs(val) {
    speeds := [3000, 2200, 1600, 1200, 1000, 750, 500, 300, 150, 100]
    return speeds[val]
}

UpdateWallpaperSpeed(*) {
    global SldWpSpeed, TxtWpSpeed, ChkWpAuto
    ms := GetWallpaperIntervalMs(SldWpSpeed.Value)
    secDisplay := (ms >= 1000) ? Round(ms / 1000, 1) "s" : ms "ms"
    TxtWpSpeed.Text := "Speed: " SldWpSpeed.Value " / 10 (" secDisplay ")"
    if (ChkWpAuto.Value)
        SetTimer(NextWallpaper, ms)
}

ToggleWallpaperSlideshow(*) {
    global ChkWpAuto, TotalWallpapers, SldWpSpeed, TxtWpStatus
    if (ChkWpAuto.Value) {
        if (TotalWallpapers = 0) {
            ChkWpAuto.Value := 0
            TxtWpStatus.Text := "No files to cycle!"
            return
        }
        SetTimer(NextWallpaper, GetWallpaperIntervalMs(SldWpSpeed.Value))
        TxtWpStatus.Text := "Auto-cycling started..."
    } else {
        SetTimer(NextWallpaper, 0)
        TxtWpStatus.Text := "Auto-cycling stopped."
    }
}

NextWallpaper() {
    global TotalWallpapers, LbWallpapers
    if (TotalWallpapers = 0)
        return
    nextIdx := (LbWallpapers.Value >= TotalWallpapers) ? 1 : LbWallpapers.Value + 1
    LbWallpapers.Choose(nextIdx)
    UpdateWallpaperPreview()
    ApplySelectedWallpaper()
}

; ==============================================================================
; PAGE 18 FUNCTIONS - SCAMBAIT SUITE (BANK OF AMERICA & ING BANK)
; ==============================================================================
OnBankThemeChanged(*) {
    global DdlBankTheme, EdtBankHolder, EdtBankBalance
    if (DdlBankTheme.Text = "Bank of America") {
        EdtBankHolder.Value  := "Michael R. Davis"
        EdtBankBalance.Value := "$24,680.50"
    } else {
        EdtBankHolder.Value  := "J. van der Berg"
        EdtBankBalance.Value := "€14,850.00"
    }
    SyncScambaitState("update_bank")
}

SyncScambaitState(action := "update") {
    global ScambaitIniFile, DdlBankTheme, EdtBankHolder, EdtBankBalance, ChkBankFreeze
    global ChkNetLag, SldNetLag, ChkDropClicks

    tmp := ScambaitIniFile ".tmp"
    try {
        if FileExist(tmp)
            FileDelete(tmp)
        IniWrite(DdlBankTheme.Text,    tmp, "Bank", "Theme")
        IniWrite(EdtBankHolder.Value,  tmp, "Bank", "Holder")
        IniWrite(EdtBankBalance.Value, tmp, "Bank", "Balance")
        IniWrite(ChkBankFreeze.Value,  tmp, "Bank", "Frozen")

        IniWrite(ChkNetLag.Value,      tmp, "Lag", "Active")
        IniWrite(SldNetLag.Value,      tmp, "Lag", "DelayMs")
        IniWrite(ChkDropClicks.Value,  tmp, "Lag", "DropClicks")

        IniWrite(action,               tmp, "Control", "Action")
        IniWrite(A_TickCount,          tmp, "Control", "CmdID")
        FileMove(tmp, ScambaitIniFile, 1)
    }
}

PollScambaitLogs() {
    global GiftCardLogFile, HoneypotLogFile, EdtScambaitLog, ChkSbBeep
    static lastSbContent := ""

    combined := ""
    if FileExist(GiftCardLogFile) {
        try combined .= FileRead(GiftCardLogFile, "UTF-8")
    }
    if FileExist(HoneypotLogFile) {
        try combined .= FileRead(HoneypotLogFile, "UTF-8")
    }

    if (combined != "" && combined != lastSbContent) {
        if (lastSbContent != "" && ChkSbBeep.Value = 1)
            SoundBeep(1200, 200)
        lastSbContent := combined
        EdtScambaitLog.Value := combined
        SendMessage(0x0115, 7, 0, EdtScambaitLog.Hwnd)
    }
}

ClearScambaitLogs(*) {
    global GiftCardLogFile, HoneypotLogFile, EdtScambaitLog
    try FileDelete(GiftCardLogFile)
    try FileDelete(HoneypotLogFile)
    EdtScambaitLog.Value := "--- Log Cleared ---`r`n"
}





; ==============================================================================
; HANDS-FREE VOICE RECOGNITION ("Show", "Hide", "Attack", "Icons", "Virus", "Ransom")
; ==============================================================================
try {
    global pVoiceListener := ComObject("SAPI.SpInprocRecognizer")
    pVoiceListener.AudioInput := pVoiceListener.GetAudioInputs().Item(0)
    global pVoiceCtx := pVoiceListener.CreateRecoContext()
    global pVoiceGram := pVoiceCtx.CreateGrammar()
    pVoiceGram.DictationSetState(0)
    pRule := pVoiceGram.Rules().Add("ScambaitVoice", 0x1 | 0x20)
    pState := pRule.InitialState()
    for word in ["Show", "Hide", "Attack", "Icons", "Virus", "Ransom"]
        pState.AddWordTransition(ComValue(13, 0), word)
    pVoiceGram.Rules().Commit()
    pVoiceGram.CmdSetRuleState("ScambaitVoice", 1)
    pVoiceGram.Rules().Commit()
    ComObjConnect(pVoiceCtx, "OnVoice_")
}

OnVoice_Recognition(StreamNum, StreamPos, RecogType, Result) {
    global SharedDir
    spoken := Result.PhraseInfo().GetText()
    if (spoken = "Show" || spoken = "Attack") {
        try FileAppend("ACT=1|CNT=4|AI=1|SFX=1|KB=1|CMD=SWARM|TS=" A_TickCount, SharedDir "\stickman_cmd.txt", "UTF-8")
    } else if (spoken = "Hide") {
        try FileAppend("ACT=0|CNT=4|AI=1|SFX=1|KB=1|CMD=SYNC|TS=" A_TickCount, SharedDir "\stickman_cmd.txt", "UTF-8")
    } else if (spoken = "Icons") {
        try FileAppend("ACT=1|CNT=4|AI=1|SFX=1|KB=1|CMD=THROW_ICONS|TS=" A_TickCount, SharedDir "\stickman_cmd.txt", "UTF-8")
    } else if (spoken = "Virus") {
        try FileAppend("DEFENDER", SharedDir "\fakesec_cmd.txt", "UTF-8")
    } else if (spoken = "Ransom") {
        try FileAppend("RANSOM", SharedDir "\fakesec_cmd.txt", "UTF-8")
    }
}