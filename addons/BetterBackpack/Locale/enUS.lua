--[[ BetterBackpack — English (default) strings ]]

BetterBackpack = BetterBackpack or {}

-- English texts live in `raw`; BetterBackpack.L is a thin proxy that returns them through Lang.T at read time, so
-- every L.X shows Czech when Czech is active (#64). Call sites stay `L.X`; the Czech texts are in Locale/csCZ.lua.
local raw = {}
local T = BetterBackpack.Lang.T
BetterBackpack.L = setmetatable({}, {
  __index = function(_, k)
    local v = raw[k]
    if type(v) == "table" then
      local out = {}
      for i = 1, #v do
        out[i] = T(v[i])
      end
      return out
    end
    return T(v)
  end,
  __newindex = raw,
})

local L = BetterBackpack.L

L.PREFIX = "|cffc9a227[BetterBackpack]|r"
L.LOADED = "v%s · /bb"
L.UNKNOWN_CMD = "unknown command — /bb help"
L.HELP_LINES = {
  "/bb — toggle bags",
  "/bb help — this help",
  "/bb on/off — enable / restore Blizzard bags",
  "/bb sort/tidy — OOC tidy (SortBags + stack merge)",
  "/bb settings — categories + feature toggles",
  "/bb search <text> — filter by name/itemID (empty clears)",
  "/bb filter <cat/all> — show one category lane",
  "/bb pin <itemID> — toggle red ghost pin (not owned)",
  "/bb custom add <name> — new custom category",
  "/bb custom del <id> — remove custom category",
  "/bb assign <itemID> <cat/clear> — item → category rule",
  "/bb trashtest [go/<itemID>] — check click destroy still works (destroys 1 grey stack)",
  "/bb layout [lanes/dense] — layout mode toggle",
  "/bb merge [on/off] — visual stack merge",
  "/bb native on/off — new bag that works in combat (default) / previous bag (after /reload)",
  "/bb dump — status + errors + actionTrace tail",
  "/bb bagkey — B-key hook + onBagKey trace (diagnose)",
  "/bb safe — safe mode (release to Blizzard)",
  "/bb lang auto/en/cs — interface language (auto = Czech with a Czech client or CzechForever)",
  "/bb reset — reset settings + this character (other characters kept); /bb reset all — everything",
  "/bb selftest — CS-RMB wiring card (still need 1× manual combat RMB)",
  "/bb bags — reagent/free-space probe (no secret print)",
  "/bb slots — slot button counters (placed / shown / mouse / usable, secure driver) for combat diagnosis",
  "/bb combat [copy/clear] — timeline of the last combat events (bag visible / parked, slots armed, blocked actions); copy = text window",
  "/bb frame [open] — print frame shown/size/strata (debug)",
}
L.STATUS_LINE = "enabled=%s · safe=%s · replace=%s · schema=%s · ver=%s · open=%s"
L.ENABLED = "on — /bb opens BetterBackpack (B = Blizzard bags)"
L.DISABLED = "off — Blizzard bags restored"
L.SAFE_ON = "safe mode — Blizzard bags; /bb on to resume"
L.CONFIG_RESET = "settings + this character reset (other characters kept) — /bb reset all wipes everything"
L.CONFIG_RESET_ALL = "all BetterBackpack data reset (every character)"
L.NO_ERRORS = "no errors in ring"
L.DUMP_HEADER = "dump — errors=%d · ver=%s"
L.SORT_COMBAT = "sort: not in combat"
L.COMBAT_NO_FRAME = "combat: open bags once out of combat first (no UI build in lockdown)"
L.SORT_BUSY = "sort already running…"
L.SORT_START = "tidying…"
L.SORT_DONE = "tidy done"
L.SELFTEST_HINT = "selftest PASS — still need 1× manual combat RMB potion = CS-RMB evidence"

-- 1.6.0 (#60)
L.WELCOME = "First time with BetterBackpack? Settings: /bb settings or the gear button on the bag."
L.NO_ITEMS = "No items"
L.NO_MATCH = "Nothing matches"
L.SELL_BUTTON = "Sell"
L.SELL_TIP_TITLE = "Sell Junk"
L.SELL_TIP_BODY = "Sells everything in the Junk lane to this vendor. Same as Ctrl+Shift+right-click on the lane header."
L.SELL_TIP_EMPTY = "Nothing to sell right now."
L.SELL_HEADER_LINE = "Or click the Sell button on this header."
L.TRASH_TIP_TITLE = "Trash: items dropped here are destroyed"
L.TRASH_TIP_BODY = "Destroying cannot be undone, and future loot of the same item is destroyed too."
L.TRASH_TIP_SELL = "To sell items instead, use the Junk lane."
L.REPORT_URL = "https://github.com/sirTurbisCZ/wow-forever-addons/issues"
L.RESET_BUTTON = "Reset to defaults"
L.RESET_CONFIRM = "Really reset?"
L.RESET_TIP = "Puts all settings, lane rules and custom lanes of this character back to the defaults. Other characters are kept."
L.RESET_COMBAT = "reset: not in combat"
L.REPORT_BUTTON = "Report a problem"
L.REPORT_TIP = "Opens a text you can copy and paste into a bug report."
L.REPORT_TITLE = "BetterBackpack - report a problem"
