--[[
  Seekwell.Lang — the UI language (issue #64, #88). Seekwell.Lang.T("English text") returns the Czech text from Seekwell.CS
  (Locale/csCZ*.lua) while Czech is active, else the text unchanged. Sentences with numbers are format strings:
  string.format(T("Locations known for %d of %d mobs"), a, b).
  Active(): the saved setting `language` ("auto" | "en" | "cs"); auto = Czech when the client is csCZ or CzechForever is loaded.
  The code between the SHARED markers is the same in all five addons.
]]

Seekwell = Seekwell or {}
local Lang = Seekwell.Lang or {}
Seekwell.Lang = Lang
Seekwell.CS = Seekwell.CS or {}

--- The stored language setting, whatever it is (Lang.Mode validates it). Read at call time: SavedVariables may not be loaded yet.
local function Saved()
  local db = rawget(_G, "SeekwellDB")
  local st = type(db) == "table" and db.settings
  return type(st) == "table" and st.language or nil
end

--- Store the setting (the settings table of Config.Get, else of SeekwellDB); false when there is none yet.
local function Save(mode)
  local st
  if Seekwell.Config and Seekwell.Config.Get then
    local ok, s = pcall(Seekwell.Config.Get)
    st = ok and s or nil
  end
  if type(st) ~= "table" then
    local db = rawget(_G, "SeekwellDB")
    st = type(db) == "table" and type(db.settings) == "table" and db.settings or nil
  end
  if type(st) ~= "table" then
    return false
  end
  st.language = mode
  return true
end

-- BEGIN SHARED:Lang v1
-- The same code in all five addons (issue #88): change every copy together, tools/shared_check.lua compares them.
-- Only Saved() and Save() above this block are specific to an addon.
local MODES = { auto = true, en = true, cs = true }
local ORDER = { "auto", "en", "cs" }
local listeners = {}
local rev, revSource, revGen
local csGen = 0

local function CzechForeverLoaded()
  local fn = (type(C_AddOns) == "table" and C_AddOns.IsAddOnLoaded) or IsAddOnLoaded
  if type(fn) == "function" then
    local ok, loaded = pcall(fn, "CzechForever")
    if ok and loaded then
      return true
    end
  end
  return rawget(_G, "CzechForever") ~= nil
end

--- Merge { ["English"] = "Česky" } into Seekwell.CS (the Locale/csCZ*.lua files may also assign the whole table instead).
function Lang.Add(t)
  local CS = Seekwell.CS
  if type(CS) ~= "table" then
    CS = {}
    Seekwell.CS = CS
  end
  for k, v in pairs(t) do
    CS[k] = v
  end
  csGen = csGen + 1
end

--- The saved mode: "auto" | "en" | "cs" (read at call time; SavedVariables may not be loaded yet).
function Lang.Mode()
  local m = Saved()
  if m == "en" or m == "cs" then
    return m
  end
  return "auto"
end

--- "en" or "cs": auto = Czech on a csCZ client or when CzechForever is loaded.
function Lang.Active()
  local m = Lang.Mode()
  if m == "en" or m == "cs" then
    return m
  end
  if type(GetLocale) == "function" then
    local ok, loc = pcall(GetLocale)
    if ok and loc == "csCZ" then
      return "cs"
    end
  end
  return CzechForeverLoaded() and "cs" or "en"
end

--- The Czech text while Czech is active and known, else the text itself (never errors, never nil for a string).
function Lang.T(text)
  if type(text) ~= "string" then
    return text
  end
  if Lang.Active() == "cs" then
    local CS = Seekwell.CS
    local v = type(CS) == "table" and CS[text] or nil
    if type(v) == "string" and v ~= "" then
      return v
    end
  end
  return text
end

--- Marks a literal for translation without translating it now (static tables; the text is passed through T() where it is shown).
function Lang.N(text)
  return text
end

--- The English text of a (possibly already translated) text: used to look a tip up / re-translate a built widget.
--- The reverse table is rebuilt only when Seekwell.CS is replaced or Lang.Add ran (never by counting the table).
function Lang.EN(text)
  local CS = Seekwell.CS
  if type(text) ~= "string" or type(CS) ~= "table" or CS[text] ~= nil then
    return text
  end
  if rev == nil or revSource ~= CS or revGen ~= csGen then
    local keys = {}
    for k in pairs(CS) do
      keys[#keys + 1] = k
    end
    table.sort(keys, function(a, b)
      return a > b
    end)
    rev, revSource, revGen = {}, CS, csGen
    for _, k in ipairs(keys) do
      local v = CS[k]
      if type(v) == "string" and (rev[v] == nil or #k <= #rev[v]) then
        rev[v] = k
      end
    end
  end
  return rev[text] or text
end

--- fn(activeLanguage) runs after every change made through Set / Notify (windows re-translate themselves).
function Lang.OnChange(fn)
  if type(fn) == "function" then
    listeners[#listeners + 1] = fn
  end
end

function Lang.Notify()
  local active = Lang.Active()
  for i = 1, #listeners do
    local ok, err = pcall(listeners[i], active)
    if not ok and Seekwell.RecordError then
      Seekwell.RecordError("lang", err)
    end
  end
end

--- Save the mode ("auto" | "en" | "cs", any case) and tell the listeners. Returns the stored mode, or nil when it was refused.
function Lang.Set(mode)
  if type(mode) ~= "string" then
    return nil
  end
  mode = mode:lower()
  if not MODES[mode] or not Save(mode) then
    return nil
  end
  Lang.Notify()
  return mode
end

--- auto -> en -> cs -> auto. Returns what Set returns.
function Lang.Cycle()
  local cur = Lang.Mode()
  local nxt = ORDER[1]
  for i = 1, #ORDER do
    if ORDER[i] == cur then
      nxt = ORDER[i % #ORDER + 1]
    end
  end
  return Lang.Set(nxt)
end

--- The name of a mode on the language button; the two languages are always written in their own language.
function Lang.ModeLabel(mode)
  if mode == "en" then
    return "English"
  elseif mode == "cs" then
    return "\196\140e\197\161tina"
  end
  return Lang.T("Auto")
end
-- END SHARED:Lang
