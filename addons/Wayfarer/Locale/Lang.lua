--[[
  Wayfarer — interface language (#64). Loaded first.
  Wayfarer.Lang.Active() -> "en" | "cs", Set(mode), T(text), Back(text), Name(mode), OnChange(fn).
  The saved setting is profile.language: "auto" (default) | "en" | "cs". Auto is Czech only when the client locale is csCZ
  or the CzechForever addon (it ships fonts with Czech letters) is loaded. T(text) returns the Czech text from
  Wayfarer.CS (Locale/csCZ.lua) when Czech is active and there is an entry, otherwise the text unchanged.
]]

Wayfarer = Wayfarer or {}

local Lang = {}
Wayfarer.Lang = Lang

local MODES = { auto = true, en = true, cs = true }
local listeners = {}
local reverse, reverseOf

--- The saved choice, read at call time (the saved variables are not loaded when this file runs).
local function Saved()
  local db = rawget(_G, "WayfarerDB")
  local p = type(db) == "table" and db.profile
  local m = type(p) == "table" and p.language
  if m == "en" or m == "cs" then
    return m
  end
  return "auto"
end

local function CzechForeverLoaded()
  local fn = (C_AddOns and C_AddOns.IsAddOnLoaded) or IsAddOnLoaded
  if fn then
    local ok, loaded = pcall(fn, "CzechForever")
    if ok and loaded then
      return true
    end
  end
  return rawget(_G, "CzechForever") ~= nil
end

function Lang.Mode()
  return Saved()
end

function Lang.Active()
  local m = Saved()
  if m ~= "auto" then
    return m
  end
  local ok, locale = pcall(GetLocale)
  if ok and locale == "csCZ" then
    return "cs"
  end
  if CzechForeverLoaded() then
    return "cs"
  end
  return "en"
end

--- Translate a static text. Never errors, never returns nil for a string; anything but a string is returned as it is.
function Lang.T(text)
  if type(text) ~= "string" or Lang.Active() ~= "cs" then
    return text
  end
  local cs = Wayfarer.CS
  local v = type(cs) == "table" and cs[text] or nil
  if type(v) == "string" and v ~= "" then
    return v
  end
  return text
end

--- The English key of a text that may already be translated (so a widget can be translated again after a language
--- change). A text that is itself a key stays as it is.
function Lang.Back(text)
  local cs = Wayfarer.CS
  if type(text) ~= "string" or type(cs) ~= "table" or cs[text] ~= nil then
    return text
  end
  if reverseOf ~= cs then
    reverse, reverseOf = {}, cs
    for k, v in pairs(cs) do
      if reverse[v] == nil then
        reverse[v] = k
      end
    end
  end
  return reverse[text] or text
end

local T = Lang.T

--- Name of a mode for the language button; the two languages are always written in their own language.
function Lang.Name(mode)
  if mode == "en" then
    return "English"
  elseif mode == "cs" then
    return "\196\140e\197\161tina"
  end
  return T("Auto")
end

--- fn(activeLanguage) runs after every change of the saved language.
function Lang.OnChange(fn)
  if type(fn) == "function" then
    listeners[#listeners + 1] = fn
  end
end

local function Changed()
  for i = 1, #listeners do
    local ok, err = pcall(listeners[i], Lang.Active())
    if not ok and Wayfarer.RecordError then
      Wayfarer.RecordError("lang", err)
    end
  end
end

--- Save the language ("auto", "en" or "cs") and tell the open windows. Returns the mode, or nil when it was refused.
function Lang.Set(mode)
  if not MODES[mode] then
    return nil
  end
  local cfg = Wayfarer.Config
  local p = cfg and cfg.GetProfile and cfg.GetProfile()
  if type(p) ~= "table" then
    return nil
  end
  p.language = mode
  Changed()
  return mode
end

--- auto -> en -> cs -> auto
function Lang.Cycle()
  local m = Saved()
  return Lang.Set(m == "auto" and "en" or (m == "en" and "cs" or "auto"))
end
