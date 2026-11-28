--[[
  Seekwell.DataSources — the "Data sources" page of the settings window: one row for each optional addon Seekwell reads
  (Tnny's Mob Loot, forever-db data, Seekwell_Locations, ForeverDungeonJournal): a check or a grey cross, what it gives,
  and one sentence how to get / enable it. The state is read with cheap checks only (C_AddOns.DoesAddOnExist /
  GetAddOnInfo, IsAddOnLoaded, the bridges' Available() / Loaded() / Enabled() / Info()); rendering the page never loads
  an addon and never touches the big data tables.
]]

Seekwell = Seekwell or {}
local S = {}
Seekwell.DataSources = S
local T, TN = Seekwell.Lang.T, Seekwell.Lang.N

S.TEX_OK = "Interface\\RaidFrame\\ReadyCheck-Ready"
S.TEX_NO = "Interface\\RaidFrame\\ReadyCheck-NotReady" -- drawn desaturated and grey

local ROWS = {
  { id = "tinny", name = "Tnny's Mob Loot", addons = { "TnnysMobLoot", "TnnysMobLoot_Forever", "TnnysMobLoot_Starter" },
    gives = TN("Drop chances of every mob (Forever kills and Classic estimates)."),
    missing = TN("Install and enable Tnny's Mob Loot, then restart the game once."),
    notLoaded = TN("Enable Tnny's Mob Loot in the AddOns list at character select, then log in again.") },
  { id = "fdb", name = "forever-db data (ForeverDBData)", addons = { "ForeverDBData", "ForeverDB_Data" },
    gives = TN("More Forever data: items, mobs, vendors, quests and spawn spots."),
    missing = TN("Install the ForeverDB data addon (see README); about 60-100 MB of memory once loaded; off with /sw fdb off."),
    notLoaded = TN("Loads on the first search, hunt or target panel; about 60-100 MB of memory once loaded; off with /sw fdb off."),
    off = TN("Turned off. Turn it on with /sw fdb on (or Settings > Advanced)."),
    loaded = TN("About 60-100 MB of memory; off with /sw fdb off.") },
  { id = "locations", name = "Seekwell_Locations", addons = { "Seekwell_Locations" },
    gives = TN("Original Classic spawn spots on the map."),
    missing = TN("Install the Seekwell_Locations addon (from the same Releases page as Seekwell); it loads when a map needs it."),
    notLoaded = TN("Loads by itself when a map first needs it."),
    off = TN("Turned off. Turn it on with /sw locations on.") },
  { id = "dj", name = "ForeverDungeonJournal", addons = { "ForeverDungeonJournal" },
    gives = TN("Forever dungeons: bosses, loot, quest rewards and entrances."),
    missing = TN("Install and enable ForeverDungeonJournal, then restart the game once."),
    notLoaded = TN("Enable ForeverDungeonJournal in the AddOns list at character select, then log in again."),
    off = TN("Turned off. Turn it on in Settings > Forever.") },
}

local function G(n)
  return rawget(_G, n)
end

--- Is the addon folder present (enabled or not)? Never loads anything.
local function Installed(name)
  local api = G("C_AddOns")
  if api and api.DoesAddOnExist then
    local ok, v = pcall(api.DoesAddOnExist, name)
    if ok then
      return v and true or false
    end
  end
  local info = (api and api.GetAddOnInfo) or G("GetAddOnInfo")
  if info then
    local ok, n, _, _, _, reason = pcall(info, name)
    if ok and type(n) == "table" then
      return n.name ~= nil
    end
    return ok and n ~= nil and reason ~= "MISSING"
  end
  return false
end

S.Installed = Installed

local function AddonLoaded(name)
  local api = G("C_AddOns")
  local f = (api and api.IsAddOnLoaded) or G("IsAddOnLoaded")
  if f then
    local ok, v = pcall(f, name)
    return ok and v and true or false
  end
  return false
end

local function AnyInstalled(r)
  for _, n in ipairs(r.addons) do
    if Installed(n) then
      return true
    end
  end
  return false
end

local function AnyLoaded(r)
  for _, n in ipairs(r.addons) do
    if AddonLoaded(n) then
      return true
    end
  end
  return false
end

local function Call(tbl, fn, ...)
  local f = type(tbl) == "table" and tbl[fn]
  if type(f) ~= "function" then
    return nil
  end
  local ok, v = pcall(f, ...)
  if ok then
    return v
  end
  return nil
end

local function Cfg()
  local ok, s = pcall(Seekwell.Config.Get)
  return ok and type(s) == "table" and s or {}
end

--- installed / loaded / enabled of one row, from cheap checks only.
local function Probe(r)
  local installed, loaded, enabled = AnyInstalled(r) or AnyLoaded(r), false, true
  local st = Cfg()
  if r.id == "tinny" then
    local avail = Call(Seekwell.Tinny, "Available") and true or false
    installed, loaded = installed or avail, avail
  elseif r.id == "fdb" then
    local F = Seekwell.FDB
    enabled = Call(F, "Enabled") ~= false
    installed = installed or Call(F, "Available") == true
    loaded = Call(F, "Loaded") == true
  elseif r.id == "locations" then
    local L = Seekwell.Locations
    enabled = Call(L, "Enabled") ~= false
    installed = installed or Call(L, "Available") == true
    local info = Call(L, "Info")
    local data = G("SeekwellLocations")
    loaded = (type(info) == "table" and info.loaded == true) or (type(data) == "table" and type(data.npc) == "table")
  elseif r.id == "dj" then
    enabled = not (type(st.forever) == "table" and st.forever.dj == false)
    local ns = G("ForeverDungeonJournal_NS")
    loaded = type(ns) == "table" and type(ns.DB) == "table"
    installed = installed or loaded
  end
  return installed and true or false, loaded and true or false, enabled and true or false
end

--- The rows: { id, name, gives, installed, loaded, enabled, state, status, how, ok }.
--- state: "loaded" | "off" (installed, turned off in Settings) | "installed" (present, not loaded yet) | "missing".
function S.Rows()
  local out = {}
  for _, r in ipairs(ROWS) do
    local installed, loaded, enabled = Probe(r)
    local state, status, how
    if not (installed or loaded) then
      state, status, how = "missing", TN("not installed"), r.missing
    elseif not enabled then
      state, status, how = "off", TN("turned off in Settings"), r.off or ""
    elseif loaded then
      state, status, how = "loaded", TN("loaded"), r.loaded or ""
    else
      state, status, how = "installed", TN("installed, not loaded yet"), r.notLoaded or ""
    end
    out[#out + 1] = { id = r.id, name = r.name, gives = r.gives, installed = installed, loaded = loaded, enabled = enabled,
      state = state, status = status, how = how, ok = state == "loaded" }
  end
  return out
end

--- One plain line per source ("Tnny's Mob Loot: loaded"), for the problem report.
function S.Lines()
  local out = {}
  for _, r in ipairs(S.Rows()) do
    out[#out + 1] = r.name .. ": " .. r.status
  end
  return out
end

-- window page -----------------------------------------------------------------------------------

local COLORS = { loaded = "55dd55", installed = "e0c050", off = "e0c050", missing = "999999" }

local function Build(sec, H)
  local y = 0
  H.Heading(sec, T("Data sources"), y)
  y = y - 30
  H.Note(sec, T("Optional addons Seekwell reads while you play. This page only looks at what is installed; it loads nothing."), y)
  y = y - 34
  local rows = {}
  for i = 1, #ROWS do
    local r = {}
    r.icon = sec:CreateTexture(nil, "ARTWORK")
    r.icon:SetSize(16, 16)
    r.icon:SetPoint("TOPLEFT", 18, y - 1)
    r.title = sec:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    r.title:SetPoint("TOPLEFT", 42, y)
    r.gives = sec:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    r.gives:SetPoint("TOPLEFT", 42, y - 18)
    r.gives:SetWidth(H.width - 66)
    r.gives:SetJustifyH("LEFT")
    r.how = sec:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    r.how:SetPoint("TOPLEFT", 42, y - 34)
    r.how:SetWidth(H.width - 66)
    r.how:SetJustifyH("LEFT")
    r.how:SetTextColor(0.65, 0.65, 0.65)
    rows[i] = r
    y = y - 76
  end
  local function Update()
    local data = S.Rows()
    for i, d in ipairs(data) do
      local r = rows[i]
      r.icon:SetTexture(d.ok and S.TEX_OK or S.TEX_NO)
      if r.icon.SetDesaturated then
        r.icon:SetDesaturated(not d.ok)
      end
      if d.ok then
        r.icon:SetVertexColor(1, 1, 1, 1)
      else
        r.icon:SetVertexColor(0.6, 0.6, 0.6, 1)
      end
      r.title:SetText(d.name .. "   |cff" .. (COLORS[d.state] or "999999") .. T(d.status) .. "|r")
      r.gives:SetText(T(d.gives))
      r.how:SetText(T(d.how))
      r.state = d.state
    end
  end
  S.rows, S.update = rows, Update
  Update()
  return -y + 20
end

if Seekwell.Window and Seekwell.Window.RegisterSection then
  Seekwell.Window.RegisterSection({ id = "sources", label = "Data sources", build = Build, refresh = function()
    if S.update then
      S.update()
    end
  end })
end
