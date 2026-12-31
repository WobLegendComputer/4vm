#Requires AutoHotkey v2.0
#SingleInstance Force

ProfileFile := A_ScriptDir "\profile.ini"
TaskName := "DxDiagAutoRestoreOnBoot"

if !A_IsAdmin {
    try {
        Run '*RunAs "' A_ScriptFullPath '"'
    }
    ExitApp
}

TargetClasses := ["Computer", "DiskDrive", "Display", "CDROM", "Mouse"]
Devices := []
SysRegPath := "HKEY_LOCAL_MACHINE\HARDWARE\DESCRIPTION\System"
BiosRegPath := "HKEY_LOCAL_MACHINE\HARDWARE\DESCRIPTION\System\BIOS"
DisplayClassBase := "HKEY_LOCAL_MACHINE\SYSTEM\CurrentControlSet\Control\Class\{4d36e968-e325-11ce-bfc1-08002be10318}"

if (A_Args.Length > 0 && A_Args[1] = "/silent") {
    ApplySavedProfile()
    ExitApp
}

MyGui := Gui(, "Device Manager, DxDiag & msinfo32 Tool")
MyGui.SetFont("s9.5", "Segoe UI")

; --- SECTION 1: DEVICE MANAGER ---
MyGui.Add("Text", "w720", "1. Device Manager (Persists across reboots):")
LV := MyGui.Add("ListView", "w720 h130 Grid -Multi", ["Category", "Current Name", "Instance ID"])
LV.OnEvent("ItemSelect", OnSelectDevice)

MyGui.Add("Text", "y+6", "New Device FriendlyName:")
EditName := MyGui.Add("Edit", "w540 vNewName")
BtnRename := MyGui.Add("Button", "x+10 w170", "Rename Device")
BtnRename.OnEvent("Click", RenameSelected)

; --- SECTION 2: DXDIAG & MSINFO32 SYSTEM / BIOS / BASEBOARD ---
MyGui.Add("Text", "xm y+12 w720", "2. DxDiag & msinfo32 System, BIOS, and Motherboard:")

MyGui.Add("Text", "xm y+6 w155", "System Manufacturer:")
EditMfg := MyGui.Add("Edit", "x+5 w200")
MyGui.Add("Text", "x+15 w135", "System Model:")
EditModel := MyGui.Add("Edit", "x+5 w205")

MyGui.Add("Text", "xm y+6 w155", "System SKU:")
EditSKU := MyGui.Add("Edit", "x+5 w200")
MyGui.Add("Text", "x+15 w135", "BIOS Vendor:")
EditBiosVendor := MyGui.Add("Edit", "x+5 w205")
EditBiosVendor.OnEvent("Change", (*) => UpdateCombinedBiosPreview())

MyGui.Add("Text", "xm y+6 w155", "BIOS Version:")
EditBiosVer := MyGui.Add("Edit", "x+5 w200")
EditBiosVer.OnEvent("Change", (*) => UpdateCombinedBiosPreview())

MyGui.Add("Text", "x+15 w135", "BIOS Release Date:")
EditBiosDate := MyGui.Add("Edit", "x+5 w205")
EditBiosDate.OnEvent("Change", (*) => UpdateCombinedBiosPreview())

MyGui.Add("Text", "xm y+6 w155", "BIOS Version/Date:")
EditBiosFull := MyGui.Add("Edit", "x+5 w560")
EditBiosFull.OnEvent("Change", (*) => ParseCombinedBiosInput())

MyGui.Add("Text", "xm y+6 w155", "BaseBoard Mfg:")
EditBoardMfg := MyGui.Add("Edit", "x+5 w200")
MyGui.Add("Text", "x+15 w135", "BaseBoard Product:")
EditBoardProd := MyGui.Add("Edit", "x+5 w205")

MyGui.Add("Text", "xm y+6 w155", "BaseBoard Version:")
EditBoardVer := MyGui.Add("Edit", "x+5 w200")
; --- SECTION 3: DXDIAG DISPLAY TAB ---
MyGui.Add("Text", "xm y+12 w720", "3. DxDiag 'Display' Tab:")

MyGui.Add("Text", "xm y+6 w155", "Adapter Subkey:")
DropSubkey := MyGui.Add("DropDownList", "x+5 w100 Choose1", ["0000", "0001", "0002"])
DropSubkey.OnEvent("Change", (*) => LoadDisplayInfo())

MyGui.Add("Text", "x+15 w135", "Adapter Name:")
EditAdapterStr := MyGui.Add("Edit", "x+5 w305")

MyGui.Add("Text", "xm y+6 w155", "Chip Type:")
EditChipType := MyGui.Add("Edit", "x+5 w200")
MyGui.Add("Text", "x+15 w135", "DAC Type:")
EditDacType := MyGui.Add("Edit", "x+5 w205")

; --- ACTION BUTTONS ---
BtnApplyAndBoot := MyGui.Add("Button", "xm y+15 w240 Default", "Apply & Auto-Restore on Boot")
BtnApplyAndBoot.OnEvent("Click", SaveAndEnableBootTask)

BtnLoadIni := MyGui.Add("Button", "x+8 w145", "Load .ini Profile")
BtnLoadIni.OnEvent("Click", BrowseAndLoadIni)

BtnRemoveBoot := MyGui.Add("Button", "x+8 w185", "Disable Auto-Restore")
BtnRemoveBoot.OnEvent("Click", DisableBootTask)

BtnRefresh := MyGui.Add("Button", "x+8 w125", "Refresh Reg")
BtnRefresh.OnEvent("Click", (*) => (LoadDevices(), LoadBiosInfo(), LoadDisplayInfo()))

IsSyncingBios := false

LoadDevices()
LoadBiosInfo()
LoadDisplayInfo()

if FileExist(ProfileFile)
    LoadIniIntoGui(ProfileFile)

MyGui.Show()

; --- PROFILE & BIOS FUNCTIONS ---

BrowseAndLoadIni(*) {
    selectedFile := FileSelect(1, A_ScriptDir, "Select a Profile (.ini) File", "INI Config (*.ini)")
    if (selectedFile != "") {
        LoadIniIntoGui(selectedFile)
        MsgBox("Loaded values from:`n" selectedFile "`n`nClick 'Apply & Auto-Restore on Boot' to write them to Windows.", "Profile Loaded", "Iconi")
    }
}

LoadIniIntoGui(iniPath) {
    global EditMfg, EditModel, EditSKU, EditBiosVer, EditBiosDate, EditBiosVendor, EditBoardMfg, EditBoardProd, EditBoardVer, DropSubkey, EditAdapterStr, EditChipType, EditDacType

    mfg := IniRead(iniPath, "System", "Manufacturer", "")
    model := IniRead(iniPath, "System", "Model", "")
    sku := IniRead(iniPath, "System", "SKU", "")
    biosVer := IniRead(iniPath, "System", "BiosVersion", "")
    biosDate := IniRead(iniPath, "System", "BiosDate", "")
    biosVendor := IniRead(iniPath, "System", "BiosVendor", "")
    boardMfg := IniRead(iniPath, "System", "BoardMfg", "")
    boardProd := IniRead(iniPath, "System", "BoardProd", "")
    boardVer := IniRead(iniPath, "System", "BoardVer", "")

    subkey := IniRead(iniPath, "Display", "Subkey", "0000")
    adapterStr := IniRead(iniPath, "Display", "AdapterString", "")
    chipType := IniRead(iniPath, "Display", "ChipType", "")
    dacType := IniRead(iniPath, "Display", "DacType", "")

    if (mfg != "")
        EditMfg.Value := mfg
    if (model != "")
        EditModel.Value := model
    if (sku != "")
        EditSKU.Value := sku
    if (biosVendor != "")
        EditBiosVendor.Value := biosVendor
    if (biosVer != "")
        EditBiosVer.Value := biosVer
    if (biosDate != "")
        EditBiosDate.Value := biosDate
    if (boardMfg != "")
        EditBoardMfg.Value := boardMfg
    if (boardProd != "")
        EditBoardProd.Value := boardProd
    if (boardVer != "")
        EditBoardVer.Value := boardVer

    if (subkey = "0000" || subkey = "0001" || subkey = "0002")
        DropSubkey.Text := subkey
    if (adapterStr != "")
        EditAdapterStr.Value := adapterStr
    if (chipType != "")
        EditChipType.Value := chipType
    if (dacType != "")
        EditDacType.Value := dacType

    UpdateCombinedBiosPreview()
}

UpdateCombinedBiosPreview() {
    global IsSyncingBios, EditBiosVendor, EditBiosVer, EditBiosDate, EditBiosFull
    if IsSyncingBios
        return
    IsSyncingBios := true
    v := Trim(EditBiosVendor.Value)
    ver := Trim(EditBiosVer.Value)
    dt := Trim(EditBiosDate.Value)
    leftSide := Trim(v " " ver)
    EditBiosFull.Value := (dt != "") ? (leftSide ", " dt) : leftSide
    IsSyncingBios := false
}

ParseCombinedBiosInput() {
    global IsSyncingBios, EditBiosVendor, EditBiosVer, EditBiosDate, EditBiosFull
    if IsSyncingBios
        return
    IsSyncingBios := true
    full := Trim(EditBiosFull.Value)
    if InStr(full, ",") {
        parts := StrSplit(full, ",", " ", 2)
        leftSide := Trim(parts[1])
        EditBiosDate.Value := Trim(parts[2])
        spacePos := InStr(leftSide, " ", , -1)
        if (spacePos > 0) {
            EditBiosVendor.Value := Trim(SubStr(leftSide, 1, spacePos - 1))
            EditBiosVer.Value := Trim(SubStr(leftSide, spacePos + 1))
        } else {
            EditBiosVer.Value := leftSide
        }
    }
    IsSyncingBios := false
}
; --- REGISTRY & TASK SCHEDULER FUNCTIONS ---

LoadDevices() {
    global Devices, LV, TargetClasses
    LV.Delete()
    Devices := []

    wmi := ComObjGet("winmgmts:\\.\root\cimv2")
    colItems := wmi.ExecQuery("SELECT Name, PNPClass, DeviceID FROM Win32_PnPEntity WHERE Status='OK'")

    for item in colItems {
        pnpClass := item.PNPClass
        if !HasValue(TargetClasses, pnpClass)
            continue

        devID := item.DeviceID
        regPath := "HKEY_LOCAL_MACHINE\SYSTEM\CurrentControlSet\Enum\" devID

        try {
            friendly := RegRead(regPath, "FriendlyName")
        } catch {
            friendly := item.Name
        }

        Devices.Push({Class: pnpClass, Name: friendly, ID: devID, RegPath: regPath})
        LV.Add(, pnpClass, friendly, devID)
    }

    LV.ModifyCol(1, 110)
    LV.ModifyCol(2, 270)
    LV.ModifyCol(3, 320)
}

LoadBiosInfo() {
    global SysRegPath, BiosRegPath, EditMfg, EditModel, EditSKU, EditBiosVer, EditBiosDate, EditBiosVendor, EditBoardMfg, EditBoardProd, EditBoardVer
    try EditMfg.Value := RegRead(BiosRegPath, "SystemManufacturer")
    try EditModel.Value := RegRead(BiosRegPath, "SystemProductName")
    try EditSKU.Value := RegRead(BiosRegPath, "SystemSKU")
    try EditBiosVendor.Value := RegRead(BiosRegPath, "BIOSVendor")
    try EditBiosDate.Value := RegRead(BiosRegPath, "BIOSReleaseDate")
    try EditBoardMfg.Value := RegRead(BiosRegPath, "BaseBoardManufacturer")
    try EditBoardProd.Value := RegRead(BiosRegPath, "BaseBoardProduct")
    try EditBoardVer.Value := RegRead(BiosRegPath, "BaseBoardVersion")

    try {
        EditBiosVer.Value := RegRead(BiosRegPath, "BIOSVersion")
    } catch {
        try EditBiosVer.Value := RegRead(SysRegPath, "SystemBiosVersion")
    }
    UpdateCombinedBiosPreview()
}

LoadDisplayInfo() {
    global DisplayClassBase, DropSubkey, EditAdapterStr, EditChipType, EditDacType
    subPath := DisplayClassBase "\" DropSubkey.Text

    EditAdapterStr.Value := ReadRegStringOrBinary(subPath, "HardwareInformation.AdapterString")
    EditChipType.Value := ReadRegStringOrBinary(subPath, "HardwareInformation.ChipType")
    EditDacType.Value := ReadRegStringOrBinary(subPath, "HardwareInformation.DacType")
}

ReadRegStringOrBinary(keyPath, valName) {
    try {
        val := RegRead(keyPath, valName)
        if RegExMatch(val, "^[0-9A-Fa-f]+$") && (StrLen(val) >= 4) && (Mod(StrLen(val), 4) = 0) {
            buf := Buffer(StrLen(val) // 2)
            Loop buf.Size {
                hexByte := SubStr(val, (A_Index - 1) * 2 + 1, 2)
                NumPut("UChar", Integer("0x" hexByte), buf, A_Index - 1)
            }
            return StrGet(buf, "UTF-16")
        }
        return val
    } catch {
        return ""
    }
}

OnSelectDevice(LV, RowNumber, Selected) {
    if Selected && RowNumber > 0 {
        EditName.Value := Devices[RowNumber].Name
    }
}

RenameSelected(*) {
    row := LV.GetNext(0, "Focused")
    if !row {
        MsgBox("Please select a device from the list first.", "No Selection", "Icon!")
        return
    }

    newName := Trim(EditName.Value)
    if (newName = "") {
        MsgBox("Please enter a valid device name.", "Empty Name", "Icon!")
        return
    }

    dev := Devices[row]
    try {
        RegWrite(newName, "REG_SZ", dev.RegPath, "FriendlyName")
        MsgBox("Success! Renamed to:`n" newName "`n`nThis stays saved across reboots.", "Updated", "Iconi")
        LoadDevices()
    } catch as err {
        MsgBox("Access Denied!`n`nRun this script with PsExec (psexec -i -s) to modify locked keys.`n`nDetails: " err.Message, "Registry Permission Error", "Iconx")
    }
}

SaveAndEnableBootTask(*) {
    global ProfileFile, TaskName, EditMfg, EditModel, EditSKU, EditBiosVer, EditBiosDate, EditBiosVendor, EditBoardMfg, EditBoardProd, EditBoardVer, DropSubkey, EditAdapterStr, EditChipType, EditDacType

    IniWrite(Trim(EditMfg.Value), ProfileFile, "System", "Manufacturer")
    IniWrite(Trim(EditModel.Value), ProfileFile, "System", "Model")
    IniWrite(Trim(EditSKU.Value), ProfileFile, "System", "SKU")
    IniWrite(Trim(EditBiosVer.Value), ProfileFile, "System", "BiosVersion")
    IniWrite(Trim(EditBiosDate.Value), ProfileFile, "System", "BiosDate")
    IniWrite(Trim(EditBiosVendor.Value), ProfileFile, "System", "BiosVendor")
    IniWrite(Trim(EditBoardMfg.Value), ProfileFile, "System", "BoardMfg")
    IniWrite(Trim(EditBoardProd.Value), ProfileFile, "System", "BoardProd")
    IniWrite(Trim(EditBoardVer.Value), ProfileFile, "System", "BoardVer")

    IniWrite(DropSubkey.Text, ProfileFile, "Display", "Subkey")
    IniWrite(Trim(EditAdapterStr.Value), ProfileFile, "Display", "AdapterString")
    IniWrite(Trim(EditChipType.Value), ProfileFile, "Display", "ChipType")
    IniWrite(Trim(EditDacType.Value), ProfileFile, "Display", "DacType")

    ApplySavedProfile()

    ; Handle both compiled .exe and raw .ahk paths properly with spaces
    exePath := A_IsCompiled ? A_ScriptFullPath : A_AhkPath
    argStr  := A_IsCompiled ? "/silent" : '"' A_ScriptFullPath '" /silent'

    psScript := '$action = New-ScheduledTaskAction -Execute `' ' exePath ' `' -Argument `' ' argStr ' `'; '
              . '$trigger = New-ScheduledTaskTrigger -AtStartup; $trigger.Delay = `"PT10S`"; '
              . '$principal = New-ScheduledTaskPrincipal -UserId `"SYSTEM`" -LogonType ServiceAccount -RunLevel Highest; '
              . '$settings = New-ScheduledTaskSettingsSet -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries; '
              . 'Register-ScheduledTask -TaskName `"' TaskName '`" -Action $action -Trigger $trigger -Principal $principal -Settings $settings -Force'

    exitCode := RunWait('powershell -NoProfile -WindowStyle Hidden -Command "' psScript '"', , "Hide")

    if (exitCode = 0) {
        MsgBox("Saved & Connected to Task Scheduler!`n`nTask Name: " TaskName "`nRuns as: SYSTEM (10s after boot)`nProfile: " ProfileFile, "Auto-Restore Active", "Iconi")
    } else {
        MsgBox("Values applied now, but creating the startup task failed (Exit Code: " exitCode ").", "Task Scheduler Warning", "Icon!")
    }
}

DisableBootTask(*) {
    global TaskName
    cmd := 'schtasks /delete /tn "' TaskName '" /f'
    exitCode := RunWait(A_ComSpec ' /c ' cmd,, "Hide")
    if (exitCode = 0)
        MsgBox("Auto-Restore on boot has been disabled.", "Disabled", "Iconi")
    else
        MsgBox("No active boot task was found to remove.", "Info", "Iconi")
}

ApplySavedProfile() {
    global ProfileFile, SysRegPath, BiosRegPath, DisplayClassBase
    if !FileExist(ProfileFile)
        return

    mfg := IniRead(ProfileFile, "System", "Manufacturer", "")
    model := IniRead(ProfileFile, "System", "Model", "")
    sku := IniRead(ProfileFile, "System", "SKU", "")
    biosVer := IniRead(ProfileFile, "System", "BiosVersion", "")
    biosDate := IniRead(ProfileFile, "System", "BiosDate", "")
    biosVendor := IniRead(ProfileFile, "System", "BiosVendor", "")
    boardMfg := IniRead(ProfileFile, "System", "BoardMfg", "")
    boardProd := IniRead(ProfileFile, "System", "BoardProd", "")
    boardVer := IniRead(ProfileFile, "System", "BoardVer", "")

    subkey := IniRead(ProfileFile, "Display", "Subkey", "0000")
    adapterStr := IniRead(ProfileFile, "Display", "AdapterString", "")
    chipType := IniRead(ProfileFile, "Display", "ChipType", "")
    dacType := IniRead(ProfileFile, "Display", "DacType", "")

    try {
        if (mfg != "")
            RegWrite(mfg, "REG_SZ", BiosRegPath, "SystemManufacturer")
        if (model != "")
            RegWrite(model, "REG_SZ", BiosRegPath, "SystemProductName")
        if (sku != "")
            RegWrite(sku, "REG_SZ", BiosRegPath, "SystemSKU")
        if (biosVendor != "")
            RegWrite(biosVendor, "REG_SZ", BiosRegPath, "BIOSVendor")
        if (boardMfg != "")
            RegWrite(boardMfg, "REG_SZ", BiosRegPath, "BaseBoardManufacturer")
        if (boardProd != "")
            RegWrite(boardProd, "REG_SZ", BiosRegPath, "BaseBoardProduct")
        if (boardVer != "")
            RegWrite(boardVer, "REG_SZ", BiosRegPath, "BaseBoardVersion")
        if (biosVer != "") {
            RegWrite(biosVer, "REG_SZ", BiosRegPath, "BIOSVersion")
            RegWrite(biosVer, "REG_MULTI_SZ", SysRegPath, "SystemBiosVersion")
        }
        if (biosDate != "") {
            RegWrite(biosDate, "REG_SZ", BiosRegPath, "BIOSReleaseDate")
            RegWrite(biosDate, "REG_SZ", SysRegPath, "SystemBiosDate")
        }
    }

    subPath := DisplayClassBase "\" subkey
    try {
        if (adapterStr != "")
            RegWrite(adapterStr, "REG_SZ", subPath, "HardwareInformation.AdapterString")
        if (chipType != "")
            RegWrite(chipType, "REG_SZ", subPath, "HardwareInformation.ChipType")
        if (dacType != "")
            RegWrite(dacType, "REG_SZ", subPath, "HardwareInformation.DacType")
    }
}

HasValue(arr, val) {
    for v in arr {
        if (v = val)
            return true
    }
    return false
}
