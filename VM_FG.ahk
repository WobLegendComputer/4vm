#Requires AutoHotkey v2.0
#SingleInstance Force
CoordMode("Mouse", "Screen")

; --- Global State & VirtualBox Shared Folder Path ---
global CmdFile := "Z:\Config\stickman_cmd.txt"
global LastTS := ""
global Active := false
global AutoAI := true
global SoundOn := true
global KnockbackOn := true
global TargetElemPlat := ""
global Bullets := []
global Splatters := []
global Ladders := []
global ThrownIcons := []
global SparkX := -100, SparkY := -100, SparkTimer := 0
global PowText := "", PowX := 0, PowY := 0, PowTimer := 0
global PrevMX := 0, PrevMY := 0

; Visual Lasso & Multi-Bounce Decoy Cursor State
global LassoOwner := 0, LassoX := 0.0, LassoY := 0.0, LassoStage := 0
global DecoyActive := false
global DecoyX := 0.0, DecoyY := 0.0, DecoyVX := 0.0, DecoyVY := 0.0, DecoyLife := 0
global DecoyTrail := []

; --- Pre-Generate Retro 8-Bit WAV Sound Effects ---
global SfxDir := A_Temp "\Stickman8BitSFX"
DirCreate(SfxDir)
BuildAllRetroSounds()

BuildAllRetroSounds() {
    global SfxDir
    MakeWav(SfxDir "\punch.wav", 240, 90, 65, "noise")
    MakeWav(SfxDir "\kick.wav", 380, 120, 85, "slide")
    MakeWav(SfxDir "\laser.wav", 1250, 260, 95, "slide")
    MakeWav(SfxDir "\lasso.wav", 520, 980, 130, "slide")
    MakeWav(SfxDir "\throw.wav", 300, 880, 140, "slide")
    MakeWav(SfxDir "\boing.wav", 280, 640, 75, "sine")
    MakeWav(SfxDir "\hurt.wav", 420, 110, 120, "square")
    MakeWav(SfxDir "\spawn.wav", 440, 880, 110, "sine")
}

MakeWav(filePath, fStart, fEnd, ms, waveType) {
    sampleRate := 22050
    numSamples := Integer(sampleRate * (ms / 1000.0))
    dataSize := numSamples
    buf := Buffer(44 + dataSize, 0)

    NumPut("UInt", 0x46464952, buf, 0)
    NumPut("UInt", 36 + dataSize, buf, 4)
    NumPut("UInt", 0x45564157, buf, 8)
    NumPut("UInt", 0x20746D66, buf, 12)
    NumPut("UInt", 16, buf, 16)
    NumPut("UShort", 1, buf, 20)
    NumPut("UShort", 1, buf, 22)
    NumPut("UInt", sampleRate, buf, 24)
    NumPut("UInt", sampleRate, buf, 28)
    NumPut("UShort", 1, buf, 32)
    NumPut("UShort", 8, buf, 34)
    NumPut("UInt", 0x61746164, buf, 36)
    NumPut("UInt", dataSize, buf, 40)

    phase := 0.0
    Loop numSamples {
        i := A_Index - 1
        t := i / numSamples
        freq := fStart + (fEnd - fStart) * t
        env := (1.0 - t) * 95.0
        phase += (2.0 * 3.14159265 * freq) / sampleRate
        if (waveType == "noise")
            val := (Random(-100, 100) / 100.0) * env
        else if (waveType == "square")
            val := (Sin(phase) >= 0 ? 1.0 : -1.0) * env
        else
            val := Sin(phase) * env
        NumPut("UChar", Max(0, Min(255, Integer(128 + val))), buf, 44 + i)
    }
    f := FileOpen(filePath, "w")
    if (f) {
        f.RawWrite(buf)
        f.Close()
    }
}

PlaySFX(name) {
    global SoundOn, SfxDir
    if (!SoundOn)
        return
    DllCall("winmm\PlaySoundW", "WStr", SfxDir "\" name ".wav", "Ptr", 0, "UInt", 0x20001)
}

KnockMouse(dx, dy) {
    global KnockbackOn
    if (!KnockbackOn)
        return
    MouseGetPos(&cx, &cy)
    nx := Max(15, Min(A_ScreenWidth - 15, Integer(cx + dx)))
    ny := Max(15, Min(A_ScreenHeight - 15, Integer(cy + dy)))
    DllCall("SetCursorPos", "Int", nx, "Int", ny)
}
; --- Initialize Windows UI Automation ---
global pUIA := 0
try {
    CLSID_CUIAutomation := "{FF48DBA4-60EF-4201-AA87-54103EEF594E}"
    IID_IUIAutomation := "{30CBE57D-D9D0-452A-AB13-7AC5AC4825EE}"
    pUIA := ComObject(CLSID_CUIAutomation, IID_IUIAutomation)
}

; --- Initialize GDI+ Transparent Click-Through Overlay ---
hGdiPlus := DllCall("LoadLibrary", "Str", "gdiplus.dll", "Ptr")
si := Buffer(24, 0)
NumPut("UInt", 1, si, 0)
DllCall("gdiplus\GdiplusStartup", "Ptr*", &pToken := 0, "Ptr", si, "Ptr", 0)

Overlay := Gui("+AlwaysOnTop -Caption +ToolWindow +E0x80000 +E0x20")
Overlay.Show("x0 y0 w" A_ScreenWidth " h" A_ScreenHeight " NoActivate")
hwnd := Overlay.Hwnd

hdcScreen := DllCall("GetDC", "Ptr", 0, "Ptr")
hdcMem := DllCall("CreateCompatibleDC", "Ptr", hdcScreen, "Ptr")
bi := Buffer(40, 0)
NumPut("UInt", 40, bi, 0), NumPut("Int", A_ScreenWidth, bi, 4), NumPut("Int", -A_ScreenHeight, bi, 8)
NumPut("UShort", 1, bi, 12), NumPut("UShort", 32, bi, 14)
hbm := DllCall("CreateDIBSection", "Ptr", hdcMem, "Ptr", bi, "UInt", 0, "Ptr*", &pBits := 0, "Ptr", 0, "UInt", 0, "Ptr")
obm := DllCall("SelectObject", "Ptr", hdcMem, "Ptr", hbm, "Ptr")

DllCall("gdiplus\GdipCreateFromHDC", "Ptr", hdcMem, "Ptr*", &pGraphics := 0)
DllCall("gdiplus\GdipSetSmoothingMode", "Ptr", pGraphics, "Int", 4)

DllCall("gdiplus\GdipGraphicsClear", "Ptr", pGraphics, "UInt", 0x00000000)
UpdateLayered()

; --- Load Classic Windows Desktop Icons (This PC, Recycle Bin, Folder, File) ---
global DesktopIcons := []
for idx in [15, 31, 32, 3, 1] {
    hIc := DllCall("shell32\ExtractIconW", "Ptr", 0, "WStr", "shell32.dll", "UInt", idx, "Ptr")
    if (hIc && hIc != 1)
        DesktopIcons.Push(hIc)
}

global FighterColors := [0xFF111111, 0xFFD92B2B, 0xFF0066FF, 0xFF16A34A, 0xFF9333EA, 0xFFEA580C, 0xFF0891B2, 0xFFDB2777]
global BodyPens := []
global HeadBrushes := []
for col in FighterColors {
    DllCall("gdiplus\GdipCreatePen1", "UInt", col, "Float", 4.0, "Int", 2, "Ptr*", &pB := 0)
    DllCall("gdiplus\GdipCreateSolidFill", "UInt", col, "Ptr*", &pH := 0)
    BodyPens.Push(pB)
    HeadBrushes.Push(pH)
}

DllCall("gdiplus\GdipCreatePen1", "UInt", 0xFFFFFFFF, "Float", 7.0, "Int", 2, "Ptr*", &pPenGlow := 0)
DllCall("gdiplus\GdipCreatePen1", "UInt", 0xFF333333, "Float", 5.0, "Int", 2, "Ptr*", &pPenGun := 0)
DllCall("gdiplus\GdipCreatePen1", "UInt", 0xFFFF3B30, "Float", 3.5, "Int", 2, "Ptr*", &pPenSpark := 0)
DllCall("gdiplus\GdipCreatePen1", "UInt", 0xFF00E5FF, "Float", 4.5, "Int", 2, "Ptr*", &pPenLaser1 := 0)
DllCall("gdiplus\GdipCreatePen1", "UInt", 0xFFFF5500, "Float", 4.5, "Int", 2, "Ptr*", &pPenLaser2 := 0)
DllCall("gdiplus\GdipCreatePen1", "UInt", 0xFFD4A017, "Float", 3.0, "Int", 2, "Ptr*", &pPenRope := 0)
DllCall("gdiplus\GdipCreatePen1", "UInt", 0x8800E5FF, "Float", 3.0, "Int", 2, "Ptr*", &pPenTrail := 0)
DllCall("gdiplus\GdipCreatePen1", "UInt", 0xFFEAB308, "Float", 4.0, "Int", 2, "Ptr*", &pPenScaffold := 0)
DllCall("gdiplus\GdipCreatePen1", "UInt", 0xFF475569, "Float", 3.0, "Int", 2, "Ptr*", &pPenSteel := 0)
DllCall("gdiplus\GdipCreatePen1", "UInt", 0xFFB45309, "Float", 4.5, "Int", 2, "Ptr*", &pPenPlank := 0)
DllCall("gdiplus\GdipCreateSolidFill", "UInt", 0xFFFFCC00, "Ptr*", &pBrushFlash := 0)
DllCall("gdiplus\GdipCreateSolidFill", "UInt", 0xCCBB0000, "Ptr*", &pBrushSplat := 0)
DllCall("gdiplus\GdipCreatePen1", "UInt", 0xFFFFFFFF, "Float", 2.0, "Int", 2, "Ptr*", &pPenHeadOutline := 0)

DllCall("gdiplus\GdipCreateFontFamilyFromName", "WStr", "Impact", "Ptr", 0, "Ptr*", &pFontFam := 0)
if (!pFontFam)
    DllCall("gdiplus\GdipCreateFontFamilyFromName", "WStr", "Segoe UI", "Ptr", 0, "Ptr*", &pFontFam := 0)
DllCall("gdiplus\GdipCreateFont", "Ptr", pFontFam, "Float", 18.0, "Int", 1, "Int", 2, "Ptr*", &pFont := 0)
DllCall("gdiplus\GdipCreateSolidFill", "UInt", 0xFFFF3B30, "Ptr*", &pBrushPow := 0)

global Fighters := []
Loop 4
    SpawnFighter(A_Index)
SpawnLadder("SCAFFOLD", Integer(A_ScreenWidth * 0.22))
SpawnLadder("PLATFORM", Integer(A_ScreenWidth * 0.74))

MouseGetPos(&PrevMX, &PrevMY)
PollHostCommand()
SetTimer(PollHostCommand, 200)
SetTimer(ScanUIElement, 180)
SetTimer(GameLoop, 16)

SpawnFighter(idNum) {
    global Fighters, BodyPens
    styleIdx := Mod(idNum - 1, BodyPens.Length) + 1
    startX := Random(80, A_ScreenWidth - 80)
    flank := ((Mod(idNum, 2) == 1) ? -1 : 1) * (10 + Mod(idNum, 4) * 8)
    spd := 8.5 + Mod(idNum, 4) * 0.65
    Fighters.Push({
        id: idNum, style: styleIdx, x: Float(startX), y: 120.0,
        vx: Random(-4, 4) * 1.0, vy: -4.0, dir: 1, state: "JUMP", timer: 14,
        phase: idNum * 0.7, aim: 0.0, muzzle: 0, wallX: 0, topY: 0, drop: 0,
        flankX: flank, speed: spd, heldIcon: 0
    })
}

SpawnLadder(kind, xPos := "") {
    global Ladders
    floorY := A_ScreenHeight - 60
    if (xPos == "")
        xPos := Random(140, A_ScreenWidth - 220)
    if (kind == "SCAFFOLD") {
        Ladders.Push({type: "SCAFFOLD", x: xPos, topY: floorY - 360, botY: floorY, w: 130})
    } else {
        Ladders.Push({type: "PLATFORM", x: xPos, topY: floorY - 190, botY: floorY, w: 96})
    }
    while (Ladders.Length > 6)
        Ladders.RemoveAt(1)
}
PollHostCommand() {
    global CmdFile, LastTS, Active, AutoAI, SoundOn, KnockbackOn, Fighters, pGraphics, Splatters, Ladders, LassoStage, ThrownIcons
    try {
        if !FileExist(CmdFile)
            return
        raw := Trim(FileRead(CmdFile), " `t`r`n")
        if (raw == "")
            return

        newAct := Active, newAI := AutoAI, newSfx := SoundOn, newKb := KnockbackOn
        targetCnt := Fighters.Length, cmd := "", ts := ""
        for part in StrSplit(raw, "|") {
            kv := StrSplit(part, "=")
            if (kv.Length == 2) {
                if (kv[1] == "ACT")
                    newAct := (kv[2] == "1")
                else if (kv[1] == "CNT")
                    targetCnt := Integer(kv[2])
                else if (kv[1] == "AI")
                    newAI := (kv[2] == "1")
                else if (kv[1] == "SFX")
                    newSfx := (kv[2] == "1")
                else if (kv[1] == "KB")
                    newKb := (kv[2] == "1")
                else if (kv[1] == "CMD")
                    cmd := kv[2]
                else if (kv[1] == "TS")
                    ts := kv[2]
            }
        }

        if (Active && !newAct) {
            DllCall("gdiplus\GdipGraphicsClear", "Ptr", pGraphics, "UInt", 0x00000000)
            UpdateLayered()
        }
        Active := newAct, AutoAI := newAI, SoundOn := newSfx, KnockbackOn := newKb

        while (Fighters.Length < targetCnt && Fighters.Length < 15)
            SpawnFighter(Fighters.Length + 1)
        while (Fighters.Length > targetCnt && Fighters.Length > 1)
            Fighters.Pop()

        if (ts != "" && ts != LastTS) {
            LastTS := ts
            if (cmd == "CLEAN") {
                Splatters := []
                ThrownIcons := []
            } else if (cmd == "ADD_SCAFFOLD") {
                SpawnLadder("SCAFFOLD")
                ShowPow("SCAFFOLD BUILT!", Ladders[Ladders.Length].x + 40, Ladders[Ladders.Length].topY)
                PlaySFX("spawn")
            } else if (cmd == "ADD_PLAT_LADDER") {
                SpawnLadder("PLATFORM")
                ShowPow("PLATFORM LADDER!", Ladders[Ladders.Length].x + 30, Ladders[Ladders.Length].topY)
                PlaySFX("spawn")
            } else if (cmd == "CLEAR_LADDERS") {
                Ladders := []
                PlaySFX("boing")
            } else if (cmd == "ADD_FIGHTER") {
                newest := Fighters[Fighters.Length]
                ShowPow("NEW CHALLENGER!", newest.x, newest.y)
                PlaySFX("spawn")
            } else if (cmd == "RESET_FIGHTERS") {
                LassoStage := 0
                ShowPow("SQUAD RESET!", A_ScreenWidth / 2, A_ScreenHeight / 2)
                PlaySFX("boing")
            } else if (cmd == "SWARM" && Active) {
                moves := ["PUNCH", "KICK", "SHOOT", "THROW_ICONS", "THROW"]
                for f in Fighters {
                    if (f.id == 1 && LassoStage == 0)
                        TriggerMove(f, "LASSO")
                    else
                        TriggerMove(f, moves[Mod(f.id - 1, moves.Length) + 1])
                }
            } else if (cmd != "" && cmd != "SYNC" && Active) {
                for f in Fighters {
                    if (cmd == "LASSO" || cmd == "THROW") {
                        if (f.id == 1)
                            TriggerMove(f, cmd)
                    } else {
                        TriggerMove(f, cmd)
                    }
                }
            }
        }
    }
}

Atan2(y, x) {
    return DllCall("msvcrt\atan2", "Double", y, "Double", x, "CDecl Double")
}

ShowPow(txt, x, y) {
    global PowText, PowX, PowY, PowTimer
    PowText := txt, PowX := x - 45, PowY := y - 28, PowTimer := 18
}

AddSplatter(x, y, count := 7) {
    global Splatters
    Loop count {
        Splatters.Push({
            x: x + Random(-28, 28),
            y: y + Random(-28, 28),
            r: Random(4, 13),
            life: Random(300, 550)
        })
    }
    while (Splatters.Length > 130)
        Splatters.RemoveAt(1)
}
ScanUIElement() {
    global pUIA, TargetElemPlat, Active
    if (!Active || !pUIA)
        return
    try {
        MouseGetPos(&mx, &my)
        pt := (mx & 0xFFFFFFFF) | (my << 32)
        ComCall(7, pUIA, "Int64", pt, "Ptr*", &pElem := 0)
        if (pElem) {
            rect := Buffer(16, 0)
            ComCall(43, pElem, "Ptr", rect)
            ObjRelease(pElem)
            l := NumGet(rect, 0, "Int"), t := NumGet(rect, 4, "Int")
            r := NumGet(rect, 8, "Int"), b := NumGet(rect, 12, "Int")
            w := r - l, h := b - t
            if (w >= 24 && w <= 650 && h >= 12 && h <= 160 && t > 20 && t < A_ScreenHeight - 70) {
                TargetElemPlat := {l: l, t: t, r: r, b: b}
                return
            }
        }
    }
    TargetElemPlat := ""
}

GetAllPlatforms() {
    global Ladders, TargetElemPlat, hwnd
    platforms := []
    if (IsObject(TargetElemPlat))
        platforms.Push(TargetElemPlat)

    for lad in Ladders {
        if (lad.type == "SCAFFOLD") {
            platforms.Push({l: lad.x, t: lad.topY, r: lad.x + lad.w, b: lad.botY})
            platforms.Push({l: lad.x, t: lad.topY + 120, r: lad.x + lad.w, b: lad.botY})
            platforms.Push({l: lad.x, t: lad.topY + 240, r: lad.x + lad.w, b: lad.botY})
        } else {
            platforms.Push({l: lad.x + 28, t: lad.topY, r: lad.x + lad.w, b: lad.botY})
        }
    }

    for winId in WinGetList() {
        if (winId == hwnd)
            continue
        try {
            if (WinGetMinMax(winId) == -1)
                continue
            cls := WinGetClass(winId)
            if (cls == "Progman" || cls == "WorkerW" || cls == "Shell_TrayWnd")
                continue
            WinGetPos(&wx, &wy, &ww, &wh, winId)
            if (ww > 140 && wh > 100 && wy > 25 && wy < A_ScreenHeight - 80)
                platforms.Push({l: wx, t: wy, r: wx + ww, b: wy + wh})
        }
    }
    return platforms
}

TriggerMove(f, moveName, tx := "", ty := "", isPvP := false) {
    global LassoOwner, LassoX, LassoY, LassoStage, DecoyActive, DecoyX, DecoyY, DecoyVX, DecoyVY, DecoyLife, DecoyTrail, DesktopIcons

    if (tx == "" || ty == "") {
        MouseGetPos(&mx, &my)
        tx := mx + f.flankX, ty := my
    }

    dx := tx - f.x
    dy := ty - (f.y - 48)
    f.dir := (dx >= 0) ? 1 : -1

    if (moveName == "PUNCH") {
        f.x := tx - f.dir * 34
        f.y := Min(A_ScreenHeight - 60, ty + 38)
        f.state := "PUNCH", f.timer := 14
        ShowPow("POW!", tx, ty)
        AddSplatter(tx, ty, 6)
        if (!isPvP)
            KnockMouse(f.dir * Random(18, 35), Random(-15, 15))
        else
            KnockNearestFighter(f, tx, ty, f.dir * 12.0, -7.0)
        PlaySFX("punch")
    } else if (moveName == "KICK") {
        f.x := tx - f.dir * 52
        f.y := Min(A_ScreenHeight - 60, ty + 38)
        f.state := "KICK", f.timer := 16, f.vy := -8.5, f.vx := f.dir * 6.5
        ShowPow("WHACK!", tx, ty)
        AddSplatter(tx, ty, 8)
        if (!isPvP)
            KnockMouse(f.dir * Random(30, 55), Random(-25, 25))
        else
            KnockNearestFighter(f, tx, ty, f.dir * 16.0, -10.5)
        PlaySFX("kick")
    } else if (moveName == "SHOOT") {
        f.state := "SHOOT", f.timer := 24, f.aim := Atan2(dy, dx)
    } else if (moveName == "LASSO") {
        f.state := "LASSO", f.timer := 42
        LassoOwner := f.id, LassoStage := 1
        LassoX := f.x, LassoY := f.y - 55
        DecoyTrail := []
        PlaySFX("lasso")
    } else if (moveName == "THROW") {
        f.x := tx - f.dir * 25
        f.y := Min(A_ScreenHeight - 60, ty + 38)
        f.state := "THROW", f.timer := 24
        DecoyActive := true, DecoyX := tx, DecoyY := ty, DecoyVX := 0, DecoyVY := 0, DecoyLife := 150
        DecoyTrail := []
        AddSplatter(tx, ty, 6)
        if (!isPvP)
            KnockMouse(f.dir * 45, -35)
        else
            KnockNearestFighter(f, tx, ty, f.dir * 18.0, -12.0)
        PlaySFX("punch")
    } else if (moveName == "THROW_ICONS" && DesktopIcons.Length > 0) {
        f.state := "THROW_ICON", f.timer := 20
        f.heldIcon := DesktopIcons[Random(1, DesktopIcons.Length)]
        PlaySFX("spawn")
    }
}

KnockNearestFighter(attacker, tx, ty, kvx, kvy) {
    global Fighters
    for other in Fighters {
        if (other.id == attacker.id)
            continue
        if (Sqrt((other.x - tx)**2 + ((other.y - 35) - ty)**2) < 55 && other.state != "HURT") {
            other.state := "HURT", other.timer := 16
            other.vx := kvx, other.vy := kvy
            other.dir := (kvx >= 0) ? -1 : 1
            break
        }
    }
}
GameLoop() {
    global Active, AutoAI, Fighters, Bullets, TargetElemPlat, Splatters, Ladders, ThrownIcons
    global SparkX, SparkY, SparkTimer, PowText, PowX, PowY, PowTimer, PrevMX, PrevMY
    global LassoOwner, LassoX, LassoY, LassoStage, DecoyActive, DecoyX, DecoyY, DecoyVX, DecoyVY, DecoyLife, DecoyTrail

    if (!Active)
        return

    MouseGetPos(&mx, &my)
    mouseSpeed := Sqrt((mx - PrevMX)**2 + (my - PrevMY)**2)
    PrevMX := mx, PrevMY := my

    ; Detect if mouse is off-screen (pinned to VM window borders)
    mouseOffScreen := (mx <= 3 || mx >= A_ScreenWidth - 4 || my <= 3 || my >= A_ScreenHeight - 4)

    platforms := GetAllPlatforms()
    floorY := A_ScreenHeight - 60

    if (PowTimer > 0)
        PowTimer -= 1

    for f in Fighters {
        isPvP := false
        if (mouseOffScreen && Fighters.Length > 1) {
            bestDist := 999999.0
            rival := ""
            for other in Fighters {
                if (other.id == f.id)
                    continue
                d := Sqrt((other.x - f.x)**2 + (other.y - f.y)**2)
                if (d < bestDist) {
                    bestDist := d
                    rival := other
                }
            }
            if (IsObject(rival)) {
                isPvP := true
                tx := rival.x - (f.dir * 18)
                ty := rival.y - 38
            } else {
                tx := A_ScreenWidth / 2 + f.flankX
                ty := floorY - 38
            }
        } else {
            tx := mx + f.flankX
            ty := my
        }

        dx := tx - f.x
        dy := ty - (f.y - 48)
        dist := Sqrt(dx*dx + dy*dy)

        if (!mouseOffScreen) {
            mDist := Sqrt((mx - f.x)**2 + (my - (f.y - 42))**2)
            if (mDist < 42 && mouseSpeed > 55 && f.state != "HURT") {
                f.state := "HURT", f.timer := 14
                f.dir := (mx >= f.x) ? 1 : -1
                f.vx := -f.dir * 12.0, f.vy := -7.5
                SparkX := mx, SparkY := my, SparkTimer := 10
                ShowPow("GRR!", f.x, f.y - 55)
                AddSplatter(f.x, f.y - 40, 5)
                PlaySFX("hurt")
            }
        }

        if (f.timer > 0) {
            f.timer -= 1
            if (f.timer == 0 && f.state != "CLIMB") {
                f.state := "RUN"
                if (LassoOwner == f.id)
                    LassoStage := 0
            }
        }
        if (f.muzzle > 0)
            f.muzzle -= 1
        if (f.drop > 0)
            f.drop -= 1

        onGround := (Abs(f.vy) < 0.1 && f.state != "CLIMB" && f.state != "JUMP")

        if (f.state == "CLIMB") {
            f.x := f.wallX, f.y -= 5.5
            f.vx := 0.0, f.vy := 0.0, f.phase += 0.38
            if (f.y <= f.topY) {
                f.y := f.topY, f.vy := -2.0, f.vx := f.dir * 5.0, f.state := "RUN"
            }
            if (ty > f.y + 130 && Random(1, 25) == 1)
                f.state := "JUMP", f.vx := -f.dir * 5.0
        } else if (f.state == "LASSO" && LassoOwner == f.id) {
            f.dir := (dx >= 0) ? 1 : -1
            f.phase += 0.45
            handX := f.x + f.dir * 12, handY := f.y - 54
            if (LassoStage == 1) {
                LassoX += (tx - LassoX) * 0.28
                LassoY += (ty - LassoY) * 0.28
                if (Sqrt((tx - LassoX)**2 + (ty - LassoY)**2) < 22 || f.timer < 24) {
                    LassoStage := 2
                    DecoyActive := true, DecoyX := tx, DecoyY := ty, DecoyVX := 0, DecoyVY := 0, DecoyLife := 50
                    DecoyTrail := []
                    SparkX := tx, SparkY := ty, SparkTimer := 8
                    ShowPow("GOTCHA!", tx, ty)
                    AddSplatter(tx, ty, 5)
                    if (!isPvP)
                        KnockMouse((handX - mx) * 0.25, (handY - my) * 0.25)
                    else
                        KnockNearestFighter(f, tx, ty, (handX - tx) * 0.15, -8.0)
                    PlaySFX("boing")
                }
            } else if (LassoStage == 2) {
                LassoX += (handX - LassoX) * 0.22
                LassoY += (handY - LassoY) * 0.22
                DecoyX := LassoX, DecoyY := LassoY
                DecoyTrail.Push({x: DecoyX, y: DecoyY})
                if (DecoyTrail.Length > 14)
                    DecoyTrail.RemoveAt(1)
            }
        } else if (f.state == "THROW") {
            if (f.timer > 12) {
                DecoyX := f.x, DecoyY := f.y - 78
            } else if (f.timer == 12) {
                throwDir := (f.x < A_ScreenWidth / 2) ? 1 : -1
                f.dir := throwDir
                DecoyVX := throwDir * 34.0
                DecoyVY := -18.0
                SparkX := DecoyX, SparkY := DecoyY, SparkTimer := 12
                ShowPow("YEET!", DecoyX, DecoyY)
                if (!isPvP)
                    KnockMouse(throwDir * 65, -40)
                PlaySFX("throw")
            }
        } else if (f.state == "THROW_ICON") {
            f.vx *= 0.7
            f.dir := (tx >= f.x) ? 1 : -1
            if (f.timer == 10 && f.heldIcon != 0) {
                startX := f.x, startY := f.y - 76
                flightTime := Max(12.0, Min(22.0, dist / 28.0))
                ivx := (tx - startX) / flightTime
                ivy := ((ty - startY) / flightTime) - (0.5 * 0.55 * flightTime)
                ThrownIcons.Push({hIcon: f.heldIcon, ownerId: f.id, x: startX, y: startY, vx: ivx, vy: ivy, life: 130, hitTarget: false})
                while (ThrownIcons.Length > 35)
                    ThrownIcons.RemoveAt(1)
                f.heldIcon := 0
                PlaySFX("throw")
            }
        } else if (f.state == "SHOOT") {
            f.vx *= 0.7
            f.dir := (dx >= 0) ? 1 : -1
            f.aim := Atan2(dy, dx)
            if (f.timer == 20 || f.timer == 12 || f.timer == 4) {
                Bullets.Push({style: f.style, ownerId: f.id, x: f.x + Cos(f.aim) * 34, y: (f.y - 52) + Sin(f.aim) * 34, vx: Cos(f.aim) * 24.0, vy: Sin(f.aim) * 24.0, life: 45})
                f.muzzle := 4
                PlaySFX("laser")
            }
        } else if (f.state == "PUNCH" || f.state == "KICK") {
            f.phase += 0.5
        }
        else if (f.state == "RUN") {
            f.dir := (dx >= 0) ? 1 : -1
            if (AutoAI) {
                if (dist > 150 && dist < 750 && onGround && Random(1, 28) == 1) {
                    pick := Random(1, 3)
                    if (pick == 1 && LassoStage == 0)
                        TriggerMove(f, "LASSO", tx, ty, isPvP)
                    else if (pick == 2)
                        TriggerMove(f, "THROW_ICONS", tx, ty, isPvP)
                    else
                        TriggerMove(f, "SHOOT", tx, ty, isPvP)
                } else if (Abs(dx) > 32) {
                    f.vx := f.dir * f.speed, f.phase += 0.44
                } else {
                    f.vx *= 0.6, f.phase += 0.15
                    if (dist < 75 && Random(1, 3) == 1) {
                        atk := Random(1, 4)
                        TriggerMove(f, atk == 1 ? "PUNCH" : (atk == 2 ? "KICK" : (atk == 3 ? "THROW" : "THROW_ICONS")), tx, ty, isPvP)
                    }
                }

                for lad in Ladders {
                    ladClimbX := lad.x + 16
                    if (Abs(f.x - ladClimbX) < 18 && f.y > lad.topY + 25 && f.y <= lad.botY + 10) {
                        if (ty < f.y - 25 || Random(1, 55) == 1) {
                            f.state := "CLIMB", f.dir := 1, f.wallX := ladClimbX, f.topY := lad.topY, f.timer := 140
                            break
                        }
                    }
                }

                if (f.state == "RUN") {
                    for p in platforms {
                        if (f.y > p.t + 30 && f.y <= p.b + 15) {
                            if (Abs(f.x - p.l) < 16 && (ty < f.y - 40 || Random(1, 95) == 1)) {
                                f.state := "CLIMB", f.dir := 1, f.wallX := p.l, f.topY := p.t, f.timer := 120
                                break
                            } else if (Abs(f.x - p.r) < 16 && (ty < f.y - 40 || Random(1, 95) == 1)) {
                                f.state := "CLIMB", f.dir := -1, f.wallX := p.r, f.topY := p.t, f.timer := 120
                                break
                            }
                        }
                    }
                }

                if (dy < -45 && onGround) {
                    targetY := (!isPvP && IsObject(TargetElemPlat)) ? TargetElemPlat.t : ty
                    heightNeeded := Max(115.0, (f.y - targetY) + 45.0)
                    f.vy := -Min(32.0, Sqrt(2.0 * 0.85 * heightNeeded))
                    f.vx := Max(-11.0, Min(11.0, dx * 0.05))
                    f.state := "JUMP", f.timer := 24
                } else if (dy > 65 && f.y < floorY - 10 && onGround) {
                    f.drop := 18, f.vy := 3.5, f.state := "JUMP", f.timer := 18
                }
            } else {
                f.vx *= 0.75, f.phase += 0.08
            }
        } else if (f.state == "HURT") {
            f.phase += 0.5
        }

        if (f.state != "CLIMB") {
            prevY := f.y
            f.x += f.vx, f.y += f.vy
            f.vy += 0.85

            landed := false
            if (f.vy >= 0 && f.drop == 0) {
                for p in platforms {
                    if (f.x >= p.l - 6 && f.x <= p.r + 6) {
                        if (prevY <= p.t + 10 && f.y >= p.t && ty <= p.t + 85) {
                            f.y := p.t, f.vy := 0.0, landed := true
                            break
                        }
                    }
                }
            }
            if (!landed && f.y >= floorY) {
                f.y := floorY, f.vy := 0.0, landed := true
            }
            if (landed && f.state != "HURT")
                f.vx *= 0.82
        }
        f.x := Max(25, Min(A_ScreenWidth - 25, f.x))
    }
    DllCall("gdiplus\GdipGraphicsClear", "Ptr", pGraphics, "UInt", 0x00000000)

    ; --- Draw Scaffold Ladders & Platform Ladders ---
    for lad in Ladders {
        if (lad.type == "SCAFFOLD") {
            xL := lad.x, xR := lad.x + lad.w
            xMid := lad.x + 30
            DrawLimb(xL, lad.topY - 22, xL, lad.botY, pPenScaffold)
            DrawLimb(xMid, lad.topY, xMid, lad.botY, pPenScaffold)
            DrawLimb(xR, lad.topY - 22, xR, lad.botY, pPenScaffold)
            DrawLimb(xL, lad.topY - 22, xR, lad.topY - 22, pPenScaffold)
            DrawLimb(xMid, lad.topY, xR, lad.topY + 120, pPenSteel)
            DrawLimb(xR, lad.topY, xMid, lad.topY + 120, pPenSteel)
            DrawLimb(xMid, lad.topY + 120, xR, lad.topY + 240, pPenSteel)
            DrawLimb(xR, lad.topY + 120, xMid, lad.topY + 240, pPenSteel)
            DrawLimb(xMid, lad.topY + 240, xR, lad.botY, pPenSteel)
            DrawLimb(xR, lad.topY + 240, xMid, lad.botY, pPenSteel)
            DrawLimb(xL, lad.topY, xR, lad.topY, pPenPlank)
            DrawLimb(xL, lad.topY + 120, xR, lad.topY + 120, pPenPlank)
            DrawLimb(xL, lad.topY + 240, xR, lad.topY + 240, pPenPlank)
            ry := lad.topY + 18
            while (ry < lad.botY) {
                DrawLimb(xL, ry, xMid, ry, pPenSteel)
                ry += 20
            }
        } else {
            xBaseL := lad.x, xTopL := lad.x + 28, xTopR := lad.x + lad.w, xBaseR := lad.x + lad.w + 10
            DrawLimb(xBaseL, lad.botY - 6, xTopL, lad.topY - 24, pPenScaffold)
            DrawLimb(xBaseL + 26, lad.botY - 6, xTopL + 26, lad.topY, pPenScaffold)
            DrawLimb(xTopR, lad.topY - 24, xBaseR, lad.botY - 6, pPenSteel)
            DrawLimb(xTopL, lad.topY - 24, xTopR, lad.topY - 24, pPenScaffold)
            DrawLimb(xTopL, lad.topY, xTopR, lad.topY, pPenPlank)
            steps := 8
            Loop steps {
                t := A_Index / (steps + 1)
                rx := xBaseL + (xTopL - xBaseL) * t
                ry := (lad.botY - 6) + (lad.topY - (lad.botY - 6)) * t
                DrawLimb(rx, ry, rx + 26, ry, pPenSteel)
            }
            DllCall("gdiplus\GdipFillEllipse", "Ptr", pGraphics, "Ptr", HeadBrushes[1], "Float", xBaseL - 4, "Float", lad.botY - 8, "Float", 8.0, "Float", 8.0)
            DllCall("gdiplus\GdipFillEllipse", "Ptr", pGraphics, "Ptr", HeadBrushes[1], "Float", xBaseR - 4, "Float", lad.botY - 8, "Float", 8.0, "Float", 8.0)
        }
    }

    ; --- Draw Cartoon Paint Splatters ---
    spIdx := Splatters.Length
    while (spIdx >= 1) {
        sp := Splatters[spIdx]
        sp.life -= 1
        if (sp.life <= 0) {
            Splatters.RemoveAt(spIdx)
        } else {
            DllCall("gdiplus\GdipFillEllipse", "Ptr", pGraphics, "Ptr", pBrushSplat, "Float", sp.x - sp.r, "Float", sp.y - sp.r, "Float", sp.r * 2.0, "Float", sp.r * 2.0)
        }
        spIdx -= 1
    }

    ; --- Render All Stickmen ---
    for f in Fighters {
        bodyPen := BodyPens[f.style]
        headBrush := HeadBrushes[f.style]

        if (f.state == "CLIMB") {
            s := Sin(f.phase)
            hipX := f.x - f.dir * 10, hipY := f.y - 26
            shoulderX := f.x - f.dir * 9, shoulderY := hipY - 26
            headX := shoulderX + f.dir * 2, headY := shoulderY - 13
            lHandX := f.x, lHandY := shoulderY - 10 + s * 12
            rHandX := f.x, rHandY := shoulderY - 10 - s * 12
            lFootX := f.x - f.dir * 2, lFootY := hipY + 16 - s * 10
            rFootX := f.x - f.dir * 2, rFootY := hipY + 16 + s * 10
        } else {
            hipX := f.x, hipY := f.y - 28
            lean := (f.state == "RUN") ? (f.dir * 6) : (f.state == "HURT" ? -f.dir * 14 : f.dir * 4)
            shoulderX := hipX + lean, shoulderY := hipY - 26
            headX := shoulderX + (lean * 0.4), headY := shoulderY - 14

            if (f.state == "LASSO") {
                lFootX := hipX - f.dir * 14, lFootY := f.y
                rFootX := hipX + f.dir * 14, rFootY := f.y
                lHandX := shoulderX - f.dir * 12, lHandY := shoulderY + 6
                rHandX := shoulderX + f.dir * 14 + Cos(f.phase) * 8, rHandY := shoulderY - 14 + Sin(f.phase) * 8
            } else if ((f.state == "THROW" && f.timer > 12) || (f.state == "THROW_ICON" && f.timer > 10)) {
                lFootX := hipX - 12, lFootY := f.y
                rFootX := hipX + 12, rFootY := f.y
                lHandX := shoulderX - 10, lHandY := shoulderY - 22
                rHandX := shoulderX + 10, rHandY := shoulderY - 22
            } else if (f.state == "SHOOT") {
                lFootX := hipX - f.dir * 12, lFootY := f.y
                rFootX := hipX + f.dir * 14, rFootY := f.y
                lHandX := shoulderX + Cos(f.aim) * 18, lHandY := shoulderY + Sin(f.aim) * 18
                rHandX := shoulderX + Cos(f.aim) * 22, rHandY := shoulderY + Sin(f.aim) * 22
            } else if (f.state == "PUNCH" || (f.state == "THROW" && f.timer <= 12) || (f.state == "THROW_ICON" && f.timer <= 10)) {
                lFootX := hipX - f.dir * 12, lFootY := f.y
                rFootX := hipX + f.dir * 14, rFootY := f.y
                lHandX := shoulderX - f.dir * 10, lHandY := shoulderY + 8
                rHandX := shoulderX + f.dir * 34, rHandY := shoulderY - 2
            } else if (f.state == "KICK") {
                lFootX := hipX - f.dir * 8, lFootY := hipY + 16
                rFootX := hipX + f.dir * 36, rFootY := hipY - 12
                lHandX := shoulderX - f.dir * 14, lHandY := shoulderY + 10
                rHandX := shoulderX + f.dir * 12, rHandY := shoulderY - 12
            } else {
                s := Sin(f.phase), c := Cos(f.phase)
                lFootX := hipX - s * 16, lFootY := f.y - Max(0, c * 8)
                rFootX := hipX + s * 16, rFootY := f.y - Max(0, -c * 8)
                lHandX := shoulderX + s * 15, lHandY := shoulderY + 14 - Abs(s * 6)
                rHandX := shoulderX - s * 15, rHandY := shoulderY + 14 - Abs(s * 6)
            }
        }

        DrawLimb(hipX, hipY, shoulderX, shoulderY, bodyPen)
        DrawLimb(hipX, hipY, lFootX, lFootY, bodyPen)
        DrawLimb(hipX, hipY, rFootX, rFootY, bodyPen)
        DrawLimb(shoulderX, shoulderY, lHandX, lHandY, bodyPen)
        DrawLimb(shoulderX, shoulderY, rHandX, rHandY, bodyPen)

        if (f.state == "THROW_ICON" && f.timer > 10 && f.heldIcon != 0) {
            DllCall("DrawIconEx", "Ptr", hdcMem, "Int", Integer(headX - 16), "Int", Integer(headY - 42), "Ptr", f.heldIcon, "Int", 32, "Int", 32, "UInt", 0, "Ptr", 0, "UInt", 3)
        }

        if (f.state == "LASSO" && LassoOwner == f.id && LassoStage > 0) {
            DllCall("gdiplus\GdipDrawLine", "Ptr", pGraphics, "Ptr", pPenRope, "Float", rHandX, "Float", rHandY, "Float", LassoX, "Float", LassoY)
            DllCall("gdiplus\GdipDrawEllipse", "Ptr", pGraphics, "Ptr", pPenRope, "Float", LassoX - 14, "Float", LassoY - 8, "Float", 28.0, "Float", 16.0)
        }

        if (f.state == "SHOOT") {
            bx := rHandX + Cos(f.aim) * 16, by := rHandY + Sin(f.aim) * 16
            DllCall("gdiplus\GdipDrawLine", "Ptr", pGraphics, "Ptr", pPenGun, "Float", rHandX, "Float", rHandY, "Float", bx, "Float", by)
            if (f.muzzle > 0)
                DllCall("gdiplus\GdipFillEllipse", "Ptr", pGraphics, "Ptr", pBrushFlash, "Float", bx - 6, "Float", by - 6, "Float", 12.0, "Float", 12.0)
        }

        DllCall("gdiplus\GdipFillEllipse", "Ptr", pGraphics, "Ptr", headBrush, "Float", headX - 9, "Float", headY - 9, "Float", 18.0, "Float", 18.0)
        DllCall("gdiplus\GdipDrawEllipse", "Ptr", pGraphics, "Ptr", pPenHeadOutline, "Float", headX - 9, "Float", headY - 9, "Float", 18.0, "Float", 18.0)
    }
    ; --- Update & Draw Flying/Bouncing Desktop Icons ---
    icIdx := ThrownIcons.Length
    while (icIdx >= 1) {
        ic := ThrownIcons[icIdx]
        ic.life -= 1
        ic.x += ic.vx
        ic.y += ic.vy
        ic.vy += 0.55

        ; Hit Mouse Cursor (when on screen)
        if (!ic.hitTarget && !mouseOffScreen && Sqrt((mx - (ic.x + 16))**2 + (my - (ic.y + 16))**2) < 28) {
            ic.hitTarget := true
            KnockMouse(ic.vx * 1.4, ic.vy * 1.4)
            ic.vx := -ic.vx * 0.55 + Random(-4, 4)
            ic.vy := -7.5
            SparkX := mx, SparkY := my, SparkTimer := 10
            ShowPow("BONK!", mx, my)
            AddSplatter(mx, my, 7)
            PlaySFX("hurt")
        }

        ; Hit Rival Stickman (when brawling off-screen)
        if (!ic.hitTarget && mouseOffScreen) {
            for other in Fighters {
                if (other.id == ic.ownerId)
                    continue
                if (Sqrt((other.x - (ic.x + 16))**2 + ((other.y - 35) - (ic.y + 16))**2) < 32) {
                    ic.hitTarget := true
                    other.state := "HURT", other.timer := 16
                    other.vx := ic.vx * 0.65, other.vy := -8.5
                    ic.vx := -ic.vx * 0.5
                    ic.vy := -6.5
                    SparkX := other.x, SparkY := other.y - 35, SparkTimer := 10
                    ShowPow("BONK!", other.x, other.y - 50)
                    AddSplatter(other.x, other.y - 35, 7)
                    PlaySFX("hurt")
                    break
                }
            }
        }

        if (ic.x <= 5) {
            ic.x := 5, ic.vx := Abs(ic.vx) * 0.75
        } else if (ic.x >= A_ScreenWidth - 36) {
            ic.x := A_ScreenWidth - 36, ic.vx := -Abs(ic.vx) * 0.75
        }
        if (ic.y >= floorY - 28) {
            ic.y := floorY - 28
            ic.vy := -Abs(ic.vy) * 0.65
            ic.vx *= 0.85
            if (Abs(ic.vy) > 3.5)
                PlaySFX("boing")
        }

        DllCall("DrawIconEx", "Ptr", hdcMem, "Int", Integer(ic.x), "Int", Integer(ic.y), "Ptr", ic.hIcon, "Int", 32, "Int", 32, "UInt", 0, "Ptr", 0, "UInt", 3)

        if (ic.life <= 0)
            ThrownIcons.RemoveAt(icIdx)
        icIdx -= 1
    }

    if (DecoyActive) {
        DecoyLife -= 1
        if (LassoStage == 0) {
            DecoyX += DecoyVX, DecoyY += DecoyVY
            DecoyVY += 0.65
            bounced := false
            if (DecoyX <= 10) {
                DecoyX := 10, DecoyVX := Abs(DecoyVX) * 0.88, bounced := true
            } else if (DecoyX >= A_ScreenWidth - 20) {
                DecoyX := A_ScreenWidth - 20, DecoyVX := -Abs(DecoyVX) * 0.88, bounced := true
            }
            if (DecoyY <= 10) {
                DecoyY := 10, DecoyVY := Abs(DecoyVY) * 0.85, bounced := true
            } else if (DecoyY >= floorY) {
                DecoyY := floorY, DecoyVY := -Abs(DecoyVY) * 0.82, DecoyVX *= 0.92
                if (Abs(DecoyVY) > 4.0)
                    bounced := true
            }
            if (bounced) {
                SparkX := DecoyX, SparkY := DecoyY, SparkTimer := 7
                ShowPow("BOING!", DecoyX, DecoyY)
                AddSplatter(DecoyX, DecoyY, 4)
                PlaySFX("boing")
            }
            DecoyTrail.Push({x: DecoyX, y: DecoyY})
            if (DecoyTrail.Length > 18)
                DecoyTrail.RemoveAt(1)
        }

        tLen := DecoyTrail.Length
        if (tLen >= 2) {
            Loop tLen - 1 {
                pt1 := DecoyTrail[A_Index], pt2 := DecoyTrail[A_Index + 1]
                DllCall("gdiplus\GdipDrawLine", "Ptr", pGraphics, "Ptr", pPenTrail, "Float", pt1.x + 4, "Float", pt1.y + 6, "Float", pt2.x + 4, "Float", pt2.y + 6)
            }
        }
        DrawLimb(DecoyX, DecoyY, DecoyX, DecoyY + 18, BodyPens[1])
        DrawLimb(DecoyX, DecoyY, DecoyX + 13, DecoyY + 13, BodyPens[1])
        DrawLimb(DecoyX, DecoyY + 18, DecoyX + 6, DecoyY + 13, BodyPens[1])
        DrawLimb(DecoyX + 13, DecoyY + 13, DecoyX + 6, DecoyY + 13, BodyPens[1])

        if (DecoyLife <= 0) {
            DecoyActive := false
            DecoyTrail := []
        }
    }

    i := Bullets.Length
    while (i >= 1) {
        b := Bullets[i]
        b.x += b.vx, b.y += b.vy, b.life -= 1
        hitSomething := false

        if (!mouseOffScreen && Sqrt((mx - b.x)**2 + (my - b.y)**2) < 24) {
            SparkX := b.x, SparkY := b.y, SparkTimer := 8
            ShowPow("ZAP!", b.x, b.y)
            AddSplatter(b.x, b.y, 6)
            KnockMouse(b.vx * 0.9, b.vy * 0.9)
            PlaySFX("boing")
            hitSomething := true
        } else if (mouseOffScreen) {
            for other in Fighters {
                if (other.id == b.ownerId)
                    continue
                if (Sqrt((other.x - b.x)**2 + ((other.y - 38) - b.y)**2) < 28) {
                    other.state := "HURT", other.timer := 12
                    other.vx := b.vx * 0.45, other.vy := -6.5
                    SparkX := b.x, SparkY := b.y, SparkTimer := 8
                    ShowPow("ZAP!", b.x, b.y)
                    AddSplatter(b.x, b.y, 6)
                    PlaySFX("hurt")
                    hitSomething := true
                    break
                }
            }
        }

        if (hitSomething || b.life <= 0 || b.x < 0 || b.x > A_ScreenWidth || b.y < 0 || b.y > A_ScreenHeight) {
            Bullets.RemoveAt(i)
        } else {
            lPen := (Mod(b.style, 2) == 1) ? pPenLaser1 : pPenLaser2
            DllCall("gdiplus\GdipDrawLine", "Ptr", pGraphics, "Ptr", lPen, "Float", b.x - b.vx * 0.6, "Float", b.y - b.vy * 0.6, "Float", b.x, "Float", b.y)
        }
        i -= 1
    }

    if (SparkTimer > 0) {
        SparkTimer -= 1
        r := (10 - SparkTimer) * 3.5
        Loop 6 {
            ang := A_Index * 1.047
            DllCall("gdiplus\GdipDrawLine", "Ptr", pGraphics, "Ptr", pPenSpark, "Float", SparkX, "Float", SparkY, "Float", SparkX + Cos(ang) * r, "Float", SparkY + Sin(ang) * r)
        }
    }

    if (PowTimer > 0 && PowText != "") {
        PowTimer -= 1
        PowY -= 0.8
        rectF := Buffer(16, 0)
        NumPut("Float", PowX, rectF, 0), NumPut("Float", PowY, rectF, 4)
        NumPut("Float", 240.0, rectF, 8), NumPut("Float", 40.0, rectF, 12)
        DllCall("gdiplus\GdipDrawString", "Ptr", pGraphics, "WStr", PowText, "Int", -1, "Ptr", pFont, "Ptr", rectF, "Ptr", 0, "Ptr", pBrushPow)
    }

    UpdateLayered()
}

DrawLimb(x1, y1, x2, y2, pen) {
    global pGraphics, pPenGlow
    DllCall("gdiplus\GdipDrawLine", "Ptr", pGraphics, "Ptr", pPenGlow, "Float", x1, "Float", y1, "Float", x2, "Float", y2)
    DllCall("gdiplus\GdipDrawLine", "Ptr", pGraphics, "Ptr", pen, "Float", x1, "Float", y1, "Float", x2, "Float", y2)
}

UpdateLayered() {
    global hwnd, hdcScreen, hdcMem
    ptZero := Buffer(8, 0), sz := Buffer(8, 0)
    NumPut("Int", A_ScreenWidth, sz, 0), NumPut("Int", A_ScreenHeight, sz, 4)
    bf := Buffer(4, 0)
    NumPut("UChar", 0, bf, 0), NumPut("UChar", 0, bf, 1), NumPut("UChar", 255, bf, 2), NumPut("UChar", 1, bf, 3)
    DllCall("UpdateLayeredWindow", "Ptr", hwnd, "Ptr", hdcScreen, "Ptr", ptZero, "Ptr", sz, "Ptr", hdcMem, "Ptr", ptZero, "UInt", 0, "Ptr", bf, "UInt", 2)
}

CleanupAndExit() {
    global pGraphics, pPenGlow, BodyPens, HeadBrushes, pPenGun, pPenSpark, pPenLaser1, pPenLaser2, pPenRope, pPenTrail, pPenScaffold, pPenSteel, pPenPlank, pBrushFlash, pBrushSplat, pBrushPow, pPenHeadOutline, pFont, pFontFam, hdcMem, obm, hbm, hdcScreen, pToken, hGdiPlus, DesktopIcons
    DllCall("winmm\PlaySoundW", "Ptr", 0, "Ptr", 0, "UInt", 0)
    for hIc in DesktopIcons
        DllCall("DestroyIcon", "Ptr", hIc)
    for pB in BodyPens
        DllCall("gdiplus\GdipDeletePen", "Ptr", pB)
    for pH in HeadBrushes
        DllCall("gdiplus\GdipDeleteBrush", "Ptr", pH)
    DllCall("gdiplus\GdipDeletePen", "Ptr", pPenGlow)
    DllCall("gdiplus\GdipDeletePen", "Ptr", pPenGun)
    DllCall("gdiplus\GdipDeletePen", "Ptr", pPenSpark)
    DllCall("gdiplus\GdipDeletePen", "Ptr", pPenLaser1)
    DllCall("gdiplus\GdipDeletePen", "Ptr", pPenLaser2)
    DllCall("gdiplus\GdipDeletePen", "Ptr", pPenRope)
    DllCall("gdiplus\GdipDeletePen", "Ptr", pPenTrail)
    DllCall("gdiplus\GdipDeletePen", "Ptr", pPenScaffold)
    DllCall("gdiplus\GdipDeletePen", "Ptr", pPenSteel)
    DllCall("gdiplus\GdipDeletePen", "Ptr", pPenPlank)
    DllCall("gdiplus\GdipDeletePen", "Ptr", pPenHeadOutline)
    DllCall("gdiplus\GdipDeleteBrush", "Ptr", pBrushFlash)
    DllCall("gdiplus\GdipDeleteBrush", "Ptr", pBrushSplat)
    DllCall("gdiplus\GdipDeleteBrush", "Ptr", pBrushPow)
    DllCall("gdiplus\GdipDeleteFont", "Ptr", pFont)
    DllCall("gdiplus\GdipDeleteFontFamily", "Ptr", pFontFam)
    DllCall("gdiplus\GdipDeleteGraphics", "Ptr", pGraphics)
    DllCall("SelectObject", "Ptr", hdcMem, "Ptr", obm)
    DllCall("DeleteObject", "Ptr", hbm)
    DllCall("DeleteDC", "Ptr", hdcMem)
    DllCall("ReleaseDC", "Ptr", 0, "Ptr", hdcScreen)
    DllCall("gdiplus\GdiplusShutdown", "Ptr", pToken)
    DllCall("FreeLibrary", "Ptr", hGdiPlus)
    ExitApp()
}
