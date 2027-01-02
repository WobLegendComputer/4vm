#Requires AutoHotkey v2.0
#SingleInstance Force
#NoTrayIcon
Persistent()

; ==============================================================================
; PART 1 / 20: ADMIN ELEVATION, SHARED FOLDER LOCK (Z:\Config) & FILE GLOBALS
; ==============================================================================
if !A_IsAdmin {
    try Run('*RunAs "' A_AhkPath '" "' A_ScriptFullPath '"')
    ExitApp()
}

CoordMode("Mouse", "Screen")

; --- Initialize #HotIf State Globals FIRST ---
global HostKillAuthorized := false
global IsInputLocked := false
global ActiveScreenMode := ""
global dlBlocked := false, devBlocked := false
global MasterActive := 1, ProtectCopyCut := 1, ProtectRename := 1, ProtectDelete := 1, ProtectRecycleBin := 1
global AskPinOnProtect := 1, AdminPin := "1234", UnlockDurationSec := 60, LastRelockID := "", LastClassicState := -1, TempUnlockedUntil := 0, PinPromptOpen := false
global AdminPin := "1234", UnlockDurationSec := 60, LastRelockID := "", LastClassicState := -1, TempUnlockedUntil := 0, PinPromptOpen := false
global CmdActive := 1, OnlyAfterTree := 1, CmdMode := 1, ReplyText := "echo [SECURITY]: 0 Viruses Found!", TreeTriggered := false, TypedBuffer := "", LiveIndex := 0, LastCmdTrollID := "", IsInjecting := false
global AutoGaslightOn := false, StickyCapsOn := false, PhantomBSOn := false, TypewriterOn := false
global ScramActive := 0, ScramLetters := 1, ScramNumbers := 1, ScramPunct := 0, ScramSpace := 0, ScramChance := 100, ScramDouble := 0, ScramBeep := 0, ActivePool := [], LastScramMod := ""

; --- Silently Ensure Z:\Config Exists in Admin Session ---
global SharedDir := "Z:\Config"

if !DirExist(SharedDir) {
    try RegWrite(1, "REG_DWORD", "HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\System", "EnableLinkedConnections")
    Loop 20 {
        if DirExist(SharedDir)
            break
        if DirExist("\\VBOXSVR\VMControl") {
            try RunWait('net use Z: "\\VBOXSVR\VMControl"', , "Hide")
        } else if DirExist("\\VBOXSVR\Config") {
            SharedDir := "\\VBOXSVR\Config"
            break
        }
        Sleep(500)
    }
}

if FileExist(SharedDir "\watchdog.exe") && !ProcessExist("watchdog.exe") {
    try Run('"' SharedDir '\watchdog.exe"')
}


if !DirExist(SharedDir) {
    MsgBox("FOUT: Z:\Config niet gevonden in de VM!`n`nControleer in VirtualBox: Apparaten -> Gedeelde mappen -> Automatisch aankoppelen op Z:", "Verbinding mislukt", "Icon!")
    ExitApp()
}

global MediaDir := SharedDir "\Media"

; --- All Bridge & INI Files ---
global ConfigFile      := SharedDir "\settings.ini"
global ClipIniFile     := SharedDir "\clipboard_state.ini"
global ClipLogFile     := SharedDir "\vm_clipboard_live.txt"
global CmdIniFile      := SharedDir "\cmd_troll.ini"
global CmdLogFile      := SharedDir "\cmd_typed_log.txt"
global StateFile       := SharedDir "\ipp_state.ini"
global PrankFile       := SharedDir "\pranks_state.ini"
global ScrambleFile    := SharedDir "\scrambler_state.ini"
global BridgeFile      := SharedDir "\overlay_data.txt"
global TrollFile       := SharedDir "\troll_pack.ini"
global ChatLogFile     := SharedDir "\live_chat.txt"
global ChatCmdFile     := SharedDir "\chat_cmd.ini"
global CommandFile     := SharedDir "\cmd.txt"
global AudioPosFile    := SharedDir "\audiopos.txt"
global TtsTextFile     := SharedDir "\tts.txt"
global UrlFile         := SharedDir "\url.txt"
global TargetVideo     := SharedDir "\video.mp4"
global DrawDataFile    := SharedDir "\draw_data.txt"
global SnapCmdFile     := SharedDir "\snap_cmd.txt"
global SnapImgFile     := SharedDir "\vm_screen.bmp"
global SharedBgFile    := SharedDir "\shared_bg.img"
global ScambaitIniFile := SharedDir "\scambait_state.ini"
global GiftCardLogFile := SharedDir "\giftcard_log.txt"
global HoneypotLogFile := SharedDir "\honeypot_log.txt"


; ==============================================================================
; PART 2 / 20: MODULE STATE GLOBALS, MASTER TIMERS & EXIT CLEANUP
; ==============================================================================
global WallpaperToggle := false
global NetLagActive := false, NetLagMs := 500, DropClicksOn := false, LastScambaitCmdID := ""

global DriveZAlertOn := 1, DriveZMode := 1, DriveZTitle := "z:\", DriveZMsg := "Windows can't find 'z:\'. Check the spelling and try again."
global LockOverlay   := Gui("-Caption +AlwaysOnTop +ToolWindow -DPIScale")
LockOverlay.BackColor := "000000"
WinSetTransparent(1, LockOverlay)

global AppsActive := 0, AppsList := "", SitesActive := 0, SitesList := "", LastSitesApplied := "INIT"
global ClipActive := 0, OnlyNotepad := 0, ClipMode := 1, ReplaceText := "Copying text is disabled!", LastClipCmdID := "", IgnoreClip := false
global LastMediaCmdID := -1, Overlays := Map(), MediaTickCount := 0
global MarkerActive := 0, OnlyOnMove := 0, MarkerStyle := 1, MarkerSize := 56, MarkerGui := "", LastX := -1, LastY := -1, LastMoveTick := 0, ClickFlash := 0, LastMarkerSig := ""
global IsAudioPlaying := false, VoiceObj := ComObject("SAPI.SpVoice")
global VmAudioGui := Gui("-Caption +ToolWindow")
global VmAudioCtrl := VmAudioGui.Add("ActiveX", "w1 h1", "WMPlayer.OCX")
global VmAudioPlayer := VmAudioCtrl.Value
VmAudioPlayer.uiMode := "none"
VmAudioPlayer.settings.autoStart := true
VmAudioGui.Show("x-100 y-100 w1 h1 NoActivate")
VmAudioGui.Hide()
global TextOverlayGui := "", TextOverlayTxt := "", LastTextOvlSig := "", TextOverlayFlashOn := false

; --- Upgraded Pranks & Chaos + Realistic Win11 Screens Globals ---
global ScreenCrackOn := false, DvdBounceOn := false, ScreenFlickerOn := false, CurtainFlipOn := false
global GravityMouseOn := false, MagneticStartOn := false, CursorTrailOn := false, RandomClicksOn := false
global ShrinkWinOn := false, VolRollerOn := false
global Win11UpdateOn := false, Win11BSODOn := false
global LastCmdID := "", LastStopCode := "CRITICAL_PROCESS_DIED"
global CrackGui := "", FlickerGui := "", CurtainGui := "", CurtainH := 0
global FullScreenGui := "", TxtFullMain := "", SpinnerPic := ""
global UpdatePct := 14, BsodPct := 0, SpinAngle := 0
global DvdDX := 6, DvdDY := 5
global TrailGuis := Array(), LastTrailX := -1, LastTrailY := -1
global KeyStrokeCount := 0, VolStep := 10, VolDir := 1

global DodgeOn := false, FakeBarOn := false, SoundsOn := false, LastTrollCmdID := "", BarGui := "", BarCtrl := "", BarTxt := "", BarPct := 12
global LastChatCmdID := "", LastChatContent := "", IsChatDarkMode := true

; --- Force Unlock Mouse & Reset Leftover Locks on Startup ---
BlockInput("Off")
BlockInput("MouseMoveOff")
try IniWrite("0", ConfigFile, "InputLock", "Active")
try IniWrite("0", ScambaitIniFile, "Lag", "Active")
try IniWrite("0", PrankFile, "Chaos", "GravityMouse")
try IniWrite("0", PrankFile, "Chaos", "MagneticStart")


; --- Master Timers & Exit Cleanup ---
SetTimer(CheckForWallpaperUpdate, 40)
SetTimer(GuardDriveZ, 400)
SetTimer(PollSettingsIni, 400)
SetTimer(PollClipConfig, 250)
SetTimer(PollCmdConfig, 250)
SetTimer(CheckMediaState, 120)
SetTimer(AnimateMediaOverlays, 16)
SetTimer(TrackCursorLoop, 16)
SetTimer(CheckUnifiedCmdTxt, 150)
SetTimer(CheckRemoteAudioAndTts, 120)
SetTimer(CheckTextOverlayFile, 250)
try IniWrite("0", ConfigFile, "InputLock", "Active")
try IniWrite("0", ScambaitIniFile, "Lag", "Active")

; --- Upgraded Prank & Chaos Timers ---
SetTimer(PollPrankIni, 250)
SetTimer(FastLoop20ms, 20)
SetTimer(FlickerAndCurtainLoop, 250)
SetTimer(RandomClicksLoop, 3500)
SetTimer(StickyCapsLoop, 1400)
SetTimer(ShrinkWindowLoop, 1800)
SetTimer(VolumeRollerLoop, 600)

SetTimer(PollScramblerState, 300)
SetTimer(PollTrollPack, 250)
SetTimer(WindowDodgeLoop, 80)
SetTimer(UpdateFakeProgress, 600)
SetTimer(PlayRandomWinSound, 5000)
SetTimer(PollHostChatBridge, 300)
SetTimer(CheckDrawCommands, 50)
SetTimer(CheckBrowserCommands, 500)
SetTimer(WatchForFakeErrors, 250)
SetTimer(PollScambaitIni, 300)
SetTimer(WatchHoneypotFiles, 400)

; --- Menu Setting & Window Grey-Out Globals & Hook ---
global DisableClose := 0, DisableMax := 0, DisableMin := 0, DisableSysMenu := 0
global DisableAppRightClick := 0, HideDesktopIcons := 0, HideTaskbar := 0, TargetExe := ""
global GreyView := 0, GreySort := 0, GreyRefresh := 0, GreyNew := 0, GreyExpBg := 0
global GreyNewBg := 0, GreyDisplay := 0, GreyPersonal := 0, GreyTerminal := 0, GreyMoreOpts := 0

global MenuHookProc := CallbackCreate(OnMenuPopupStart, "Fast", 7)
global hMenuHook := DllCall("SetWinEventHook", "UInt", 0x0006, "UInt", 0x0006,
    "Ptr", 0, "Ptr", MenuHookProc, "UInt", 0, "UInt", 0, "UInt", 0x0000, "Ptr")

SetTimer(EnforceMenuAndWindowRules, 500)
; --- Kilroy Peeking Overlay Globals & Timers ---
global KilroyImgPath  := SharedDir "\kilroy.png"
global KilroyIniFile  := SharedDir "\kilroy_settings.ini"
global KilroySayFile  := SharedDir "\kilroy_say.txt"
global KilroyFlagFile := SharedDir "\kilroy_trigger.txt"
global KilroyOffFile  := SharedDir "\kilroy_off.txt"

global pKilroyBitmap := 0, kilroyOrigW := 200, kilroyOrigH := 150
global kilroyTargetPeek := Integer(IniRead(KilroyIniFile, "Settings", "PeekHeight", 85))
global kilroyImgW := Integer(IniRead(KilroyIniFile, "Settings", "ImgWidth", 200))
global kilroyHandCut := Integer(IniRead(KilroyIniFile, "Settings", "HandCut", 55))
global kilroyImgH := 150, kilroyPeekOffset := 0, kilroyLastHwnd := 0
global kilroyBubbleActive := false, kilroyBubbleW := 240, kilroyBubbleH := 80

global KilroyHeadGui   := Gui("-Caption +E0x80000 +LastFound +ToolWindow +E0x20")
global KilroyHandGui   := Gui("-Caption +E0x80000 +LastFound +ToolWindow +AlwaysOnTop +E0x20")
global KilroyBubbleGui := Gui("-Caption +E0x80000 +LastFound +ToolWindow +AlwaysOnTop +E0x20")

if FileExist(KilroyImgPath) {
    pKilroyBitmap := Kilroy_CreateBitmapFromFile(KilroyImgPath)
    kilroyOrigW   := Kilroy_GetImageWidth(pKilroyBitmap)
    kilroyOrigH   := Kilroy_GetImageHeight(pKilroyBitmap)
    if (kilroyOrigW > 0 && kilroyOrigH > 0) {
        kilroyImgH := Round(kilroyOrigH * (kilroyImgW / kilroyOrigW))
        KilroyHeadGui.Show("NA")
        KilroyHandGui.Show("NA")
        RebuildKilroyLayers()
        KilroyHeadGui.Hide()
        KilroyHandGui.Hide()
    }
}

SetTimer(UpdateVMKilroy, 15)
SetTimer(SyncKilroyFromHost, 250)

; --- Idiot Popups, Neko Cat, Desktop Destroyer, Bad Dog & Goose Globals ---
global IdiotCmdFile  := SharedDir "\idiot_cmd.txt"
global RetroCmdFile  := SharedDir "\retro_cmd.txt"
global BadDogCmdFile := SharedDir "\baddog_cmd.txt"
global GooseCmdFile  := SharedDir "\goose_cmd.txt"

global WindowsList := [], MaxWindows := 12, FlashState := false
global AudioOn := true, JingleStep := 0, IdiotText := "you are an idiot"

global NekoActive := false, NekoPounce := true, NekoX := 100, NekoY := 100
global LastMX := 0, LastMY := 0, IdleTicks := 0, NekoStep := 0

global NekoGui := Gui("+AlwaysOnTop +ToolWindow -Caption +E0x20")
NekoGui.BackColor := "F97316"
NekoGui.MarginX := 0, NekoGui.MarginY := 0
NekoGui.SetFont("s26", "Segoe UI Emoji")
global NekoLbl := NekoGui.Add("Text", "w56 h56 Center BackgroundTrans", "🐱")
NekoGui.Show("x-2000 y-2000 w56 h56 NoActivate")
DllCall("SetWindowRgn", "Ptr", NekoGui.Hwnd, "Ptr", DllCall("CreateRoundRectRgn", "Int", 0, "Int", 0, "Int", 56, "Int", 56, "Int", 28, "Int", 28, "Ptr"), "Int", 1)
NekoGui.Hide()

global DestroyGuis := [], TermiteList := []

global DogActive := false, Discipline := "Moderate"
global DogX := A_ScreenWidth // 2, DogY := A_ScreenHeight // 2
global DogTargetX := Random(100, A_ScreenWidth - 150), DogTargetY := Random(100, A_ScreenHeight - 150)
global DogStepTick := 0, DogBusyTimer := 0, PoopTrackSteps := 0
global PoopSpots := [], PropGuis := [], BarkGui := ""

global DogGui := Gui("+AlwaysOnTop +ToolWindow -Caption +E0x20")
DogGui.BackColor := "D97706"
DogGui.MarginX := 0, DogGui.MarginY := 0
DogGui.SetFont("s30", "Segoe UI Emoji")
DogGui.Add("Text", "w64 h64 Center BackgroundTrans", "🐕")
DogGui.Show("x-2000 y-2000 w64 h64 NoActivate")
DllCall("SetWindowRgn", "Ptr", DogGui.Hwnd, "Ptr", DllCall("CreateRoundRectRgn", "Int", 0, "Int", 0, "Int", 64, "Int", 64, "Int", 32, "Int", 32, "Ptr"), "Int", 1)
DogGui.Hide()

global GooseActive := false, GooseMode := "wander"
global GooseX := 60, GooseY := A_ScreenHeight // 2
global GooseTargetX := Random(150, A_ScreenWidth - 150), GooseTargetY := Random(150, A_ScreenHeight - 150)
global DragTicks := 0, GooseTick := 0, Footprints := [], NoteGuis := []
global HonkGui := "", HonkW := 240, HonkH := 34

global GooseGui := Gui("+AlwaysOnTop +ToolWindow -Caption +E0x20")
GooseGui.BackColor := "F8FAFC"
GooseGui.MarginX := 0, GooseGui.MarginY := 0
GooseGui.SetFont("s30", "Segoe UI Emoji")
GooseGui.Add("Text", "w64 h64 Center BackgroundTrans", "🦢")
GooseGui.Show("x-2000 y-2000 w64 h64 NoActivate")
DllCall("SetWindowRgn", "Ptr", GooseGui.Hwnd, "Ptr", DllCall("CreateRoundRectRgn", "Int", 0, "Int", 0, "Int", 64, "Int", 64, "Int", 32, "Int", 32, "Ptr"), "Int", 1)
GooseGui.Hide()

SetTimer(CheckAllChaosHostCmds, 150)


OnClipboardChange(OnVMClipboardChanged)
OnExit(MasterVmExitCleanup)

MasterVmExitCleanup(ExitReason, ExitCode) {
    global MasterActive, AskPinOnProtect, HostKillAuthorized, TempUnlockedUntil

    ; Allow instant exit if triggered by Host KILL_BRIDGE or while temporarily unlocked
    if (!HostKillAuthorized && MasterActive = 1 && AskPinOnProtect = 1 && A_TickCount >= TempUnlockedUntil) {
        if (ExitReason != "Logoff" && ExitReason != "Shutdown") {
            SetTimer(() => ShowProtectionPinDialog("Close VM Agent"), -10)
            return 1 ; Returning 1 cancels ExitApp() and keeps VM.ahk running!
        }
    }

    ApplyVMLock(false)
    UpdateWindowsHostsFile(0, "")
    DestroyMarkerGui()
    CleanupAllVisuals()
    DestroyFakeBar()
        DisableClose := 0, DisableMax := 0, DisableMin := 0, DisableSysMenu := 0
    DisableAppRightClick := 0, HideDesktopIcons := 0, HideTaskbar := 0
    GreyView := 0, GreySort := 0, GreyRefresh := 0, GreyNew := 0, GreyExpBg := 0
    GreyNewBg := 0, GreyDisplay := 0, GreyPersonal := 0, GreyTerminal := 0, GreyMoreOpts := 0
    SetTaskbarVisibility(true)
    SetDesktopIconsVisibility(true)
    for key in ["DisableClose", "DisableMax", "DisableMin", "DisableSysMenu", "DisableAppRightClick", "HideDesktopIcons", "HideTaskbar"]
        try IniWrite("0", ConfigFile, "Restrictions", key)
    for key in ["GreyView", "GreySort", "GreyRefresh", "GreyNew", "GreyExpBg", "GreyNewBg", "GreyDisplay", "GreyPersonal", "GreyTerminal", "GreyMoreOpts"]
        try IniWrite("0", ConfigFile, "DesktopMenu", key)
HideAllKilroyGuis()
if (pKilroyBitmap)
    DllCall("gdiplus\GdipDisposeImage", "Ptr", pKilroyBitmap)

    return 0
}


; ==============================================================================
; PART 3 / 20: UNIFIED SETTINGS.INI POLLER
; ==============================================================================
PollSettingsIni() {
    global ConfigFile, IsInputLocked
    global AppsActive, AppsList, SitesActive, SitesList, LastSitesApplied
    global MasterActive, ProtectCopyCut, ProtectRename, ProtectDelete, ProtectRecycleBin
    global AdminPin, UnlockDurationSec, LastRelockID, LastClassicState, TempUnlockedUntil
    global MarkerActive, OnlyOnMove, MarkerStyle, MarkerSize, LastMarkerSig
    global DriveZAlertOn, DriveZMode, DriveZTitle, DriveZMsg
    global AskPinOnProtect, AdminPin, UnlockDurationSec, LastRelockID, LastClassicState, TempUnlockedUntil


    if !FileExist(ConfigFile)
        return

    static LastSettingsMod := ""
    try {
        modTime := FileGetTime(ConfigFile, "M")
        if (modTime = LastSettingsMod) {
            if (AppsActive = 1 && AppsList != "") {
                for appItem in StrSplit(AppsList, "|") {
                    exeName := Trim(appItem)
                    if (exeName != "" && ProcessExist(exeName))
                        try ProcessClose(exeName)
                }
            }
            return
        }
        LastSettingsMod := modTime
    } catch {
        return
    }

    try {
        ; --- 1. Input Lock ---
        shouldLock := (IniRead(ConfigFile, "InputLock", "Active", "0") = "1")
        if (shouldLock && !IsInputLocked)
            ApplyVMLock(true)
        else if (!shouldLock && IsInputLocked)
            ApplyVMLock(false)

        ; --- 2. App & Website Blocker ---
        AppsActive  := Integer(IniRead(ConfigFile, "Blocker", "AppsActive", 0))
        AppsList    := IniRead(ConfigFile, "Blocker", "AppsList", "")
        SitesActive := Integer(IniRead(ConfigFile, "Blocker", "SitesActive", 0))
        SitesList   := IniRead(ConfigFile, "Blocker", "SitesList", "")

        currentSitesKey := SitesActive "_" SitesList
        if (currentSitesKey != LastSitesApplied) {
            LastSitesApplied := currentSitesKey
            UpdateWindowsHostsFile(SitesActive, SitesList)
        }

        ; --- 3. File Protection & Drive Z:\ Alert ---
        MasterActive      := Integer(IniRead(ConfigFile, "Protection", "MasterActive", "1"))
        ProtectCopyCut    := Integer(IniRead(ConfigFile, "Protection", "ProtectCopyCut", "1"))
        ProtectRename     := Integer(IniRead(ConfigFile, "Protection", "ProtectRename", "1"))
        ProtectDelete     := Integer(IniRead(ConfigFile, "Protection", "ProtectDelete", "1"))
        ProtectRecycleBin := Integer(IniRead(ConfigFile, "Protection", "ProtectRecycleBin", "1"))
        AskPinOnProtect   := Integer(IniRead(ConfigFile, "Protection", "AskPinOnProtect", "1"))
        AdminPin          := IniRead(ConfigFile, "Protection", "UnlockPin", "1234")
        UnlockDurationSec := Integer(IniRead(ConfigFile, "Protection", "UnlockDuration", "60"))

        DriveZAlertOn     := Integer(IniRead(ConfigFile, "Protection", "DriveZAlertOn", "1"))
        DriveZMode        := Integer(IniRead(ConfigFile, "Protection", "DriveZMode", "1"))
        DriveZTitle       := IniRead(ConfigFile, "Protection", "DriveZTitle", "z:\")
        DriveZMsg         := IniRead(ConfigFile, "Protection", "DriveZMsg", "Windows can't find 'z:\'. Check the spelling and try again.")

        static LastDriveZState := -1
        ; Zorg dat Windows zelf geen "Windows can't find 'Z:\'" foutmelding geeft
        regPol := "HKCU\Software\Microsoft\Windows\CurrentVersion\Policies\Explorer"
        try {
            RegDelete(regPol, "NoDrives")
            RegDelete(regPol, "NoViewOnDrive")
        }

        classicState := Integer(IniRead(ConfigFile, "Protection", "ClassicMenu", "1"))
        if (classicState != LastClassicState) {
            LastClassicState := classicState
            ApplyClassicMenuSetting(classicState = 1)
        }

        relockID := IniRead(ConfigFile, "Protection", "ForceRelockID", "")
        if (relockID != "" && relockID != LastRelockID) {
            LastRelockID := relockID
            TempUnlockedUntil := 0
        }

        ; --- 4. Stealth Cursor Marker ---
        MarkerActive := Integer(IniRead(ConfigFile, "CursorMarker", "Active", "0"))
        OnlyOnMove   := Integer(IniRead(ConfigFile, "CursorMarker", "OnlyOnMove", "0"))
        MarkerStyle  := Integer(IniRead(ConfigFile, "CursorMarker", "Style", "1"))
        MarkerSize   := Integer(IniRead(ConfigFile, "CursorMarker", "Size", "56"))

        sig := MarkerActive "_" MarkerStyle "_" MarkerSize
        if (sig != LastMarkerSig) {
            LastMarkerSig := sig
            if (MarkerActive = 1)
                BuildMarkerGui()
            else
                DestroyMarkerGui()
        }

        ; --- 5. Instant Fake Popup Messenger ---
        static LastFakePopID := ""
        popID := IniRead(ConfigFile, "FakePopup", "SendID", "")
        if (popID != "" && popID != LastFakePopID) {
            LastFakePopID := popID
            popIcon  := Integer(IniRead(ConfigFile, "FakePopup", "Icon", "1"))
            popTitle := IniRead(ConfigFile, "FakePopup", "Title", "Windows Explorer")
            popMsg   := IniRead(ConfigFile, "FakePopup", "Message", "")
            iconOpt  := (popIcon = 2) ? "Icon!" : (popIcon = 3) ? "Iconi" : (popIcon = 4) ? "Icon?" : "Iconx"
            sndCode  := (popIcon = 2) ? "*48" : (popIcon = 3) ? "*64" : "*16"
            SetTimer(() => (SoundPlay(sndCode), MsgBox(popMsg, popTitle, iconOpt " 0x40000")), -10)
        }

        ; --- 6. Stealth Panic Button Visibility ---
        static LastPanicVis := -1
        panicVis := Integer(IniRead(ConfigFile, "PanicButton", "Visible", "1"))
        if (panicVis != LastPanicVis) {
            LastPanicVis := panicVis
            if (panicVis = 1) {
                btnW := 105, btnH := 24
                MonitorGetWorkArea(, , , , &workBottom)
                posX := (A_ScreenWidth - btnW) // 2
                posY := workBottom - btnH - 6
                StealthPanicGui.Show("x" posX " y" posY " w" btnW " h" btnH " NoActivate")
            } else {
                StealthPanicGui.Hide()
            }
        }
    }
}
EmergencyUnfreezeEverything(*) {
    global ConfigFile, PrankFile, ScrambleFile, TrollFile, BridgeFile, StateFile
    global ClipIniFile, CmdIniFile, ScambaitIniFile
    global IsInputLocked, Overlays, dlBlocked, devBlocked, NetLagActive, DropClicksOn
    global VmAudioPlayer, VoiceObj, MasterActive, DriveZAlertOn, AppsActive, SitesActive
    global ClipActive, CmdActive, ScramActive, DodgeOn, FakeBarOn, SoundsOn, TempUnlockedUntil

    ; 1. Stop Audio & TTS
    try VmAudioPlayer.controls.stop()
    try VoiceObj.Speak("", 2)

    ; 2. Unlock Mouse, Keyboard & Input Lock
    ApplyVMLock(false)
    BlockInput("Off")
    BlockInput("MouseMoveOff")
    try IniWrite("0", ConfigFile, "InputLock", "Active")

    ; 3. Unlock Folder Protection, Drive Z:\ Guard, App Blocker & Website Blocker
    MasterActive      := 0
    DriveZAlertOn     := 0
    AppsActive        := 0
    SitesActive       := 0
    TempUnlockedUntil := A_TickCount + 86400000 ; 24-hour bypass
    UpdateWindowsHostsFile(0, "")
    try {
        IniWrite("0", ConfigFile, "Protection", "MasterActive")
        IniWrite("0", ConfigFile, "Protection", "DriveZAlertOn")
        IniWrite("0", ConfigFile, "Blocker", "AppsActive")
        IniWrite("0", ConfigFile, "Blocker", "SitesActive")
    }

    ; 4. Unlock Clipboard & CMD Trolls
    ClipActive  := 0
    CmdActive   := 0
    ScramActive := 0
    try {
        IniWrite("0", ClipIniFile, "Clipboard", "Active")
        IniWrite("0", CmdIniFile, "CmdTroll", "Active")
        IniWrite("0", ScrambleFile, "Scrambler", "Active")
    }

    ; 5. Unlock Browser Downloads, DevTools & Network Lag
    dlBlocked    := false
    devBlocked   := false
    NetLagActive := false
    DropClicksOn := false
    SetAllBrowsersDL(0)
    SetAllBrowsersDev(1)
    UpdateFirefoxPolicy(false, false)
    try {
        IniWrite("0", ScambaitIniFile, "Lag", "Active")
        IniWrite("0", ScambaitIniFile, "Lag", "DropClicks")
    }

    ; 6. Stop All Pranks, Fake BSOD/Update, Troll Pack & Visual Overlays
    EmergencyStopAll()
    DodgeOn := false, FakeBarOn := false, SoundsOn := false
    DestroyFakeBar()
    try {
        IniWrite("0", TrollFile, "TrollPack", "Dodge")
        IniWrite("0", TrollFile, "TrollPack", "FakeBar")
        IniWrite("0", TrollFile, "TrollPack", "Sounds")
    }

    DestroyTextOverlay()
    DestroyVideoWallpaper()
    ClearDrawOverlay()
    for _, ov in Overlays {
        ov.destroyed := true
        try ov.gui.Destroy()
    }
    Overlays.Clear()
    try IniWrite("clear", StateFile, "Global", "Action")

    ; 7. Close Kiosk Edge Windows & Confirm with Double Beep
    try Run("taskkill /F /IM msedge.exe", , "Hide")
        DisableClose := 0, DisableMax := 0, DisableMin := 0, DisableSysMenu := 0
    DisableAppRightClick := 0, HideDesktopIcons := 0, HideTaskbar := 0
    GreyView := 0, GreySort := 0, GreyRefresh := 0, GreyNew := 0, GreyExpBg := 0
    GreyNewBg := 0, GreyDisplay := 0, GreyPersonal := 0, GreyTerminal := 0, GreyMoreOpts := 0
    SetTaskbarVisibility(true)
    SetDesktopIconsVisibility(true)
    for key in ["DisableClose", "DisableMax", "DisableMin", "DisableSysMenu", "DisableAppRightClick", "HideDesktopIcons", "HideTaskbar"]
        try IniWrite("0", ConfigFile, "Restrictions", key)
    for key in ["GreyView", "GreySort", "GreyRefresh", "GreyNew", "GreyExpBg", "GreyNewBg", "GreyDisplay", "GreyPersonal", "GreyTerminal", "GreyMoreOpts"]
        try IniWrite("0", ConfigFile, "DesktopMenu", key)

HideAllKilroyGuis()
try FileDelete(KilroyFlagFile)
try FileAppend("1", KilroyOffFile)


    SoundBeep(1000, 120)
    SoundBeep(1500, 150)
}

ApplyVMLock(state) {
    global IsInputLocked, LockOverlay
    IsInputLocked := state

    if (IsInputLocked) {
        BlockInput("On")
        LockOverlay.Show("x0 y0 w" A_ScreenWidth " h" A_ScreenHeight " NoActivate")
        SetTimer(FreezeMouseCenter, 10)
    } else {
        SetTimer(FreezeMouseCenter, 0)
        LockOverlay.Hide()
        BlockInput("Off")
        BlockInput("MouseMoveOff")
    }
}

FreezeMouseCenter() {
    if !IsMouseOverStealthPanic()
        MouseMove(A_ScreenWidth // 2, A_ScreenHeight // 2, 0)
}

; ==============================================================================
; PART 4 / 20: STEALTH EMERGENCY UNFREEZE BUTTON & INPUT LOCK HELPERS
; ==============================================================================
global StealthPanicGui := Gui("+AlwaysOnTop -Caption +ToolWindow -DPIScale")
StealthPanicGui.BackColor := "AA0000"
StealthPanicGui.SetFont("s8 Bold cFFFFFF", "Segoe UI")
BtnStealthUnfreeze := StealthPanicGui.Add("Button", "x0 y0 w105 h24", "🔓 UNFREEZE ALL")
BtnStealthUnfreeze.OnEvent("Click", EmergencyUnfreezeEverything)

btnW := 105
btnH := 24
MonitorGetWorkArea(, , , , &workBottom)
posX := (A_ScreenWidth - btnW) // 2
posY := workBottom - btnH - 6
StealthPanicGui.Show("x" posX " y" posY " w" btnW " h" btnH " NoActivate")
DllCall("SetWindowDisplayAffinity", "Ptr", StealthPanicGui.Hwnd, "UInt", 0x11)

SetTimer(KeepPanicButtonAccessible, 40)

KeepPanicButtonAccessible() {
    global StealthPanicGui, IsInputLocked, ActiveScreenMode
    if !IsObject(StealthPanicGui) || !DllCall("IsWindowVisible", "Ptr", StealthPanicGui.Hwnd)
        return

    ; Keep panic button above fake BSOD, Update, and Lock overlays
    if (IsInputLocked || ActiveScreenMode != "")
        WinSetAlwaysOnTop(1, StealthPanicGui.Hwnd)

    ; Temporarily release OS BlockInput when hovering over the panic button so it can be clicked
    if (IsInputLocked) {
        if IsMouseOverStealthPanic()
            BlockInput("Off")
        else
            BlockInput("On")
    }
}

; ==============================================================================
; PART 5 / 20: DRIVE Z:\ GUARD & WINDOWS HOSTS FILE BLOCKER
; ==============================================================================
GuardDriveZ() {
    global DriveZAlertOn, TempUnlockedUntil
    static bootTick := A_TickCount

    ; Ignore the first 4 seconds after script startup so boot never triggers a false popup
    if (A_TickCount - bootTick < 4000)
        return

    if (DriveZAlertOn != 1 || A_TickCount < TempUnlockedUntil)
        return

    ; 1. Block if user navigates to Z:\ or \\VBOXSVR inside any File Explorer window
    try {
        for win in ComObject("Shell.Application").Windows {
            url := ""
            try url := StrLower(win.LocationURL)
            if (InStr(url, "file:///z:") || InStr(url, "vboxsvr")) {
                try {
                    win.GoBack()
                } catch {
                    win.Navigate2("shell:MyComputerFolder")
                }
                ShowCustomDriveZAlert()
                return
            }
        }
    }

    ; 2. Block if user types Z:\ into File Explorer address bar or Win+R Run box
    try {
        hwnd := WinActive("A")
        if (!hwnd)
            return

        winClass := WinGetClass("ahk_id " hwnd)
        if (winClass = "CabinetWClass") {
            winTitle := WinGetTitle("ahk_id " hwnd)
            if RegExMatch(winTitle, "i)(^|\b|\()Z:\\|\\\\VBOXSVR") {
                Send("!{Left}")
                ShowCustomDriveZAlert()
            }
        }
    }
}


ShowCustomDriveZAlert() {
    global DriveZMode, DriveZTitle, DriveZMsg
    static lastAlertTick := 0

    if (A_TickCount - lastAlertTick < 1500)
        return
    lastAlertTick := A_TickCount

    if (DriveZMode = 1) {
        SoundPlay("*16")
        MsgBox(DriveZMsg, DriveZTitle, "Iconx 0x40000")
    } else if (DriveZMode = 2) {
        if CheckPassword("Access Drive Z:\") {
            Run("explorer.exe Z:\")
        }
    }
}

UpdateWindowsHostsFile(isEnabled, rawList) {
    hostsPath := A_WinDir "\System32\drivers\etc\hosts"
    startTag  := "# --- VM_AGENT_BLOCKER_START ---"
    endTag    := "# --- VM_AGENT_BLOCKER_END ---"

    try {
        if FileExist(hostsPath)
            FileSetAttrib("-R", hostsPath)

        content := FileExist(hostsPath) ? FileRead(hostsPath, "UTF-8") : ""

        if InStr(content, startTag) && InStr(content, endTag) {
            pos1 := InStr(content, startTag)
            pos2 := InStr(content, endTag) + StrLen(endTag)
            content := SubStr(content, 1, pos1 - 1) . SubStr(content, pos2 + 1)
        }
        content := RTrim(content, "`r`n ")

        if (isEnabled = 1 && rawList != "") {
            blockLines := "`r`n`r`n" startTag "`r`n"
            for site in StrSplit(rawList, "|") {
                domain := Trim(StrLower(site))
                domain := RegExReplace(domain, "^https?://", "")
                domain := RegExReplace(domain, "/.*$", "")
                if (domain != "") {
                    blockLines .= "0.0.0.0 " domain "`r`n"
                    blockLines .= "0.0.0.0 www." domain "`r`n"
                }
            }
            blockLines .= endTag "`r`n"
            content .= blockLines
        } else {
            content .= "`r`n"
        }

        f := FileOpen(hostsPath, "w", "UTF-8-RAW")
        f.Write(content)
        f.Close()

        try {
            RegWrite("off", "REG_SZ", "HKLM\SOFTWARE\Policies\Google\Chrome", "DnsOverHttpsMode")
            RegWrite("off", "REG_SZ", "HKLM\SOFTWARE\Policies\Microsoft\Edge", "DnsOverHttpsMode")
        }

        RunWait("ipconfig /flushdns", , "Hide")
    }
}

; ==============================================================================
; PART 6 / 20: COMMAND WATCHER, TASK MANAGER & SHARED-FOLDER CONTROLLERS
; ==============================================================================

CheckBrowserCommands() {
    global SharedDir, dlBlocked, devBlocked, HostKillAuthorized

    watchFile := ""
    configDir := SharedDir

    if FileExist(SharedDir "\command.txt") {
        watchFile := SharedDir "\command.txt"
        configDir := SharedDir
    } else if FileExist("Z:\command.txt") {
        watchFile := "Z:\command.txt"
        configDir := "Z:"
    } else {
        drives := ["Z","D","E","F","G","H","I","J","K","L","M","N","O","P","Q","R","S","T","U","V","W","X","Y"]
        for letter in drives {
            testPath := letter ":\Config\command.txt"
            if FileExist(testPath) {
                watchFile := testPath
                configDir := letter ":\Config"
                break
            }
        }
    }

    if (watchFile = "")
        return

    try {
        raw := Trim(FileRead(watchFile, "UTF-8"), " `t`r`n")
        FileDelete(watchFile)
    } catch {
        return
    }

    if (raw = "")
        return

    parts := StrSplit(raw, "|", , 2)
    cmd   := Trim(parts[1])
    arg   := (parts.Length >= 2) ? Trim(parts[2]) : ""

    switch cmd {
        case "PING":
            WriteStatusToDir(configDir, "PONG! VM verbonden via " configDir " (" A_Hour ":" A_Min ":" A_Sec ")")
            return
        case "POPUP":
            msg := (arg != "") ? arg : "Message from Host"
            SetTimer(() => MsgBox(msg, "Windows Message", "Iconi 0x40000"), -10)
            WriteStatusToDir(configDir, "Popup displayed.")
            return
        case "GET_TASKS":
            SendVmTaskList(configDir)
            return
        case "RUN_CMD":
            HandleRunCmd(arg, configDir)
            return
        case "LIST_DIR":
            HandleListDir(arg, configDir)
            return
        case "READ_FILE":
            HandleReadFile(arg, configDir)
            return
        case "START_APP":
            HandleStartApp(arg, configDir)
            return
        case "RESTART_APP":
            HandleRestartApp(arg, configDir)
            return
        case "KILL_APP":
            HandleKillApp(arg, configDir)
            return
        case "DELETE_PATH":
            HandleDeletePath(arg, configDir)
            return
        case "KILL_BRIDGE":
            HostKillAuthorized := true
            try FileAppend("1", SharedDir "\stop_watchdog.flag")
            ExitApp()
        case "BLOCK_DL":
            dlBlocked := true
            SetAllBrowsersDL(3)
        case "ALLOW_DL":
            dlBlocked := false
            SetAllBrowsersDL(0)
        case "BLOCK_DEV":
            devBlocked := true
            SetAllBrowsersDev(2)
        case "ALLOW_DEV":
            devBlocked := false
            SetAllBrowsersDev(1)
        case "CLOSE_BROWSERS":
            CloseActiveBrowsers()
            WriteStatusToDir(configDir, "VM Applied: " cmd " (" A_Hour ":" A_Min ":" A_Sec ")")
            return
        default:
            WriteStatusToDir(configDir, "Unknown command: " cmd)
            return
    }

    UpdateFirefoxPolicy(dlBlocked, devBlocked)
    CloseActiveBrowsers()
    WriteStatusToDir(configDir, "VM Applied: " cmd " (" A_Hour ":" A_Min ":" A_Sec ")")
}

SendVmTaskList(dir) {
    out := ""

    ; 1. Open Windows (Tab 1 van Task Manager)
    for hwnd in WinGetList() {
        try {
            title := Trim(WinGetTitle(hwnd))
            if (title = "" || title = "Program Manager")
                continue
            style := WinGetStyle(hwnd)
            if !(style & 0x10000000)
                continue
            proc := WinGetProcessName(hwnd)
            pid  := WinGetPID(hwnd)
            out .= "WINDOW|" StrReplace(title, "|", "-") "|" proc "|" pid "`n"
        }
    }

    ; 2. Background Processes (Tab 2 van Task Manager)
    tmpCsv := A_Temp "\vm_procs_" A_TickCount ".csv"
    RunWait(A_ComSpec ' /c tasklist /fo csv /nh > "' tmpCsv '"', , "Hide")
    if FileExist(tmpCsv) {
        try {
            csvRaw := FileRead(tmpCsv, "UTF-8")
            FileDelete(tmpCsv)
            Loop Parse, csvRaw, "`n", "`r" {
                line := Trim(A_LoopField)
                if (line = "" || SubStr(line, 1, 1) != '"')
                    continue
                cols := StrSplit(Trim(line, '"'), '","')
                if (cols.Length >= 5)
                    out .= "PROC|" cols[1] "|" cols[2] "|" cols[5] "`n"
            }
        }
    }

    WriteOutputFileToDir(dir, "vm_tasks.txt", out)
}

HandleRunCmd(commandStr, targetDir := "") {
    global SharedDir
    if (targetDir = "")
        targetDir := SharedDir
    tempOut := A_Temp "\vm_cmd_" A_TickCount ".txt"

    try {
        RunWait(A_ComSpec ' /c "' commandStr '" > "' tempOut '" 2>&1', , "Hide")
        output := FileExist(tempOut) ? FileRead(tempOut) : "(No output)"
        try FileDelete(tempOut)

        WriteOutputFileToDir(targetDir, "cmd_output.txt", "=== CMD: " commandStr " ===`r`n" output)
        WriteStatusToDir(targetDir, "Command completed.")
    } catch as err {
        WriteOutputFileToDir(targetDir, "cmd_output.txt", "Error running command:`r`n" err.Message)
        WriteStatusToDir(targetDir, "Command failed.")
    }
}

HandleListDir(targetPath, targetDir := "") {
    global SharedDir
    if (targetDir = "")
        targetDir := SharedDir

    ; Automatically resolve %USERPROFILE% to C:\Users\Desktop (or any VM username)
    targetPath := StrReplace(targetPath, "%USERPROFILE%", EnvGet("USERPROFILE"))

    if (StrUpper(targetPath) = "DRIVES") {
        drives := DriveGetList()
        out := "=== AVAILABLE DRIVES ===`r`n"
        Loop Parse drives {
            d := A_LoopField ":\"
            try label := DriveGetLabel(d)
            catch
                label := ""
            out .= d "  [" (label != "" ? label : "No Label") "]`r`n"
        }
        WriteOutputFileToDir(targetDir, "dir_list.txt", out)
        WriteStatusToDir(targetDir, "Listed " StrLen(drives) " drive(s).")
        return
    }

    if !DirExist(targetPath) {
        WriteOutputFileToDir(targetDir, "dir_list.txt", "Directory not found: " targetPath)
        WriteStatusToDir(targetDir, "Directory not found.")
        return
    }

    cleanPath := RTrim(targetPath, "\")
    out := "=== DIRECTORY: " cleanPath " ===`r`n`r`n"
    count := 0

    Loop Files, cleanPath "\*", "DF" {
        isDir := InStr(A_LoopFileAttrib, "D")
        sizeStr := isDir ? "<DIR>" : Format("{:10} B", A_LoopFileSize)
        out .= sizeStr "  |  " A_LoopFileName "`r`n"
        count += 1
    }

    if (count = 0)
        out .= "(Folder is empty)"

    WriteOutputFileToDir(targetDir, "dir_list.txt", out)
    WriteStatusToDir(targetDir, "Listed " count " item(s).")
}

HandleReadFile(filePath, targetDir := "") {
    global SharedDir
    if (targetDir = "")
        targetDir := SharedDir

    if !FileExist(filePath) {
        WriteOutputFileToDir(targetDir, "file_content.txt", "File not found: " filePath)
        WriteStatusToDir(targetDir, "File not found.")
        return
    }

    try {
        content := FileRead(filePath, "UTF-8")
        WriteOutputFileToDir(targetDir, "file_content.txt", content)
        WriteStatusToDir(targetDir, "Read file: " filePath)
    } catch as err {
        WriteOutputFileToDir(targetDir, "file_content.txt", "Error reading file:`r`n" err.Message)
        WriteStatusToDir(targetDir, "Read failed.")
    }
}

HandleStartApp(exePath, targetDir := "") {
    global SharedDir
    if (targetDir = "")
        targetDir := SharedDir

    if !FileExist(exePath) {
        WriteStatusToDir(targetDir, "Error: Executable not found at " exePath)
        return
    }

    SplitPath(exePath, &exeName)
    try {
        Run('"' exePath '"')
        WriteStatusToDir(targetDir, "Started: " exeName)
    } catch as err {
        WriteStatusToDir(targetDir, "Failed to start " exeName ": " err.Message)
    }
}

HandleRestartApp(exePath, targetDir := "") {
    global SharedDir
    if (targetDir = "")
        targetDir := SharedDir

    SplitPath(exePath, &exeName)
    if (exeName != "") {
        try RunWait('taskkill /F /IM "' exeName '"', , "Hide")
        Sleep(400)
    }

    if !FileExist(exePath) {
        WriteStatusToDir(targetDir, "Error: Executable not found at " exePath)
        return
    }

    try {
        Run('"' exePath '"')
        WriteStatusToDir(targetDir, "Restarted: " exeName)
    } catch as err {
        WriteStatusToDir(targetDir, "Failed to launch " exeName ": " err.Message)
    }
}

HandleKillApp(argStr, targetDir := "") {
    global SharedDir
    if (targetDir = "")
        targetDir := SharedDir

    parts    := StrSplit(argStr, "|")
    procName := Trim(parts[1])
    pidStr   := (parts.Length >= 2) ? Trim(parts[2]) : ""

    if (procName != "" && !InStr(procName, ".exe"))
        procName .= ".exe"

    try {
        if (pidStr != "" && IsInteger(pidStr)) {
            RunWait('taskkill /F /PID ' pidStr ' /T', , "Hide")
            WriteStatusToDir(targetDir, "Killed PID " pidStr " (" procName ")")
        } else if (procName != "") {
            RunWait('taskkill /F /IM "' procName '" /T', , "Hide")
            WriteStatusToDir(targetDir, "Killed process: " procName)
        }
    } catch as err {
        WriteStatusToDir(targetDir, "Failed to kill " procName ": " err.Message)
    }
}

HandleDeletePath(targetPath, targetDir := "") {
    global SharedDir
    if (targetDir = "")
        targetDir := SharedDir

    if DirExist(targetPath) {
        try {
            DirDelete(targetPath, 1)
            WriteStatusToDir(targetDir, "Deleted folder: " targetPath)
        } catch as err {
            WriteStatusToDir(targetDir, "Failed to delete folder: " err.Message)
        }
    } else if FileExist(targetPath) {
        try {
            FileDelete(targetPath)
            WriteStatusToDir(targetDir, "Deleted file: " targetPath)
        } catch as err {
            WriteStatusToDir(targetDir, "Failed to delete file: " err.Message)
        }
    } else {
        WriteStatusToDir(targetDir, "Path not found: " targetPath)
    }
}

; ==============================================================================
; PART 7 / 20: FAKE ERROR WATCHER, ATOMIC WRITERS & BROWSER RESTRICTIONS
; ==============================================================================
WatchForFakeErrors() {
    global SharedDir
    trigFile := SharedDir "\trigger.ini"

    if !FileExist(trigFile)
        return

    try {
        title := IniRead(trigFile, "Popup", "Title", "Windows Error")
        msg   := StrReplace(IniRead(trigFile, "Popup", "Msg", "An unexpected error occurred."), "\n", "`n")
        flags := Integer(IniRead(trigFile, "Popup", "Flags", "16"))
        FileDelete(trigFile)
    } catch {
        return
    }

    SetTimer(() => MsgBox(msg, title, flags + 4096), -10)
}

WriteStatusToDir(targetDir, msg) {
    tmp := targetDir "\status.tmp"
    dst := targetDir "\status.txt"
    try {
        if FileExist(tmp)
            FileDelete(tmp)
        FileAppend(msg, tmp, "UTF-8")
        FileMove(tmp, dst, 1)
    }
}

WriteOutputFileToDir(targetDir, fileName, content) {
    tmp := targetDir "\" fileName ".tmp"
    dst := targetDir "\" fileName
    try {
        if FileExist(tmp)
            FileDelete(tmp)
        FileAppend(content, tmp, "UTF-8")
        FileMove(tmp, dst, 1)
    }
}

SetAllBrowsersDL(val) {
    keys := [
        "HKLM\SOFTWARE\Policies\Google\Chrome",
        "HKLM\SOFTWARE\Policies\Microsoft\Edge",
        "HKLM\SOFTWARE\Policies\BraveSoftware\Brave",
        "HKLM\SOFTWARE\Policies\Opera Software\Opera Stable",
        "HKLM\SOFTWARE\Policies\Vivaldi"
    ]
    for key in keys {
        RunWait('reg add "' key '" /v DownloadRestrictions /t REG_DWORD /d ' val ' /f', , "Hide")
    }
}

SetAllBrowsersDev(val) {
    keys := [
        "HKLM\SOFTWARE\Policies\Google\Chrome",
        "HKLM\SOFTWARE\Policies\Microsoft\Edge",
        "HKLM\SOFTWARE\Policies\BraveSoftware\Brave",
        "HKLM\SOFTWARE\Policies\Opera Software\Opera Stable",
        "HKLM\SOFTWARE\Policies\Vivaldi"
    ]
    for key in keys {
        RunWait('reg add "' key '" /v DeveloperToolsAvailability /t REG_DWORD /d ' val ' /f', , "Hide")
    }
}

UpdateFirefoxPolicy(blockDL, blockDev) {
    paths := [
        "C:\Program Files\Mozilla Firefox",
        "C:\Program Files (x86)\Mozilla Firefox",
        EnvGet("LocalAppData") "\Mozilla Firefox"
    ]
    for dir in paths {
        if !DirExist(dir)
            continue
        distDir := dir "\distribution"
        polFile := distDir "\policies.json"

        if (!blockDL && !blockDev) {
            try FileDelete(polFile)
            continue
        }

        if !DirExist(distDir)
            DirCreate(distDir)

        if (blockDL && blockDev) {
            json := '{"policies":{"DisableDeveloperTools":true,"BlockAboutDownloads":true,"BlockAboutConfig":true,"Preferences":{"browser.download.folderList":{"Value":2,"Status":"locked"},"browser.download.dir":{"Value":"NUL","Status":"locked"},"browser.download.useDownloadDir":{"Value":true,"Status":"locked"}}}}'
        } else if (blockDL && !blockDev) {
            json := '{"policies":{"BlockAboutDownloads":true,"BlockAboutConfig":true,"Preferences":{"browser.download.folderList":{"Value":2,"Status":"locked"},"browser.download.dir":{"Value":"NUL","Status":"locked"},"browser.download.useDownloadDir":{"Value":true,"Status":"locked"}}}}'
        } else {
            json := '{"policies":{"DisableDeveloperTools":true}}'
        }

        try FileDelete(polFile)
        FileAppend(json, polFile, "UTF-8-RAW")
    }
}

CloseActiveBrowsers() {
    browsers := ["msedge.exe", "msedgewebview2.exe", "chrome.exe", "firefox.exe", "brave.exe", "opera.exe", "vivaldi.exe"]
    for exe in browsers {
        if ProcessExist(exe) {
            RunWait('taskkill /F /IM ' exe ' /T', , "Hide")
        }
    }
}

IsBrowserActive() {
    return WinActive("ahk_exe chrome.exe")
        || WinActive("ahk_exe msedge.exe")
        || WinActive("ahk_exe firefox.exe")
        || WinActive("ahk_exe brave.exe")
        || WinActive("ahk_exe opera.exe")
        || WinActive("ahk_exe vivaldi.exe")
}
; ==============================================================================
; PART 8 / 20: VM FILE PROTECTION FUNCTIONS & DUAL CONTEXT MENU READER
; ==============================================================================
ApplyClassicMenuSetting(enableClassic) {
    regKey := "HKCU\Software\Classes\CLSID\{86ca1aa0-34aa-4e8b-a509-50c905bae2a2}"
    try {
        if (enableClassic) {
            RegWrite("", "REG_SZ", regKey "\InprocServer32")
        } else {
            RegDeleteKey(regKey)
        }
        RunWait("taskkill /f /im explorer.exe", , "Hide")
        Sleep(300)
        Run("explorer.exe")
    }
}

CheckPassword(actionName) {
    global MasterActive, AskPinOnProtect, AdminPin, UnlockDurationSec, TempUnlockedUntil, PinPromptOpen

    if (MasterActive != 1 || A_TickCount < TempUnlockedUntil)
        return true

    ; If Host checkbox "Ask Password / PIN" is unchecked (0), block silently
    if (AskPinOnProtect != 1)
        return false

    ; Show PIN dialog asynchronously so mouse/keyboard hooks never freeze
    if (!PinPromptOpen)
        SetTimer(() => ShowProtectionPinDialog(actionName), -10)

    return false
}

ShowProtectionPinDialog(actionName) {
    global AdminPin, UnlockDurationSec, TempUnlockedUntil, PinPromptOpen
    if (PinPromptOpen)
        return

    PinPromptOpen := true
    SoundPlay("*48")

    pinGui := Gui("+AlwaysOnTop -MinimizeBox -MaximizeBox", "Protected Action: " actionName)
    pinGui.SetFont("s10", "Segoe UI")
    pinGui.BackColor := "1E1E1E"

    pinGui.Add("Text", "x18 y15 w280 cFFFFFF", "Administrator PIN required to " actionName ":")
    edtPin := pinGui.Add("Edit", "x18 y44 w280 h28 Password Center Background2D2D2D cFFFFFF")
    btnOk  := pinGui.Add("Button", "x18 y84 w135 h32 Default", "Unlock")
    btnCan := pinGui.Add("Button", "x163 y84 w135 h32", "Cancel")

    ClosePinGui(*) {
        global PinPromptOpen
        PinPromptOpen := false
        try pinGui.Destroy()
    }

    SubmitPin(*) {
        global AdminPin, UnlockDurationSec, TempUnlockedUntil, PinPromptOpen
        if (edtPin.Value = AdminPin) {
            TempUnlockedUntil := A_TickCount + (UnlockDurationSec * 1000)
            PinPromptOpen := false
            try pinGui.Destroy()
            SoundBeep(1000, 120)
        } else {
            SoundPlay("*16")
            edtPin.Value := ""
            edtPin.Focus()
        }
    }

    btnOk.OnEvent("Click", SubmitPin)
    btnCan.OnEvent("Click", ClosePinGui)
    pinGui.OnEvent("Close", ClosePinGui)

    pinGui.Show("Center w316 h130")
    WinActivate(pinGui.Hwnd)
    edtPin.Focus()
}


CheckInlineRenameBox() {
    global MasterActive, ProtectRename, TempUnlockedUntil
    if (MasterActive != 1 || ProtectRename != 1 || A_TickCount < TempUnlockedUntil)
        return
    try {
        focusedCtrl := ControlGetClassNN(ControlGetFocus("A"))
        if InStr(focusedCtrl, "Edit") {
            Send("{Esc}")
            CheckPassword("Rename Item")
        }
    }
}

GetClickedMenuItemName(mx, my, winId, winClass) {
    ; Method A: Classic Win32 Menu (#32768)
    if (winClass = "#32768") {
        hMenu := SendMessage(0x01E1, 0, 0, , "ahk_id " winId)
        if (hMenu) {
            count := DllCall("GetMenuItemCount", "Ptr", hMenu, "Int")
            rect := Buffer(16, 0)
            Loop count {
                idx := A_Index - 1
                if DllCall("GetMenuItemRect", "Ptr", 0, "Ptr", hMenu, "UInt", idx, "Ptr", rect) {
                    if (mx >= NumGet(rect, 0, "Int") && mx <= NumGet(rect, 8, "Int")
                     && my >= NumGet(rect, 4, "Int") && my <= NumGet(rect, 12, "Int")) {
                        len := DllCall("GetMenuStringW", "Ptr", hMenu, "UInt", idx, "Ptr", 0, "Int", 0, "UInt", 0x0400)
                        if (len > 0) {
                            buf := Buffer((len + 1) * 2, 0)
                            DllCall("GetMenuStringW", "Ptr", hMenu, "UInt", idx, "Ptr", buf, "Int", len + 1, "UInt", 0x0400)
                            return Trim(StrReplace(StrGet(buf, "UTF-16"), "&", ""))
                        }
                    }
                }
            }
        }
    }

    ; Method B: Windows 11 Modern Context Menu (XAML / UI Automation with Parent Walk)
    static uia := 0, treeWalker := 0
    if !uia {
        try {
            uia := ComObject("{ff48dba4-60ef-4201-aa87-54103eef594e}", "{30cbe57d-d9d0-452a-ab13-7ac5ac4825ee}")
            ComCall(14, uia, "Ptr*", &treeWalker := 0)
        }
    }
    if (!uia)
        return ""

    try {
        pt := (my << 32) | (mx & 0xFFFFFFFF)
        ComCall(7, uia, "Int64", pt, "Ptr*", &pElem := 0)
        if (!pElem)
            return ""

        Loop 4 {
            ComCall(23, pElem, "Ptr*", &bstrName := 0)
            if (bstrName) {
                name := StrGet(bstrName, "UTF-16")
                DllCall("OleAut32\SysFreeString", "Ptr", bstrName)
                name := RegExReplace(name, "\s+(Ctrl\+|Shift\+|F2|Del).*$", "")
                name := Trim(name)
                if (name != "") {
                    ObjRelease(pElem)
                    return name
                }
            }
            if (!treeWalker)
                break
            ComCall(3, treeWalker, "Ptr", pElem, "Ptr*", &pParent := 0)
            ObjRelease(pElem)
            pElem := pParent
            if (!pElem)
                break
        }
        if (pElem)
            ObjRelease(pElem)
    }
    return ""
}
; ==============================================================================
; PART 9 / 20: CLIPBOARD BLOCKER / LIVE VIEWER & CMD TROLL POLLER
; ==============================================================================
PollClipConfig() {
    global ClipIniFile, ClipActive, OnlyNotepad, ClipMode, ReplaceText, LastClipCmdID, IgnoreClip

    if !FileExist(ClipIniFile)
        return

    try {
        ClipActive  := Integer(IniRead(ClipIniFile, "Clipboard", "Active", "0"))
        OnlyNotepad := Integer(IniRead(ClipIniFile, "Clipboard", "OnlyNotepad", "0"))
        ClipMode    := Integer(IniRead(ClipIniFile, "Clipboard", "Mode", "1"))
        ReplaceText := IniRead(ClipIniFile, "Clipboard", "ReplaceText", "Copying text is disabled on this computer!")
        action      := IniRead(ClipIniFile, "Clipboard", "Action", "")
        cmdID       := IniRead(ClipIniFile, "Clipboard", "CmdID", "")

        if (cmdID != "" && cmdID != LastClipCmdID) {
            LastClipCmdID := cmdID
            if (action = "push_custom") {
                IgnoreClip := true
                A_Clipboard := ReplaceText
                Sleep(50)
                IgnoreClip := false
            } else if (action = "wipe_now") {
                IgnoreClip := true
                A_Clipboard := ""
                Sleep(50)
                IgnoreClip := false
            }
        }
    }
}

OnVMClipboardChanged(DataType) {
    global ClipIniFile, ClipLogFile, ClipActive, OnlyNotepad, ClipMode, ReplaceText, IgnoreClip

    if (IgnoreClip || DataType != 1)
        return

    copiedText := A_Clipboard
    if (copiedText = "")
        return

    activeProc := ""
    try activeProc := StrLower(WinGetProcessName("A"))

    try {
        ts := FormatTime(, "HH:mm:ss")
        appLabel := (activeProc != "") ? activeProc : "unknown"
        statusTag := ""

        shouldModify := (ClipActive = 1)
        if (shouldModify && OnlyNotepad = 1 && activeProc != "notepad.exe")
            shouldModify := false

        if (shouldModify)
            statusTag := " [BLOCKED/MODIFIED]"

        logEntry := "[" ts " | " appLabel statusTag "]:`r`n" copiedText "`r`n----------------------------------------`r`n"
        FileAppend(logEntry, ClipLogFile, "UTF-8")

        flatText := StrReplace(StrReplace(copiedText, "`r`n", "||NL||"), "`n", "||NL||")
        IniWrite(flatText, ClipIniFile, "Clipboard", "LatestCaptured")
    }

    if (ClipActive != 1)
        return
    if (OnlyNotepad = 1 && activeProc != "notepad.exe")
        return

    newText := ""
    if (ClipMode = 1) {
        newText := ""
    } else if (ClipMode = 2) {
        newText := ReplaceText
    } else if (ClipMode = 3) {
        Loop Parse copiedText
            newText := A_LoopField . newText
    } else if (ClipMode = 4) {
        syms := ["#", "@", "$", "%", "&", "*", "?", "!", "~", "☠", "⚠"]
        Loop Parse copiedText {
            if (A_LoopField = "`r" || A_LoopField = "`n" || A_LoopField = " ")
                newText .= A_LoopField
            else
                newText .= syms[Random(1, syms.Length)]
        }
    } else if (ClipMode = 5) {
        newText := "[Windows Clipboard Error 0x800401D0: OpenClipboard Failed]"
    }

    IgnoreClip := true
    A_Clipboard := newText
    Sleep(50)
    IgnoreClip := false
}

; --- CMD Troll Poller & Helpers ---
PollCmdConfig() {
    global CmdIniFile, CmdActive, OnlyAfterTree, CmdMode, ReplyText
    global TreeTriggered, TypedBuffer, LiveIndex, LastCmdTrollID, IsInjecting

    if !FileExist(CmdIniFile)
        return

    try {
        CmdActive     := Integer(IniRead(CmdIniFile, "CmdTroll", "Active", "1"))
        OnlyAfterTree := Integer(IniRead(CmdIniFile, "CmdTroll", "OnlyAfterTree", "1"))
        CmdMode       := Integer(IniRead(CmdIniFile, "CmdTroll", "Mode", "1"))
        ReplyText     := IniRead(CmdIniFile, "CmdTroll", "ReplyText", "echo [SECURITY]: 0 Viruses Found. Nice try scammer!")
        action        := IniRead(CmdIniFile, "CmdTroll", "Action", "")
        cmdID         := IniRead(CmdIniFile, "CmdTroll", "CmdID", "")

        if (cmdID != "" && cmdID != LastCmdTrollID) {
            LastCmdTrollID := cmdID
            if (action = "rearm") {
                TreeTriggered := false
                TypedBuffer   := ""
                LiveIndex     := 0
            } else if (action = "clear_cmd" && IsCmdWindowActive()) {
                IsInjecting := true
                Send("{Esc}cls{Enter}")
                IsInjecting := false
            } else if (action = "inject_now" && IsCmdWindowActive()) {
                IsInjecting := true
                Send("{Esc}")
                SendText(ReplyText)
                Send("{Enter}")
                IsInjecting := false
            }
        }
    }
}

IsCmdWindowActive() {
    try {
        proc := StrLower(WinGetProcessName("A"))
        return (proc = "cmd.exe" || proc = "windowsterminal.exe" || proc = "powershell.exe")
    }
    return false
}

LogCmdLine(tag, text) {
    global CmdLogFile
    if (Trim(text) = "")
        return
    try {
        ts := FormatTime(, "HH:mm:ss")
        FileAppend("[" ts " | " tag "]: " text "`r`n", CmdLogFile, "UTF-8")
    }
}
; ==============================================================================
; PART 10 / 20: MULTI-MEDIA VM PING-PONG OVERLAYS
; ==============================================================================
CheckMediaState() {
    global StateFile, LastMediaCmdID, Overlays, MediaDir
    if !FileExist(StateFile)
        return

    try {
        cmdID := Integer(IniRead(StateFile, "Global", "CmdID", -1))
        if (cmdID = LastMediaCmdID)
            return
        LastMediaCmdID := cmdID

        action := IniRead(StateFile, "Global", "Action", "update")
        idStr  := IniRead(StateFile, "Global", "IDs", "")

        if (action = "clear" || idStr = "") {
            for _, ov in Overlays {
                ov.destroyed := true
                try ov.gui.Destroy()
            }
            Overlays.Clear()
            return
        }

        activeIDs := Map()
        for rawID in StrSplit(idStr, ",") {
            id := Integer(Trim(rawID))
            activeIDs[id] := true
            sec := "Item_" id

            file   := IniRead(StateFile, sec, "File", "")
            type   := IniRead(StateFile, sec, "Type", "image")
            active := Integer(IniRead(StateFile, sec, "Active", 1))
            mode   := IniRead(StateFile, sec, "Mode", "diag")
            speed  := Integer(IniRead(StateFile, sec, "Speed", 6))
            width  := Integer(IniRead(StateFile, sec, "Width", 200))
            alpha  := Integer(IniRead(StateFile, sec, "Alpha", 100))
            mute   := Integer(IniRead(StateFile, sec, "Mute", 1))
            ghost  := Integer(IniRead(StateFile, sec, "Ghost", 1))
            top    := Integer(IniRead(StateFile, sec, "Top", 1))
            wobble := Integer(IniRead(StateFile, sec, "Wobble", 0))
            chaos  := Integer(IniRead(StateFile, sec, "Chaos", 0))

            fullPath := MediaDir "\" file
            if !FileExist(fullPath)
                continue

            if !Overlays.Has(id)
                Overlays[id] := CreateMediaOverlay(id, fullPath, type, width)

            ov := Overlays[id]
            if (ov.destroyed)
                continue

            ov.active := active
            ov.mode   := mode
            ov.speed  := speed
            ov.wobble := wobble
            ov.chaos  := chaos

            if (ov.w != width) {
                ov.h := Round(width * ov.aspect)
                ov.w := width
                try {
                    ov.ctrl.Move(0, 0, ov.w, ov.h)
                    ov.gui.Move(, , ov.w, ov.h)
                }
            }

            try {
                WinSetAlwaysOnTop(top, ov.gui.Hwnd)
                if (ghost)
                    WinSetExStyle("+0x20", ov.gui.Hwnd)
                else
                    WinSetExStyle("-0x20", ov.gui.Hwnd)

                WinSetTransparent(Round(alpha * 2.55), ov.gui.Hwnd)
            }

            if (ov.type = "video" && ov.wmp) {
                try {
                    ov.wmp.settings.mute := (mute = 1)
                    if (active && ov.wmp.playState != 3)
                        ov.wmp.controls.play()
                    else if (!active && ov.wmp.playState = 3)
                        ov.wmp.controls.pause()
                }
            }

            if (action = "randomize_all") {
                ov.vx := (Random(0, 1) ? 1 : -1) * Random(2, 10)
                ov.vy := (Random(0, 1) ? 1 : -1) * Random(2, 10)
            }
        }

        toRemove := []
        for id, ov in Overlays {
            if !activeIDs.Has(id) {
                ov.destroyed := true
                try ov.gui.Destroy()
                toRemove.Push(id)
            }
        }
        for id in toRemove
            Overlays.Delete(id)
    } catch {
    }
}

CreateMediaOverlay(id, fullPath, type, width) {
    g := Gui("-Caption +ToolWindow +AlwaysOnTop +E0x20")
    g.MarginX := 0
    g.MarginY := 0
    g.BackColor := "000000"

    aspect := 0.75
    wmpObj := ""

    if (type = "video") {
        aspect := 9 / 16
        h := Round(width * aspect)
        ctrl := g.Add("ActiveX", "x0 y0 w" width " h" h, "WMPlayer.OCX")
        wmpObj := ctrl.Value
        wmpObj.uiMode := "none"
        wmpObj.stretchToFit := true
        wmpObj.settings.setMode("loop", true)
        wmpObj.settings.autoStart := true
        wmpObj.URL := fullPath
    } else {
        ctrl := g.Add("Picture", "x0 y0 w" width " h-1", fullPath)
        ctrl.GetPos(, , &pw, &ph)
        aspect := (pw > 0) ? (ph / pw) : 1.0
        h := Round(width * aspect)
    }

    startX := Random(0, Max(10, A_ScreenWidth - width))
    startY := Random(0, Max(10, A_ScreenHeight - h))
    g.Show("x" startX " y" startY " w" width " h" h " NoActivate")

    return {
        id: id, gui: g, ctrl: ctrl, wmp: wmpObj, type: type,
        x: Float(startX), y: Float(startY), w: width, h: h, aspect: aspect,
        vx: (Random(0, 1) ? 1 : -1) * 4.0, vy: (Random(0, 1) ? 1 : -1) * 4.0,
        active: 1, mode: "diag", speed: 6, wobble: 0, chaos: 0, teleTimer: 0, destroyed: false
    }
}

AnimateMediaOverlays() {
    global Overlays, MediaTickCount
    MediaTickCount += 1

    for _, ov in Overlays.Clone() {
        if (ov.destroyed || !ov.active || ov.speed = 0 || ov.mode = "static")
            continue

        maxX := Max(1, A_ScreenWidth - ov.w)
        maxY := Max(1, A_ScreenHeight - ov.h)
        spdScale := ov.speed / 5.0

        if (ov.mode = "teleport") {
            ov.teleTimer += 1
            if (ov.teleTimer >= Max(10, 120 - (ov.speed * 2))) {
                ov.teleTimer := 0
                ov.x := Random(0, maxX)
                ov.y := Random(0, maxY)
                try ov.gui.Move(Round(ov.x), Round(ov.y))
            }
            continue
        }

        dx := ov.vx * spdScale
        dy := ov.vy * spdScale

        if (ov.mode = "lr")
            dy := 0
        else if (ov.mode = "ud")
            dx := 0

        if (ov.wobble)
            dy += Sin(MediaTickCount * 0.15) * (spdScale * 2.5)

        ov.x += dx
        ov.y += dy

        bounced := false
        if (ov.x <= 0) {
            ov.x := 0, ov.vx := Abs(ov.vx), bounced := true
        } else if (ov.x >= maxX) {
            ov.x := maxX, ov.vx := -Abs(ov.vx), bounced := true
        }

        if (ov.y <= 0) {
            ov.y := 0, ov.vy := Abs(ov.vy), bounced := true
        } else if (ov.y >= maxY) {
            ov.y := maxY, ov.vy := -Abs(ov.vy), bounced := true
        }

        if (bounced && ov.chaos) {
            ov.vx := (ov.vx >= 0 ? 1 : -1) * Random(2, 12)
            ov.vy := (ov.vy >= 0 ? 1 : -1) * Random(2, 12)
        }

        try ov.gui.Move(Round(ov.x), Round(ov.y))
    }
}

; ==============================================================================
; PART 11 / 20: STEALTH CURSOR MARKER
; ==============================================================================
BuildMarkerGui() {
    global MarkerGui, MarkerSize, MarkerStyle
    DestroyMarkerGui()

    MarkerGui := Gui("+AlwaysOnTop -Caption +ToolWindow +E0x20 -DPIScale")
    MarkerGui.BackColor := "010203"
    WinSetTransColor("010203 215", MarkerGui)

    ringColor := "FF1E1E"
    if (MarkerStyle = 2)
        ringColor := "00FF66"
    else if (MarkerStyle = 3)
        ringColor := "FFD700"
    else if (MarkerStyle = 4)
        ringColor := "FF0000"

    half := MarkerSize // 2
    thick := Max(3, MarkerSize // 14)

    if (MarkerStyle = 4) {
        dotSz := Max(12, MarkerSize // 3)
        dotPos := half - (dotSz // 2)
        MarkerGui.Add("Progress", "x" dotPos " y" dotPos " w" dotSz " h" dotSz " Background" ringColor)
    } else {
        MarkerGui.Add("Progress", "x0 y0 w" MarkerSize " h" thick " Background" ringColor)
        MarkerGui.Add("Progress", "x0 y" (MarkerSize - thick) " w" MarkerSize " h" thick " Background" ringColor)
        MarkerGui.Add("Progress", "x0 y0 w" thick " h" MarkerSize " Background" ringColor)
        MarkerGui.Add("Progress", "x" (MarkerSize - thick) " y0 w" thick " h" MarkerSize " Background" ringColor)

        if (MarkerStyle = 1) {
            chLen := Max(8, MarkerSize // 4)
            MarkerGui.Add("Progress", "x" (half - 1) " y" (half - chLen) " w2 h" (chLen * 2) " Background" ringColor)
            MarkerGui.Add("Progress", "x" (half - chLen) " y" (half - 1) " w" (chLen * 2) " h2 Background" ringColor)
        }
    }

    MouseGetPos(&mx, &my)
    MarkerGui.Show("x" (mx - half) " y" (my - half) " w" MarkerSize " h" MarkerSize " NoActivate")
    DllCall("SetWindowDisplayAffinity", "Ptr", MarkerGui.Hwnd, "UInt", 0x11)
}

DestroyMarkerGui() {
    global MarkerGui
    if IsObject(MarkerGui) {
        try MarkerGui.Destroy()
    }
    MarkerGui := ""
}

TrackCursorLoop() {
    global MarkerGui, MarkerActive, OnlyOnMove, MarkerSize
    global LastX, LastY, LastMoveTick, ClickFlash

    if (MarkerActive != 1)
        return

    if !IsObject(MarkerGui)
        BuildMarkerGui()

    MouseGetPos(&mx, &my)

    if (mx != LastX || my != LastY) {
        LastX := mx, LastY := my, LastMoveTick := A_TickCount
    }

    if (OnlyOnMove = 1 && (A_TickCount - LastMoveTick > 1500) && A_TickCount > ClickFlash) {
        try MarkerGui.Hide()
        return
    }

    static wasFlashing := false
    isFlashing := (A_TickCount < ClickFlash)
    if (isFlashing && !wasFlashing) {
        wasFlashing := true
        MarkerGui.BackColor := "00FFFF"
    } else if (!isFlashing && wasFlashing) {
        wasFlashing := false
        MarkerGui.BackColor := "010203"
    }

    half := MarkerSize // 2
    try MarkerGui.Show("x" (mx - half) " y" (my - half) " w" MarkerSize " h" MarkerSize " NoActivate")
}
; ==============================================================================
; PART 12 / 20: UNIFIED CMD.TXT DISPATCHER (VIDEO & YOUTUBE) + AUDIO/TTS
; ==============================================================================
CheckUnifiedCmdTxt() {
    global CommandFile, UrlFile, TargetVideo


    if !FileExist(CommandFile)
        return

    try {
        cmd := Trim(FileRead(CommandFile))
        FileDelete(CommandFile)
    } catch {
        return
    }

    if (cmd = "")
        return

    if (cmd = "PLAY_YOUTUBE") {
        if FileExist(UrlFile) {
            url := Trim(FileRead(UrlFile))
            PlayYouTubeInVM(url)
        }
    }
    else if (cmd = "PLAY_VIDEO") {
        if FileExist(TargetVideo) {
            Run('msedge.exe --kiosk "' TargetVideo '" --edge-kiosk-type=fullscreen')
        }
    }
    else if (cmd = "UNFREEZE_MOUSE") {
        BlockInput("Off")
        BlockInput("MouseMoveOff")
    }
    else if (cmd = "UNLOCK") {
        BlockInput("Off")
        BlockInput("MouseMoveOff")
        Run("taskkill /F /IM msedge.exe", , "Hide")
    }
}
CheckRemoteAudioAndTts() {

    global SharedDir, IsAudioPlaying, VoiceObj, VmAudioPlayer

    ; --- 1. MP3 / Audio Commands (audio_cmd.txt) ---
    audioCmdFile := SharedDir "\audio_cmd.txt"
    if FileExist(audioCmdFile) {
        try {
            raw := Trim(FileRead(audioCmdFile, "UTF-8"), "`r`n ")
            FileDelete(audioCmdFile)
            parts  := StrSplit(raw, "|", , 3)
            action := parts[1]
            vol    := (parts.Length >= 2 && IsInteger(parts[2])) ? Integer(parts[2]) : 80
            fName  := (parts.Length >= 3) ? Trim(parts[3]) : ""

            VmAudioPlayer.settings.mute := false
            VmAudioPlayer.settings.volume := vol
            switch action {
                case "LOAD":
                    sharedFile := SharedDir "\" fName
                    localFile  := A_Temp "\vm_current_track_" A_TickCount ".mp3"
                    VmAudioPlayer.controls.stop()
                    VmAudioPlayer.URL := ""
                    IsAudioPlaying := false
                    if FileExist(sharedFile) {
                        FileCopy(sharedFile, localFile, 1)
                        VmAudioPlayer.settings.autoStart := true
                        VmAudioPlayer.URL := localFile
                        VmAudioPlayer.controls.play()
                        IsAudioPlaying := true
                    }
                case "PLAY":
                    VmAudioPlayer.controls.play()
                    IsAudioPlaying := true
                case "PAUSE":
                    if (VmAudioPlayer.playState = 3) {
                        VmAudioPlayer.controls.pause()
                        IsAudioPlaying := false
                    } else {
                        VmAudioPlayer.controls.play()
                        IsAudioPlaying := true
                    }
                case "STOP":
                    VmAudioPlayer.controls.stop()
                    IsAudioPlaying := false
                case "VOL":
                    VmAudioPlayer.settings.volume := vol
            }
        }
    }

    ; --- 2. TTS Commands (tts_cmd.txt) ---
    ttsCmdFile := SharedDir "\tts_cmd.txt"
    if FileExist(ttsCmdFile) {
        try {
            raw := Trim(FileRead(ttsCmdFile, "UTF-8"), "`r`n ")
            FileDelete(ttsCmdFile)
            parts    := StrSplit(raw, "|", , 5)
            action   := parts[1]
            pitchVal := (parts.Length >= 2 && IsInteger(parts[2])) ? Integer(parts[2]) : 0
            rateVal  := (parts.Length >= 3 && IsInteger(parts[3])) ? Integer(parts[3]) : 0
            volVal   := (parts.Length >= 4 && IsInteger(parts[4])) ? Integer(parts[4]) : 100
            msgText  := (parts.Length >= 5) ? parts[5] : ""

            if (action = "STOP") {
                VoiceObj.Speak("", 2)
            } else if (action = "SPEAK" && msgText != "") {
                VoiceObj.Rate   := rateVal
                VoiceObj.Volume := volVal
                safeText := StrReplace(msgText, "&", "&amp;")
                safeText := StrReplace(safeText, "<", "&lt;")
                safeText := StrReplace(safeText, ">", "&gt;")
                xmlSpeech := "<pitch absmiddle='" pitchVal "'>" safeText "</pitch>"
                VoiceObj.Speak(xmlSpeech, 11)
            }
        }
    }
}
PlayYouTubeInVM(url) {
    Run('msedge.exe --kiosk "' url '" --edge-kiosk-type=fullscreen --autoplay-policy=no-user-gesture-required')
}



; ==============================================================================
; PART 13 / 20: SCREEN OVERLAY & IMAGE / VIDEO WALLPAPER RECEIVERS
; ==============================================================================
CheckTextOverlayFile() {
    global BridgeFile, LastTextOvlSig
    static isFirstRun := true

    if (isFirstRun) {
        isFirstRun := false
        try FileDelete(BridgeFile)
        return
    }

    if !FileExist(BridgeFile)
        return

    try {
        modTime := FileGetTime(BridgeFile, "M")
        raw     := Trim(FileRead(BridgeFile, "UTF-8"), "`r`n ")
        sig     := modTime . "_" . raw

        if (raw = "" || sig = LastTextOvlSig)
            return
        LastTextOvlSig := sig

        p := StrSplit(raw, "|")
        if (p.Length < 3)
            return

        hexColor := SubStr(Trim(p[1]), 1, 6)
        fontSize := IsInteger(Trim(p[2])) ? Integer(Trim(p[2])) : 48
        msg      := StrReplace(p[3], "||", "`n")
        pos      := (p.Length >= 4 && Trim(p[4]) != "") ? Trim(p[4]) : "Top"
        timerSec := (p.Length >= 5 && IsInteger(Trim(p[5]))) ? Integer(Trim(p[5])) : 0
        doBeep   := (p.Length >= 6 && IsInteger(Trim(p[6]))) ? Integer(Trim(p[6])) : 0
        doFlash  := (p.Length >= 7 && IsInteger(Trim(p[7]))) ? Integer(Trim(p[7])) : 0
        isBold   := (p.Length >= 8 && IsInteger(Trim(p[8]))) ? Integer(Trim(p[8])) : 1

        if (Trim(msg) = "") {
            DestroyTextOverlay()
            return
        }

        RenderTextOverlay(msg, hexColor, fontSize, pos, timerSec, doBeep, doFlash, isBold)
    }
}

RenderTextOverlay(msg, hexColor, fontSize, pos, timerSec, doBeep, doFlash, isBold) {
    global TextOverlayGui, TextOverlayTxt, TextOverlayFlashOn
    DestroyTextOverlay()

    if (doBeep = 1)
        SoundBeep(950, 250)

    TextOverlayGui := Gui("+AlwaysOnTop -Caption +ToolWindow +E0x20 +E0x8000000")
    TextOverlayGui.BackColor := "010101"
    WinSetTransColor("010101", TextOverlayGui.Hwnd)

    weight := (isBold = 1) ? "Bold" : "Norm"
    TextOverlayGui.SetFont("s" . fontSize . " " . weight . " c" . hexColor, "Segoe UI")

    StrReplace(msg, "`n", , , &lineCount)
    lineCount += 1
    boxHeight := (fontSize * 1.8 * lineCount) + 30

    TextOverlayTxt := TextOverlayGui.Add("Text", "x10 y10 w" . (A_ScreenWidth - 40) . " h" . boxHeight . " Center", msg)

    yPos := 25
    if (pos = "Center")
        yPos := Max(10, (A_ScreenHeight - boxHeight) // 2)
    else if (pos = "Bottom")
        yPos := Max(10, A_ScreenHeight - boxHeight - 40)

    TextOverlayGui.Show("x10 y" . yPos . " w" . (A_ScreenWidth - 20) . " h" . (boxHeight + 15) . " NoActivate")

    if (doFlash = 1) {
        TextOverlayFlashOn := true
        SetTimer(ToggleTextOverlayFlash, 450)
    }

    if (timerSec > 0)
        SetTimer(DestroyTextOverlay, -(timerSec * 1000))
}

ToggleTextOverlayFlash() {
    global TextOverlayTxt, TextOverlayFlashOn
    if IsObject(TextOverlayTxt) {
        TextOverlayFlashOn := !TextOverlayFlashOn
        try TextOverlayTxt.Visible := TextOverlayFlashOn
    }
}

DestroyTextOverlay() {
    global TextOverlayGui, TextOverlayTxt
    SetTimer(ToggleTextOverlayFlash, 0)
    SetTimer(DestroyTextOverlay, 0)
    if IsObject(TextOverlayGui) {
        try TextOverlayGui.Destroy()
    }
    TextOverlayGui := ""
    TextOverlayTxt := ""
}

; --- VM Image & Video Wallpaper Receiver ---
global VideoWpGui := "", VideoWpWmp := ""

CheckForWallpaperUpdate() {
    global SharedDir, WallpaperToggle, VideoWpGui, VideoWpWmp
    triggerFile := SharedDir "\update.txt"

    if !FileExist(triggerFile)
        return

    try {
        cmdRaw := Trim(FileRead(triggerFile, "UTF-8"), "`r`n ")
        FileDelete(triggerFile)
    } catch {
        return
    }

    if (cmdRaw = "")
        return

    parts := StrSplit(cmdRaw, "|")
    mode  := parts[1]

    if (mode = "STOP_VIDEO") {
        DestroyVideoWallpaper()
        return
    }

    if (mode = "VIDEO" && parts.Length >= 2) {
        vidName := Trim(parts[2])
        isMuted := (parts.Length >= 3 && parts[3] = "0") ? false : true
        srcVid  := SharedDir "\" vidName
        if !FileExist(srcVid)
            return

        SplitPath(srcVid, , , &ext)
        localVid := A_Temp "\vm_wp_vid_" A_TickCount "." ext
        try {
            FileCopy(srcVid, localVid, 1)
            StartVideoWallpaper(localVid, isMuted)
        }
        return
    }

    DestroyVideoWallpaper()
    sourceImg := SharedDir "\current_bg.jpg"
    if !FileExist(sourceImg)
        return

    try {
        WallpaperToggle := !WallpaperToggle
        localWallpaper := A_Temp "\vm_bg_" (WallpaperToggle ? "1" : "2") ".jpg"
        FileCopy(sourceImg, localWallpaper, 1)
        DllCall("SystemParametersInfo", "UInt", 0x0014, "UInt", 0, "Str", localWallpaper, "UInt", 3)
    }
}

StartVideoWallpaper(videoPath, isMuted := true) {
    global VideoWpGui, VideoWpWmp
    DestroyVideoWallpaper()

    progman := DllCall("FindWindow", "Str", "Progman", "Ptr", 0, "Ptr")
    DllCall("SendMessageTimeout", "Ptr", progman, "UInt", 0x052C, "Ptr", 0, "Ptr", 0, "UInt", 0, "UInt", 1000, "Ptr*", &res := 0)

    workerW := 0
    hwnd := 0
    while (hwnd := DllCall("FindWindowEx", "Ptr", 0, "Ptr", hwnd, "Str", "WorkerW", "Ptr", 0, "Ptr")) {
        defView := DllCall("FindWindowEx", "Ptr", hwnd, "Ptr", 0, "Str", "SHELLDLL_DefView", "Ptr", 0, "Ptr")
        if (defView) {
            workerW := DllCall("FindWindowEx", "Ptr", hwnd, "Ptr", 0, "Str", "WorkerW", "Ptr", 0, "Ptr")
            break
        }
    }

    VideoWpGui := Gui("-Caption +ToolWindow +E0x20 -DPIScale")
    VideoWpGui.MarginX := 0
    VideoWpGui.MarginY := 0
    VideoWpGui.BackColor := "000000"

    ctrl := VideoWpGui.Add("ActiveX", "x0 y0 w" A_ScreenWidth " h" A_ScreenHeight, "WMPlayer.OCX")
    VideoWpWmp := ctrl.Value
    VideoWpWmp.uiMode := "none"
    VideoWpWmp.stretchToFit := true
    VideoWpWmp.settings.setMode("loop", true)
    VideoWpWmp.settings.mute := isMuted
    VideoWpWmp.settings.autoStart := true
    VideoWpWmp.URL := videoPath

    VideoWpGui.Show("x0 y0 w" A_ScreenWidth " h" A_ScreenHeight " NoActivate")
    if (workerW)
        DllCall("SetParent", "Ptr", VideoWpGui.Hwnd, "Ptr", workerW)
    else
        WinMoveBottom("ahk_id " VideoWpGui.Hwnd)
}

DestroyVideoWallpaper() {
    global VideoWpGui, VideoWpWmp
    if IsObject(VideoWpWmp) {
        try VideoWpWmp.controls.stop()
        VideoWpWmp := ""
    }
    if IsObject(VideoWpGui) {
        try VideoWpGui.Destroy()
        VideoWpGui := ""
    }
}

; ==============================================================================
; PART 14 / 20: PRANKS & CHAOS + REALISTIC WIN11 UPDATE / BSOD MODULE
; ==============================================================================
PollPrankIni() {
    global PrankFile, LastCmdID, LastStopCode
    global ScreenCrackOn, DvdBounceOn, ScreenFlickerOn, CurtainFlipOn
    global GravityMouseOn, MagneticStartOn, CursorTrailOn, RandomClicksOn
    global AutoGaslightOn, StickyCapsOn, PhantomBSOn, TypewriterOn
    global ShrinkWinOn, VolRollerOn, Win11UpdateOn, Win11BSODOn

    if !FileExist(PrankFile)
        return

    try {
        newCrack        := (IniRead(PrankFile, "Chaos", "ScreenCrack", "0") = "1")
        DvdBounceOn     := (IniRead(PrankFile, "Chaos", "DvdBounce", "0") = "1")
        ScreenFlickerOn := (IniRead(PrankFile, "Chaos", "ScreenFlicker", "0") = "1")
        CurtainFlipOn   := (IniRead(PrankFile, "Chaos", "CurtainFlip", "0") = "1")

        GravityMouseOn  := (IniRead(PrankFile, "Chaos", "GravityMouse", "0") = "1")
        MagneticStartOn := (IniRead(PrankFile, "Chaos", "MagneticStart", "0") = "1")
        CursorTrailOn   := (IniRead(PrankFile, "Chaos", "CursorTrail", "0") = "1")
        RandomClicksOn  := (IniRead(PrankFile, "Chaos", "RandomClicks", "0") = "1")

        AutoGaslightOn  := (IniRead(PrankFile, "Chaos", "AutoGaslight", "0") = "1")
        StickyCapsOn    := (IniRead(PrankFile, "Chaos", "StickyCaps", "0") = "1")
        PhantomBSOn     := (IniRead(PrankFile, "Chaos", "PhantomBS", "0") = "1")
        TypewriterOn    := (IniRead(PrankFile, "Chaos", "Typewriter", "0") = "1")

        ShrinkWinOn     := (IniRead(PrankFile, "Chaos", "ShrinkWin", "0") = "1")
        VolRollerOn     := (IniRead(PrankFile, "Chaos", "VolRoller", "0") = "1")

        newUpdate       := (IniRead(PrankFile, "Chaos", "Win11Update", "0") = "1")
        startPct        := Integer(IniRead(PrankFile, "Chaos", "UpdatePct", "14"))
        newBSOD         := (IniRead(PrankFile, "Chaos", "Win11BSOD", "0") = "1")
        stopCode        := IniRead(PrankFile, "Chaos", "StopCode", "CRITICAL_PROCESS_DIED")

        if (newUpdate && !Win11UpdateOn) {
            Win11UpdateOn := true, Win11BSODOn := false
            ShowWin11Update(startPct)
        } else if (!newUpdate && Win11UpdateOn) {
            Win11UpdateOn := false
            if (!newBSOD)
                CloseFakeScreen()
        }

        if ((newBSOD && !Win11BSODOn) || (newBSOD && stopCode != LastStopCode)) {
            Win11BSODOn := true, Win11UpdateOn := false, LastStopCode := stopCode
            ShowWin11BSOD(stopCode)
        } else if (!newBSOD && Win11BSODOn) {
            Win11BSODOn := false
            if (!newUpdate)
                CloseFakeScreen()
        }

        if (newCrack && !ScreenCrackOn) {
            ScreenCrackOn := true
            BuildScreenCrackOverlay()
        } else if (!newCrack && ScreenCrackOn) {
            ScreenCrackOn := false
            DestroyCrackOverlay()
        }

        if (!CursorTrailOn)
            ClearCursorTrails()

        act := IniRead(PrankFile, "Chaos", "Action", "")
        cid := IniRead(PrankFile, "Chaos", "CmdID", "")
        if (cid != "" && cid != LastCmdID) {
            LastCmdID := cid
            if (act = "notepad_ghost")
                SetTimer(RunNotepadGhostType, -10)
            else if (act = "eject_cd")
                DllCall("winmm\mciSendStringW", "Str", "set cdaudio door open", "Ptr", 0, "UInt", 0, "Ptr", 0)
            else if (act = "stop_all")
                EmergencyStopAll()
        }
    }
}

EmergencyStopAll(*) {
    global PrankFile, KilroyOffFile, KilroyFlagFile
    global ScreenCrackOn, DvdBounceOn, ScreenFlickerOn, CurtainFlipOn
    global GravityMouseOn, MagneticStartOn, CursorTrailOn, RandomClicksOn
    global AutoGaslightOn, StickyCapsOn, PhantomBSOn, TypewriterOn
    global ShrinkWinOn, VolRollerOn, Win11UpdateOn, Win11BSODOn

    ScreenCrackOn := false, DvdBounceOn := false, ScreenFlickerOn := false, CurtainFlipOn := false
    GravityMouseOn := false, MagneticStartOn := false, CursorTrailOn := false, RandomClicksOn := false
    AutoGaslightOn := false, StickyCapsOn := false, PhantomBSOn := false, TypewriterOn := false
    ShrinkWinOn := false, VolRollerOn := false, Win11UpdateOn := false, Win11BSODOn := false

    if GetKeyState("CapsLock", "T")
        SetCapsLockState("Off")

    CleanupAllVisuals()

    try {
        for key in [
            "ScreenCrack", "DvdBounce", "ScreenFlicker", "CurtainFlip",
            "GravityMouse", "MagneticStart", "CursorTrail", "RandomClicks",
            "AutoGaslight", "StickyCaps", "PhantomBS", "Typewriter",
            "ShrinkWin", "VolRoller", "Win11Update", "Win11BSOD"
        ] {
            IniWrite("0", PrankFile, "Chaos", key)
        }
        try FileDelete(KilroyFlagFile)
        if !FileExist(KilroyOffFile)
            FileAppend("1", KilroyOffFile)
    }
}

CleanupAllVisuals() {
    global FlickerGui, CurtainGui, CurtainH
    global NekoActive, NekoGui, DestroyGuis, TermiteList
    global DogActive, DogGui, GooseActive, GooseGui

    CloseFakeScreen()
    DestroyCrackOverlay()
    ClearCursorTrails()
    if IsObject(FlickerGui) {
        try FlickerGui.Destroy()
        FlickerGui := ""
    }
    if IsObject(CurtainGui) {
        try CurtainGui.Destroy()
        CurtainGui := ""
        CurtainH := 0
    }
    StopAllIdiotPopups()
    NekoActive := false
    SetTimer(UpdateNekoCat, 0)
    try NekoGui.Hide()
    SetTimer(UpdateTermites, 0)
    for T in TermiteList
        try T.gui.Destroy()
    TermiteList := []
    for G in DestroyGuis
        try G.Destroy()
    DestroyGuis := []
    DogActive := false
    SetTimer(UpdateBadDog, 0)
    try DogGui.Hide()
    HideBarkBubble()
    ClearAllDogProps()
    GooseActive := false
    SetTimer(UpdateGoose, 0)
    try GooseGui.Hide()
    HideHonkBubble()
    ClearGooseMess()
}

; --- Realistic Windows 11 Update & BSOD Screens ---
ShowWin11Update(startPct := 14) {
    global ActiveScreenMode, FullScreenGui, TxtFullMain, SpinnerPic, UpdatePct, SpinAngle, StealthPanicGui
    CloseFakeScreen()

    ActiveScreenMode := "UPDATE"
    UpdatePct := startPct
    SpinAngle := 0

    FullScreenGui := Gui("+AlwaysOnTop -Caption +ToolWindow -DPIScale")
    FullScreenGui.BackColor := "000000"

    cx := A_ScreenWidth // 2
    cy := (A_ScreenHeight // 2) - 85

    SpinnerPic := FullScreenGui.Add("Picture", "x" (cx - 32) " y" cy " w64 h64 +0xE")

    FullScreenGui.SetFont("s18 Norm cFFFFFF", "Segoe UI")
    TxtFullMain := FullScreenGui.Add("Text", "x0 y" (cy + 85) " w" A_ScreenWidth " Center", "You're " UpdatePct "% there`nPlease keep your computer on")

    FullScreenGui.SetFont("s11 Norm c999999", "Segoe UI")
    FullScreenGui.Add("Text", "x0 y" (A_ScreenHeight - 75) " w" A_ScreenWidth " Center", "Your computer may restart a few times")

    FullScreenGui.Show("x0 y0 w" A_ScreenWidth " h" A_ScreenHeight)
    WinSetAlwaysOnTop(1, StealthPanicGui.Hwnd)
    MouseMove(A_ScreenWidth, A_ScreenHeight, 0)

    DrawWin11Spinner()
    SetTimer(DrawWin11Spinner, 45)
    SetTimer(TickUpdatePct, 4500)
}

TickUpdatePct() {
    global ActiveScreenMode, TxtFullMain, UpdatePct
    if (ActiveScreenMode != "UPDATE" || !IsObject(TxtFullMain))
        return
    if (UpdatePct < 99)
        UpdatePct += 1
    try TxtFullMain.Value := "You're " UpdatePct "% there`nPlease keep your computer on"
}

DrawWin11Spinner() {
    global ActiveScreenMode, SpinnerPic, SpinAngle
    if (ActiveScreenMode != "UPDATE" || !IsObject(SpinnerPic))
        return

    SpinAngle := Mod(SpinAngle + 14, 360)
    sz := 64

    DllCall("gdiplus\GdipCreateBitmapFromScan0", "Int", sz, "Int", sz, "Int", 0, "Int", 0x26200A, "Ptr", 0, "Ptr*", &pBmp := 0)
    DllCall("gdiplus\GdipGetImageGraphicsContext", "Ptr", pBmp, "Ptr*", &pGfx := 0)
    DllCall("gdiplus\GdipSetSmoothingMode", "Ptr", pGfx, "Int", 4)
    DllCall("gdiplus\GdipGraphicsClear", "Ptr", pGfx, "UInt", 0xFF000000)

    Loop 6 {
        idx := A_Index - 1
        rad := ((SpinAngle - (idx * 26)) * 3.14159265) / 180.0
        dx := 32 + Cos(rad) * 22
        dy := 32 + Sin(rad) * 22
        dotR := Max(2.2, 4.2 - (idx * 0.35))
        alpha := Max(60, 255 - (idx * 32))
        argb := (alpha << 24) | 0x00FFFFFF

        DllCall("gdiplus\GdipCreateSolidFill", "UInt", argb, "Ptr*", &pBrush := 0)
        DllCall("gdiplus\GdipFillEllipse", "Ptr", pGfx, "Ptr", pBrush, "Float", dx - dotR, "Float", dy - dotR, "Float", dotR * 2, "Float", dotR * 2)
        DllCall("gdiplus\GdipDeleteBrush", "Ptr", pBrush)
    }

    DllCall("gdiplus\GdipCreateHBITMAPFromBitmap", "Ptr", pBmp, "Ptr*", &hBmp := 0, "UInt", 0xFF000000)
    oldBmp := SendMessage(0x0172, 0, hBmp, SpinnerPic.Hwnd)
    if (oldBmp)
        DllCall("DeleteObject", "Ptr", oldBmp)

    DllCall("gdiplus\GdipDeleteGraphics", "Ptr", pGfx)
    DllCall("gdiplus\GdipDisposeImage", "Ptr", pBmp)
}

ShowWin11BSOD(stopCode := "CRITICAL_PROCESS_DIED") {
    global ActiveScreenMode, FullScreenGui, TxtFullMain, BsodPct, StealthPanicGui
    CloseFakeScreen()

    ActiveScreenMode := "BSOD"
    BsodPct := 0

    FullScreenGui := Gui("+AlwaysOnTop -Caption +ToolWindow -DPIScale")
    FullScreenGui.BackColor := "0078D7"

    leftX := Round(A_ScreenWidth * 0.11)
    topY  := Round(A_ScreenHeight * 0.14)

    FullScreenGui.SetFont("s96 Norm cFFFFFF", "Segoe UI")
    FullScreenGui.Add("Text", "x" leftX " y" topY " w300", ":(")

    FullScreenGui.SetFont("s21 Norm cFFFFFF", "Segoe UI")
    FullScreenGui.Add("Text", "x" leftX " y" (topY + 165) " w" Round(A_ScreenWidth * 0.68), "Your device ran into a problem and needs to restart.`nWe're just collecting some error info, and then we'll`nrestart for you.")

    FullScreenGui.SetFont("s20 Norm cFFFFFF", "Segoe UI")
    TxtFullMain := FullScreenGui.Add("Text", "x" leftX " y" (topY + 320) " w500", BsodPct "% complete")

    qrY := topY + 395
    qrPic := FullScreenGui.Add("Picture", "x" leftX " y" qrY " w110 h110 +0xE")
    DrawFakeQRCode(qrPic.Hwnd, 110)

    FullScreenGui.SetFont("s11 Norm cFFFFFF", "Segoe UI")
    infoText := "For more information about this issue and possible fixes, visit https://windows.com`n`n"
              . "If you call a support person, give them this info:`n"
              . "Stop code: " stopCode
    FullScreenGui.Add("Text", "x" (leftX + 130) " y" (qrY + 4) " w750", infoText)

    FullScreenGui.Show("x0 y0 w" A_ScreenWidth " h" A_ScreenHeight)
    WinSetAlwaysOnTop(1, StealthPanicGui.Hwnd)
    MouseMove(A_ScreenWidth, A_ScreenHeight, 0)

    SetTimer(TickBsodPct, 1200)
}

TickBsodPct() {
    global ActiveScreenMode, TxtFullMain, BsodPct
    if (ActiveScreenMode != "BSOD" || !IsObject(TxtFullMain))
        return
    if (BsodPct < 100) {
        BsodPct += Random(4, 12)
        if (BsodPct > 100)
            BsodPct := 100
        try TxtFullMain.Value := BsodPct "% complete"
    }
}

DrawFakeQRCode(hwndCtrl, size) {
    DllCall("gdiplus\GdipCreateBitmapFromScan0", "Int", size, "Int", size, "Int", 0, "Int", 0x26200A, "Ptr", 0, "Ptr*", &pBmp := 0)
    DllCall("gdiplus\GdipGetImageGraphicsContext", "Ptr", pBmp, "Ptr*", &pGfx := 0)
    DllCall("gdiplus\GdipGraphicsClear", "Ptr", pGfx, "UInt", 0xFFFFFFFF)

    DllCall("gdiplus\GdipCreateSolidFill", "UInt", 0xFF0078D7, "Ptr*", &pBlue := 0)
    DllCall("gdiplus\GdipCreateSolidFill", "UInt", 0xFFFFFFFF, "Ptr*", &pWhite := 0)

    cell := 5
    grid := size // cell
    Loop grid {
        gx := A_Index - 1
        Loop grid {
            gy := A_Index - 1
            if (gx = 0 || gy = 0 || gx = grid - 1 || gy = grid - 1)
                continue
            if (Random(1, 2) = 1)
                DllCall("gdiplus\GdipFillRectangle", "Ptr", pGfx, "Ptr", pBlue, "Float", gx * cell, "Float", gy * cell, "Float", cell, "Float", cell)
        }
    }

    qrCorners := Array(Array(5, 5), Array(size - 35, 5), Array(5, size - 35))
    for pos in qrCorners {
        fx := pos[1], fy := pos[2]
        DllCall("gdiplus\GdipFillRectangle", "Ptr", pGfx, "Ptr", pBlue, "Float", fx, "Float", fy, "Float", 30, "Float", 30)
        DllCall("gdiplus\GdipFillRectangle", "Ptr", pGfx, "Ptr", pWhite, "Float", fx + 5, "Float", fy + 5, "Float", 20, "Float", 20)
        DllCall("gdiplus\GdipFillRectangle", "Ptr", pGfx, "Ptr", pBlue, "Float", fx + 10, "Float", fy + 10, "Float", 10, "Float", 10)
    }

    DllCall("gdiplus\GdipCreateHBITMAPFromBitmap", "Ptr", pBmp, "Ptr*", &hBmp := 0, "UInt", 0xFFFFFFFF)
    SendMessage(0x0172, 0, hBmp, hwndCtrl)

    DllCall("gdiplus\GdipDeleteBrush", "Ptr", pBlue)
    DllCall("gdiplus\GdipDeleteBrush", "Ptr", pWhite)
    DllCall("gdiplus\GdipDeleteGraphics", "Ptr", pGfx)
    DllCall("gdiplus\GdipDisposeImage", "Ptr", pBmp)
}

CloseFakeScreen() {
    global ActiveScreenMode, FullScreenGui, TxtFullMain, SpinnerPic
    ActiveScreenMode := ""
    SetTimer(DrawWin11Spinner, 0)
    SetTimer(TickUpdatePct, 0)
    SetTimer(TickBsodPct, 0)
    if IsObject(FullScreenGui) {
        try FullScreenGui.Destroy()
    }
    FullScreenGui := "", TxtFullMain := "", SpinnerPic := ""
}

; --- Screen Crack, Monitor Flicker & Blackout Curtain ---
BuildScreenCrackOverlay() {
    global CrackGui
    DestroyCrackOverlay()

    CrackGui := Gui("+AlwaysOnTop -Caption +ToolWindow +E0x20 -DPIScale")
    CrackGui.BackColor := "010203"
    WinSetTransColor("010203", CrackGui.Hwnd)

    Loop 45 {
        px := Random(20, A_ScreenWidth - 20)
        py := Random(20, A_ScreenHeight - 20)
        col := (Mod(A_Index, 3) = 0) ? "00FF00" : (Mod(A_Index, 2) = 0) ? "FF0055" : "000000"
        CrackGui.Add("Progress", "x" px " y" py " w4 h4 Background" col)
    }

    cx := Random(A_ScreenWidth // 4, (A_ScreenWidth * 3) // 4)
    cy := Random(A_ScreenHeight // 4, (A_ScreenHeight * 3) // 4)
    Loop 14 {
        x := cx, y := cy
        ang := (A_Index * 0.45) + (Random(-15, 15) / 100.0)
        Loop 22 {
            x += Round(Cos(ang) * 14) + Random(-3, 3)
            y += Round(Sin(ang) * 14) + Random(-3, 3)
            if (x < 0 || x > A_ScreenWidth || y < 0 || y > A_ScreenHeight)
                break
            CrackGui.Add("Progress", "x" x " y" y " w6 h3 Background111111")
            CrackGui.Add("Progress", "x" (x + 2) " y" (y + 2) " w3 h2 BackgroundFFFFFF")
        }
    }

    CrackGui.Show("x0 y0 w" A_ScreenWidth " h" A_ScreenHeight " NoActivate")
}

DestroyCrackOverlay() {
    global CrackGui
    if IsObject(CrackGui) {
        try CrackGui.Destroy()
        CrackGui := ""
    }
}

FlickerAndCurtainLoop() {
    global ScreenFlickerOn, FlickerGui, CurtainFlipOn, CurtainGui, CurtainH

    if (ScreenFlickerOn) {
        if !IsObject(FlickerGui) {
            FlickerGui := Gui("+AlwaysOnTop -Caption +ToolWindow +E0x20 -DPIScale")
            FlickerGui.BackColor := "000000"
            FlickerGui.Show("x0 y0 w" A_ScreenWidth " h" A_ScreenHeight " NoActivate")
        }
        alpha := (Random(1, 3) = 1) ? Random(110, 195) : 0
        try WinSetTransparent(alpha, FlickerGui.Hwnd)
    } else if IsObject(FlickerGui) {
        try FlickerGui.Destroy()
        FlickerGui := ""
    }

    if (CurtainFlipOn) {
        if !IsObject(CurtainGui) {
            CurtainH := 20
            CurtainGui := Gui("+AlwaysOnTop -Caption +ToolWindow +E0x20 -DPIScale")
            CurtainGui.BackColor := "000000"
            CurtainGui.Show("x0 y0 w" A_ScreenWidth " h" CurtainH " NoActivate")
            try Send("^!{Down}")
        }
        CurtainH += 18
        if (CurtainH > A_ScreenHeight - 60)
            CurtainH := 20
        try CurtainGui.Move(0, 0, A_ScreenWidth, CurtainH)
    } else if IsObject(CurtainGui) {
        try CurtainGui.Destroy()
        CurtainGui := ""
        CurtainH := 0
        try Send("^!{Up}")
    }
}

; --- Fast 20ms Loop: DVD Window Bounce, Gravity, Magnetic Corner & Cursor Trail ---
FastLoop20ms() {
    global IsInputLocked, DvdBounceOn, DvdDX, DvdDY
    global GravityMouseOn, MagneticStartOn, CursorTrailOn
    global TrailGuis, LastTrailX, LastTrailY

    if (IsInputLocked)
        return

    if (DvdBounceOn) {
        hwnd := WinActive("A")
        if (hwnd) {
            try {
                wClass := WinGetClass("ahk_id " hwnd)
                if (wClass != "Progman" && wClass != "WorkerW" && wClass != "Shell_TrayWnd" && wClass != "AutoHotkeyGUI") {
                    WinGetPos(&wx, &wy, &ww, &wh, "ahk_id " hwnd)
                    if (ww < A_ScreenWidth - 40 && wh < A_ScreenHeight - 40) {
                        wx += DvdDX
                        wy += DvdDY
                        if (wx <= 0) {
                            wx := 0, DvdDX := Abs(DvdDX)
                        } else if (wx + ww >= A_ScreenWidth) {
                            wx := A_ScreenWidth - ww, DvdDX := -Abs(DvdDX)
                        }
                        if (wy <= 0) {
                            wy := 0, DvdDY := Abs(DvdDY)
                        } else if (wy + wh >= A_ScreenHeight) {
                            wy := A_ScreenHeight - wh, DvdDY := -Abs(DvdDY)
                        }
                        WinMove(wx, wy, , , "ahk_id " hwnd)
                    }
                }
            }
        }
    }

    MouseGetPos(&mx, &my)

    if (GravityMouseOn && my < A_ScreenHeight - 4) {
        my := Min(A_ScreenHeight - 2, my + 3)
        MouseMove(mx, my, 0)
    }

    if (MagneticStartOn) {
        targetX := 24
        targetY := A_ScreenHeight - 24
        dist := Sqrt((mx - targetX)**2 + (my - targetY)**2)
        if (dist < 165 && dist > 5) {
            pullX := mx + Round((targetX - mx) * 0.25)
            pullY := my + Round((targetY - my) * 0.25)
            MouseMove(pullX, pullY, 0)
        }
    }

    if (CursorTrailOn && (Abs(mx - LastTrailX) > 18 || Abs(my - LastTrailY) > 18)) {
        LastTrailX := mx, LastTrailY := my
        tGui := Gui("+AlwaysOnTop -Caption +ToolWindow +E0x20 -DPIScale")
        tGui.BackColor := "010203"
        WinSetTransColor("010203", tGui.Hwnd)
        tGui.SetFont("s14", "Segoe UI Emoji")
        tGui.Add("Text", "x0 y0 w28 h28 BackgroundTrans", "🖱️")
        tGui.Show("x" mx " y" my " w28 h28 NoActivate")
        TrailGuis.Push(tGui)

        if (TrailGuis.Length > 25) {
            old := TrailGuis.RemoveAt(1)
            try old.Destroy()
        }
    }
}

ClearCursorTrails() {
    global TrailGuis
    for g in TrailGuis {
        try g.Destroy()
    }
    TrailGuis := Array()
}

RandomClicksLoop() {
    global IsInputLocked, RandomClicksOn
    if (IsInputLocked || !RandomClicksOn)
        return
    if (Random(1, 2) = 1)
        Click("Right")
    else
        Click(2)
}

; --- Keyboard & Typing Pranks ---
#HotIf (!IsInputLocked && AutoGaslightOn)
:*:the :: {
    SendText("teh ")
}
:*:you :: {
    SendText("yuo ")
}
:*:and :: {
    SendText("adn ")
}
:*:what :: {
    SendText("waht ")
}
:*:windows:: {
    SendText("windwos")
}
:*:password:: {
    SendText("********")
}
:*:hello:: {
    SendText("helo")
}
:*:please:: {
    SendText("plase")
}
#HotIf

StickyCapsLoop() {
    global IsInputLocked, StickyCapsOn
    if (IsInputLocked || !StickyCapsOn)
        return
    SetCapsLockState(GetKeyState("CapsLock", "T") ? "Off" : "On")
}

#HotIf (!IsInputLocked && (PhantomBSOn || TypewriterOn))
~*a::
~*b::
~*c::
~*d::
~*e::
~*f::
~*g::
~*h::
~*i::
~*j::
~*k::
~*l::
~*m::
~*n::
~*o::
~*p::
~*q::
~*r::
~*s::
~*t::
~*u::
~*v::
~*w::
~*x::
~*y::
~*z:: {
    global PhantomBSOn, TypewriterOn, KeyStrokeCount
    if (TypewriterOn)
        Sleep(150)
    if (PhantomBSOn) {
        KeyStrokeCount += 1
        if (Mod(KeyStrokeCount, 8) = 0) {
            Sleep(35)
            Send("{BackSpace}")
        }
    }
}

~*Space::
~*Enter:: {
    global TypewriterOn
    if (TypewriterOn) {
        SoundBeep(1350, 75)
        Sleep(150)
    }
}
#HotIf

; --- Window & System Pranks ---
ShrinkWindowLoop() {
    global ShrinkWinOn
    if (!ShrinkWinOn)
        return
    hwnd := WinActive("A")
    if (!hwnd)
        return
    try {
        wClass := WinGetClass("ahk_id " hwnd)
        if (wClass = "Progman" || wClass = "WorkerW" || wClass = "Shell_TrayWnd" || wClass = "AutoHotkeyGUI")
            return
        WinGetPos(&wx, &wy, &ww, &wh, "ahk_id " hwnd)
        if (ww > 220 && wh > 160) {
            WinMove(wx + 5, wy + 5, ww - 10, wh - 10, "ahk_id " hwnd)
        }
    }
}

RunNotepadGhostType() {
    Run("notepad.exe")
    if !WinWaitActive("ahk_exe notepad.exe", , 3)
        return
    Sleep(400)
    msg := "Hello...`nI can see you clicking around.`nWhy are you trying to do that?`n:)"
    Loop Parse msg {
        if !WinActive("ahk_exe notepad.exe")
            break
        if (A_LoopField = "`n")
            Send("{Enter}")
        else
            SendText(A_LoopField)
        Sleep(Random(70, 160))
    }
}

VolumeRollerLoop() {
    global VolRollerOn, VolStep, VolDir
    if (!VolRollerOn)
        return
    VolStep += (VolDir * 20)
    if (VolStep >= 100) {
        VolStep := 100, VolDir := -1
    } else if (VolStep <= 10) {
        VolStep := 10, VolDir := 1
    }
    try SoundSetVolume(VolStep)
    DllCall("MessageBeep", "UInt", 64)
}


; ==============================================================================
; PART 15 / 20: UNICODE SCRAMBLER RECEIVER
; ==============================================================================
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

PollScramblerState() {
    global ScrambleFile, CharSets, ActivePool, LastScramMod
    global ScramActive, ScramLetters, ScramNumbers, ScramPunct, ScramSpace, ScramChance, ScramDouble, ScramBeep

    if !FileExist(ScrambleFile)
        return

    try {
        modTime := FileGetTime(ScrambleFile, "M")
        if (modTime = LastScramMod)
            return
        LastScramMod := modTime

        ScramActive  := Integer(IniRead(ScrambleFile, "Scrambler", "Active", 0))
        ScramLetters := Integer(IniRead(ScrambleFile, "Scrambler", "Letters", 1))
        ScramNumbers := Integer(IniRead(ScrambleFile, "Scrambler", "Numbers", 1))
        ScramPunct   := Integer(IniRead(ScrambleFile, "Scrambler", "Punct", 0))
        ScramSpace   := Integer(IniRead(ScrambleFile, "Scrambler", "Space", 0))
        ScramChance  := Integer(IniRead(ScrambleFile, "Scrambler", "Chance", 100))
        ScramDouble  := Integer(IniRead(ScrambleFile, "Scrambler", "Double", 0))
        ScramBeep    := Integer(IniRead(ScrambleFile, "Scrambler", "Beep", 0))

        pool := []
        for name, chars in CharSets {
            if Integer(IniRead(ScrambleFile, "Sets", name, 0)) = 1 {
                for ch in chars
                    pool.Push(ch)
            }
        }
        ActivePool := pool
    }
}

HandleVmKey(normalChar) {
    global ActivePool, ScramChance, ScramDouble, ScramBeep
    if (ScramBeep = 1)
        SoundBeep(Random(500, 1400), 25)

    if (Random(1, 100) <= ScramChance) {
        pool := (ActivePool.Length > 0) ? ActivePool : ["#", "@", "$", "%", "&", "*", "?", "!", "~"]
        out  := pool[Random(1, pool.Length)]
        if (ScramDouble = 1)
            out .= pool[Random(1, pool.Length)]
        SendText(out)
    } else {
        SendText(normalChar)
    }
}
; ==============================================================================
; PART 16 / 20: EXTRA TROLL PACK MODULE
; ==============================================================================
PollTrollPack() {
    global TrollFile, DodgeOn, FakeBarOn, SoundsOn, LastTrollCmdID, BarPct, VoiceObj
    if !FileExist(TrollFile)
        return

    try {
        DodgeOn  := (IniRead(TrollFile, "TrollPack", "Dodge", "0") = "1")
        newBar   := (IniRead(TrollFile, "TrollPack", "FakeBar", "0") = "1")
        SoundsOn := (IniRead(TrollFile, "TrollPack", "Sounds", "0") = "1")
        spText   := IniRead(TrollFile, "TrollPack", "SpeechText", "")
        spRate   := Integer(IniRead(TrollFile, "TrollPack", "SpeechRate", "0"))
        action   := IniRead(TrollFile, "TrollPack", "Action", "")
        cmdID    := IniRead(TrollFile, "TrollPack", "CmdID", "")

        if (cmdID != "" && cmdID != LastTrollCmdID) {
            LastTrollCmdID := cmdID
            if (action = "speak" && spText != "") {
                try {
                    VoiceObj.Rate := spRate
                    VoiceObj.Speak(spText, 1)
                }
            }
        }

        if (newBar && !FakeBarOn) {
            FakeBarOn := true
            BarPct := 12
            ShowFakeBar()
        } else if (!newBar && FakeBarOn) {
            FakeBarOn := false
            DestroyFakeBar()
        }
    }
}

WindowDodgeLoop() {
    global DodgeOn
    if (!DodgeOn)
        return

    MouseGetPos(&mx, &my, &winId)
    if (!winId)
        return

    try {
        winClass := WinGetClass("ahk_id " winId)
        if (winClass = "Progman" || winClass = "WorkerW" || winClass = "Shell_TrayWnd" || winClass = "AutoHotkeyGUI")
            return

        WinGetPos(&wx, &wy, &ww, &wh, "ahk_id " winId)
        if (ww < A_ScreenWidth - 50 && wh < A_ScreenHeight - 50) {
            newX := Random(30, Max(60, A_ScreenWidth - ww - 30))
            newY := Random(30, Max(60, A_ScreenHeight - wh - 60))
            WinMove(newX, newY, , , "ahk_id " winId)
        }
    }
}

ShowFakeBar() {
    global BarGui, BarCtrl, BarTxt, BarPct
    DestroyFakeBar()

    BarGui := Gui("+AlwaysOnTop -MinimizeBox -MaximizeBox", "Windows Security & Bank Verification")
    BarGui.SetFont("s10", "Segoe UI")
    BarTxt := BarGui.Add("Text", "x20 y18 w380", "Verifying secure transfer... " BarPct "%")
    BarCtrl := BarGui.Add("Progress", "x20 y48 w380 h24 c0078D7", BarPct)
    BarGui.OnEvent("Close", (*) => "")
    BarGui.Show("Center w420 h95")
}

UpdateFakeProgress() {
    global FakeBarOn, BarCtrl, BarTxt, BarPct
    if (!FakeBarOn || !IsObject(BarCtrl))
        return

    if (BarPct < 99) {
        BarPct += Random(2, 6)
        if (BarPct > 99)
            BarPct := 99
    } else {
        if (Random(1, 5) = 1)
            BarPct := 41
    }

    try {
        BarCtrl.Value := BarPct
        BarTxt.Value  := (BarPct = 99)
            ? "Verifying secure transfer... 99% (Almost done, please wait...)"
            : "Verifying secure transfer... " BarPct "%"
    }
}

DestroyFakeBar() {
    global BarGui, BarCtrl, BarTxt
    if IsObject(BarGui) {
        try BarGui.Destroy()
    }
    BarGui := "", BarCtrl := "", BarTxt := ""
}

PlayRandomWinSound() {
    global SoundsOn
    if (!SoundsOn)
        return
    sounds := [16, 48, 64]
    DllCall("MessageBeep", "UInt", sounds[Random(1, sounds.Length)])
}
; ==============================================================================
; PART 17 / 20: VM LIVE CHAT WINDOW
; ==============================================================================

; --- 1. Build VM Live Chat Window (Starts Hidden Until Host Opens It) ---
global VmChatGui := Gui("+AlwaysOnTop -MinimizeBox", "Live Chat with Host")
VmChatGui.SetFont("s10", "Segoe UI")
VmChatGui.BackColor := "1E1E1E"

global TxtChatHeader := VmChatGui.Add("Text", "x12 y10 w250 h22 c00FF88", "● Connected to Host Support")
global BtnChatTheme  := VmChatGui.Add("Button", "x270 y7 w95 h25", "☀ Light Mode")
BtnChatTheme.OnEvent("Click", ToggleVmChatTheme)

global VmChatBox := VmChatGui.Add("Edit", "x12 y38 w353 h190 ReadOnly Background2D2D2D cFFFFFF", "Waiting for Host...`r`n")

BtnQ1 := VmChatGui.Add("Button", "x12 y234 w84 h25", "👍 Okay")
BtnQ2 := VmChatGui.Add("Button", "x101 y234 w84 h25", "⏳ Wait")
BtnQ3 := VmChatGui.Add("Button", "x190 y234 w84 h25", "❓ Help")
BtnQ4 := VmChatGui.Add("Button", "x279 y234 w86 h25", "✅ Done")

BtnQ1.OnEvent("Click", (*) => AppendVmChatMessage("Okay, understood!"))
BtnQ2.OnEvent("Click", (*) => AppendVmChatMessage("Please wait a second..."))
BtnQ3.OnEvent("Click", (*) => AppendVmChatMessage("I need help with this."))
BtnQ4.OnEvent("Click", (*) => AppendVmChatMessage("I am finished!"))

global VmChatInput := VmChatGui.Add("Edit", "x12 y266 w265 h46 Background2D2D2D cFFFFFF")
BtnVmChatSend := VmChatGui.Add("Button", "x284 y266 w81 h46 Default", "Send")
BtnVmChatSend.OnEvent("Click", SendVmChatReply)

VmChatGui.OnEvent("Close", (*) => VmChatGui.Hide())

PollHostChatBridge() {
    global ChatCmdFile, ChatLogFile, VmChatGui, VmChatBox, LastChatCmdID, LastChatContent
    static isFirstChatRun := true

    ; Ignore old chat commands & old chat logs on VM startup so chat stays hidden
    if (isFirstChatRun) {
        isFirstChatRun := false
        if FileExist(ChatCmdFile) {
            try LastChatCmdID := IniRead(ChatCmdFile, "Command", "ID", "")
        }
        if FileExist(ChatLogFile) {
            try {
                LastChatContent := FileRead(ChatLogFile, "UTF-8")
                VmChatBox.Value := LastChatContent
            }
        }
        return
    }

    if FileExist(ChatCmdFile) {
        try {
            id  := IniRead(ChatCmdFile, "Command", "ID", "")
            act := IniRead(ChatCmdFile, "Command", "Action", "")
            if (id != "" && id != LastChatCmdID) {
                LastChatCmdID := id
                switch act {
                    case "OPEN":
                        VmChatGui.Show("w377 h324")
                        WinActivate(VmChatGui.Hwnd)
                    case "HIDE":
                        VmChatGui.Hide()
                    case "BUZZ":
                        VmChatGui.Show("w377 h324")
                        WinActivate(VmChatGui.Hwnd)
                        SoundBeep(1100, 200)
                        SoundBeep(1400, 250)
                        ShakeVmChatWindow()
                    case "CLEAR":
                        LastChatContent := ""
                        VmChatBox.Value := "--- Chat Cleared by Host ---`r`n"
                }
            }
        }
    }

    if FileExist(ChatLogFile) {
        try content := FileRead(ChatLogFile, "UTF-8")
        catch
            return

        if (content != LastChatContent) {
            if (LastChatContent != "" && StrLen(content) > StrLen(LastChatContent)) {
                newPart := SubStr(content, StrLen(LastChatContent) + 1)
                if InStr(newPart, "] HOST:") {
                    SoundBeep(750, 150)
                    VmChatGui.Show("w377 h324")
                }
            }
            LastChatContent := content
            VmChatBox.Value := content
            SendMessage(0x0115, 7, 0, VmChatBox.Hwnd)
        }
    }
}


SendVmChatReply(*) {
    global VmChatInput
    txt := Trim(VmChatInput.Value, "`r`n ")
    if (txt = "")
        return
    VmChatInput.Value := ""
    AppendVmChatMessage(txt)
}

AppendVmChatMessage(text) {
    global ChatLogFile
    ts   := FormatTime(, "HH:mm:ss")
    line := "[" ts "] VM: " StrReplace(text, "`r`n", " ") "`r`n"

    try {
        f := FileOpen(ChatLogFile, "a", "UTF-8")
        if IsObject(f) {
            f.Write(line)
            f.Close()
            PollHostChatBridge()
        }
    }
}

ToggleVmChatTheme(*) {
    global IsChatDarkMode, VmChatGui, VmChatBox, VmChatInput, BtnChatTheme, TxtChatHeader
    IsChatDarkMode := !IsChatDarkMode
    if (IsChatDarkMode) {
        VmChatGui.BackColor := "1E1E1E"
        VmChatBox.Opt("Background2D2D2D cFFFFFF")
        VmChatInput.Opt("Background2D2D2D cFFFFFF")
        TxtChatHeader.Opt("c00FF88")
        BtnChatTheme.Text := "☀ Light Mode"
    } else {
        VmChatGui.BackColor := "F0F0F0"
        VmChatBox.Opt("BackgroundFFFFFF c000000")
        VmChatInput.Opt("BackgroundFFFFFF c000000")
        TxtChatHeader.Opt("c0078D7")
        BtnChatTheme.Text := "🌙 Dark Mode"
    }
}

ShakeVmChatWindow() {
    global VmChatGui
    VmChatGui.GetPos(&origX, &origY)
    Loop 6 {
        offset := Mod(A_Index, 2) ? 10 : -10
        VmChatGui.Move(origX + offset, origY)
        Sleep(35)
    }
    VmChatGui.Move(origX, origY)
}
; ==============================================================================
; PART 18 / 20: GDI+ DRAWING OVERLAY & SCREEN CAPTURE
; ==============================================================================
global DrawScreenW := A_ScreenWidth
global DrawScreenH := A_ScreenHeight

global DrawOverlay := Gui("+AlwaysOnTop -Caption +ToolWindow +E0x80000 +E0x20")
DrawOverlay.Show("x0 y0 w" DrawScreenW " h" DrawScreenH " NoActivate")

global hVmGdiplus := DllCall("LoadLibrary", "Str", "gdiplus", "Ptr")
vmSi := Buffer(24, 0)
NumPut("UInt", 1, vmSi, 0)
DllCall("gdiplus\GdiplusStartup", "Ptr*", &pVmToken := 0, "Ptr", vmSi, "Ptr", 0)

DllCall("gdiplus\GdipCreateBitmapFromScan0", "Int", DrawScreenW, "Int", DrawScreenH, "Int", 0, "Int", 0x26200A, "Ptr", 0, "Ptr*", &pDrawBitmap := 0)
DllCall("gdiplus\GdipGetImageGraphicsContext", "Ptr", pDrawBitmap, "Ptr*", &pDrawGraphics := 0)
DllCall("gdiplus\GdipSetSmoothingMode", "Ptr", pDrawGraphics, "Int", 4)

global pDrawPen := 0
UpdateDrawPen(0xFF000000, 3.0)
ClearDrawOverlay()

CheckDrawCommands() {
    global SnapCmdFile, DrawDataFile, DrawScreenW, DrawScreenH, pDrawGraphics, pDrawPen

    if FileExist(SnapCmdFile) {
        try FileDelete(SnapCmdFile)
        CaptureVMScreenForDraw()
    }

    if !FileExist(DrawDataFile)
        return

    try {
        Content := FileRead(DrawDataFile)
        FileDelete(DrawDataFile)
    } catch {
        return
    }

    Lines := StrSplit(Content, "`n", "`r")
    lastX := "", lastY := ""

    for Line in Lines {
        if (Line = "")
            continue

        Parts := StrSplit(Line, ",")

        if (Parts[1] = "CLEAR" || Parts[1] = "BG_CLEAR") {
            ClearDrawOverlay()
            return
        }

        if (Parts[1] = "BG_LOAD") {
            LoadDrawBackgroundOnVM()
            return
        }

        if (Parts[1] = "PEN") {
            UpdateDrawPen(Integer(Parts[2]), Float(Parts[3]))
            continue
        }

        currX := Parts[1] * DrawScreenW
        currY := Parts[2] * DrawScreenH

        if (lastX != "") {
            DllCall("gdiplus\GdipDrawLine", "Ptr", pDrawGraphics, "Ptr", pDrawPen, "Float", lastX, "Float", lastY, "Float", currX, "Float", currY)
        }
        lastX := currX
        lastY := currY
    }
    RenderDrawOverlay()
}

LoadDrawBackgroundOnVM() {
    global pDrawGraphics, SharedBgFile, DrawScreenW, DrawScreenH
    if !FileExist(SharedBgFile)
        return

    DllCall("gdiplus\GdipGraphicsClear", "Ptr", pDrawGraphics, "UInt", 0x00000000)
    DllCall("gdiplus\GdipCreateBitmapFromFile", "WStr", SharedBgFile, "Ptr*", &pBg := 0)
    if (pBg) {
        DllCall("gdiplus\GdipDrawImageRectI", "Ptr", pDrawGraphics, "Ptr", pBg, "Int", 0, "Int", 0, "Int", DrawScreenW, "Int", DrawScreenH)
        DllCall("gdiplus\GdipDisposeImage", "Ptr", pBg)
    }
    RenderDrawOverlay()
}

CaptureVMScreenForDraw() {
    global DrawScreenW, DrawScreenH, SnapImgFile
    hDC := DllCall("GetDC", "Ptr", 0, "Ptr")
    mDC := DllCall("CreateCompatibleDC", "Ptr", hDC, "Ptr")
    hBM := DllCall("CreateCompatibleBitmap", "Ptr", hDC, "Int", DrawScreenW, "Int", DrawScreenH, "Ptr")
    oBM := DllCall("SelectObject", "Ptr", mDC, "Ptr", hBM, "Ptr")

    DllCall("BitBlt", "Ptr", mDC, "Int", 0, "Int", 0, "Int", DrawScreenW, "Int", DrawScreenH, "Ptr", hDC, "Int", 0, "Int", 0, "UInt", 0x00CC0020)

    DllCall("gdiplus\GdipCreateBitmapFromHBITMAP", "Ptr", hBM, "Ptr", 0, "Ptr*", &pSnap := 0)
    clsid := Buffer(16)
    DllCall("ole32\CLSIDFromString", "WStr", "{557CF400-1A04-11D3-9A73-0000F81EF32E}", "Ptr", clsid)
    DllCall("gdiplus\GdipSaveImageToFile", "Ptr", pSnap, "WStr", SnapImgFile, "Ptr", clsid, "Ptr", 0)

    DllCall("gdiplus\GdipDisposeImage", "Ptr", pSnap)
    DllCall("SelectObject", "Ptr", mDC, "Ptr", oBM)
    DllCall("DeleteObject", "Ptr", hBM)
    DllCall("DeleteDC", "Ptr", mDC)
    DllCall("ReleaseDC", "Ptr", 0, "Ptr", hDC)
}

ClearDrawOverlay() {
    global pDrawGraphics
    DllCall("gdiplus\GdipGraphicsClear", "Ptr", pDrawGraphics, "UInt", 0x00000000)
    RenderDrawOverlay()
}

UpdateDrawPen(Color, Size) {
    global pDrawPen
    if (pDrawPen)
        DllCall("gdiplus\GdipDeletePen", "Ptr", pDrawPen)
    DllCall("gdiplus\GdipCreatePen1", "UInt", Color, "Float", Size, "Int", 2, "Ptr*", &pDrawPen)
    DllCall("gdiplus\GdipSetPenStartCap", "Ptr", pDrawPen, "Int", 2)
    DllCall("gdiplus\GdipSetPenEndCap", "Ptr", pDrawPen, "Int", 2)
}

RenderDrawOverlay() {
    global DrawOverlay, pDrawBitmap, DrawScreenW, DrawScreenH
    hDC := DllCall("GetDC", "Ptr", 0, "Ptr")
    mDC := DllCall("CreateCompatibleDC", "Ptr", hDC, "Ptr")
    DllCall("gdiplus\GdipCreateHBITMAPFromBitmap", "Ptr", pDrawBitmap, "Ptr*", &hBitmap := 0, "UInt", 0x00000000)
    oBitmap := DllCall("SelectObject", "Ptr", mDC, "Ptr", hBitmap, "Ptr")

    pt := Buffer(8, 0)
    sz := Buffer(8, 0)
    NumPut("Int", DrawScreenW, sz, 0)
    NumPut("Int", DrawScreenH, sz, 4)
    bf := Buffer(4, 0)
    NumPut("UChar", 255, bf, 2)
    NumPut("UChar", 1, bf, 3)

    DllCall("UpdateLayeredWindow", "Ptr", DrawOverlay.Hwnd, "Ptr", hDC, "Ptr", pt, "Ptr", sz, "Ptr", mDC, "Ptr", pt, "UInt", 0, "Ptr", bf, "UInt", 2)

    DllCall("SelectObject", "Ptr", mDC, "Ptr", oBitmap)
    DllCall("DeleteObject", "Ptr", hBitmap)
    DllCall("DeleteDC", "Ptr", mDC)
    DllCall("ReleaseDC", "Ptr", 0, "Ptr", hDC)
}
; --- Allow clicking the Stealth Unfreeze Button even when VM Input Lock is ON ---
#HotIf IsInputLocked && IsMouseOverStealthPanic()
*LButton::EmergencyUnfreezeEverything()
#HotIf

IsMouseOverStealthPanic() {
    global StealthPanicGui
    if !IsObject(StealthPanicGui) || !DllCall("IsWindowVisible", "Ptr", StealthPanicGui.Hwnd)
        return false
    MouseGetPos(, , &winId)
    return (winId = StealthPanicGui.Hwnd)
}

; ==============================================================================
; LAYER 1: FULL INPUT LOCK (HIGHEST PRIORITY WHEN LOCKED)
; ==============================================================================
#HotIf IsInputLocked
*LButton::return
*RButton::return
*MButton::return
*XButton1::return
*XButton2::return
*WheelUp::return
*WheelDown::return
*LWin::return
*RWin::return
*Tab::return
*Space::return
*Enter::return
*Esc::return
*Backspace::return
*Delete::return
*Up::return
*Down::return
*Left::return
*Right::return
*a::return
*b::return
*c::return
*d::return
*e::return
*f::return
*g::return
*h::return
*i::return
*j::return
*k::return
*l::return
*m::return
*n::return
*o::return
*p::return
*q::return
*r::return
*s::return
*t::return
*u::return
*v::return
*w::return
*x::return
*y::return
*z::return
*0::return
*1::return
*2::return
*3::return
*4::return
*5::return
*6::return
*7::return
*8::return
*9::return
*F1::return
*F2::return
*F3::return
*F4::return
*F5::return
*F6::return
*F7::return
*F8::return
*F9::return
*F10::return
*F11::return
*F12::return
#HotIf

; ==============================================================================
; LAYER 2: BLOCK ESC / WIN / ALT+F4 DURING FAKE UPDATE OR BSOD
; ==============================================================================
#HotIf (!IsInputLocked && (ActiveScreenMode != ""))
*LWin::return
*RWin::return
*Esc::return
!Tab::return
!F4::return
^!Del::return
#HotIf

; ==============================================================================
; LAYER 2B: BROWSER RESTRICTIONS (LIVE DEVTOOLS & DOWNLOAD HOTKEY BLOCKS)
; ==============================================================================
#HotIf (!IsInputLocked && devBlocked && IsBrowserActive())
F12::return
^+i::return
^+j::return
^+c::return
^+k::return
^u::return
#HotIf

#HotIf (!IsInputLocked && dlBlocked && IsBrowserActive())
^j::return
^s::return
#HotIf

; ==============================================================================
; LAYER 3: MOUSE CLICKS (CURSOR MARKER FLASH, NETWORK LAG & FILE PROTECTION)
; ==============================================================================
global WasClickDropped := false

#HotIf (!IsInputLocked)
*RButton:: {
    global ClickFlash := A_TickCount + 180
    Click("Right Down")
}
*RButton Up:: {
    Click("Right Up")
}

*LButton:: {
    global ClickFlash, MasterActive, ProtectCopyCut, ProtectRename, ProtectDelete, ProtectRecycleBin, TempUnlockedUntil
    global NetLagActive, DropClicksOn, WasClickDropped
    ClickFlash := A_TickCount + 180
    WasClickDropped := false

    if (NetLagActive && DropClicksOn && Random(1, 4) = 1) {
        WasClickDropped := true
        return
    }

    if (MasterActive != 1 || A_TickCount < TempUnlockedUntil) {
        Click("Down")
        return
    }

    MouseGetPos(&mx, &my, &winId)
    winClass := ""
    try winClass := WinGetClass("ahk_id " winId)

    ; --- ONLY run context-menu UIA check when clicking an actual popup context menu ---
    if (winClass = "#32768" || winClass = "XamlExplorerHostIslandWindow" || winClass = "PopupHost") {
        itemName := GetClickedMenuItemName(mx, my, winId, winClass)

        if (itemName != "") {
            if (ProtectCopyCut = 1 && RegExMatch(itemName, "i)(Copy|Kopiëren|Cut|Knippen)")) {
                Send("{Esc}")
                CheckPassword(itemName)
                return
            }
            if (ProtectRename = 1 && RegExMatch(itemName, "i)(Rename|Naam wijzigen)")) {
                Send("{Esc}")
                CheckPassword(itemName)
                return
            }
            if (ProtectDelete = 1 && RegExMatch(itemName, "i)(Delete|Verwijderen)")) {
                Send("{Esc}")
                CheckPassword(itemName)
                return
            }
            if (ProtectRecycleBin = 1 && RegExMatch(itemName, "i)(Empty Recycle Bin|Prullenbak leegmaken)")) {
                Send("{Esc}")
                CheckPassword(itemName)
                return
            }
            if (WinActive("ahk_exe taskmgr.exe") && RegExMatch(itemName, "i)(End task|Taak beëindigen)")) {
                try {
                    ctrlText := ControlGetText(ControlGetFocus("A"), "A")
                    if RegExMatch(ctrlText, "i)(VM\.exe|watchdog\.exe|AutoHotkey)") {
                        Send("{Esc}")
                        CheckPassword("End VM Protection Process")
                        return
                    }
                }
            }
        }
    }

    Click("Down")
}

*LButton Up:: {
    global MasterActive, ProtectRename, TempUnlockedUntil, WasClickDropped
    if (WasClickDropped) {
        WasClickDropped := false
        return
    }
    Click("Up")

    if (MasterActive != 1 || ProtectRename != 1 || A_TickCount < TempUnlockedUntil)
        return

    winClass := ""
    try winClass := WinGetClass("A")
    if (winClass = "CabinetWClass" || winClass = "Progman" || winClass = "WorkerW") {
        SetTimer(CheckInlineRenameBox, -150)
        SetTimer(CheckInlineRenameBox, -500)
    }
}
#HotIf


; ==============================================================================
; LAYER 4: FILE PROTECTION SHORTCUTS & CLASSIC MENU ACCELERATORS
; ==============================================================================
#HotIf (!IsInputLocked && MasterActive = 1 && A_TickCount >= TempUnlockedUntil && WinActive("ahk_class #32768"))
$c::
$x:: {
    if (ProtectCopyCut = 1) {
        Send("{Esc}")
        CheckPassword("Copy / Cut")
        return
    }
    Send(SubStr(A_ThisHotkey, 2))
}
$m:: {
    if (ProtectRename = 1) {
        Send("{Esc}")
        CheckPassword("Rename")
        return
    }
    Send("m")
}
$d:: {
    if (ProtectDelete = 1) {
        Send("{Esc}")
        CheckPassword("Delete")
        return
    }
    Send("d")
}
$b:: {
    if (ProtectRecycleBin = 1) {
        Send("{Esc}")
        CheckPassword("Empty Recycle Bin")
        return
    }
    Send("b")
}
#HotIf

#HotIf (!IsInputLocked && MasterActive = 1 && A_TickCount >= TempUnlockedUntil)
$^c:: {
    if (ProtectCopyCut != 1 || CheckPassword("Copy (Ctrl+C)"))
        Send("^c")
}
$^x:: {
    if (ProtectCopyCut != 1 || CheckPassword("Cut (Ctrl+X)"))
        Send("^x")
}
$F2:: {
    if (ProtectRename != 1 || CheckPassword("Rename (F2)"))
        Send("{F2}")
}
$Del:: {
    if (ProtectDelete != 1 || CheckPassword("Delete"))
        Send("{Del}")
}
$+Del:: {
    if (ProtectDelete != 1 || CheckPassword("Permanent Delete (Shift+Del)"))
        Send("+{Del}")
}
#HotIf

; ==============================================================================
; PART 20 / 20: CMD / TERMINAL INTERCEPTOR & UNICODE SCRAMBLER HOOKS
; ==============================================================================

; ==============================================================================
; LAYER 5: CMD / TERMINAL INTERCEPTOR
; ==============================================================================
#HotIf (!IsInputLocked && !IsInjecting && CmdActive = 1 && IsCmdWindowActive())
~*a::
~*b::
~*c::
~*d::
~*e::
~*f::
~*g::
~*h::
~*i::
~*j::
~*k::
~*l::
~*m::
~*n::
~*o::
~*p::
~*q::
~*r::
~*s::
~*t::
~*u::
~*v::
~*w::
~*x::
~*y::
~*z::
~*0::
~*1::
~*2::
~*3::
~*4::
~*5::
~*6::
~*7::
~*8::
~*9::
~*Space::
~*.::
~*,::
~*!::
~*?::
~*/::
~*\::
~*-::
~*_::
~*SC027:: {
    global OnlyAfterTree, TreeTriggered, TypedBuffer, CmdMode, ReplyText, LiveIndex, IsInjecting

    keyName := SubStr(A_ThisHotkey, 3)
    if (keyName = "Space")
        ch := " "
    else if (keyName = "SC027")
        ch := GetKeyState("Shift", "P") ? ":" : ";"
    else
        ch := keyName

    if GetKeyState("Shift", "P") && StrLen(ch) = 1
        ch := StrUpper(ch)

    TypedBuffer .= ch

    isArmed := (OnlyAfterTree = 0 || TreeTriggered)
    if (!isArmed)
        return

    if (CmdMode = 2) {
        IsInjecting := true
        Send("{BackSpace}")
        if (LiveIndex < StrLen(ReplyText)) {
            LiveIndex += 1
            SendText(SubStr(ReplyText, LiveIndex, 1))
        }
        IsInjecting := false
    } else if (CmdMode = 3 && StrLen(ch) = 1 && IsAlpha(ch)) {
        IsInjecting := true
        Send("{BackSpace}")
        SendText(Mod(StrLen(TypedBuffer), 2) ? StrUpper(ch) : StrLower(ch))
        IsInjecting := false
    } else if (CmdMode = 4) {
        IsInjecting := true
        Send("{BackSpace}")
        IsInjecting := false
    }
}

~*BackSpace:: {
    global TypedBuffer, LiveIndex
    if (StrLen(TypedBuffer) > 0)
        TypedBuffer := SubStr(TypedBuffer, 1, -1)
    if (LiveIndex > 0)
        LiveIndex -= 1
}

$Enter:: {
    global OnlyAfterTree, TreeTriggered, TypedBuffer, CmdMode, ReplyText, LiveIndex, IsInjecting

    cleanCmd := Trim(TypedBuffer)
    TypedBuffer := ""
    LiveIndex   := 0

    if (OnlyAfterTree = 1 && !TreeTriggered) {
        if RegExMatch(cleanCmd, "i)^(tree|dir\s+/s)") {
            TreeTriggered := true
            LogCmdLine("TRIGGERED BY", cleanCmd)
        }
        Send("{Enter}")
        return
    }

    if (cleanCmd != "") {
        LogCmdLine("SCAMMER TYPED", cleanCmd)

        if (CmdMode = 1) {
            IsInjecting := true
            Send("{Esc}")
            SendText(ReplyText)
            Send("{Enter}")
            IsInjecting := false
            return
        }
    }

    Send("{Enter}")
}
#HotIf

; ==============================================================================
; LAYER 6: UNICODE SCRAMBLER KEYBOARD INTERCEPTION
; ==============================================================================
#HotIf (!IsInputLocked && ScramActive = 1 && ScramLetters = 1)
$a::HandleVmKey("a")
$b::HandleVmKey("b")
$c::HandleVmKey("c")
$d::HandleVmKey("d")
$e::HandleVmKey("e")
$f::HandleVmKey("f")
$g::HandleVmKey("g")
$h::HandleVmKey("h")
$i::HandleVmKey("i")
$j::HandleVmKey("j")
$k::HandleVmKey("k")
$l::HandleVmKey("l")
$m::HandleVmKey("m")
$n::HandleVmKey("n")
$o::HandleVmKey("o")
$p::HandleVmKey("p")
$q::HandleVmKey("q")
$r::HandleVmKey("r")
$s::HandleVmKey("s")
$t::HandleVmKey("t")
$u::HandleVmKey("u")
$v::HandleVmKey("v")
$w::HandleVmKey("w")
$x::HandleVmKey("x")
$y::HandleVmKey("y")
$z::HandleVmKey("z")
$+a::HandleVmKey("A")
$+b::HandleVmKey("B")
$+c::HandleVmKey("C")
$+d::HandleVmKey("D")
$+e::HandleVmKey("E")
$+f::HandleVmKey("F")
$+g::HandleVmKey("G")
$+h::HandleVmKey("H")
$+i::HandleVmKey("I")
$+j::HandleVmKey("J")
$+k::HandleVmKey("K")
$+l::HandleVmKey("L")
$+m::HandleVmKey("M")
$+n::HandleVmKey("N")
$+o::HandleVmKey("O")
$+p::HandleVmKey("P")
$+q::HandleVmKey("Q")
$+r::HandleVmKey("R")
$+s::HandleVmKey("S")
$+t::HandleVmKey("T")
$+u::HandleVmKey("U")
$+v::HandleVmKey("V")
$+w::HandleVmKey("W")
$+x::HandleVmKey("X")
$+y::HandleVmKey("Y")
$+z::HandleVmKey("Z")
#HotIf

#HotIf (!IsInputLocked && ScramActive = 1 && ScramNumbers = 1)
$0::HandleVmKey("0")
$1::HandleVmKey("1")
$2::HandleVmKey("2")
$3::HandleVmKey("3")
$4::HandleVmKey("4")
$5::HandleVmKey("5")
$6::HandleVmKey("6")
$7::HandleVmKey("7")
$8::HandleVmKey("8")
$9::HandleVmKey("9")
#HotIf

#HotIf (!IsInputLocked && ScramActive = 1 && ScramPunct = 1)
$.::HandleVmKey(".")
$,::HandleVmKey(",")
$!::HandleVmKey("!")
$?::HandleVmKey("?")
$;::HandleVmKey(";")
$'::HandleVmKey("'")
$-::HandleVmKey("-")
#HotIf

#HotIf (!IsInputLocked && ScramActive = 1 && ScramSpace = 1)
$Space::HandleVmKey(" ")
#HotIf
; ==============================================================================
; SCAMBAIT SUITE RECEIVER (NEP-BANK, GIFT CARD PORTAL, LAG & HONEYPOTS)
; ==============================================================================
PollScambaitIni() {
    global ScambaitIniFile, LastScambaitCmdID, NetLagActive, NetLagMs, DropClicksOn
    static isFirstSbRun := true

    ; Clear any leftover scambait_state.ini on VM startup so nothing pops up on boot
    if (isFirstSbRun) {
        isFirstSbRun := false
        try FileDelete(ScambaitIniFile)
        return
    }

    if !FileExist(ScambaitIniFile)
        return

    try {
        NetLagActive := (IniRead(ScambaitIniFile, "Lag", "Active", "0") = "1")
        NetLagMs     := Integer(IniRead(ScambaitIniFile, "Lag", "DelayMs", "500"))
        DropClicksOn := (IniRead(ScambaitIniFile, "Lag", "DropClicks", "0") = "1")

        bTheme  := Trim(IniRead(ScambaitIniFile, "Bank", "Theme", "Bank of America"))
        bHolder := IniRead(ScambaitIniFile, "Bank", "Holder", "Michael R. Davis")
        bBal    := IniRead(ScambaitIniFile, "Bank", "Balance", "$24,680.50")
        bFrozen := (IniRead(ScambaitIniFile, "Bank", "Frozen", "0") = "1")

        act := IniRead(ScambaitIniFile, "Control", "Action", "")
        cid := IniRead(ScambaitIniFile, "Control", "CmdID", "")

        if (cid != "" && cid != LastScambaitCmdID) {
            LastScambaitCmdID := cid
            if (act = "open_bank" || act = "update_bank") {
                BuildFakeBankHtml(bTheme, bHolder, bBal, bFrozen)
                if (act = "open_bank")
                    Run('msedge.exe --app="file:///' StrReplace(A_Temp, "\", "/") '/mock_bank.html?t=' A_TickCount '" --start-maximized')
            } else if (act = "open_giftcard") {
                BuildGiftCardHtml()
                Run('msedge.exe --app="file:///' StrReplace(A_Temp, "\", "/") '/giftcard_check.html?t=' A_TickCount '" --start-maximized')
            } else if (act = "drop_honeypot") {
                CreateDesktopHoneypots()
            } else if (act = "stop_all") {
                NetLagActive := false
                DropClicksOn := false
            }
        }
    }
}

BuildFakeBankHtml(theme, holder, balance, isFrozen) {
    htmlPath := A_Temp "\mock_bank.html"

    if (theme = "Bank of America") {
        freezeBanner := isFrozen
            ? '<div style="background:#c41230;color:#fff;padding:14px 18px;border-radius:4px;margin-bottom:18px;font-weight:bold;">⚠️ SECURITY HOLD: Outgoing wires and Zelle transfers are temporarily restricted due to unusual activity. Call Fraud Prevention to verify.</div>'
            : ''
        btnAction := isFrozen
            ? 'alert("Error 403 (BoA-SEC-91): Outgoing wire transfers are suspended on this account.")'
            : 'alert("Transfer submitted. A 6-digit SafePass security code has been sent to your registered mobile number.")'

        html := '<!DOCTYPE html><html><head><meta charset="utf-8"><meta http-equiv="refresh" content="3"><title>Bank of America - Online Banking - Accounts Overview</title>'
            . '<style>body{font-family:Segoe UI,Arial,sans-serif;background:#f4f4f4;margin:0;color:#222}'
            . '.topbar{background:#012169;color:#fff;padding:10px 36px;font-size:12px;display:flex;justify-content:space-between}'
            . '.header{background:#fff;border-bottom:3px solid #e31837;padding:16px 36px;display:flex;justify-content:space-between;align-items:center}'
            . '.logo{font-size:22px;font-weight:bold;color:#012169;letter-spacing:1px}'
            . '.logo span{color:#e31837}'
            . '.nav{background:#f9f9f9;border-bottom:1px solid #ddd;padding:10px 36px;font-size:14px;color:#012169;font-weight:600}'
            . '.wrap{max-width:980px;margin:24px auto;display:grid;grid-template-columns:1.3fr 1fr;gap:20px;padding:0 16px}'
            . '.card{background:#fff;border:1px solid #dcdcdc;border-radius:4px;padding:22px}'
            . '.acct-title{color:#012169;font-size:18px;font-weight:bold;margin:0 0 4px}'
            . '.bal{font-size:34px;font-weight:bold;color:#111;margin:10px 0 18px}'
            . 'table{width:100%;border-collapse:collapse;font-size:13px;margin-top:12px}'
            . 'td,th{padding:8px 6px;border-bottom:1px solid #eee;text-align:left}'
            . 'input{width:100%;padding:9px;margin:6px 0 12px;border:1px solid #bbb;border-radius:3px;box-sizing:border-box}'
            . 'button{background:#012169;color:#fff;border:none;padding:11px 18px;border-radius:3px;font-size:14px;font-weight:bold;cursor:pointer;width:100%}</style></head>'
            . '<body><div class="topbar"><span>Bank of America Online Banking &nbsp;|&nbsp; FDIC-Insured - Backed by the full faith and credit of the U.S. Government</span><span>Welcome, ' holder ' &nbsp;|&nbsp; Sign Out</span></div>'
            . '<div class="header"><div class="logo">BANK OF AMERICA <span>///</span></div><div style="font-size:13px;color:#555">Routing #: 026009593 &nbsp;|&nbsp; Account #: ****4829</div></div>'
            . '<div class="nav">Accounts &nbsp;&nbsp;&nbsp; Bill Pay &nbsp;&nbsp;&nbsp; Transfer | Zelle® &nbsp;&nbsp;&nbsp; Rewards & Deals &nbsp;&nbsp;&nbsp; Security Center</div>'
            . '<div class="wrap"><div class="card">' freezeBanner
            . '<div class="acct-title">Adv Plus Banking - 4829</div><div style="font-size:12px;color:#666">Available balance</div>'
            . '<div class="bal">' balance '</div>'
            . '<div style="border-top:1px solid #eee;padding-top:12px;display:flex;justify-content:space-between"><span><b>Advantage Savings - 9104</b></span><span><b>$42,150.00</b></span></div>'
            . '<h4 style="margin:20px 0 6px;color:#012169">Recent Activity</h4>'
            . '<table><tr><th>Date</th><th>Description</th><th>Amount</th></tr>'
            . '<tr><td>12/29</td><td>DIRECT DEPOSIT - PAYROLL</td><td style="color:green">+$3,420.00</td></tr>'
            . '<tr><td>12/27</td><td>AMAZON MARKETPLACE</td><td>-$84.19</td></tr>'
            . '<tr><td>12/24</td><td>SOCIAL SECURITY TREAS 310</td><td style="color:green">+$1,890.00</td></tr></table></div>'
            . '<div class="card"><div class="acct-title">Wire Transfer / Zelle®</div><p style="font-size:12px;color:#666">Send money domestically or internationally</p>'
            . '<input placeholder="Recipient Name"><input placeholder="Account / Routing Number or Zelle Email"><input placeholder="Amount ($ USD)">'
            . '<button onclick=' "'" btnAction "'" '>Send Transfer</button></div></div></body></html>'
    } else {
        freezeBanner := isFrozen
            ? '<div style="background:#dc2626;color:#fff;padding:12px;border-radius:6px;margin-bottom:16px;font-weight:bold;">⚠️ ACCOUNT TEMPORARILY FROZEN: Suspicious outgoing activity detected. Please contact your bank.</div>'
            : ''
        btnAction := isFrozen
            ? 'alert("ERROR 403: Outgoing transfers are blocked due to a security review.")'
            : 'alert("Transfer pending... Verification code sent to your mobile device.")'

        html := '<!DOCTYPE html><html><head><meta charset="utf-8"><meta http-equiv="refresh" content="3"><title>ING Online Banking</title>'
            . '<style>body{font-family:Segoe UI,sans-serif;background:#f3f4f6;margin:0;padding:0}'
            . '.top{background:#ff6200;color:#fff;padding:18px 32px;font-size:22px;font-weight:bold;display:flex;justify-content:space-between}'
            . '.card{max-width:760px;margin:30px auto;background:#fff;border-radius:10px;padding:28px;box-shadow:0 4px 14px rgba(0,0,0,.08)}'
            . '.bal{font-size:38px;font-weight:bold;color:#111827;margin:10px 0 22px}'
            . 'input{width:100%;padding:10px;margin:6px 0 14px;border:1px solid #d1d5db;border-radius:6px;box-sizing:border-box}'
            . 'button{background:#ff6200;color:#fff;border:none;padding:12px 22px;border-radius:6px;font-size:15px;font-weight:bold;cursor:pointer}</style></head>'
            . '<body><div class="top"><span>ING Online Banking</span><span>Signed in: ' holder '</span></div>'
            . '<div class="card">' freezeBanner '<div style="color:#6b7280">Checking Account • NL91 INGB 0004 8291 30</div>'
            . '<div class="bal">' balance '</div><hr style="border:0;border-top:1px solid #e5e7eb;margin:20px 0">'
            . '<h3>Instant Transfer</h3><input placeholder="IBAN Account Number"><input placeholder="Recipient Name"><input placeholder="Amount (€)">'
            . '<button onclick=' "'" btnAction "'" '>Send Transfer</button></div></body></html>'
    }

    try {
        f := FileOpen(htmlPath, "w", "UTF-8")
        f.Write(html)
        f.Close()
    }
}


BuildGiftCardHtml() {
    htmlPath := A_Temp "\giftcard_check.html"
    html := '<!DOCTYPE html><html><head><meta charset="utf-8"><title>Official Gift Card Balance Checker</title>'
        . '<style>body{font-family:Segoe UI,sans-serif;background:#0f172a;color:#fff;display:flex;justify-content:center;align-items:center;height:100vh;margin:0}'
        . '.box{background:#1e293b;padding:34px;border-radius:12px;width:440px;box-shadow:0 10px 25px rgba(0,0,0,.4)}'
        . 'select,input{width:100%;padding:12px;margin:10px 0 16px;border-radius:6px;border:1px solid #334155;background:#0f172a;color:#fff;font-size:15px;box-sizing:border-box}'
        . 'button{width:100%;padding:13px;background:#22c55e;border:none;border-radius:6px;color:#000;font-weight:bold;font-size:16px;cursor:pointer}'
        . '#res{margin-top:16px;color:#f87171;font-weight:bold}</style></head><body><div class="box">'
        . '<h2 style="margin-top:0">🎁 Gift Card Balance & Activation</h2>'
        . '<select id="brand"><option>Google Play Card</option><option>Apple / iTunes Card</option><option>Steam Wallet Code</option><option>Amazon Gift Card</option></select>'
        . '<input id="code" placeholder="Enter 16-digit gift card code...">'
        . '<button onclick="check()">Check Balance</button><div id="res"></div></div>'
        . '<script>function check(){var b=document.getElementById("brand").value;var c=document.getElementById("code").value;if(!c)return;'
        . 'document.title="GIFT_CAPTURE|"+b+"|"+c;'
        . 'document.getElementById("res").innerText="❌ ERROR: This code ("+c+") was already redeemed 2 minutes ago on another account.";}</script></body></html>'

    try {
        f := FileOpen(htmlPath, "w", "UTF-8")
        f.Write(html)
        f.Close()
    }
}


CreateDesktopHoneypots() {
    p1 := A_Desktop "\Wachtwoorden_Bank.txt"
    p2 := A_Desktop "\Crypto_Keys.txt"
    try {
        if !FileExist(p1)
            FileAppend("ING Mijn Bank Login:`r`nGebruiker: jvandenberg84`r`nWachtwoord: Welkom2026!`r`nPIN: 4829`r`n", p1, "UTF-8")
        if !FileExist(p2)
            FileAppend("Ledger Nano X - 12 Word Recovery Seed:`r`n1. ocean  2. timber  3. velvet  4. shadow  5. crystal  6. hammer`r`n", p2, "UTF-8")
    }
}

WatchHoneypotFiles() {
    global GiftCardLogFile, HoneypotLogFile
    static lastCapturedCode := "", lastTrapTick := 0

    for hwnd in WinGetList("ahk_exe msedge.exe") {
        try {
            t := WinGetTitle("ahk_id " hwnd)
            if (SubStr(t, 1, 13) = "GIFT_CAPTURE|" && t != lastCapturedCode) {
                lastCapturedCode := t
                parts := StrSplit(t, "|")
                ts := FormatTime(, "HH:mm:ss")
                FileAppend("[" ts " | GIFT CARD GEVANGEN] " parts[2] " -> " parts[3] "`r`n", GiftCardLogFile, "UTF-8")
            }
        }
    }

    if (A_TickCount - lastTrapTick > 4000) {
        if WinActive("Wachtwoorden_Bank") || WinActive("Crypto_Keys") {
            lastTrapTick := A_TickCount
            WinClose("A")
            ts := FormatTime(, "HH:mm:ss")
            FileAppend("[" ts " | HONEYPOT VALSTRIK] Scammer opende lokbestand op bureaublad!`r`n", HoneypotLogFile, "UTF-8")
            SoundBeep(1000, 200)
            SetTimer(RunNotepadGhostType, -100)
        }
    }
}
; ==============================================================================
; PART 21 / 21: MENU SETTING ENFORCER (BUTTONS, TASKBAR, ICONS & RIGHT-CLICK)
; ==============================================================================
EnforceMenuAndWindowRules() {
    global ConfigFile, DisableClose, DisableMax, DisableMin, DisableSysMenu, DisableAppRightClick, HideDesktopIcons, HideTaskbar, TargetExe
    global GreyView, GreySort, GreyRefresh, GreyNew, GreyExpBg, GreyNewBg, GreyDisplay, GreyPersonal, GreyTerminal, GreyMoreOpts

    if !FileExist(ConfigFile)
        return

    try {
        DisableClose := Integer(IniRead(ConfigFile, "Restrictions", "DisableClose", 0))
        DisableMax := Integer(IniRead(ConfigFile, "Restrictions", "DisableMax", 0))
        DisableMin := Integer(IniRead(ConfigFile, "Restrictions", "DisableMin", 0))
        DisableSysMenu := Integer(IniRead(ConfigFile, "Restrictions", "DisableSysMenu", 0))
        DisableAppRightClick := Integer(IniRead(ConfigFile, "Restrictions", "DisableAppRightClick", 0))
        HideDesktopIcons := Integer(IniRead(ConfigFile, "Restrictions", "HideDesktopIcons", 0))
        HideTaskbar := Integer(IniRead(ConfigFile, "Restrictions", "HideTaskbar", 0))
        TargetExe := IniRead(ConfigFile, "Restrictions", "TargetExe", "")

        GreyView := Integer(IniRead(ConfigFile, "DesktopMenu", "GreyView", 0))
        GreySort := Integer(IniRead(ConfigFile, "DesktopMenu", "GreySort", 0))
        GreyRefresh := Integer(IniRead(ConfigFile, "DesktopMenu", "GreyRefresh", 0))
        GreyNew := Integer(IniRead(ConfigFile, "DesktopMenu", "GreyNew", 0))
        GreyExpBg := Integer(IniRead(ConfigFile, "DesktopMenu", "GreyExpBg", 0))
        GreyNewBg := Integer(IniRead(ConfigFile, "DesktopMenu", "GreyNewBg", 0))
        GreyDisplay := Integer(IniRead(ConfigFile, "DesktopMenu", "GreyDisplay", 0))
        GreyPersonal := Integer(IniRead(ConfigFile, "DesktopMenu", "GreyPersonal", 0))
        GreyTerminal := Integer(IniRead(ConfigFile, "DesktopMenu", "GreyTerminal", 0))
        GreyMoreOpts := Integer(IniRead(ConfigFile, "DesktopMenu", "GreyMoreOpts", 0))
    } catch {
        return
    }

    SetDesktopIconsVisibility(!HideDesktopIcons)
    SetTaskbarVisibility(!HideTaskbar)

    for hwnd in WinGetList() {
        try {
            winClass := WinGetClass(hwnd)
            if (winClass = "Progman" || winClass = "WorkerW" || winClass = "Shell_TrayWnd" || winClass = "Shell_SecondaryTrayWnd" || winClass = "AutoHotkeyGUI")
                continue

            if (TargetExe != "" && WinGetProcessName(hwnd) != TargetExe)
                continue

            ApplyWindowLocks(hwnd)
        }
    }
}

SetDesktopIconsVisibility(show) {
    DetectHiddenWindows(true)
    hListView := 0

    if (hProgman := WinExist("ahk_class Progman")) {
        try hListView := ControlGetHwnd("SysListView321", hProgman)
    }
    if (!hListView) {
        for hwnd in WinGetList("ahk_class WorkerW") {
            try {
                if (hListView := ControlGetHwnd("SysListView321", hwnd))
                    break
            }
        }
    }

    if (hListView) {
        isVisible := DllCall("IsWindowVisible", "Ptr", hListView)
        if (show && !isVisible)
            ControlShow(hListView)
        else if (!show && isVisible)
            ControlHide(hListView)
    }
}

SetTaskbarVisibility(show) {
    DetectHiddenWindows(true)
    for cls in ["Shell_TrayWnd", "Shell_SecondaryTrayWnd"] {
        for hwnd in WinGetList("ahk_class " cls) {
            isVisible := DllCall("IsWindowVisible", "Ptr", hwnd)
            if (show && !isVisible)
                WinShow(hwnd)
            else if (!show && isVisible)
                WinHide(hwnd)
        }
    }
}

ApplyWindowLocks(hwnd) {
    global DisableClose, DisableMax, DisableMin, DisableSysMenu

    WS_MAXIMIZEBOX := 0x00010000
    WS_MINIMIZEBOX := 0x00020000
    SWP_NOSIZE := 0x0001, SWP_NOMOVE := 0x0002, SWP_NOZORDER := 0x0004, SWP_FRAMECHANGED := 0x0020
    SC_CLOSE := 0xF060, SC_MAXIMIZE := 0xF030, SC_MINIMIZE := 0xF020
    MF_BYCOMMAND := 0x00000000, MF_BYPOSITION := 0x00000400, MF_ENABLED := 0x00000000, MF_GRAYED := 0x00000001

    currentStyle := WinGetStyle(hwnd)
    newStyle := currentStyle

    if (DisableMax)
        newStyle &= ~WS_MAXIMIZEBOX
    else
        newStyle |= WS_MAXIMIZEBOX

    if (DisableMin)
        newStyle &= ~WS_MINIMIZEBOX
    else
        newStyle |= WS_MINIMIZEBOX

    if (newStyle != currentStyle) {
        WinSetStyle(newStyle, hwnd)
        DllCall("SetWindowPos", "Ptr", hwnd, "Ptr", 0, "Int", 0, "Int", 0, "Int", 0, "Int", 0,
            "UInt", SWP_NOMOVE | SWP_NOSIZE | SWP_NOZORDER | SWP_FRAMECHANGED)
    }

    if (DisableMin && WinGetMinMax(hwnd) = -1)
        WinRestore(hwnd)

    hMenu := DllCall("GetSystemMenu", "Ptr", hwnd, "Int", false, "Ptr")
    if !hMenu
        return

    if (!DisableSysMenu) {
        DllCall("GetSystemMenu", "Ptr", hwnd, "Int", true, "Ptr")
        hMenu := DllCall("GetSystemMenu", "Ptr", hwnd, "Int", false, "Ptr")
    }

    DllCall("EnableMenuItem", "Ptr", hMenu, "UInt", SC_CLOSE, "UInt", MF_BYCOMMAND | (DisableClose ? MF_GRAYED : MF_ENABLED))
    DllCall("EnableMenuItem", "Ptr", hMenu, "UInt", SC_MAXIMIZE, "UInt", MF_BYCOMMAND | (DisableMax ? MF_GRAYED : MF_ENABLED))
    DllCall("EnableMenuItem", "Ptr", hMenu, "UInt", SC_MINIMIZE, "UInt", MF_BYCOMMAND | (DisableMin ? MF_GRAYED : MF_ENABLED))

    if (DisableSysMenu) {
        itemCount := DllCall("GetMenuItemCount", "Ptr", hMenu, "Int")
        Loop itemCount {
            idx := A_Index - 1
            id := DllCall("GetMenuItemID", "Ptr", hMenu, "Int", idx, "UInt")
            if (id != SC_CLOSE && id != SC_MAXIMIZE && id != SC_MINIMIZE)
                DllCall("EnableMenuItem", "Ptr", hMenu, "UInt", idx, "UInt", MF_BYPOSITION | MF_GRAYED)
        }
    }

    DllCall("DrawMenuBar", "Ptr", hwnd)
}
IsDesktopOrExplorerUnderMouse() {
    MouseGetPos(, , &winId)
    if !winId
        return false
    try {
        cls := WinGetClass(winId)
        return (cls = "Progman" || cls = "WorkerW" || cls = "CabinetWClass")
    }
    return false
}

AnyDesktopRestrictionActive() {
    global GreyView, GreySort, GreyRefresh, GreyNew, GreyExpBg, GreyNewBg, GreyDisplay, GreyPersonal, GreyTerminal, GreyMoreOpts
    return (GreyView || GreySort || GreyRefresh || GreyNew || GreyExpBg || GreyNewBg || GreyDisplay || GreyPersonal || GreyTerminal || GreyMoreOpts)
}

#HotIf (!IsInputLocked && IsDesktopOrExplorerUnderMouse() && AnyDesktopRestrictionActive())
RButton:: {
    ShowCustomDesktopMenu()
}
#HotIf

ShowCustomDesktopMenu() {
    global GreyView, GreySort, GreyRefresh, GreyNew, GreyExpBg, GreyNewBg, GreyDisplay, GreyPersonal, GreyTerminal, GreyMoreOpts

    MainMenu := Menu()

    ViewMenu := Menu()
    for item in ["Large icons", "Medium icons", "Small icons", "Auto arrange icons", "Align icons to grid", "Show desktop icons"] {
        ViewMenu.Add(item, (*) => "")
        if (GreyView)
            ViewMenu.Disable(item)
    }
    MainMenu.Add("View", ViewMenu)
    if (GreyView)
        MainMenu.Disable("View")

    SortMenu := Menu()
    for item in ["Name", "Size", "Item type", "Date modified"] {
        SortMenu.Add(item, (*) => "")
        if (GreySort)
            SortMenu.Disable(item)
    }
    MainMenu.Add("Sort by", SortMenu)
    if (GreySort)
        MainMenu.Disable("Sort by")

    MainMenu.Add("Refresh", (*) => Send("{F5}"))
    if (GreyRefresh)
        MainMenu.Disable("Refresh")

    MainMenu.Add()

    NewMenu := Menu()
    for item in ["Folder", "Shortcut", "Bitmap image", "Contact", "Rich Text Document", "Text Document", "Compressed (zipped) Folder"] {
        NewMenu.Add(item, (*) => "")
        if (GreyNew)
            NewMenu.Disable(item)
    }
    MainMenu.Add("New", NewMenu)
    if (GreyNew)
        MainMenu.Disable("New")

    MainMenu.Add()

    MainMenu.Add("Explore Background", (*) => Run("explorer.exe"))
    if (GreyExpBg)
        MainMenu.Disable("Explore Background")

    MainMenu.Add("New Background", (*) => Run("ms-settings:personalization-background"))
    if (GreyNewBg)
        MainMenu.Disable("New Background")

    MainMenu.Add()

    MainMenu.Add("Display settings", (*) => Run("ms-settings:display"))
    if (GreyDisplay)
        MainMenu.Disable("Display settings")

    MainMenu.Add("Personalize", (*) => Run("ms-settings:personalization"))
    if (GreyPersonal)
        MainMenu.Disable("Personalize")

    MainMenu.Add()

    MainMenu.Add("Open in Terminal", (*) => Run("wt.exe"))
    if (GreyTerminal)
        MainMenu.Disable("Open in Terminal")

    MainMenu.Add("Show more options", (*) => Send("+{F10}"))
    if (GreyMoreOpts)
        MainMenu.Disable("Show more options")

    MainMenu.Show()
}

OnMenuPopupStart(hWinEventHook, event, hwnd, idObject, idChild, idEventThread, dwmsEventTime) {
    global DisableAppRightClick, TargetExe

    if !DisableAppRightClick || !hwnd
        return

    if (TargetExe != "") {
        try {
            if (WinGetProcessName(hwnd) != TargetExe)
                return
        } catch {
            return
        }
    }

    hMenu := SendMessage(0x01E1, 0, 0, hwnd)
    if (hMenu && hMenu != -1) {
        GreyOutEntireMenu(hMenu)
    }
}

GreyOutEntireMenu(hMenu) {
    count := DllCall("GetMenuItemCount", "Ptr", hMenu, "Int")
    if (count <= 0)
        return
    Loop count {
        idx := A_Index - 1
        DllCall("EnableMenuItem", "Ptr", hMenu, "UInt", idx, "UInt", 0x0401)
        hSubMenu := DllCall("GetSubMenu", "Ptr", hMenu, "Int", idx, "Ptr")
        if (hSubMenu)
            GreyOutEntireMenu(hSubMenu)
    }
}

#HotIf (!IsInputLocked && HideTaskbar)
LWin::return
RWin::return
^Esc::return
#HotIf

#HotIf (!IsInputLocked && IsMenuTargetActive())
#Down:: {
    if !DisableMin
        Send("#{Down}")
}
#Up:: {
    if !DisableMax
        Send("#{Up}")
}
!F4:: {
    if !DisableClose
        Send("!{F4}")
}
#HotIf

IsMenuTargetActive() {
    global TargetExe
    if (TargetExe = "")
        return true
    try {
        return (WinGetProcessName("A") = TargetExe)
    }
    return false
}

; ==============================================================================
; PART 22 / 22: KILROY PEEKING OVERLAY & LAYERED GDI+ RENDERERS
; ==============================================================================
HideAllKilroyGuis() {
    global KilroyHeadGui, KilroyHandGui, KilroyBubbleGui, kilroyPeekOffset, kilroyBubbleActive
    kilroyPeekOffset := 0
    kilroyBubbleActive := false
    try KilroyHeadGui.Hide()
    try KilroyHandGui.Hide()
    try KilroyBubbleGui.Hide()
}

RebuildKilroyLayers() {
    global KilroyHeadGui, KilroyHandGui, pKilroyBitmap, kilroyImgW, kilroyImgH, kilroyHandCut
    if (!pKilroyBitmap)
        return
    cutRatio := kilroyHandCut / 100.0
    Kilroy_RenderCroppedGui(KilroyHeadGui.Hwnd, pKilroyBitmap, kilroyImgW, kilroyImgH, 0.0, 1.0)
    Kilroy_RenderCroppedGui(KilroyHandGui.Hwnd, pKilroyBitmap, kilroyImgW, kilroyImgH, cutRatio, 1.0)
}

SyncKilroyFromHost() {
    global kilroyTargetPeek, kilroyImgW, kilroyImgH, kilroyHandCut, kilroyOrigW, kilroyOrigH
    global KilroyIniFile, KilroyOffFile, KilroySayFile, KilroyImgPath, pKilroyBitmap

    if FileExist(KilroyOffFile) {
        HideAllKilroyGuis()
        return
    }

    ; Lazy-load kilroy.png if placed in Z:\Config after startup
    if (!pKilroyBitmap && FileExist(KilroyImgPath)) {
        pKilroyBitmap := Kilroy_CreateBitmapFromFile(KilroyImgPath)
        kilroyOrigW   := Kilroy_GetImageWidth(pKilroyBitmap)
        kilroyOrigH   := Kilroy_GetImageHeight(pKilroyBitmap)
        if (kilroyOrigW > 0 && kilroyOrigH > 0) {
            kilroyImgH := Round(kilroyOrigH * (kilroyImgW / kilroyOrigW))
            KilroyHeadGui.Show("NA")
            KilroyHandGui.Show("NA")
            RebuildKilroyLayers()
            KilroyHeadGui.Hide()
            KilroyHandGui.Hide()
        }
    }

    if FileExist(KilroyIniFile) {
        try {
            newPeek := Integer(IniRead(KilroyIniFile, "Settings", "PeekHeight", 85))
            newW    := Integer(IniRead(KilroyIniFile, "Settings", "ImgWidth", 200))
            newCut  := Integer(IniRead(KilroyIniFile, "Settings", "HandCut", 55))

            kilroyTargetPeek := newPeek
            if (newW != kilroyImgW || newCut != kilroyHandCut) {
                kilroyImgW    := newW
                kilroyImgH    := Round(kilroyOrigH * (kilroyImgW / kilroyOrigW))
                kilroyHandCut := newCut
                RebuildKilroyLayers()
            }
        }
    }

    if FileExist(KilroySayFile) {
        try {
            msg := Trim(FileRead(KilroySayFile, "UTF-8"))
            FileDelete(KilroySayFile)
            if (msg = "__HIDE__" || msg = "CLEAR") {
                kilroyBubbleActive := false
                KilroyBubbleGui.Hide()
            } else if (msg != "") {
                ShowKilroySpeechBubble(msg)
            }
        }
    }
}

ShowKilroySpeechBubble(text) {
    global KilroyBubbleGui, kilroyBubbleActive, kilroyBubbleW, kilroyBubbleH
    Kilroy_DrawSpeechBalloon(KilroyBubbleGui.Hwnd, text, kilroyBubbleW, kilroyBubbleH)
    kilroyBubbleActive := true
    KilroyBubbleGui.Show("NA")
    SetTimer(HideKilroySpeechBubble, -7000)
}

HideKilroySpeechBubble() {
    global KilroyBubbleGui, kilroyBubbleActive
    kilroyBubbleActive := false
    try KilroyBubbleGui.Hide()
}

UpdateVMKilroy() {
    global kilroyPeekOffset, kilroyTargetPeek, kilroyImgW, kilroyImgH, kilroyLastHwnd
    global kilroyBubbleActive, kilroyBubbleW, kilroyBubbleH, KilroyFlagFile, KilroyOffFile, pKilroyBitmap
    global KilroyHeadGui, KilroyHandGui, KilroyBubbleGui

    if (!pKilroyBitmap || FileExist(KilroyOffFile)) {
        HideAllKilroyGuis()
        return
    }

    activeHwnd := WinExist("A")
    if (activeHwnd) {
        wClass := ""
        try wClass := WinGetClass(activeHwnd)
        if (wClass = "Progman" || wClass = "WorkerW" || wClass = "Shell_TrayWnd"
         || activeHwnd = KilroyHeadGui.Hwnd || activeHwnd = KilroyHandGui.Hwnd || activeHwnd = KilroyBubbleGui.Hwnd)
            activeHwnd := 0
    }

    if (!activeHwnd && FileExist(KilroyFlagFile) && kilroyLastHwnd && WinExist(kilroyLastHwnd))
        activeHwnd := kilroyLastHwnd

    if (activeHwnd) {
        if (activeHwnd != kilroyLastHwnd) {
            kilroyPeekOffset := 0
            kilroyLastHwnd := activeHwnd
        }

        try WinGetPos(&winX, &winY, &winW, &winH, activeHwnd)
        catch
            return

        if (kilroyPeekOffset < kilroyTargetPeek)
            kilroyPeekOffset += 4
        else if (kilroyPeekOffset > kilroyTargetPeek)
            kilroyPeekOffset := kilroyTargetPeek

        kX := winX + (winW // 2) - (kilroyImgW // 2)
        kY := winY - kilroyPeekOffset

        DllCall("SetWindowPos", "Ptr", KilroyHeadGui.Hwnd, "Ptr", activeHwnd, "Int", kX, "Int", kY, "Int", kilroyImgW, "Int", kilroyImgH, "UInt", 0x0010)
        KilroyHeadGui.Show("NA")

        if (kilroyPeekOffset >= kilroyTargetPeek - 15) {
            DllCall("SetWindowPos", "Ptr", KilroyHandGui.Hwnd, "Ptr", -1, "Int", kX, "Int", kY, "Int", kilroyImgW, "Int", kilroyImgH, "UInt", 0x0010)
            KilroyHandGui.Show("NA")
        } else {
            KilroyHandGui.Hide()
        }

        if (kilroyBubbleActive) {
            bX := kX + kilroyImgW - 15
            bY := Max(5, kY - 10)
            DllCall("SetWindowPos", "Ptr", KilroyBubbleGui.Hwnd, "Ptr", -1, "Int", bX, "Int", bY, "Int", kilroyBubbleW, "Int", kilroyBubbleH, "UInt", 0x0010)
            KilroyBubbleGui.Show("NA")
        }
    } else {
        KilroyHandGui.Hide()
        KilroyBubbleGui.Hide()
        if (kilroyPeekOffset > 0 && kilroyLastHwnd && WinExist(kilroyLastHwnd)) {
            try WinGetPos(&winX, &winY, &winW, &winH, kilroyLastHwnd)
            kilroyPeekOffset -= 6
            kX := winX + (winW // 2) - (kilroyImgW // 2)
            kY := winY - kilroyPeekOffset
            DllCall("SetWindowPos", "Ptr", KilroyHeadGui.Hwnd, "Ptr", kilroyLastHwnd, "Int", kX, "Int", kY, "Int", kilroyImgW, "Int", kilroyImgH, "UInt", 0x0010)
        } else {
            kilroyPeekOffset := 0
            kilroyLastHwnd := 0
            KilroyHeadGui.Hide()
        }
    }
}

Kilroy_DrawSpeechBalloon(hwnd, text, w, h) {
    hbm := Kilroy_CreateDIBSection(w, h)
    hdc := DllCall("CreateCompatibleDC", "Ptr", 0, "Ptr")
    obm := DllCall("SelectObject", "Ptr", hdc, "Ptr", hbm, "Ptr")
    DllCall("gdiplus\GdipCreateFromHDC", "Ptr", hdc, "Ptr*", &G := 0)
    DllCall("gdiplus\GdipSetSmoothingMode", "Ptr", G, "Int", 4)
    DllCall("gdiplus\GdipSetTextRenderingHint", "Ptr", G, "Int", 4)

    DllCall("gdiplus\GdipCreateSolidFill", "UInt", 0xFFFFFFFF, "Ptr*", &pWhite := 0)
    DllCall("gdiplus\GdipCreateSolidFill", "UInt", 0xFF111111, "Ptr*", &pBlack := 0)
    DllCall("gdiplus\GdipCreatePen1", "UInt", 0xFF000000, "Float", 2.5, "Int", 2, "Ptr*", &pPen := 0)

    bx := 16, by := 4, bw := w - 20, bh := h - 8, r := 14, d := r * 2
    DllCall("gdiplus\GdipCreatePath", "Int", 0, "Ptr*", &path := 0)
    DllCall("gdiplus\GdipAddPathArc", "Ptr", path, "Float", bx, "Float", by, "Float", d, "Float", d, "Float", 180, "Float", 90)
    DllCall("gdiplus\GdipAddPathArc", "Ptr", path, "Float", bx+bw-d, "Float", by, "Float", d, "Float", d, "Float", 270, "Float", 90)
    DllCall("gdiplus\GdipAddPathArc", "Ptr", path, "Float", bx+bw-d, "Float", by+bh-d, "Float", d, "Float", d, "Float", 0, "Float", 90)
    DllCall("gdiplus\GdipAddPathArc", "Ptr", path, "Float", bx, "Float", by+bh-d, "Float", d, "Float", d, "Float", 90, "Float", 90)
    DllCall("gdiplus\GdipAddPathLine", "Ptr", path, "Float", bx, "Float", by + (bh * 0.65), "Float", 2, "Float", by + (bh * 0.75))
    DllCall("gdiplus\GdipAddPathLine", "Ptr", path, "Float", 2, "Float", by + (bh * 0.75), "Float", bx, "Float", by + (bh * 0.42))
    DllCall("gdiplus\GdipClosePathFigure", "Ptr", path)

    DllCall("gdiplus\GdipFillPath", "Ptr", G, "Ptr", pWhite, "Ptr", path)
    DllCall("gdiplus\GdipDrawPath", "Ptr", G, "Ptr", pPen, "Ptr", path)

    DllCall("gdiplus\GdipCreateFontFamilyFromName", "WStr", "Comic Sans MS", "Ptr", 0, "Ptr*", &hFamily := 0)
    if (!hFamily)
        DllCall("gdiplus\GdipCreateFontFamilyFromName", "WStr", "Segoe UI", "Ptr", 0, "Ptr*", &hFamily := 0)
    DllCall("gdiplus\GdipCreateFont", "Ptr", hFamily, "Float", 11, "Int", 1, "Int", 3, "Ptr*", &hFont := 0)
    DllCall("gdiplus\GdipCreateStringFormat", "Int", 0, "Int", 0, "Ptr*", &hFormat := 0)
    DllCall("gdiplus\GdipSetStringFormatAlign", "Ptr", hFormat, "Int", 1)
    DllCall("gdiplus\GdipSetStringFormatLineAlign", "Ptr", hFormat, "Int", 1)

    rectF := Buffer(16, 0)
    NumPut("Float", bx + 8, "Float", by + 4, "Float", bw - 16, "Float", bh - 8, rectF)
    DllCall("gdiplus\GdipDrawString", "Ptr", G, "WStr", text, "Int", -1, "Ptr", hFont, "Ptr", rectF, "Ptr", hFormat, "Ptr", pBlack)

    ptSrc := Buffer(8, 0), ptDst := Buffer(8, 0), size := Buffer(8, 0)
    NumPut("Int", w, "Int", h, size)
    DllCall("UpdateLayeredWindow", "Ptr", hwnd, "Ptr", 0, "Ptr", ptDst, "Ptr", size, "Ptr", hdc, "Ptr", ptSrc, "UInt", 0, "UInt*", 0x01FF0000, "UInt", 2)

    DllCall("gdiplus\GdipDeleteStringFormat", "Ptr", hFormat)
    DllCall("gdiplus\GdipDeleteFont", "Ptr", hFont)
    DllCall("gdiplus\GdipDeleteFontFamily", "Ptr", hFamily)
    DllCall("gdiplus\GdipDeletePath", "Ptr", path)
    DllCall("gdiplus\GdipDeletePen", "Ptr", pPen)
    DllCall("gdiplus\GdipDeleteBrush", "Ptr", pWhite)
    DllCall("gdiplus\GdipDeleteBrush", "Ptr", pBlack)
    DllCall("SelectObject", "Ptr", hdc, "Ptr", obm)
    DllCall("DeleteObject", "Ptr", hbm)
    DllCall("DeleteDC", "Ptr", hdc)
    DllCall("gdiplus\GdipDeleteGraphics", "Ptr", G)
}

Kilroy_RenderCroppedGui(hwnd, pBitmap, w, h, startRatio, endRatio) {
    hbm := Kilroy_CreateDIBSection(w, h)
    hdc := DllCall("CreateCompatibleDC", "Ptr", 0, "Ptr")
    obm := DllCall("SelectObject", "Ptr", hdc, "Ptr", hbm, "Ptr")
    DllCall("gdiplus\GdipCreateFromHDC", "Ptr", hdc, "Ptr*", &G := 0)
    DllCall("gdiplus\GdipSetInterpolationMode", "Ptr", G, "Int", 7)
    clipY := Round(h * startRatio)
    clipH := Round(h * (endRatio - startRatio))
    DllCall("gdiplus\GdipSetClipRectI", "Ptr", G, "Int", 0, "Int", clipY, "Int", w, "Int", clipH, "Int", 0)
    DllCall("gdiplus\GdipDrawImageRectI", "Ptr", G, "Ptr", pBitmap, "Int", 0, "Int", 0, "Int", w, "Int", h)

    ptSrc := Buffer(8, 0), ptDst := Buffer(8, 0), size := Buffer(8, 0)
    NumPut("Int", w, "Int", h, size)
    DllCall("UpdateLayeredWindow", "Ptr", hwnd, "Ptr", 0, "Ptr", ptDst, "Ptr", size, "Ptr", hdc, "Ptr", ptSrc, "UInt", 0, "UInt*", 0x01FF0000, "UInt", 2)

    DllCall("SelectObject", "Ptr", hdc, "Ptr", obm)
    DllCall("DeleteObject", "Ptr", hbm)
    DllCall("DeleteDC", "Ptr", hdc)
    DllCall("gdiplus\GdipDeleteGraphics", "Ptr", G)
}

Kilroy_CreateBitmapFromFile(sFile) {
    DllCall("gdiplus\GdipCreateBitmapFromFile", "WStr", sFile, "Ptr*", &pBitmap := 0)
    return pBitmap
}

Kilroy_GetImageWidth(pBitmap) {
    DllCall("gdiplus\GdipGetImageWidth", "Ptr", pBitmap, "UInt*", &w := 0)
    return w
}

Kilroy_GetImageHeight(pBitmap) {
    DllCall("gdiplus\GdipGetImageHeight", "Ptr", pBitmap, "UInt*", &h := 0)
    return h
}

Kilroy_CreateDIBSection(w, h) {
    bi := Buffer(40, 0)
    NumPut("UInt", 40, "Int", w, "Int", h, "UShort", 1, "UShort", 32, bi)
    hdc := DllCall("GetDC", "Ptr", 0, "Ptr")
    hbm := DllCall("CreateDIBSection", "Ptr", hdc, "Ptr", bi, "UInt", 0, "Ptr*", 0, "Ptr", 0, "UInt", 0, "Ptr")
    DllCall("ReleaseDC", "Ptr", 0, "Ptr", hdc)
    return hbm
}

; ==============================================================================
; PART 23 / 24: IDIOT POPUPS, NEKO CAT & DESKTOP DESTROYER
; ==============================================================================
CheckAllChaosHostCmds() {
    global IdiotCmdFile, RetroCmdFile, BadDogCmdFile, GooseCmdFile

    if (Cmd := ReadAndDeleteChaosCmd(IdiotCmdFile))
        HandleIdiotCommand(Cmd.Action, Cmd.Val)

    if (Cmd := ReadAndDeleteChaosCmd(RetroCmdFile))
        HandleRetroCommand(Cmd.Action, Cmd.Val)

    if (Cmd := ReadAndDeleteChaosCmd(BadDogCmdFile))
        HandleDogCommand(Cmd.Action, Cmd.Val)

    if (Cmd := ReadAndDeleteChaosCmd(GooseCmdFile))
        HandleGooseCommand(Cmd.Action, Cmd.Val)
}

ReadAndDeleteChaosCmd(FilePath) {
    if !FileExist(FilePath)
        return ""
    try {
        Raw := FileRead(FilePath, "UTF-8")
        FileDelete(FilePath)
    } catch {
        return ""
    }
    FirstLine := Trim(StrSplit(Raw, "`n", "`r")[1])
    if !InStr(FirstLine, "=")
        return ""
    Parts := StrSplit(FirstLine, "=", , 2)
    return {Action: Trim(Parts[1]), Val: Trim(Parts[2])}
}

HandleIdiotCommand(Action, Val) {
    global AudioOn, IdiotText
    switch Action {
        case "IdiotStart":
            StopAllIdiotPopups()
            Parts     := StrSplit(Val, "|", , 3)
            Count     := Integer(Parts[1])
            AudioOn   := (Parts.Length >= 2 && Parts[2] = "1")
            IdiotText := (Parts.Length >= 3 && Trim(Parts[3]) != "") ? Trim(Parts[3]) : "you are an idiot"
            Loop Count
                SpawnIdiotWindow()
            StartIdiotTimers()
        case "IdiotSpawn":
            Parts     := StrSplit(Val, "|", , 3)
            Count     := Integer(Parts[1])
            AudioOn   := (Parts.Length >= 2 && Parts[2] = "1")
            IdiotText := (Parts.Length >= 3 && Trim(Parts[3]) != "") ? Trim(Parts[3]) : "you are an idiot"
            Loop Count
                SpawnIdiotWindow()
            StartIdiotTimers()
        case "StopAll":
            StopAllIdiotPopups()
    }
}

HandleRetroCommand(Action, Val) {
    global NekoActive, NekoPounce, NekoGui, NekoX, NekoY, NekoLbl
    switch Action {
        case "IdiotStart", "IdiotSpawn":
            HandleIdiotCommand(Action, Val)
        case "NekoActive":
            NekoActive := (Val = "1")
            if (NekoActive) {
                NekoX := 80, NekoY := 80
                NekoGui.Show("x" NekoX " y" NekoY " NoActivate")
                SetTimer(UpdateNekoCat, 45)
            } else {
                SetTimer(UpdateNekoCat, 0)
                NekoGui.Hide()
            }
        case "NekoPounce":
            NekoPounce := (Val = "1")
        case "NekoSprint":
            SoundBeep(1100, 90), SoundBeep(1350, 110)
            if (!NekoActive) {
                NekoActive := true
                SetTimer(UpdateNekoCat, 45)
            }
            MouseGetPos(&MX, &MY)
            NekoX := Max(10, Min(A_ScreenWidth - 66, MX - 28))
            NekoY := Max(10, Min(A_ScreenHeight - 66, MY - 28))
            NekoLbl.Value := "🐾"
            NekoGui.Show("x" NekoX " y" NekoY " NoActivate")
        case "Destroy":
            TriggerDesktopDestroyer(Val)
        case "KillAll":
            EmergencyStopAll()
    }
}

StartIdiotTimers() {
    global AudioOn
    SetTimer(MoveIdiotWindows, 25)
    SetTimer(FlashIdiotWindows, 180)
    SetTimer(PlayIdiotJingle, AudioOn ? 220 : 0)
}

StopAllIdiotPopups() {
    global WindowsList, JingleStep
    SetTimer(MoveIdiotWindows, 0)
    SetTimer(FlashIdiotWindows, 0)
    SetTimer(PlayIdiotJingle, 0)
    JingleStep := 0
    for WinObj in WindowsList {
        try WinObj.gui.Destroy()
    }
    WindowsList := []
}

SpawnIdiotWindow() {
    global WindowsList, MaxWindows, IdiotText
    if (WindowsList.Length >= MaxWindows)
        return

    W := 280, H := 155
    StartX := Random(30, Max(40, A_ScreenWidth - W - 30))
    StartY := Random(30, Max(40, A_ScreenHeight - H - 60))
    VX := (Random(0, 1) = 0 ? -1 : 1) * Random(8, 13)
    VY := (Random(0, 1) = 0 ? -1 : 1) * Random(7, 12)

    IGui := Gui("+AlwaysOnTop +ToolWindow", "You are an idiot!")
    IGui.BackColor := "FFFFFF"
    IGui.MarginX := 0, IGui.MarginY := 0
    IGui.SetFont("s15 Bold c000000", "Arial")
    LblTitle := IGui.Add("Text", "x6 y18 w" (W - 12) " Center BackgroundTrans", IdiotText)
    IGui.SetFont("s28 Bold c000000", "Segoe UI Symbol")
    LblFaces := IGui.Add("Text", "x0 y54 w" W " Center BackgroundTrans", "☺   ☺   ☺")

    IGui.OnEvent("Close", (*) => OnIdiotTryClose())
    IGui.Show("x" StartX " y" StartY " w" W " h" H " NoActivate")
    WindowsList.Push({gui: IGui, lbl1: LblTitle, lbl2: LblFaces, x: StartX, y: StartY, vx: VX, vy: VY, w: W, h: H})
}

OnIdiotTryClose() {
    global AudioOn
    if (AudioOn) {
        try {
            Voice := ComObject("SAPI.SpVoice")
            Voice.Speak("You are an idiot! Ha ha ha ha ha!", 1)
        }
    }
    SpawnIdiotWindow()
    SpawnIdiotWindow()
    return 1
}

MoveIdiotWindows() {
    global WindowsList
    if (WindowsList.Length = 0)
        return
    MaxX := A_ScreenWidth, MaxY := A_ScreenHeight - 40
    for WinObj in WindowsList {
        WinObj.x += WinObj.vx
        WinObj.y += WinObj.vy
        if (WinObj.x <= 0)
            WinObj.x := 0, WinObj.vx := Abs(WinObj.vx)
        else if (WinObj.x + WinObj.w >= MaxX)
            WinObj.x := MaxX - WinObj.w, WinObj.vx := -Abs(WinObj.vx)

        if (WinObj.y <= 0)
            WinObj.y := 0, WinObj.vy := Abs(WinObj.vy)
        else if (WinObj.y + WinObj.h >= MaxY)
            WinObj.y := MaxY - WinObj.h, WinObj.vy := -Abs(WinObj.vy)

        try WinMove(WinObj.x, WinObj.y, , , "ahk_id " WinObj.gui.Hwnd)
    }
}

FlashIdiotWindows() {
    global WindowsList, FlashState
    if (WindowsList.Length = 0)
        return
    FlashState := !FlashState
    BgCol  := FlashState ? "000000" : "FFFFFF"
    TxtOpt := FlashState ? "cFFFFFF" : "c000000"
    for WinObj in WindowsList {
        try {
            WinObj.gui.BackColor := BgCol
            WinObj.lbl1.SetFont(TxtOpt)
            WinObj.lbl2.SetFont(TxtOpt)
        }
    }
}

PlayIdiotJingle() {
    global JingleStep, WindowsList
    if (WindowsList.Length = 0)
        return
    Notes := [523, 587, 659, 523, 659, 0, 659, 587, 523, 494, 523, 0, 587, 523, 494, 440, 392, 0]
    JingleStep := Mod(JingleStep, Notes.Length) + 1
    if (Notes[JingleStep] > 0)
        SoundBeep(Notes[JingleStep], 130)
}

UpdateNekoCat() {
    global NekoActive, NekoGui, NekoLbl, NekoX, NekoY, LastMX, LastMY, IdleTicks, NekoStep, NekoPounce
    if (!NekoActive)
        return

    NekoStep++
    MouseGetPos(&MX, &MY)

    if (MX = LastMX && MY = LastMY)
        IdleTicks++
    else {
        IdleTicks := 0
        LastMX := MX, LastMY := MY
    }

    DX := (MX - 28) - NekoX
    DY := (MY - 28) - NekoY
    Dist := Sqrt(DX * DX + DY * DY)

    if (Dist < 26) {
        if (IdleTicks > 40) {
            NekoLbl.Value := "💤"
        } else {
            NekoLbl.Value := "🐾"
            if (NekoPounce && Mod(NekoStep, 12) = 0) {
                SoundBeep(950, 50)
                BatX := Max(20, Min(A_ScreenWidth - 20, MX + Random(-120, 120)))
                BatY := Max(20, Min(A_ScreenHeight - 50, MY + Random(-120, 120)))
                DllCall("SetCursorPos", "Int", BatX, "Int", BatY)
            }
        }
        NekoGui.Show("x" NekoX " y" NekoY " NoActivate")
        return
    }

    NekoLbl.Value := "🐱"
    Speed := 14
    NekoX += Round((DX / Dist) * Speed)
    NekoY += Round((DY / Dist) * Speed)
    HopY  := NekoY - Abs(Round(Sin(NekoStep * 0.8) * 5))
    NekoGui.Show("x" NekoX " y" HopY " NoActivate")
}

TriggerDesktopDestroyer(Tool) {
    global TermiteList
    switch Tool {
        case "termites":
            Loop 5 {
                TX := Random(100, A_ScreenWidth - 100)
                TY := Random(100, A_ScreenHeight - 100)
                TGui := Gui("+AlwaysOnTop +ToolWindow -Caption +E0x20")
                TGui.BackColor := "78350F"
                TGui.SetFont("s16", "Segoe UI Emoji")
                TGui.Add("Text", "w32 h32 Center BackgroundTrans", "🐜")
                TGui.Show("x" TX " y" TY " w32 h32 NoActivate")
                hRgn := DllCall("CreateRoundRectRgn", "Int", 0, "Int", 0, "Int", 32, "Int", 32, "Int", 16, "Int", 16, "Ptr")
                DllCall("SetWindowRgn", "Ptr", TGui.Hwnd, "Ptr", hRgn, "Int", 1)
                TermiteList.Push({gui: TGui, x: TX, y: TY, vx: Random(-6, 6), vy: Random(-6, 6)})
            }
            SetTimer(UpdateTermites, 80)

        case "hammer":
            Loop 4 {
                SoundBeep(180, 70)
                SpawnDestroyMark("💥", Random(60, A_ScreenWidth - 120), Random(60, A_ScreenHeight - 120), "94A3B8", 54)
                Sleep(90)
            }

        case "flame":
            StartX := Random(100, A_ScreenWidth - 350)
            StartY := Random(120, A_ScreenHeight - 180)
            Loop 6 {
                SoundBeep(Random(120, 260), 45)
                SpawnDestroyMark("🔥", StartX + (A_Index * 42), StartY + Random(-15, 15), "1C1917", 52)
                Sleep(50)
            }

        case "chainsaw":
            StartX := Random(120, A_ScreenWidth - 200)
            StartY := 80
            Loop 7 {
                SoundBeep(Random(220, 340), 40)
                SpawnDestroyMark("🪚", StartX + Random(-12, 12), StartY + (A_Index * 55), "292524", 46)
                Sleep(45)
            }
    }
}

UpdateTermites() {
    global TermiteList
    if (TermiteList.Length = 0) {
        SetTimer(UpdateTermites, 0)
        return
    }
    for T in TermiteList {
        if (Random(1, 6) = 1)
            T.vx := Random(-7, 7), T.vy := Random(-7, 7)
        T.x := Max(10, Min(A_ScreenWidth - 40, T.x + T.vx))
        T.y := Max(10, Min(A_ScreenHeight - 70, T.y + T.vy))
        try T.gui.Show("x" T.x " y" T.y " NoActivate")
        if (Random(1, 4) = 1)
            SpawnDestroyMark("🕳️", T.x, T.y, "18181B", 26)
    }
}

SpawnDestroyMark(EmojiChar, X, Y, BgHex, SizePx) {
    global DestroyGuis
    if (DestroyGuis.Length >= 65) {
        Old := DestroyGuis.RemoveAt(1)
        try Old.Destroy()
    }
    DGui := Gui("+AlwaysOnTop +ToolWindow -Caption +E0x20")
    DGui.BackColor := BgHex
    DGui.MarginX := 0, DGui.MarginY := 0
    DGui.SetFont("s" Round(SizePx * 0.52), "Segoe UI Emoji")
    DGui.Add("Text", "w" SizePx " h" SizePx " Center BackgroundTrans", EmojiChar)
    DGui.Show("x" X " y" Y " w" SizePx " h" SizePx " NoActivate")
    hRgn := DllCall("CreateRoundRectRgn", "Int", 0, "Int", 0, "Int", SizePx, "Int", SizePx, "Int", SizePx, "Int", SizePx, "Ptr")
    DllCall("SetWindowRgn", "Ptr", DGui.Hwnd, "Ptr", hRgn, "Int", 1)
    DestroyGuis.Push(DGui)
}
; ==============================================================================
; PART 24 / 24: BAD DOG! & DESKTOP GOOSE MODULES
; ==============================================================================
#HotIf (!IsInputLocked && DogActive)
~*LButton:: {
    global DogActive, DogTargetX, DogTargetY
    if (!DogActive)
        return
    MouseGetPos(&MX, &MY, &WinHwnd)
    try WinClass := WinGetClass("ahk_id " WinHwnd)
    catch
        return

    if (WinClass ~= "i)^(Progman|WorkerW|CabinetWClass)$") {
        DogTargetX := Max(20, Min(A_ScreenWidth - 80, MX - 20))
        DogTargetY := Max(20, Min(A_ScreenHeight - 80, MY - 20))
        SetTimer(() => TugNearestFile(MX, MY), -180)
    }
}
#HotIf

HandleDogCommand(Action, Val) {
    global DogActive, DogGui, DogX, DogY, Discipline
    switch Action {
        case "SetActive":
            DogActive := (Val = "1")
            if (DogActive) {
                DogX := A_ScreenWidth // 2
                DogY := A_ScreenHeight // 2
                DogGui.Show("x" DogX " y" DogY " NoActivate")
                ShowBarkBubble("WOOF! 🐕")
                SetTimer(UpdateBadDog, 45)
            } else {
                SetTimer(UpdateBadDog, 0)
                DogGui.Hide()
            }
        case "Discipline":
            Discipline := Val
        case "Action":
            if (!DogActive) {
                DogActive := true
                DogGui.Show("x" DogX " y" DogY " NoActivate")
                SetTimer(UpdateBadDog, 45)
            }
            TriggerSpecificMischief(Val)
        case "ClearProps":
            ClearAllDogProps()
    }
}

UpdateBadDog() {
    global DogActive, DogGui
    global DogX, DogY, DogTargetX, DogTargetY, DogStepTick, DogBusyTimer
    global PoopSpots, PoopTrackSteps

    if (!DogActive)
        return

    if (DogBusyTimer > 0) {
        DogBusyTimer--
        Bob := Mod(DogBusyTimer, 2) = 0 ? -5 : 5
        DogGui.Show("x" (DogX + Bob) " y" DogY " NoActivate")
        return
    }

    DogStepTick++
    DX := DogTargetX - DogX
    DY := DogTargetY - DogY
    Dist := Sqrt(DX * DX + DY * DY)

    for Spot in PoopSpots {
        if (Sqrt((DogX - Spot.x) ** 2 + (DogY - Spot.y) ** 2) < 34) {
            PoopTrackSteps := 14
            break
        }
    }

    if (PoopTrackSteps > 0 && Mod(DogStepTick, 3) = 0) {
        PoopTrackSteps--
        SpawnDogProp("🐾", DogX + 14, DogY + 36, "78350F", 34)
    }

    if (Dist < 18) {
        Choices := ["chewwires", "poop", "pee", "tugfile", "tugwin", "dig", "bark"]
        TriggerSpecificMischief(Choices[Random(1, Choices.Length)])
        DogTargetX := Random(70, A_ScreenWidth - 130)
        DogTargetY := Random(70, A_ScreenHeight - 130)
        return
    }

    Speed := 12
    DogX += Round((DX / Dist) * Speed)
    DogY += Round((DY / Dist) * Speed)
    HopY := DogY - Abs(Round(Sin(DogStepTick * 0.75) * 8))

    DogGui.Show("x" DogX " y" HopY " NoActivate")
}

TriggerSpecificMischief(Mode) {
    global DogX, DogY, DogBusyTimer, PoopSpots, PoopTrackSteps

    switch Mode {
        case "chewwires":
            DogX := A_ScreenWidth - 28
            DogY := Random(120, A_ScreenHeight - 180)
            DogBusyTimer := 24
            ShowBarkBubble("*CHOMP* ⚡🔌")
            FlashScreenWiringGlitch()
            MaybeOwnerYells()

        case "poop":
            DogBusyTimer := 18
            SoundBeep(260, 120)
            PX := DogX + 12, PY := DogY + 34
            SpawnDogProp("💩", PX, PY, "5C2D0C", 42)
            PoopSpots.Push({x: PX, y: PY})
            PoopTrackSteps := 12
            MaybeOwnerYells()

        case "pee":
            DogBusyTimer := 20
            SoundBeep(780, 50), SoundBeep(650, 50), SoundBeep(520, 50)
            SpawnDogProp("💦", DogX + 28, DogY + 34, "FACC15", 46)
            MaybeOwnerYells()

        case "tugfile":
            DogBusyTimer := 16
            ShowBarkBubble("GRRR! MY FILE! 🦴")
            TugNearestFile(DogX, DogY)
            MaybeOwnerYells()

        case "tugwin":
            Hwnd := WinActive("A")
            if (Hwnd && IsDogDraggableWindow(Hwnd)) {
                DogBusyTimer := 16
                ShowBarkBubble("WOOF! *TUG* 🐕")
                try {
                    WinGetPos(&WX, &WY, &WW, &WH, "ahk_id " Hwnd)
                    NewX := Max(10, Min(A_ScreenWidth - WW - 10, WX + Random(-65, 65)))
                    NewY := Max(10, Min(A_ScreenHeight - WH - 40, WY + Random(-45, 45)))
                    WinMove(NewX, NewY, , , "ahk_id " Hwnd)
                }
                MaybeOwnerYells()
            }

        case "dig":
            DogBusyTimer := 18
            SoundBeep(480, 60)
            SpawnDogProp("🕳️", DogX + 8, DogY + 32, "292524", 44)
            SpawnDogProp("🦴", DogX + 22, DogY + 26, "E7E5E4", 36)
            MaybeOwnerYells()

        case "bark":
            DogBusyTimer := 12
            ShowBarkBubble("WOOF! WOOF! 🐕")

        case "yell":
            OwnerYellsBadDog()
    }
}

FlashScreenWiringGlitch() {
    GlitchColors := ["00FFFF", "FF00FF", "FFFF00", "000000", "FFFFFF", "FF0000"]
    G := Gui("+AlwaysOnTop +ToolWindow -Caption +E0x20")
    G.Show("x0 y0 w" A_ScreenWidth " h" A_ScreenHeight " NoActivate")
    WinSetTransparent(135, G)
    Loop 7 {
        G.BackColor := GlitchColors[Random(1, GlitchColors.Length)]
        SoundBeep(Random(180, 950), 45)
        Sleep(55)
    }
    try G.Destroy()
}

MaybeOwnerYells() {
    global Discipline
    Chance := (Discipline = "Strict") ? 70 : (Discipline = "Lenient" ? 15 : 35)
    if (Random(1, 100) <= Chance)
        SetTimer(OwnerYellsBadDog, -750)
}

OwnerYellsBadDog() {
    global DogTargetX, DogTargetY
    try {
        Voice := ComObject("SAPI.SpVoice")
        Voice.Speak("Bad dog!", 1)
    }
    ShowBarkBubble("🗣️ BAD DOG!! *whimper*")
    SoundBeep(420, 80), SoundBeep(310, 140)
    DogTargetX := Random(60, A_ScreenWidth - 120)
    DogTargetY := Random(60, A_ScreenHeight - 120)
}

ShowBarkBubble(TextMsg) {
    global BarkGui, DogX, DogY
    SoundBeep(720, 75), SoundBeep(590, 95)
    HideBarkBubble()
    BGui := Gui("+AlwaysOnTop +ToolWindow -Caption +E0x20")
    BGui.BackColor := "FEF08A"
    BGui.SetFont("s9 Bold c18181B", "Segoe UI")
    BGui.Add("Text", "x8 y5 w150 Center BackgroundTrans", TextMsg)
    BX := Max(5, Min(A_ScreenWidth - 175, DogX - 50))
    BY := Max(5, DogY - 34)
    BGui.Show("x" BX " y" BY " w166 h28 NoActivate")
    hRgn := DllCall("CreateRoundRectRgn", "Int", 0, "Int", 0, "Int", 166, "Int", 28, "Int", 12, "Int", 12, "Ptr")
    DllCall("SetWindowRgn", "Ptr", BGui.Hwnd, "Ptr", hRgn, "Int", 1)
    BarkGui := BGui
    SetTimer(HideBarkBubble, -1800)
}

HideBarkBubble() {
    global BarkGui
    if IsObject(BarkGui) {
        try BarkGui.Destroy()
        BarkGui := ""
    }
}

TugNearestFile(RefX, RefY) {
    try {
        DesktopHwnd := ControlGetHwnd("SysListView321", "ahk_class Progman")
        if !DesktopHwnd
            DesktopHwnd := ControlGetHwnd("SysListView321", "ahk_class WorkerW")
        if !DesktopHwnd
            return

        Count := SendMessage(0x1004, 0, 0, , "ahk_id " DesktopHwnd)
        if (Count <= 0)
            return

        Idx  := Random(0, Count - 1)
        NewX := Max(30, Min(A_ScreenWidth - 110, RefX + Random(-160, 160)))
        NewY := Max(30, Min(A_ScreenHeight - 110, RefY + Random(-140, 140)))
        PostMessage(0x100F, Idx, (NewY << 16) | (NewX & 0xFFFF), , "ahk_id " DesktopHwnd)
    }
}

SpawnDogProp(EmojiChar, X, Y, BgHex, SizePx) {
    global PropGuis
    if (PropGuis.Length >= 55) {
        OldGui := PropGuis.RemoveAt(1)
        try OldGui.Destroy()
    }
    PGui := Gui("+AlwaysOnTop +ToolWindow -Caption +E0x20")
    PGui.BackColor := BgHex
    PGui.MarginX := 0, PGui.MarginY := 0
    PGui.SetFont("s" Round(SizePx * 0.52), "Segoe UI Emoji")
    PGui.Add("Text", "w" SizePx " h" SizePx " Center BackgroundTrans", EmojiChar)
    PGui.Show("x" X " y" Y " w" SizePx " h" SizePx " NoActivate")
    hRgn := DllCall("CreateRoundRectRgn", "Int", 0, "Int", 0, "Int", SizePx, "Int", SizePx, "Int", SizePx, "Int", SizePx, "Ptr")
    DllCall("SetWindowRgn", "Ptr", PGui.Hwnd, "Ptr", hRgn, "Int", 1)
    PropGuis.Push(PGui)
}

ClearAllDogProps() {
    global PropGuis, PoopSpots, PoopTrackSteps
    for PGui in PropGuis {
        try PGui.Destroy()
    }
    PropGuis := []
    PoopSpots := []
    PoopTrackSteps := 0
}

IsDogDraggableWindow(Hwnd) {
    try {
        WinClass := WinGetClass("ahk_id " Hwnd)
        if (WinClass ~= "i)^(Progman|WorkerW|Shell_TrayWnd|Shell_SecondaryTrayWnd)$")
            return false
        if (WinGetMinMax("ahk_id " Hwnd) != 0)
            return false
        return true
    }
    return false
}
; ==============================================================================
; DESKTOP GOOSE MODULE
; ==============================================================================
HandleGooseCommand(Action, Val) {
    global GooseActive, GooseGui, GooseX, GooseY, GooseMode
    switch Action {
        case "SetActive":
            GooseActive := (Val = "1")
            if (GooseActive) {
                GooseX := 40
                GooseY := A_ScreenHeight // 2
                GooseMode := "chase"
                GooseGui.Show("x" GooseX " y" GooseY " NoActivate")
                ShowHonkBubble("HONK! 🦢", false)
                SetTimer(UpdateGoose, 35)
            } else {
                SetTimer(UpdateGoose, 0)
                HideHonkBubble()
                GooseGui.Hide()
            }
        case "Say":
            if (!GooseActive) {
                GooseActive := true
                GooseGui.Show("x" GooseX " y" GooseY " NoActivate")
                SetTimer(UpdateGoose, 35)
            }
            Parts := StrSplit(Val, "|", , 2)
            DoSpeak := (Parts.Length = 2 && Trim(Parts[1]) = "1")
            MsgTxt  := (Parts.Length = 2) ? Trim(Parts[2]) : Trim(Val)
            if (MsgTxt != "")
                ShowHonkBubble(MsgTxt, DoSpeak)
        case "Action":
            if (!GooseActive) {
                GooseActive := true
                GooseGui.Show("x" GooseX " y" GooseY " NoActivate")
                SetTimer(UpdateGoose, 35)
            }
            if (Val = "steal") {
                MouseGetPos(&MX, &MY)
                GooseX := Max(10, Min(A_ScreenWidth - 70, MX - 20))
                GooseY := Max(10, Min(A_ScreenHeight - 70, MY - 20))
                StartCursorDrag()
            } else if (Val = "chase") {
                GooseMode := "chase"
                ShowHonkBubble("HONK! COMING FOR YOUR MOUSE!", false)
            } else if (Val = "note") {
                SpawnGooseNote()
            } else if (Val = "honk") {
                ShowHonkBubble("HONK!! HONK!! 🦢", false)
            }
        case "ClearAll":
            ClearGooseMess()
    }
}

UpdateGoose() {
    global GooseActive, GooseGui
    global GooseX, GooseY, GooseTargetX, GooseTargetY, GooseMode, DragTicks, GooseTick

    if (!GooseActive)
        return

    GooseTick++
    MouseGetPos(&MX, &MY)

    if (Mod(GooseTick, 7) = 0)
        SpawnFootprint(GooseX + 20, GooseY + 46)

    if (GooseMode = "dragging_cursor") {
        DragTicks--
        DX := GooseTargetX - GooseX
        DY := GooseTargetY - GooseY
        Dist := Sqrt(DX * DX + DY * DY)

        if (DragTicks <= 0 || Dist < 20) {
            GooseMode := "wander"
            GooseTargetX := Random(100, A_ScreenWidth - 150)
            GooseTargetY := Random(100, A_ScreenHeight - 150)
            return
        }

        Speed := 14
        GooseX += Round((DX / Dist) * Speed)
        GooseY += Round((DY / Dist) * Speed)
        WaddleY := GooseY - Abs(Round(Sin(GooseTick * 0.9) * 6))

        GooseGui.Show("x" GooseX " y" WaddleY " NoActivate")
        MoveSpeechBubble(GooseX, WaddleY)
        DllCall("SetCursorPos", "Int", GooseX + 48, "Int", WaddleY + 24)
        return
    }

    if (GooseMode = "chase") {
        GooseTargetX := MX - 40
        GooseTargetY := MY - 20
        Speed := 15
    } else {
        Speed := 9
    }

    DX := GooseTargetX - GooseX
    DY := GooseTargetY - GooseY
    Dist := Sqrt(DX * DX + DY * DY)

    if (GooseMode = "chase" && Dist < 32) {
        StartCursorDrag()
        return
    }

    if (Dist < 22) {
        Roll := Random(1, 100)
        if (Roll <= 55) {
            GooseMode := "chase"
            ShowHonkBubble("HONK! 🦢", false)
        } else if (Roll <= 75) {
            SpawnGooseNote()
            GooseTargetX := Random(100, A_ScreenWidth - 150)
            GooseTargetY := Random(100, A_ScreenHeight - 150)
        } else {
            GooseTargetX := Random(100, A_ScreenWidth - 150)
            GooseTargetY := Random(100, A_ScreenHeight - 150)
        }
        return
    }

    GooseX += Round((DX / Dist) * Speed)
    GooseY += Round((DY / Dist) * Speed)
    WaddleY := GooseY - Abs(Round(Sin(GooseTick * 0.8) * 6))

    GooseGui.Show("x" GooseX " y" WaddleY " NoActivate")
    MoveSpeechBubble(GooseX, WaddleY)
}

MoveSpeechBubble(GX, GY) {
    global HonkGui, HonkW, HonkH
    if IsObject(HonkGui) {
        HX := Max(5, Min(A_ScreenWidth - HonkW - 5, GX - (HonkW // 2) + 32))
        HY := Max(5, GY - HonkH - 6)
        try HonkGui.Show("x" HX " y" HY " NoActivate")
    }
}

StartCursorDrag() {
    global GooseMode, DragTicks, GooseTargetX, GooseTargetY
    GooseMode := "dragging_cursor"
    DragTicks := 55
    GooseTargetX := Random(60, A_ScreenWidth - 120)
    GooseTargetY := Random(60, A_ScreenHeight - 120)
    ShowHonkBubble("HONK! MY MOUSE NOW! 🖱️", false)
}

ShowHonkBubble(TextMsg, SpeakAloud := false) {
    global HonkGui, HonkW, HonkH, GooseX, GooseY
    SoundBeep(620, 90), SoundBeep(480, 120)
    HideHonkBubble()

    Rows  := Max(1, Ceil(StrLen(TextMsg) / 38))
    HonkW := Min(340, Max(190, StrLen(TextMsg) * 8 + 28))
    HonkH := 14 + (Rows * 18)

    HGui := Gui("+AlwaysOnTop +ToolWindow -Caption +E0x20")
    HGui.BackColor := "FEF08A"
    HGui.SetFont("s9 Bold c18181B", "Segoe UI")
    HGui.Add("Text", "x10 y7 w" (HonkW - 20) " r" Rows " Center BackgroundTrans", TextMsg)

    HX := Max(5, Min(A_ScreenWidth - HonkW - 5, GooseX - (HonkW // 2) + 32))
    HY := Max(5, GooseY - HonkH - 6)
    HGui.Show("x" HX " y" HY " w" HonkW " h" HonkH " NoActivate")
    hRgn := DllCall("CreateRoundRectRgn", "Int", 0, "Int", 0, "Int", HonkW, "Int", HonkH, "Int", 14, "Int", 14, "Ptr")
    DllCall("SetWindowRgn", "Ptr", HGui.Hwnd, "Ptr", hRgn, "Int", 1)
    HonkGui := HGui

    if (SpeakAloud) {
        try {
            Voice := ComObject("SAPI.SpVoice")
            Voice.Speak(TextMsg, 1)
        }
    }

    ShowMs := Max(3800, StrLen(TextMsg) * 85)
    SetTimer(HideHonkBubble, -ShowMs)
}

HideHonkBubble() {
    global HonkGui
    if IsObject(HonkGui) {
        try HonkGui.Destroy()
        HonkGui := ""
    }
}

SpawnFootprint(X, Y) {
    global Footprints
    if (Footprints.Length >= 45) {
        Old := Footprints.RemoveAt(1)
        try Old.Destroy()
    }
    FGui := Gui("+AlwaysOnTop +ToolWindow -Caption +E0x20")
    FGui.BackColor := "EA580C"
    FGui.MarginX := 0, FGui.MarginY := 0
    FGui.SetFont("s12", "Segoe UI Emoji")
    FGui.Add("Text", "w22 h22 Center BackgroundTrans", "🐾")
    FGui.Show("x" X " y" Y " w22 h22 NoActivate")
    hRgn := DllCall("CreateRoundRectRgn", "Int", 0, "Int", 0, "Int", 22, "Int", 22, "Int", 22, "Int", 22, "Ptr")
    DllCall("SetWindowRgn", "Ptr", FGui.Hwnd, "Ptr", hRgn, "Int", 1)
    Footprints.Push(FGui)
}

SpawnGooseNote() {
    global NoteGuis, GooseX, GooseY
    Notes := [
        "HONK! Peace was never an option.",
        "I stole your cursor. What are you gonna do about it?",
        "Your 'Microsoft Support' session has been taken over by a goose.",
        "HONK! Stop trying to open Command Prompt!",
        "This PC belongs to the goose now."
    ]
    if (NoteGuis.Length >= 6) {
        Old := NoteGuis.RemoveAt(1)
        try Old.Destroy()
    }
    NGui := Gui("+AlwaysOnTop +ToolWindow", "Goose Note.txt - Notepad")
    NGui.BackColor := "FFFFFF"
    NGui.SetFont("s10", "Consolas")
    NGui.Add("Text", "x12 y12 w250 r3", Notes[Random(1, Notes.Length)])
    BtnClose := NGui.Add("Button", "x185 y+8 w75 h24", "Close")
    BtnClose.OnEvent("Click", (*) => NGui.Destroy())
    NX := Max(20, Min(A_ScreenWidth - 300, GooseX + 30))
    NY := Max(20, Min(A_ScreenHeight - 160, GooseY - 20))
    NGui.Show("x" NX " y" NY " w275")
    NoteGuis.Push(NGui)
    ShowHonkBubble("HONK! READ THIS! 📝", false)
}

ClearGooseMess() {
    global Footprints, NoteGuis
    for F in Footprints {
        try F.Destroy()
    }
    Footprints := []
    for N in NoteGuis {
        try N.Destroy()
    }
    NoteGuis := []
}
