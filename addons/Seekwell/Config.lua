--[[ Seekwell — defaults, schemaVersion, migration ]]

Seekwell = Seekwell or {}
Seekwell.Config = Seekwell.Config or {}
local Config = Seekwell.Config

-- BEGIN SHARED:Welcome v1
-- The first-run line (issue #88). Shared by all five addons; tools/shared_check.lua compares the copies.
-- db.welcomed is false only in a brand-new database (Defaults() carries welcomed = false). A database saved before the flag existed
-- has none: it belongs to an upgrading user and counts as welcomed, so the line is never shown to someone who already uses the addon.
--- Call once the saved database is known (EnsureDB): an old database without the flag is marked welcomed.
function Config.WelcomeMigrate(db)
  if type(db) == "table" and db.welcomed == nil then
    db.welcomed = true
  end
end

--- True exactly once, for a brand-new database (and sets the flag); the caller prints the line.
function Config.TakeWelcome(db)
  if type(db) == "table" and db.welcomed == false then
    db.welcomed = true
    return true
  end
  return false
end

--- A reset builds a fresh database: the flag of the old one survives, so the line never comes back.
function Config.KeepWelcome(old, new)
  if type(old) == "table" and type(new) == "table" and old.welcomed ~= nil then
    new.welcomed = old.welcomed
  end
end
-- END SHARED:Welcome

local CURRENT_SCHEMA = 1
Config.CURRENT_SCHEMA = CURRENT_SCHEMA
Config.VERSION = "0.8.1"

local function SettingsDefaults()
  return {
    minimap = { show = true, angle = 200 },
    tooltip = { enabled = true, max = 3, skipIfDropsShown = true, wish = true }, -- "Seekwell: Mob 12.5 %" lines on item tooltips (1-5); wish: "Seekwell: wishlist 3/20" line for wishlist items
    classic = true, -- include Tinny's Classic estimates
    wishIgnoreOwned = true, -- owned wishlist items are ticked and left out of alerts, hunts and the zone summary
    hideQuest = false, -- hide quest items in the drop lists
    learn = true, -- learn drops from your own loot windows
    share = false, -- share learned data with group / guild (Net/Share.lua; default OFF)
    shareChannels = { party = true, guild = true }, -- owned by Net/Share.lua: where sharing sends / listens
    shareStats = true, -- owned by Net/Share.lua: show the share counters in /sw status
    dev = false,
    language = "auto", -- UI language: "auto" (Czech with a csCZ client or CzechForever) | "en" | "cs" (Locale/Lang.lua)
    ui = { advanced = false }, -- owned by UI/SettingsPanel.lua: the Advanced group of Settings is collapsed until opened
    map = { enabled = true, minimap = true, minPct = 0, cellYards = 40, bundled = true }, -- owned by Map/*.lua (extend only this block)
    alerts = { enabled = true, wantedMob = true, wantedDrop = true, nameplates = false, sound = false,
      removeOnLoot = false, throttleSec = 60, dungeonReminder = true }, -- owned by UI/Alerts.lua; dungeonReminder: UI/DungeonReminder.lua (one chat line on entering an instance)
    zone = { vendors = true, quests = true, maxMobs = 300 }, -- owned by UI/ZoneView.lua (+ Learn/Vendor.lua, Learn/Quest.lua: learn vendors / quest rewards)
    panel = { point = "CENTER", x = 320, y = 60 }, -- target panel position
    browser = { mode = "all", onlyLocated = false, onlyWish = false, minPct = 0, autoPin = true, filtersOpen = false, foreverOnly = false, locatedFirst = true }, -- owned by UI/Browser.lua (extend only this block)
    forever = { dj = true, nodes = true, learnEntrances = true, fdbData = true }, -- Forever content bridges (Data/DJBridge.lua: ForeverDungeonJournal at runtime; nodes: GatherLite, not used yet; fdb: Data/FDBBridge.lua, the ForeverDBData addon at runtime)
  }
end
Config.SettingsDefaults = SettingsDefaults

local function Copy(v)
  if type(v) ~= "table" then
    return v
  end
  local out = {}
  for k, x in pairs(v) do
    out[k] = Copy(x)
  end
  return out
end

--- Fill missing keys (recursively) from the defaults; never overwrites existing values. A value of the wrong type
--- (settings.map = "x") is replaced by the default when the default is a table.
local function Fill(t, d)
  for k, v in pairs(d) do
    if t[k] == nil or (type(v) == "table" and type(t[k]) ~= "table") then
      t[k] = Copy(v)
    elseif type(v) == "table" then
      Fill(t[k], v)
    end
  end
end
Config.Fill = Fill

local function LearnedDefaults()
  return { npc = {}, count = 0 }
end

local function Defaults()
  return { schemaVersion = CURRENT_SCHEMA, settings = SettingsDefaults(), learned = LearnedDefaults(), welcomed = false }
end

local function CharDefaults()
  return { schemaVersion = CURRENT_SCHEMA, wish = {}, wishMobs = {} }
end

-- MIGRATIONS[n] upgrades a database from schema n to n + 1 (one step each).
-- Schema 1 is the first one: there is nothing older to convert yet.
local MIGRATIONS = {}
local CHAR_MIGRATIONS = {}

local function Migrate(db, steps)
  local v = tonumber(db.schemaVersion) or 0
  while v < CURRENT_SCHEMA do
    local step = (steps or MIGRATIONS)[v]
    if step then
      step(db)
    end
    v = v + 1
    db.schemaVersion = v
  end
end
Config.Migrate = Migrate

-- Config.Get() is called from hot paths (every ForeverDB lookup, tooltips, the minimap pins, alerts). The full pass builds
-- the default tables and merges them, so it runs once per saved-variable table; later calls return the checked table.
local ensuredDB, ensuredChar

--- Ensure SeekwellDB exists, migrate, return it.
function Config.EnsureDB()
  if type(SeekwellDB) ~= "table" then
    SeekwellDB = Defaults()
    ensuredDB = SeekwellDB
    return SeekwellDB
  end
  local db = SeekwellDB
  if ensuredDB == db and type(db.settings) == "table" and type(db.learned) == "table" and type(db.learned.npc) == "table" then
    return db
  end
  Config.WelcomeMigrate(db) -- a database from before the flag belongs to an upgrading user: not a first run
  Migrate(db)
  if type(db.settings) ~= "table" then
    db.settings = SettingsDefaults()
  end
  if type(db.learned) ~= "table" or type(db.learned.npc) ~= "table" then
    db.learned = LearnedDefaults()
  end
  if (tonumber(db.schemaVersion) or 0) < CURRENT_SCHEMA then
    db.schemaVersion = CURRENT_SCHEMA -- never lower a newer version (downgrade)
  end
  Fill(db.settings, SettingsDefaults())
  ensuredDB = db
  return db
end

function Config.EnsureCharDB()
  if type(SeekwellCharDB) ~= "table" then
    SeekwellCharDB = CharDefaults()
    ensuredChar = SeekwellCharDB
    return SeekwellCharDB
  end
  local c = SeekwellCharDB
  if ensuredChar == c and type(c.wish) == "table" and type(c.wishMobs) == "table" then
    return c
  end
  Migrate(c, CHAR_MIGRATIONS)
  if type(c.wish) ~= "table" then
    c.wish = {}
  end
  if type(c.wishMobs) ~= "table" then
    c.wishMobs = {} -- [npcID] = true: mobs wanted explicitly (UI/Alerts.lua)
  end
  if (tonumber(c.schemaVersion) or 0) < CURRENT_SCHEMA then
    c.schemaVersion = CURRENT_SCHEMA
  end
  ensuredChar = c
  return c
end

function Config.Get()
  return Config.EnsureDB().settings
end

--- A settings block that is indexed on hot paths (map, alerts, ...): a cheap type check, repaired from the defaults.
function Config.Block(name)
  local st = Config.EnsureDB().settings
  local t = st[name]
  if type(t) ~= "table" then
    local d = SettingsDefaults()[name]
    t = type(d) == "table" and d or {}
    st[name] = t
  end
  return t
end

function Config.Learned()
  return Config.EnsureDB().learned
end

function Config.Char()
  return Config.EnsureCharDB()
end

--- Settings only; learned data and the wishlist are kept.
function Config.Reset()
  Config.EnsureDB().settings = SettingsDefaults()
  return SeekwellDB
end

function Config.ResetLearned()
  Config.EnsureDB().learned = LearnedDefaults()
  return SeekwellDB.learned
end
