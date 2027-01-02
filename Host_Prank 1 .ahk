#Requires AutoHotkey v2.0
#SingleInstance Force

; ==============================================================================
; MASTER HOST CONTROLLER: CUSTOM RED/BLUE LEFT + RIGHT TABS (7 TABS TOTAL)
; ==============================================================================
global ConfigDir := "C:\VMControl\Config"
if !DirExist(ConfigDir) {
    for p in ["C:\VMControl\Config", "Z:\Config", "D:\Config", "E:\Config", A_ScriptDir] {
        if DirExist(p) {
            ConfigDir := p
            break
        }
    }
    if !DirExist(ConfigDir)
        try DirCreate(ConfigDir)
}

global PrankFile      := ConfigDir "\pranks_state.ini"
global RetroCmdFile   := ConfigDir "\retro_cmd.txt"
global BadDogCmdFile  := ConfigDir "\baddog_cmd.txt"
global GooseCmdFile   := ConfigDir "\goose_cmd.txt"
global PhrasesFile    := ConfigDir "\goose_phrases.txt"
global StickCmdFile   := ConfigDir "\stickman_cmd.txt"
global FakeSecCmdFile := ConfigDir "\fakesec_cmd.txt"

global NekoActive  := false
global DogRunning  := false
global GooseActive := false
global StickActive := false
global StickCount  := 4
MyGui := Gui("+AlwaysOnTop -MinimizeBox", "VM Master Controller — Left & Right Tabs")
MyGui.BackColor := "18181B"
MyGui.SetFont("s9 cE4E4E7", "Segoe UI")

; Top Shared Folder & VirtualBox Bar
MyGui.Add("Text", "x15 y14 w85", "VM Shared Dir:")
EdtPath      := MyGui.Add("Edit", "x100 y11 w585 ReadOnly Background27272A cFFFFFF", ConfigDir)
BtnBrowse    := MyGui.Add("Button", "x692 y10 w72 h24", "Browse...")
BtnFocusVBox := MyGui.Add("Button", "x770 y10 w115 h24", "🖥️ Focus VBox")

BtnBrowse.OnEvent("Click", BrowseFolder)
BtnFocusVBox.OnEvent("Click", FocusOrLaunchVirtualBox)

; --- CUSTOM LEFT TABS (Red Text, Solid Blue Selected Background) ---
LeftTabBtns  := []
LeftTabCtrls := [[], [], [], []]
for idx, lbl in ["1. Chaos & Win11", "2. Idiot Popups", "3. Neko Cat", "4. Stickmen"] {
    btn := MyGui.Add("Text", "x12 y" (48 + (idx - 1) * 44) " w108 h38 Center +0x200 +Border Background27272A cEF4444", lbl)
    btn.SetFont("s8 Bold", "Segoe UI")
    btn.OnEvent("Click", ((i, *) => SelectLeftTab(i)).Bind(idx))
    LeftTabBtns.Push(btn)
}

; --- CUSTOM RIGHT TABS (Red Text, Solid Blue Selected Background) ---
RightTabBtns  := []
RightTabCtrls := [[], [], []]
for idx, lbl in ["5. Destroyer", "6. Bad Dog!", "7. Goose"] {
    btn := MyGui.Add("Text", "x780 y" (48 + (idx - 1) * 44) " w106 h38 Center +0x200 +Border Background27272A cEF4444", lbl)
    btn.SetFont("s8 Bold", "Segoe UI")
    btn.OnEvent("Click", ((i, *) => SelectRightTab(i)).Bind(idx))
    RightTabBtns.Push(btn)
}

; --- Dark Container Panels for Left & Right Content ---
MyGui.Add("Text", "x124 y46 w318 h408 Background27272A Disabled")
MyGui.Add("Text", "x454 y46 w320 h408 Background27272A Disabled")

AddL(t, ctrlType, opts, text?) {
    global MyGui, LeftTabCtrls
    c := IsSet(text) ? MyGui.Add(ctrlType, opts, text) : MyGui.Add(ctrlType, opts)
    LeftTabCtrls[t].Push(c)
    return c
}

AddLBlueBtn(t, opts, label, callback, stayBlue := false) {
    global MyGui, LeftTabCtrls
    btn := MyGui.Add("Text", opts " Center +Border +0x200 Background3F3F46 cFFFFFF", label)
    btn.OnEvent("Click", (*) => (
        FlashTab4Blue(btn, stayBlue),
        callback()
    ))
    LeftTabCtrls[t].Push(btn)
    return btn
}

FlashTab4Blue(btn, stayBlue) {
    btn.Opt("Background2563EB cFFFFFF")
    btn.Redraw()
    if (!stayBlue)
        SetTimer(() => ResetTab4BtnColor(btn), -600)
}

ResetTab4BtnColor(btn) {
    global BtnToggleStick, StickActive
    if (btn == BtnToggleStick && StickActive)
        return
    btn.Opt("Background3F3F46 cFFFFFF")
    btn.Redraw()
}

AddR(t, ctrlType, opts, text?) {
    global MyGui, RightTabCtrls
    c := IsSet(text) ? MyGui.Add(ctrlType, opts, text) : MyGui.Add(ctrlType, opts)
    RightTabCtrls[t].Push(c)
    return c
}
; ==============================================================================
; LEFT TAB 1: CHAOS & PRANKS + WINDOWS 11 SCREENS
; ==============================================================================
MyGui.SetFont("s8 Bold c38BDF8", "Segoe UI")
AddL(1, "GroupBox", "x132 y52 w148 h132", "Screen Chaos")
MyGui.SetFont("s8 Norm cE4E4E7", "Segoe UI")
ChkScreenCrack   := AddL(1, "Checkbox", "x140 y72 w134", "Screen Crack")
ChkDvdBounce     := AddL(1, "Checkbox", "x140 y96 w134", "DVD Bounce Win")
ChkScreenFlicker := AddL(1, "Checkbox", "x140 y120 w134", "Monitor Flicker")
ChkCurtainFlip   := AddL(1, "Checkbox", "x140 y144 w134", "Curtain / Flip")

MyGui.SetFont("s8 Bold cA78BFA", "Segoe UI")
AddL(1, "GroupBox", "x286 y52 w148 h132", "Mouse Pranks")
MyGui.SetFont("s8 Norm cE4E4E7", "Segoe UI")
ChkGravityMouse  := AddL(1, "Checkbox", "x294 y72 w134", "Gravity Cursor")
ChkMagneticStart := AddL(1, "Checkbox", "x294 y96 w134", "Magnetic Start")
ChkCursorTrail   := AddL(1, "Checkbox", "x294 y120 w134", "Cursor Trail (🖱️)")
ChkRandomClicks  := AddL(1, "Checkbox", "x294 y144 w134", "Random Clicks")

MyGui.SetFont("s8 Bold c34D399", "Segoe UI")
AddL(1, "GroupBox", "x132 y190 w148 h132", "Keyboard Pranks")
MyGui.SetFont("s8 Norm cE4E4E7", "Segoe UI")
ChkAutoGaslight  := AddL(1, "Checkbox", "x140 y210 w134", "Auto-Gaslighter")
ChkStickyCaps    := AddL(1, "Checkbox", "x140 y234 w134", "Sticky CapsLock")
ChkPhantomBS     := AddL(1, "Checkbox", "x140 y258 w134", "Phantom BS (8th)")
ChkTypewriter    := AddL(1, "Checkbox", "x140 y282 w134", "Typewriter Bell")

MyGui.SetFont("s8 Bold cFBBF24", "Segoe UI")
AddL(1, "GroupBox", "x286 y190 w148 h132", "System Pranks")
MyGui.SetFont("s8 Norm cE4E4E7", "Segoe UI")
ChkShrinkWin     := AddL(1, "Checkbox", "x294 y210 w134", "Shrinking Win")
ChkVolRoller     := AddL(1, "Checkbox", "x294 y234 w134", "Vol Rollercoaster")
BtnNotepadGhost  := AddL(1, "Button", "x294 y260 w132 h24", "👻 Ghost Notepad")
BtnEjectTray     := AddL(1, "Button", "x294 y288 w132 h24", "💿 Eject Tray")

MyGui.SetFont("s8 Bold cF43F5E", "Segoe UI")
AddL(1, "GroupBox", "x132 y328 w302 h116", "Windows 11 Fake Full-Screen Overlays")
MyGui.SetFont("s8 Norm cE4E4E7", "Segoe UI")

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

; ==============================================================================
; LEFT TAB 2: YOU ARE AN IDIOT! (RAUS.DE / CRASHME)
; ==============================================================================
MyGui.SetFont("s9 Bold cFBBF24", "Segoe UI")
AddL(2, "GroupBox", "x132 y52 w302 h200", "Bouncing Flashing Popups")
MyGui.SetFont("s8 Norm cE4E4E7", "Segoe UI")

ChkIdiotAudio := AddL(2, "Checkbox", "x142 y78 w282 Checked", "Play Classic Jingle + TTS Voice")

AddL(2, "Text", "x142 y110 w68", "Custom Text:")
EdtIdiotText := AddL(2, "Edit", "x214 y107 w210 Background27272A cFFFFFF", "you are an idiot")

BtnIdiot1   := AddL(2, "Button", "x142 y144 w282 h30", "☺ Launch 1 Bouncing Popup")
BtnIdiot4   := AddL(2, "Button", "x142 y180 w138 h30", "☺☺☺ Swarm (4x)")
BtnIdiotAdd := AddL(2, "Button", "x286 y180 w138 h30", "➕ Add +1 More")

BtnIdiot1.OnEvent("Click",   (*) => SendCmd(RetroCmdFile, "IdiotStart", "1|" ChkIdiotAudio.Value "|" EdtIdiotText.Value))
BtnIdiot4.OnEvent("Click",   (*) => SendCmd(RetroCmdFile, "IdiotStart", "4|" ChkIdiotAudio.Value "|" EdtIdiotText.Value))
BtnIdiotAdd.OnEvent("Click", (*) => SendCmd(RetroCmdFile, "IdiotSpawn", "1|" ChkIdiotAudio.Value "|" EdtIdiotText.Value))

MyGui.SetFont("s8 cA1A1AA", "Segoe UI")
AddL(2, "Text", "x142 y220 w282", "Closing any popup spawns 2 more (capped at 12).")

; ==============================================================================
; LEFT TAB 3: NEKO CAT (90s DESKTOP CURSOR CHASER)
; ==============================================================================
MyGui.SetFont("s9 Bold c38BDF8", "Segoe UI")
AddL(3, "GroupBox", "x132 y52 w302 h190", "Neko Cat — Cursor Chaser")
MyGui.SetFont("s9 Bold", "Segoe UI")

BtnToggleNeko := AddL(3, "Button", "x142 y80 w282 h44", "🔴 NEKO CAT OFF (Release!)")
BtnToggleNeko.OnEvent("Click", ToggleNekoPower)

MyGui.SetFont("s8 Norm cE4E4E7", "Segoe UI")
ChkNekoPounce := AddL(3, "Checkbox", "x142 y136 w282 Checked", "Knock Mouse Away When Caught!")
ChkNekoPounce.OnEvent("Click", (*) => SendCmd(RetroCmdFile, "NekoPounce", ChkNekoPounce.Value))

BtnNekoMeow := AddL(3, "Button", "x142 y168 w282 h36", "🐱 Loud Meow + Sprint to Cursor")
BtnNekoMeow.OnEvent("Click", (*) => SendCmd(RetroCmdFile, "NekoSprint", "1"))

; ==============================================================================
; LEFT TAB 4: STICKMAN SQUAD & FAKE SECURITY ALERTS (BLUE CLICK BUTTONS)
; ==============================================================================
MyGui.SetFont("s9 Bold c38BDF8", "Segoe UI")
AddL(4, "GroupBox", "x132 y52 w302 h195", "Stickman Scambait Cursor Defense")
MyGui.SetFont("s9 Bold", "Segoe UI")

BtnToggleStick := AddLBlueBtn(4, "x142 y74 w282 h34", "🔴 STICKMEN OFF (Show & Swarm)", ToggleStickPower, true)

MyGui.SetFont("s8 Norm cE4E4E7", "Segoe UI")
AddLBlueBtn(4, "x142 y114 w138 h26", "➕ Add Fighter", (*) => (StickCount := Min(15, StickCount + 1), SendStickBridge("ADD_FIGHTER")))
AddLBlueBtn(4, "x286 y114 w138 h26", "↺ Reset Squad (4)", (*) => (StickCount := 4, SendStickBridge("RESET_FIGHTERS")))

AddLBlueBtn(4, "x142 y146 w138 h28", "⚔️ Swarm Attack!", (*) => (SetStickState(true), SendStickBridge("SWARM")))
AddLBlueBtn(4, "x286 y146 w138 h28", "🗑️ Throw Icons", (*) => (SetStickState(true), SendStickBridge("THROW_ICONS")))

AddLBlueBtn(4, "x142 y180 w90 h26", "+ Scaffold", (*) => SendStickBridge("ADD_SCAFFOLD"))
AddLBlueBtn(4, "x238 y180 w90 h26", "+ Ladder", (*) => SendStickBridge("ADD_PLAT_LADDER"))
AddLBlueBtn(4, "x334 y180 w90 h26", "🧹 Clean", (*) => SendStickBridge("CLEAN"))

ChkStickAI  := AddL(4, "Checkbox", "x142 y216 w95 Checked", "Relentless AI")
ChkStickKb  := AddL(4, "Checkbox", "x240 y216 w95 Checked", "Knockback")
ChkStickSfx := AddL(4, "Checkbox", "x340 y216 w85 Checked", "8-Bit SFX")
for c in [ChkStickAI, ChkStickKb, ChkStickSfx]
    c.OnEvent("Click", (*) => SendStickBridge("SYNC"))

MyGui.SetFont("s9 Bold cF43F5E", "Segoe UI")
AddL(4, "GroupBox", "x132 y254 w302 h190", "Fake Virus Scan, Ransomware & Errors")
MyGui.SetFont("s8 Norm cE4E4E7", "Segoe UI")

AddLBlueBtn(4, "x142 y278 w282 h34", "🛡️ Fake Windows Defender Virus Scan", (*) => SendFakeSecBridge("DEFENDER"))
AddLBlueBtn(4, "x142 y318 w282 h34", "🔒 Scambait Ransomware Lock Screen", (*) => SendFakeSecBridge("RANSOM"))
AddLBlueBtn(4, "x142 y358 w282 h34", "⚠️ Dodging & Multiplying Error Swarm", (*) => SendFakeSecBridge("ERROR_SWARM"))
AddLBlueBtn(4, "x142 y398 w282 h34", "🧹 Clear All Fake Security Alerts", (*) => SendFakeSecBridge("STOP_ALL"))
; ==============================================================================
; RIGHT TAB 1 (TAB 5): DESKTOP DESTROYER
; ==============================================================================
MyGui.SetFont("s9 Bold c34D399", "Segoe UI")
AddR(1, "GroupBox", "x462 y52 w304 h220", "Classic 90s Desktop Wrecking Toys")
MyGui.SetFont("s9 Norm cE4E4E7", "Segoe UI")

BtnTermites := AddR(1, "Button", "x474 y82 w280 h36", "🐜 Unleash Screen Termites")
BtnHammer   := AddR(1, "Button", "x474 y124 w280 h36", "🔨 Smash Screen (Cracks)")
BtnFlame    := AddR(1, "Button", "x474 y166 w280 h36", "🔥 Flamethrower Scorch")
BtnChainsaw := AddR(1, "Button", "x474 y208 w280 h36", "🪚 Chainsaw Slash")

BtnTermites.OnEvent("Click", (*) => SendCmd(RetroCmdFile, "Destroy", "termites"))
BtnHammer.OnEvent("Click",   (*) => SendCmd(RetroCmdFile, "Destroy", "hammer"))
BtnFlame.OnEvent("Click",    (*) => SendCmd(RetroCmdFile, "Destroy", "flame"))
BtnChainsaw.OnEvent("Click", (*) => SendCmd(RetroCmdFile, "Destroy", "chainsaw"))

; ==============================================================================
; RIGHT TAB 2 (TAB 6): BAD DOG!
; ==============================================================================
MyGui.SetFont("s8 Bold cA78BFA", "Segoe UI")
AddR(2, "GroupBox", "x462 y50 w304 h54", "Owner Discipline")
MyGui.SetFont("s8 Norm cE4E4E7", "Segoe UI")
DdlDiscipline := AddR(2, "DropDownList", "x472 y70 w130 Choose2 Background27272A cFFFFFF", ["Lenient", "Moderate", "Strict"])
BtnYellNow    := AddR(2, "Button", "x610 y68 w146 h26", "🗣️ Yell 'BAD DOG!'")

DdlDiscipline.OnEvent("Change", (*) => SendCmd(BadDogCmdFile, "Discipline", DdlDiscipline.Text))
BtnYellNow.OnEvent("Click",     (*) => SendCmd(BadDogCmdFile, "Action", "yell"))

MyGui.SetFont("s8 Bold cFBBF24", "Segoe UI")
AddR(2, "GroupBox", "x462 y108 w304 h58", "Bad Dog Master Control")
MyGui.SetFont("s9 Bold", "Segoe UI")
BtnToggleDog := AddR(2, "Button", "x472 y126 w284 h32", "🔴 BAD DOG OFF (Release!)")
BtnToggleDog.OnEvent("Click", ToggleDogPower)

MyGui.SetFont("s8 Bold c38BDF8", "Segoe UI")
AddR(2, "GroupBox", "x462 y170 w304 h218", "Force Immediate Chaos")
MyGui.SetFont("s8 Norm cE4E4E7", "Segoe UI")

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
; ==============================================================================
; RIGHT TAB 3 (TAB 7): DESKTOP GOOSE
; ==============================================================================
MyGui.SetFont("s8 Bold cFBBF24", "Segoe UI")
AddR(3, "GroupBox", "x462 y50 w304 h52", "Goose Master Control")
MyGui.SetFont("s9 Bold", "Segoe UI")
BtnToggleGoose := AddR(3, "Button", "x472 y68 w284 h28", "🔴 GOOSE OFF (Unleash!)")
BtnToggleGoose.OnEvent("Click", ToggleGoosePower)

MyGui.SetFont("s8 Bold cA78BFA", "Segoe UI")
AddR(3, "GroupBox", "x462 y106 w304 h226", "Goose Speech List (Double-Click)")
MyGui.SetFont("s8 Norm cE4E4E7", "Segoe UI")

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
BtnSayNow   := AddR(3, "Button", "x660 y292 w96 h26 Default", "💬 Say Now")
BtnAddOnly.OnEvent("Click", AddPhraseToList)
BtnSayNow.OnEvent("Click", SendTypedPhrase)

MyGui.SetFont("s8 Bold c38BDF8", "Segoe UI")
AddR(3, "GroupBox", "x462 y336 w304 h106", "Goose Chaos & Cleanup")
MyGui.SetFont("s8 Norm cE4E4E7", "Segoe UI")

BtnStealCursor := AddR(3, "Button", "x472 y354 w90 h28", "🖱️ Steal")
BtnDragNote    := AddR(3, "Button", "x568 y354 w90 h28", "📝 Note")
BtnCharge      := AddR(3, "Button", "x664 y354 w92 h28", "💨 Chase")
BtnClearGoose  := AddR(3, "Button", "x472 y390 w284 h38", "🧹 Clear Footprints & Notes")

BtnStealCursor.OnEvent("Click", (*) => TriggerGoose("steal"))
BtnDragNote.OnEvent("Click",    (*) => TriggerGoose("note"))
BtnCharge.OnEvent("Click",      (*) => TriggerGoose("chase"))
BtnClearGoose.OnEvent("Click",  (*) => SendGooseCmd("ClearAll", "1"))

; ==============================================================================
; GLOBAL EMERGENCY STOP & CLEAR BUTTON
; ==============================================================================
MyGui.SetFont("s10 Bold", "Segoe UI")
BtnKillAll := MyGui.Add("Button", "x12 y464 w874 h38", "🛑 STOP & CLEAR ALL PRANKS, STICKMEN, ALERTS, CAT, DOG & GOOSE")
BtnKillAll.OnEvent("Click", KillEverything)

StatusBar := MyGui.Add("StatusBar", , "Ready. Connected to " ConfigDir)
MyGui.OnEvent("Close", (*) => ExitApp())

; --- Left Tab 1 Event Wiring ---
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

LoadPhrasesFromFile()
SelectLeftTab(1)
SelectRightTab(1)
MyGui.Show("w898 h532")
SyncPrankState()

CheckVirtualBoxStatus()
SetTimer(CheckVirtualBoxStatus, 3000)

; ==============================================================================
; CUSTOM TAB SWITCHERS (RED TEXT WHEN INACTIVE, SOLID BLUE WHEN SELECTED)
; ==============================================================================
SelectLeftTab(idx) {
    global LeftTabBtns, LeftTabCtrls
    for i, btn in LeftTabBtns {
        isSel := (i = idx)
        btn.Opt(isSel ? "Background2563EB cFFFFFF" : "Background27272A cEF4444")
        btn.Redraw()
        for c in LeftTabCtrls[i]
            c.Visible := isSel
    }
}

SelectRightTab(idx) {
    global RightTabBtns, RightTabCtrls
    for i, btn in RightTabBtns {
        isSel := (i = idx)
        btn.Opt(isSel ? "Background2563EB cFFFFFF" : "Background27272A cEF4444")
        btn.Redraw()
        for c in RightTabCtrls[i]
            c.Visible := isSel
    }
}

; ==============================================================================
; VIRTUALBOX, INI SYNC & CORE COMMAND FUNCTIONS
; ==============================================================================
CheckVirtualBoxStatus(*) {
    global BtnFocusVBox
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
    global PrankFile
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
    global PrankFile, StatusBar
    try {
        IniWrite(actionName, PrankFile, "Chaos", "Action")
        IniWrite(A_TickCount, PrankFile, "Chaos", "CmdID")
        StatusBar.SetText("Triggered: " actionName " (" FormatTime(, "HH:mm:ss") ")")
    }
}

ToggleNekoPower(*) {
    global NekoActive, BtnToggleNeko, RetroCmdFile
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
    global DogRunning, BtnToggleDog, BadDogCmdFile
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
    global DogRunning, BtnToggleDog, BadDogCmdFile
    if (!DogRunning) {
        DogRunning := true
        BtnToggleDog.Text := "🟢 BAD DOG IS LOOSE! (Click to Recall)"
    }
    SendCmd(BadDogCmdFile, "Action", ActionName)
}

ToggleStickPower(*) {
    global StickActive
    SetStickState(!StickActive)
    SendStickBridge(StickActive ? "SWARM" : "SYNC")
}

SetStickState(state) {
    global StickActive, BtnToggleStick
    StickActive := state
    BtnToggleStick.Text := StickActive ? "🟢 STICKMEN ACTIVE! (Click to Hide)" : "🔴 STICKMEN OFF (Show & Swarm)"
    BtnToggleStick.Opt(StickActive ? "Background2563EB cFFFFFF" : "Background3F3F46 cFFFFFF")
    BtnToggleStick.Redraw()
}

SendStickBridge(action) {
    global StickCmdFile, StickActive, StickCount, ChkStickAI, ChkStickKb, ChkStickSfx, StatusBar
    payload := "ACT=" (StickActive ? "1" : "0")
             . "|CNT=" StickCount
             . "|AI=" ChkStickAI.Value
             . "|SFX=" ChkStickSfx.Value
             . "|KB=" ChkStickKb.Value
             . "|CMD=" action
             . "|TS=" A_TickCount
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
    global FakeSecCmdFile, StatusBar
    try {
        tmp := FakeSecCmdFile ".tmp"
        if FileExist(tmp)
            FileDelete(tmp)
        FileAppend(cmd, tmp, "UTF-8")
        FileMove(tmp, FakeSecCmdFile, true)
        StatusBar.SetText("Fake Security: " cmd " (" FormatTime(, "HH:mm:ss") ")")
    }
}

KillEverything(*) {
    global NekoActive, DogRunning, GooseActive
    global BtnToggleNeko, BtnToggleDog, BtnToggleGoose
    global RetroCmdFile, BadDogCmdFile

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
}

SendCmd(TargetFile, Action, Val) {
    global StatusBar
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
    global ConfigDir, PrankFile, RetroCmdFile, BadDogCmdFile, GooseCmdFile, PhrasesFile, StickCmdFile, FakeSecCmdFile, EdtPath
    Sel := DirSelect("*" ConfigDir, 3, "Select C:\VMControl\Config Folder")
    if (Sel != "") {
        ConfigDir      := Sel
        PrankFile      := ConfigDir "\pranks_state.ini"
        RetroCmdFile   := ConfigDir "\retro_cmd.txt"
        BadDogCmdFile  := ConfigDir "\baddog_cmd.txt"
        GooseCmdFile   := ConfigDir "\goose_cmd.txt"
        PhrasesFile    := ConfigDir "\goose_phrases.txt"
        StickCmdFile   := ConfigDir "\stickman_cmd.txt"
        FakeSecCmdFile := ConfigDir "\fakesec_cmd.txt"
        EdtPath.Value  := ConfigDir
        LoadPhrasesFromFile()
        SyncPrankState()
    }
}

; ==============================================================================
; GOOSE PHRASE LIST & CONTROL FUNCTIONS
; ==============================================================================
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
    global PhrasesFile, LbPhrases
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
    global PhrasesFile, LbPhrases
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
    global LbPhrases, StatusBar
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
    global EdtNewPhrase, LbPhrases, StatusBar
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
    global LbPhrases, StatusBar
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
    global LbPhrases, ChkGooseTts, GooseActive, BtnToggleGoose, StatusBar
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
    global EdtNewPhrase, ChkGooseTts, GooseActive, BtnToggleGoose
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
    global GooseActive, BtnToggleGoose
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
    global GooseActive, BtnToggleGoose
    if (!GooseActive) {
        GooseActive := true
        BtnToggleGoose.Text := "🟢 GOOSE IS LOOSE! (Click to Recall)"
    }
    SendGooseCmd("Action", ActionName)
}

SendGooseCmd(Action, Val) {
    global GooseCmdFile
    SendCmd(GooseCmdFile, Action, Val)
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
    spoken := Result.PhraseInfo().GetText()
    if (spoken = "Show" || spoken = "Attack") {
        SetStickState(true), SendStickBridge("SWARM")
    } else if (spoken = "Hide") {
        SetStickState(false), SendStickBridge("SYNC")
    } else if (spoken = "Icons") {
        SetStickState(true), SendStickBridge("THROW_ICONS")
    } else if (spoken = "Virus") {
        SendFakeSecBridge("DEFENDER")
    } else if (spoken = "Ransom") {
        SendFakeSecBridge("RANSOM")
    }
}
