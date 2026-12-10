--[[ Auctionwell — defaults, schemaVersion, migration ]]

Auctionwell = Auctionwell or {}
Auctionwell.Config = Auctionwell.Config or {}
local Config = Auctionwell.Config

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
Config.VERSION = "1.1.0"
Config.PROBE_LOG_MAX = 200

local function ProfileDefaults()
  return {
    language = "auto",
    minimap = { show = true, angle = 235 },
    history = { enabled = true, days = 14, forgetDays = 30 },
    tooltip = { enabled = true, advice = true }, -- advice: vendor, auction or disenchant
    sniper = { enabled = false, sound = true }, -- off until the player turns it on
    sell = { strategy = "undercut" },
    buy = { pct = 0.80, minProfit = 0, minProfitPct = 0.05, sellDays = 0 },
    key = { enabled = true }, -- key.next: nothing is bound until the player chooses one (e.g. "MOUSEWHEELDOWN")
  }
end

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

local function Fill(t, d)
  for k, v in pairs(d) do
    if t[k] == nil then
      t[k] = Copy(v)
    elseif type(v) == "table" then
      if type(t[k]) == "table" then
        Fill(t[k], v)
      else
        t[k] = Copy(v)
      end
    end
  end
end

local function Defaults()
  return { schemaVersion = CURRENT_SCHEMA, welcomed = false, profile = ProfileDefaults(), diag = { probe = {} }, scopes = {} }
end
Config.Defaults = Defaults

--- Ensure AuctionwellDB exists, migrate, return it.
function Config.EnsureDB()
  if type(AuctionwellDB) ~= "table" then
    AuctionwellDB = Defaults()
    return AuctionwellDB
  end
  local db = AuctionwellDB
  Config.WelcomeMigrate(db)
  if type(db.profile) ~= "table" then
    db.profile = ProfileDefaults()
  end
  Fill(db.profile, ProfileDefaults())
  if type(db.scopes) ~= "table" then
    db.scopes = {}
  end
  if type(db.diag) ~= "table" then
    db.diag = {}
  end
  if type(db.diag.probe) ~= "table" then
    db.diag.probe = {}
  end
  -- (future migrations: if (db.schemaVersion or 0) < N then ... end)
  if type(db.schemaVersion) ~= "number" or db.schemaVersion < CURRENT_SCHEMA then
    db.schemaVersion = CURRENT_SCHEMA
  end
  return db
end

function Config.GetProfile()
  return Config.EnsureDB().profile
end

--- Reset the settings; the diagnostics and the language stay.
function Config.Reset()
  local old = Config.EnsureDB()
  local fresh = Defaults()
  fresh.diag = old.diag
  fresh.favorites = old.favorites
  fresh.scopes = old.scopes -- the price history is data, not a setting
  fresh.profile.language = old.profile.language
  Config.KeepWelcome(old, fresh)
  AuctionwellDB = fresh
  return fresh
end
