--[[ Wayfarer — English strings ]]

Wayfarer = Wayfarer or {}
Wayfarer.L = Wayfarer.L or {}

local L = Wayfarer.L

L.PREFIX = "|cffe8b84a[Wayfarer]|r"
L.LOADED = "v%s · /wf"
L.UNKNOWN_CMD = "unknown command — /wf help"
L.HELP_LINES = {
  "/wf, /wf settings — open the settings window",
  "/wf marks on/off — party / raid nameplate marks",
  "/wf minimap on/off/reset — the minimap button",
  "/wf proc — procs and timers: on/off/test/unlock/lock/reset",
  "/wf fish — one-key fishing: on/off/key <KEY>/clear",
  "/wf highlight on/off — quest items and gathering nodes",
  "/wf status — what is enabled",
  "/wf selftest — check the pieces in the running game (PASS / FAIL / SKIP)",
  "/wf reset — restore default settings",
  "/wf lang auto/en/cs — interface language",
}
L.MARKS_ON = "party / raid marks on"
L.MARKS_OFF = "party / raid marks off"
L.MINIMAP_SHOWN = "minimap button shown"
L.MINIMAP_HIDDEN = "minimap button hidden (/wf minimap on to bring it back)"
L.MINIMAP_RESET = "minimap button reset"
L.CONFIG_RESET = "settings reset"
L.TIP_TITLE = "Wayfarer"
L.TIP_LEFT = "Left-click: settings"
L.TIP_RIGHT = "Right-click: party marks on/off"
L.TIP_DRAG = "Drag: move"
L.WELCOME = "First time with Wayfarer? Settings: the minimap button or /wf. Procs: tick buffs under Settings > Procs."
