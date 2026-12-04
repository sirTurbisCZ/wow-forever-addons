--[[ Auctionwell — English strings ]]

Auctionwell = Auctionwell or {}
Auctionwell.L = Auctionwell.L or {}

local L = Auctionwell.L

L.PREFIX = "|cffe8b84a[Auctionwell]|r"
L.LOADED = "v%s · /aw"
L.UNKNOWN_CMD = "unknown command — /aw help"
L.HELP_LINES = {
  "/aw — settings",
  "/aw forget <item link> — stop counting a bought item against the trading limit",
  "/aw show — the trading window (opens by itself at the auction house)",
  "/aw probe api — record what the client offers (no auction actions)",
  "/aw selftest — check the pieces in the running game",
  "/aw minimap on/off/reset — the minimap button",
  "/aw lang auto/en/cs — interface language",
  "/aw reset — restore default settings",
}
L.MINIMAP_SHOWN = "minimap button shown"
L.MINIMAP_HIDDEN = "minimap button hidden (/aw minimap on to bring it back)"
L.MINIMAP_RESET = "minimap button reset"
L.CONFIG_RESET = "settings reset"
L.TIP_TITLE = "Auctionwell"
L.TIP_LEFT = "Left-click: settings"
L.TIP_DRAG = "Drag: move"
L.WELCOME = "First time with Auctionwell? Settings: the minimap button or /aw."
