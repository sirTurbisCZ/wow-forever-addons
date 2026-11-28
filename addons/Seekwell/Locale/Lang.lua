--[[
  Seekwell.Lang — the UI language (issue #64). Seekwell.Lang.T("English text") returns the Czech text from Seekwell.CS
  (Locale/csCZ*.lua) while Czech is active, else the text unchanged. Sentences with numbers are format strings:
  string.format(T("Locations known for %d of %d mobs"), a, b).
  Active(): the saved setting `language` ("auto" | "en" | "cs"); auto = Czech when the client is csCZ or CzechForever is loaded.
]]

Seekwell = Seekwell or {}
local Lang = Seekwell.Lang or {}
Seekwell.Lang = Lang
Seekwell.CS = Seekwell.CS or {}

local listeners = {}
local MODES = { auto = true, en = true, cs = true }
local ORDER = { "auto", "en", "cs" }

--- Merge a table of { ["English"] = "Česky" } into Seekwell.CS (the Locale/csCZ*.lua files).
function Lang.Add(t)
  local CS = Seekwell.CS
  for k, v in pairs(t) do
    CS[k] = v
  end
end

--- The saved mode: "auto" | "en" | "cs" (read at call time; SavedVariables may not be loaded yet).
function Lang.Mode()
  local db = rawget(_G, "SeekwellDB")
  local st = type(db) == "table" and db.settings
  local m = type(st) == "table" and st.language
  if m == "en" or m == "cs" then
    return m
  end
  return "auto"
end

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

--- "en" or "cs".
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

--- The Czech text while Czech is active and known, else the text itself (never errors, never nil).
function Lang.T(text)
  if type(text) ~= "string" then
    return text
  end
  if Lang.Active() == "cs" then
    local v = Seekwell.CS[text]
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

local rev, revSource, revCount
--- The English text of a (possibly already translated) text: used to look up Tips / re-translate a built widget.
function Lang.EN(text)
  if type(text) ~= "string" then
    return text
  end
  local CS = Seekwell.CS
  if CS[text] then
    return text
  end
  local n = 0
  for _ in pairs(CS) do
    n = n + 1
  end
  if rev == nil or revSource ~= CS or revCount ~= n then
    rev, revSource, revCount = {}, CS, n
    local keys = {}
    for k in pairs(CS) do
      keys[#keys + 1] = k
    end
    table.sort(keys, function(a, b)
      return a > b
    end)
    for _, k in ipairs(keys) do
      if rev[CS[k]] == nil or #k <= #rev[CS[k]] then
        rev[CS[k]] = k
      end
    end
  end
  return rev[text] or text
end

--- Called with the new active language after Set / Notify (windows re-translate themselves).
function Lang.OnChange(fn)
  listeners[#listeners + 1] = fn
end

function Lang.Notify()
  local active = Lang.Active()
  for i = 1, #listeners do
    local ok, err = pcall(listeners[i], active)
    if not ok and Seekwell.RecordError then
      Seekwell.RecordError("lang.change", err)
    end
  end
end

--- Save the mode ("auto" | "en" | "cs") and tell the windows. Returns the mode, or nil for an invalid one.
function Lang.Set(mode)
  if type(mode) ~= "string" then
    return nil
  end
  mode = mode:lower()
  if not MODES[mode] then
    return nil
  end
  local st
  if Seekwell.Config and Seekwell.Config.Get then
    local ok, s = pcall(Seekwell.Config.Get)
    st = ok and s or nil
  end
  if type(st) ~= "table" then
    local db = rawget(_G, "SeekwellDB")
    st = type(db) == "table" and type(db.settings) == "table" and db.settings or nil
  end
  if type(st) == "table" then
    st.language = mode
  end
  Lang.Notify()
  return mode
end

--- auto -> en -> cs -> auto.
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

--- The name of a mode as shown on the button (not translated: each is written in its own language).
function Lang.ModeLabel(mode)
  if mode == "en" then
    return "English"
  elseif mode == "cs" then
    return "\196\140e\197\161tina"
  end
  return "Auto"
end
