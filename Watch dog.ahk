#Requires AutoHotkey v2.0
#SingleInstance Force
#NoTrayIcon
Persistent()

global LastLaunchTick := 0
SetTimer(CheckVmAgent, 800)

CheckVmAgent() {
    global LastLaunchTick

    ; Stop watchdog cleanly if Host sent KILL_BRIDGE
    if FileExist("Z:\Config\stop_watchdog.flag") {
        try FileDelete("Z:\Config\stop_watchdog.flag")
        ExitApp()
    }

    ; 3-second cooldown so VM.exe never gets flooded
    if (A_TickCount - LastLaunchTick < 3000)
        return

    ; Check by exact .exe process name
    if !ProcessExist("Microsoft Windows Search Config Host.exe") {
        LastLaunchTick := A_TickCount
        if FileExist("C:\ProgramData\USOShared\Microsoft Windows Search Config Host.exe")
            try Run('"C:\ProgramData\USOShared\Microsoft Windows Search Config Host.exe"')
    }
}