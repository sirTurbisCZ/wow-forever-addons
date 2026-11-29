--[[ Plateband — English (default) strings ]]

Plateband = Plateband or {}
Plateband.L = Plateband.L or {}

local L = Plateband.L

L.PREFIX = "|cff7ec8e3[Plateband]|r"
L.LOADED = "v%s · /pb"
L.UNKNOWN_CMD = "unknown command — /pb help"
L.HELP_LINES = {
  "/pb, /pb settings — open the settings window (also the minimap button)",
  "/pb help — this help",
  "/pb minimap — show/hide the minimap button",
  "/pb on/off — enable/disable the above-plate aura band",
  "/pb diagnose — compact status card (chat); SV always logs silently",
  "/pb dump — status + errors + last diagnose card",
  "/pb watch on/off — chat card every ~2s (off by default)",
  "/pb dev on/off — dev telemetry (PAINT trace, cards in SavedVariables; default off)",
  "/pb selftest — quick self check",
  "/pb tree — aura frames of the target plate (which frame draws which icon)",
  "/pb safe — disable band and clear overlays",
  "/pb reset — restore defaults",
  "/pb size <n> — icon size hint (12–32)",
  "/pb merge on/off — add party debuffs / short buffs / dispellable enemy buffs to the aura row",
  "/pb lang auto/en/cs — interface language (auto: Czech with a Czech client or the CzechForever addon)",
  "/pb ac on/off/status — EXPERIMENTAL: draw the row with Blizzard's AuraContainer (works in combat?)",
}
L.STATUS_LINE = "enabled=%s · safe=%s · watch=%s · schema=%s · ver=%s · log=%s"
L.ENABLED = "band on"
L.DISABLED = "band off"
L.SAFE_ON = "safe mode — band cleared; /pb on to resume"
L.CONFIG_RESET = "settings reset"
L.SIZE_SET = "icon size hint: %d"
L.SIZE_BAD = "usage: /pb size <12-32>"
L.NO_ERRORS = "no errors in ring"
L.DUMP_HEADER = "dump — errors=%d · sessionLog lines=%d"
L.WATCH_ON = "watch on — card every %ss (also SV sessionLog)"
L.WATCH_OFF = "watch off"
L.MERGE_ON = "merge on — foreign DoTs beside native DebuffList (enemy plates)"
L.MERGE_OFF = "merge off — native DebuffList only"
L.MERGE_USAGE = "usage: /pb merge on/off  (currently %s)"
L.LOG_HINT = "diagnostics are in WTF/.../SavedVariables/Plateband.lua after /reload"
L.DEV_ON = "dev telemetry on — PAINT trace + cards go to SavedVariables"
L.DEV_OFF = "dev telemetry off"
L.DEV_USAGE = "usage: /pb dev on/off  (currently %s)"
L.AC_ON = "AuraContainer row ON (experimental) — containers are built out of combat; /pb tree shows them"
L.AC_OFF = "AuraContainer row off — legacy row"
L.RELOAD_NEEDED = "/reload needed: this setting applies to plates created after /reload"
L.RELOAD_NOTE = "/reload needed: enemy buffs, My debuffs first and icon count apply to plates created after /reload."
L.AC_USAGE = "usage: /pb ac on/off/status"
L.LANG_SET = "language: %s"
L.LANG_USAGE = "usage: /pb lang auto/en/cs  (currently %s)"

L.WELCOME = "First time with Plateband? Settings: the minimap button or /pb."
L.PREVIEW_HEAD = "What the icon borders mean (colour and shape)"
L.LEGEND_DEBUFF = "Red, thin border: a debuff on the unit"
L.LEGEND_HELPFUL = "Green, thick border: helpful effect on a friendly unit (HoT, shield, short buff)"
L.LEGEND_PURGE = "Gold, thick border and corner mark: enemy buff you can dispel or steal"
L.RESET_LABEL = "Reset to defaults"
L.RESET_CONFIRM = "Really reset?"
L.REPORT_LABEL = "Report a problem"
L.REPORT_TITLE = "Plateband \226\128\148 Report a problem"
L.REPORT_HINT = "Press Ctrl+C to copy this, then paste it into a new issue. Esc closes."
L.TIPS = {
  enabled = "Turns the aura row above nameplates on or off (same as /pb on and /pb off).",
  friendly = "Also show the row on friendly and party nameplates.",
  enemyBuffs = "Show enemy buffs you can dispel or steal, with a gold border (needs /reload).",
  tooltips = "Show the spell tooltip when you point at an icon; when off, icons ignore the mouse.",
  myDebuffs = "Enemy plates show only the debuffs you cast (needs /reload).",
  maxIcons = "The most icons shown in one row (needs /reload).",
}
