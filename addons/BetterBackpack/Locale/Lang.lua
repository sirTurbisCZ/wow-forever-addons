--[[ BetterBackpack — language switch (#64): Lang.Active() -> "en" | "cs", Lang.T(text), Lang.N(text), Lang.Set(mode).
  The saved setting `language` is "auto" (default) | "en" | "cs". Auto = Czech only on a csCZ client or when the
  CzechForever addon (which ships fonts with diacritics) is loaded. Everything is resolved at call time: the saved
  variables are not loaded yet when this file runs, and CzechForever loads after this addon. ]]

BetterBackpack = BetterBackpack or {}

local Lang = BetterBackpack.Lang or {}
BetterBackpack.Lang = Lang

local MODES = { auto = true, en = true, cs = true }
Lang.MODES = { "auto", "en", "cs" }

--- Saved mode without side effects (never creates the saved table).
function Lang.Mode()
  local db = _G.BetterBackpackDB
  local p = type(db) == "table" and db.profile or nil
  local v = type(p) == "table" and p.language or nil
  if v == "en" or v == "cs" then
    return v
  end
  return "auto"
end

local function CzechForeverLoaded()
  local loaded = false
  local api = _G.C_AddOns
  if type(api) == "table" and type(api.IsAddOnLoaded) == "function" then
    local ok, r = pcall(api.IsAddOnLoaded, "CzechForever")
    loaded = ok and r and true or false
  elseif type(_G.IsAddOnLoaded) == "function" then
    local ok, r = pcall(_G.IsAddOnLoaded, "CzechForever")
    loaded = ok and r and true or false
  end
  return loaded or _G.CzechForever ~= nil
end

--- What "auto" resolves to right now.
function Lang.AutoActive()
  local loc = type(_G.GetLocale) == "function" and _G.GetLocale() or nil
  if loc == "csCZ" or CzechForeverLoaded() then
    return "cs"
  end
  return "en"
end

function Lang.Active()
  local m = Lang.Mode()
  if m == "auto" then
    return Lang.AutoActive()
  end
  return m
end

--- Store the mode in the profile; returns the stored mode or nil for an unknown one.
function Lang.Set(mode)
  mode = type(mode) == "string" and mode:lower() or nil
  if not (mode and MODES[mode]) then
    return nil
  end
  local Config = BetterBackpack.Config
  local p = Config and Config.GetProfile and Config.GetProfile()
  if type(p) ~= "table" then
    return nil
  end
  p.language = mode
  return mode
end

--- Next mode in the cycle auto -> en -> cs -> auto.
function Lang.NextMode(mode)
  if mode == "auto" then
    return "en"
  elseif mode == "en" then
    return "cs"
  end
  return "auto"
end

--- Translate a static text; unknown text and non-strings come back unchanged.
function Lang.T(text)
  if type(text) ~= "string" or Lang.Mode() == "en" or Lang.Active() ~= "cs" then
    return text
  end
  local cs = BetterBackpack.CS
  local r = cs and cs[text]
  if type(r) == "string" and r ~= "" then
    return r
  end
  return text
end

--- Marks a text for translation without translating it now (looked up later through T).
function Lang.N(text)
  return text
end

local listeners = {}

--- Registers fn() to run after the language changed (re-label open windows).
function Lang.OnChange(fn)
  if type(fn) == "function" then
    listeners[#listeners + 1] = fn
  end
end

--- Set the mode and tell every listener. Returns the stored mode or nil for an unknown one.
function Lang.Apply(mode)
  local m = Lang.Set(mode)
  if not m then
    return nil
  end
  for i = 1, #listeners do
    local ok, err = pcall(listeners[i])
    if not ok and BetterBackpack.RecordError then
      BetterBackpack.RecordError("lang", err)
    end
  end
  return m
end

--- Display name of a mode (auto / English / Čeština); "Čeština" stays in Czech in every language.
function Lang.ModeLabel(mode)
  if mode == "cs" then
    return "Čeština"
  end
  if mode == "en" then
    return Lang.T("English")
  end
  return Lang.T("Auto")
end
