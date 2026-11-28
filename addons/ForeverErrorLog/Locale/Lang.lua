--[[ ForeverErrorLog — language module: Lang.Active(), Lang.Set(mode), Lang.T(text). Loaded first. UI and chat only, never the error capture path. ]]

ForeverErrorLog = ForeverErrorLog or {}
local NS = ForeverErrorLog

local Lang = {}
NS.Lang = Lang

local MODES = { auto = true, en = true, cs = true }

local function CzechForeverLoaded()
  local fn = (C_AddOns and C_AddOns.IsAddOnLoaded) or IsAddOnLoaded
  if fn then
    local ok, v = pcall(fn, "CzechForever")
    if ok and v then
      return true
    end
  end
  return rawget(_G, "CzechForever") ~= nil
end

--- Saved mode: "auto" (default), "en" or "cs". Read at call time; SavedVariables may not be loaded yet.
function Lang.Mode()
  local db = rawget(_G, "ForeverErrorLogDB")
  local m = type(db) == "table" and db.language or nil
  if MODES[m] then
    return m
  end
  return "auto"
end

--- "cs" or "en".
function Lang.Active()
  local m = Lang.Mode()
  if m == "cs" or m == "en" then
    return m
  end
  if GetLocale and GetLocale() == "csCZ" then
    return "cs"
  end
  if CzechForeverLoaded() then
    return "cs"
  end
  return "en"
end

--- Save the mode. Returns true when it was valid.
function Lang.Set(mode)
  if type(mode) ~= "string" or not MODES[mode] then
    return false
  end
  local db = rawget(_G, "ForeverErrorLogDB")
  if type(db) ~= "table" and NS.Config and NS.Config.EnsureDB then
    db = NS.Config.EnsureDB()
  end
  if type(db) ~= "table" then
    return false
  end
  db.language = mode
  return true
end

--- Czech text for an English text when Czech is active and an entry exists; otherwise the text itself.
function Lang.T(text)
  if type(text) ~= "string" then
    return text
  end
  local cs = NS.CS
  local v = cs and cs[text]
  if v and Lang.Active() == "cs" then
    return v
  end
  return text
end
