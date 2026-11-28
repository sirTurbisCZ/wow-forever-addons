--[[ Plateband.Lang — tiny language switch: Active() -> "en" | "cs", Set(mode), T(text). English is the source text. ]]

Plateband = Plateband or {}

local Lang = {}
Plateband.Lang = Lang

local MODES = { auto = true, en = true, cs = true }

--- The saved setting (profile.language): "auto" (default) | "en" | "cs". Read at call time: SavedVariables may not be loaded yet.
function Lang.Mode()
  local db = PlatebandDB
  local p = type(db) == "table" and db.profile
  local v = type(p) == "table" and p.language
  if MODES[v] then
    return v
  end
  return "auto"
end

local function CzechForeverLoaded()
  local fn = (C_AddOns and C_AddOns.IsAddOnLoaded) or IsAddOnLoaded
  if fn then
    local ok, v = pcall(fn, "CzechForever")
    if ok and v then
      return true
    end
  end
  return _G.CzechForever ~= nil
end

--- "cs" when the setting says so, or in auto mode with a Czech client / the CzechForever addon (it ships the fonts); else "en".
function Lang.Active()
  local m = Lang.Mode()
  if m == "en" or m == "cs" then
    return m
  end
  if GetLocale then
    local ok, loc = pcall(GetLocale)
    if ok and loc == "csCZ" then
      return "cs"
    end
  end
  if CzechForeverLoaded() then
    return "cs"
  end
  return "en"
end

--- Czech text for an English source text when Czech is active and an entry exists; otherwise the text unchanged.
function Lang.T(text)
  if type(text) ~= "string" or Lang.Active() ~= "cs" then
    return text
  end
  local cs = Plateband.CS
  local v = type(cs) == "table" and cs[text]
  if type(v) == "string" and v ~= "" then
    return v
  end
  return text
end

--- Store the setting. Returns false for an unknown mode (nothing changes).
function Lang.Set(mode)
  if not MODES[mode] then
    return false
  end
  local cfg = Plateband.Config
  local p = cfg and cfg.GetProfile and cfg.GetProfile()
  if type(p) ~= "table" then
    return false
  end
  p.language = mode
  return true
end

--- Display name of a mode (language names stay in their own language).
function Lang.ModeName(mode)
  if mode == "en" then
    return "English"
  elseif mode == "cs" then
    return "\196\140e\197\161tina"
  end
  return Lang.T("Auto")
end
