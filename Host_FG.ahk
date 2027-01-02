#Requires AutoHotkey v2.0
#SingleInstance Force

global ConfigDir    := "C:\VMControl\Config"
global CmdFile      := ConfigDir "\stickman_cmd.txt"
global Active       := true
global SoundOn      := true
global AutoAI       := true
global FighterCount := 2

DirCreate(ConfigDir)
SendState("SYNC")

RemoteGui := Gui("+AlwaysOnTop +ToolWindow", "Host -> VM Stickman Squad")
RemoteGui.SetFont("s9 Bold", "Segoe UI")
RemoteGui.AddText("w220 Center", "Stickman Squad & Ladders")

btnToggle := RemoteGui.AddButton("xm w220 h28", "Hide Overlay on VM (F8)")
btnToggle.OnEvent("Click", (*) => ToggleVMOverlay())

RemoteGui.SetFont("s9 Norm", "Segoe UI")
RemoteGui.AddButton("xm w105", "+ Add Fighter").OnEvent("Click", (*) => AddMoreFighters())
RemoteGui.AddButton("x+10 w105", "Reset Squad (2)").OnEvent("Click", (*) => ResetFighters())

txtCount := RemoteGui.AddText("xm w220 Center cBlue", "Active Fighters on VM: 2")

RemoteGui.AddButton("xm w105", "+ Scaffold").OnEvent("Click", (*) => SendState("ADD_SCAFFOLD"))
RemoteGui.AddButton("x+10 w105", "+ Platform Ladder").OnEvent("Click", (*) => SendState("ADD_PLAT_LADDER"))
RemoteGui.AddButton("xm w220", "Clear All Ladders").OnEvent("Click", (*) => SendState("CLEAR_LADDERS"))

RemoteGui.AddButton("xm w105", "All Punch").OnEvent("Click", (*) => SendState("PUNCH"))
RemoteGui.AddButton("x+10 w105", "All Flying Kick").OnEvent("Click", (*) => SendState("KICK"))
RemoteGui.AddButton("xm w105", "All Shoot").OnEvent("Click", (*) => SendState("SHOOT"))
RemoteGui.AddButton("x+10 w105", "Cowboy Lasso").OnEvent("Click", (*) => SendState("LASSO"))
RemoteGui.AddButton("xm w105", "Mega Throw").OnEvent("Click", (*) => SendState("THROW"))
RemoteGui.AddButton("x+10 w105", "Clean Mess").OnEvent("Click", (*) => SendState("CLEAN"))

chkAI := RemoteGui.AddCheckBox("xm Checked", "Auto-Fight AI")
chkAI.OnEvent("Click", (*) => (AutoAI := chkAI.Value, SendState("SYNC")))

chkSfx := RemoteGui.AddCheckBox("x+15 Checked", "8-Bit Sound FX")
chkSfx.OnEvent("Click", (*) => (SoundOn := chkSfx.Value, SendState("SYNC")))

RemoteGui.AddButton("xm w220", "Exit Host Remote").OnEvent("Click", (*) => ExitApp())
RemoteGui.Show("x30 y30")

F8::ToggleVMOverlay()

ToggleVMOverlay() {
    global Active, btnToggle
    Active := !Active
    btnToggle.Text := Active ? "Hide Overlay on VM (F8)" : "Show Overlay on VM (F8)"
    SendState("SYNC")
}

AddMoreFighters() {
    global FighterCount, txtCount
    if (FighterCount < 15) {
        FighterCount += 1
        txtCount.Value := "Active Fighters on VM: " FighterCount
        SendState("ADD_FIGHTER")
    }
}

ResetFighters() {
    global FighterCount, txtCount
    FighterCount := 2
    txtCount.Value := "Active Fighters on VM: 2"
    SendState("RESET_FIGHTERS")
}

SendState(action) {
    global CmdFile, Active, FighterCount, AutoAI, SoundOn
    payload := "ACT=" (Active ? "1" : "0")
             . "|CNT=" FighterCount
             . "|AI=" (AutoAI ? "1" : "0")
             . "|SFX=" (SoundOn ? "1" : "0")
             . "|CMD=" action
             . "|TS=" A_TickCount
    try {
        tmpFile := CmdFile ".tmp"
        if FileExist(tmpFile)
            FileDelete(tmpFile)
        FileAppend(payload, tmpFile)
        FileMove(tmpFile, CmdFile, true)
    }
}
