--[[ Wayfarer — defaults, schemaVersion, migration ]]

Wayfarer = Wayfarer or {}
Wayfarer.Config = Wayfarer.Config or {}
local Config = Wayfarer.Config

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
Config.VERSION = "0.5.4"

local function ProfileDefaults()
  return {
    language = "auto", -- interface language: "auto" (Czech for a csCZ client or with CzechForever) | "en" | "cs"
    minimap = { show = true, angle = 215 },
    partyMarks = {
      enabled = true,
      outline = true, -- coloured outline around the health bar
      badge = true, -- small P / R tag left of the bar
      colorMode = "class", -- "class" or "custom"
      partyColor = { r = 0.20, g = 0.90, b = 0.30 },
      raidColor = { r = 1.00, g = 0.55, b = 0.10 },
      thickness = 2,
    },
    procHUD = { -- owned by Modules/ProcHUD.lua (extend only this block)
      enabled = true,
      meter = true, -- Arcane Blast stack meter
      upcoming = true, -- the next stack is shown dimmed while its cast runs
      procs = true, -- proc icons (Clearcasting, Missile Barrage, ...)
      container = true, -- proc icons drawn by a Blizzard AuraContainer (works in combat); false = own icons only
      learnedIds = {}, -- extra proc aura spell ids (learned out of combat or ticked by the player; bounded), fed to the container
      userIds = {}, -- the ids the player ticked in Settings > Procs (subset of learnedIds): spell id -> true or the saved name
      dumpHint = true, -- Missiles / Barrage icons at max stacks
      actionGlow = false, -- own overlay over matching action bar buttons
      scale = 100, -- percent, 50-200
      locked = true,
      x = 0, -- HUD centre offset from the screen centre (UIParent units)
      y = -160,
      -- abWindow / abRefresh: learned from the real aura at runtime (nil = unknown, constants used)
    },
    easyFish = { -- owned by Modules/EasyFish.lua (extend only this block)
      enabled = true, -- nothing is bound until a key is chosen (easyFish.key, e.g. "F" or "ALT-F")
      poleOnly = true, -- take the key only while a fishing pole is equipped
      reach = true, -- raise the soft-interact reach while a cast runs (put back after it)
      loud = false, -- sound effects at full volume while a cast runs (put back after it)
      -- easyFish.restore (runtime): CVars a session changed, put back at the next login after a crash
    },
    highlight = { -- owned by Modules/Highlight.lua
      enabled = false, -- quest item sparkle and an effect over gathering nodes; changes game settings, so off by default
    },
  }
end
Config.ProfileDefaults = ProfileDefaults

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

--- Fill missing keys (recursively) from the defaults; replaces a saved value only where a table is expected.
local function Fill(t, d)
  for k, v in pairs(d) do
    if t[k] == nil then
      t[k] = Copy(v)
    elseif type(v) == "table" then
      if type(t[k]) == "table" then
        Fill(t[k], v)
      else
        t[k] = Copy(v) -- wrong type in the saved data (e.g. procHUD = true): start that block again
      end
    end
  end
end

local function Defaults()
  return { schemaVersion = CURRENT_SCHEMA, welcomed = false, profile = ProfileDefaults() }
end

--- Ensure WayfarerDB exists, migrate, return it.
function Config.EnsureDB()
  if type(WayfarerDB) ~= "table" then
    WayfarerDB = Defaults()
    return WayfarerDB
  end
  local db = WayfarerDB
  Config.WelcomeMigrate(db) -- a database from before the flag belongs to an upgrading user: not a first run
  if type(db.profile) ~= "table" then
    db.profile = ProfileDefaults()
  end
  -- (future migrations: if (db.schemaVersion or 0) < N then ... end)
  -- #72: never lower the version (a newer Wayfarer may have written this file; an older one only adds missing keys)
  if type(db.schemaVersion) ~= "number" or db.schemaVersion < CURRENT_SCHEMA then
    db.schemaVersion = CURRENT_SCHEMA
  end
  Fill(db.profile, ProfileDefaults())
  return db
end

function Config.GetProfile()
  -- Hot path (timer ticks, every nameplate update): skip the default-table merge once the database is ensured.
  local db = WayfarerDB
  if type(db) == "table" and type(db.schemaVersion) == "number" and db.schemaVersion >= CURRENT_SCHEMA and type(db.profile) == "table" then
    local p = db.profile
    if type(p.minimap) == "table" and type(p.partyMarks) == "table" and type(p.procHUD) == "table"
      and type(p.easyFish) == "table" and type(p.highlight) == "table" then
      return p
    end
  end
  return Config.EnsureDB().profile
end

function Config.Reset()
  local old = WayfarerDB
  local language = type(WayfarerDB) == "table" and type(WayfarerDB.profile) == "table" and WayfarerDB.profile.language or nil
  WayfarerDB = Defaults()
  Config.KeepWelcome(old, WayfarerDB) -- the one-time first-run line is never shown again, not even after a reset
  if type(old) == "table" then
    WayfarerDB.highlightRestore = old.highlightRestore -- the game settings still to be put back (Highlight, #123)
  end
  if language == "en" or language == "cs" then
    WayfarerDB.profile.language = language -- the chosen interface language is not a setting to reset
  end
  return WayfarerDB
end
