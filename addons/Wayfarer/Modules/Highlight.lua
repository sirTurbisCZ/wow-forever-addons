--[[
  Wayfarer.Highlight (#123) — one setting (default off): quest items sparkle, and a herb or ore node you can gather gets
  gold sparkles rising from it, like the quest loot sparkle, with the profession icon on top, while the game picks it as
  the nearby (soft-interact) object.
    quest   the CVar outlineModeShowLootEffectWhenDisabled = 1 (a graphics preset turns it off again: re-applied)
    nodes   the SoftTarget* CVars below, so the game picks the object and gives it a nameplate to anchor to
  The values found are kept in WayfarerDB.highlightRestore and put back only where the CVar still holds ours. Nothing is
  changed in combat. Only our own frame is drawn; the nameplate is only its anchor. No OnUpdate; with the setting off no
  frame exists and no event is registered. WayfarerDB.highlightTrace (last 30) records what the client reported.
]]

Wayfarer = Wayfarer or {}
Wayfarer.Modules = Wayfarer.Modules or {}

local Mod = {}
Wayfarer.Modules.Highlight = Mod

local T = Wayfarer.Lang.T

local GLOW_CVAR = "outlineModeShowLootEffectWhenDisabled"
local RANGE = 20 -- SoftTargetInteractRange: at least this (yards)
local DEBOUNCE = 1
local TRACE_MAX = 30
local SKILL_LINES = { [182] = "herb", [186] = "ore" }
-- sparkles rising under the icon: { x, size, start delay (s) }
local SPARKS = { { -4, 26, 0 }, { 14, 18, 0.2 }, { -18, 20, 0.4 }, { 6, 14, 0.6 }, { 20, 22, 0.8 }, { -12, 16, 1.0 },
  { 0, 20, 1.2 }, { -22, 12, 1.4 }, { 12, 24, 1.6 } }
local SPARK_TIME = 1.8 -- one rise (s); each sparkle loops after its delay + this, so they drift apart
local SPARK_DROP, SPARK_RISE = 90, 90 -- they start this far under the icon (towards the object) and rise this high
-- fallback when the profession list says nothing: gathering ranks and the tracking spell
local SPELLS = { herb = { 2366, 2368, 3570, 11993, 2383 }, ore = { 2575, 2576, 3564, 10248, 2580 } }
-- herb node names of Classic (English client); ore nodes are told by their last word
local HERBS = {}
for name in ([[Peacebloom,Silverleaf,Earthroot,Mageroyal,Briarthorn,Stranglekelp,Bruiseweed,Wild Steelbloom,Grave Moss,
Kingsblood,Liferoot,Fadeleaf,Goldthorn,Khadgar's Whisker,Wintersbite,Firebloom,Purple Lotus,Arthas' Tears,Sungrass,
Blindweed,Ghost Mushroom,Gromsblood,Golden Sansam,Dreamfoil,Mountain Silversage,Plaguebloom,Icecap,Black Lotus]]):gmatch("[^,\n]+") do
  HERBS[name] = true
end

local function One()
  return "1"
end

-- { cvar, wanted(current) }
local CVARS = {
  { GLOW_CVAR, One },
  { "SoftTargetInteract", function(v)
    local n = tonumber(v)
    return (n == 2 or n == 3) and v or "3" -- 2: keyboard only, already enough
  end },
  { "SoftTargetIconGameObject", One },
  { "SoftTargetNameplateInteract", One },
  { "SoftTargetInteractRange", function(v)
    local n = tonumber(v)
    return n and n >= RANGE and v or tostring(RANGE)
  end },
}
local EVENTS = { "PLAYER_SOFT_INTERACT_CHANGED", "NAME_PLATE_UNIT_ADDED", "NAME_PLATE_UNIT_REMOVED", "PLAYER_REGEN_DISABLED",
  "PLAYER_REGEN_ENABLED", "PLAYER_ENTERING_WORLD", "CVAR_UPDATE", "SKILL_LINES_CHANGED", "SPELLS_CHANGED" }

local started = false
local ev, frame
local pending = false -- CVars wait for the end of combat
local token = 0
local shownPlate, shownKind
local profs, profText
local seen = {}

local function Cfg()
  return Wayfarer.Config.GetProfile().highlight
end

local function InCombat()
  return InCombatLockdown and InCombatLockdown() and true or false
end

local function IsSecret(v)
  return issecretvalue and issecretvalue(v) or false
end

local function Safe(context, fn, ...)
  local ok, err = pcall(fn, ...)
  if not ok and Wayfarer.RecordError then
    Wayfarer.RecordError("highlight:" .. tostring(context), err)
  end
end

local function Trace(text)
  local db = rawget(_G, "WayfarerDB")
  if type(db) ~= "table" then
    return
  end
  db.highlightTrace = type(db.highlightTrace) == "table" and db.highlightTrace or {}
  local t = db.highlightTrace
  t[#t + 1] = (date and date("%m-%d %H:%M:%S ") or "") .. text
  while #t > TRACE_MAX do
    table.remove(t, 1)
  end
end

-------------------------------------------------------------------------------
-- CVars
-------------------------------------------------------------------------------

local function Read(cvar)
  local ok, v = pcall(GetCVar, cvar)
  if ok then
    return v
  end
end

local function Same(a, b)
  if a == nil or b == nil then
    return false
  end
  return tostring(a) == tostring(b) or (tonumber(a) ~= nil and tonumber(a) == tonumber(b))
end

--- What a fishing cast of EasyFish holds right now: the value it will put back and the one it set.
local function Held(cvar, cur)
  local EF = Wayfarer.Modules.EasyFish
  if EF and EF.Held then
    local old, set = EF.Held(cvar)
    if old ~= nil and Same(cur, set) then
      return EF, old
    end
  end
end

local function ApplyCVar(records, cvar, wanted)
  local cur = Read(cvar)
  if cur == nil then
    return
  end
  local fishing, old = Held(cvar, cur)
  local base = fishing and tostring(old) or cur
  local value = wanted(base)
  if Same(value, base) then
    return
  end
  if fishing then
    fishing.Rebase(cvar, value) -- the cast puts our value back when it ends
  elseif not pcall(SetCVar, cvar, value) then
    return
  end
  records[cvar] = { o = base, s = value }
end

local function RestoreCVar(cvar, r)
  local cur = Read(cvar)
  if cur == nil or type(r) ~= "table" or r.o == nil then
    return
  end
  local fishing, old = Held(cvar, cur)
  if fishing then
    if Same(old, r.s) then
      fishing.Rebase(cvar, r.o) -- the cast puts the player's own value back when it ends
    end
  elseif Same(cur, r.s) then
    pcall(SetCVar, cvar, r.o)
  end
end

--- Bring the CVars in line with the setting; waits for the end of combat.
local function Sync()
  if InCombat() then
    pending = true
    if ev then
      pcall(ev.RegisterEvent, ev, "PLAYER_REGEN_ENABLED")
    end
    return
  end
  pending = false
  local db = rawget(_G, "WayfarerDB")
  if type(db) ~= "table" then
    return
  end
  local records = type(db.highlightRestore) == "table" and db.highlightRestore or {}
  if Cfg().enabled then
    db.highlightRestore = records -- kept even if a later step fails
    for _, c in ipairs(CVARS) do
      ApplyCVar(records, c[1], c[2])
    end
    db.highlightRestore = next(records) and records or nil
  else
    for cvar, r in pairs(records) do
      RestoreCVar(cvar, r)
    end
    db.highlightRestore = nil
  end
end

--- One Sync a moment after the last of a burst (a graphics preset changes many CVars at once).
local function Schedule()
  token = token + 1
  local mine = token
  if C_Timer and C_Timer.After then
    C_Timer.After(DEBOUNCE, function()
      if mine == token and Cfg().enabled then
        Safe("sync", Sync)
      end
    end)
  else
    Sync()
  end
end

-------------------------------------------------------------------------------
-- Professions and classification
-------------------------------------------------------------------------------

local function Knows(id)
  local fn = IsSpellKnown or (C_SpellBook and C_SpellBook.IsSpellKnown)
  if not fn then
    return false
  end
  local ok, yes = pcall(fn, id)
  return ok and not IsSecret(yes) and yes and true or false
end

--- { herb = true, ore = true } for the character's gathering professions; cached until skills or spells change.
local function Professions()
  if profs then
    return profs
  end
  local found, lines = {}, {}
  if GetProfessions and GetProfessionInfo then
    local ok, first, second = pcall(GetProfessions)
    for i = 1, 2 do
      local index
      if i == 1 then
        index = first
      else
        index = second
      end
      if ok and index then
        local okInfo, _, _, _, _, _, _, line = pcall(GetProfessionInfo, index)
        if okInfo and not IsSecret(line) and line then
          lines[#lines + 1] = tostring(line)
          if SKILL_LINES[line] then
            found[SKILL_LINES[line]] = true
          end
        end
      end
    end
  end
  for kind, ids in pairs(SPELLS) do
    for _, id in ipairs(ids) do
      if not found[kind] and Knows(id) then
        found[kind] = true
      end
    end
  end
  profs = found
  local text = string.format("professions herbalism=%s mining=%s (skill lines: %s)", found.herb and "yes" or "no",
    found.ore and "yes" or "no", #lines > 0 and table.concat(lines, ",") or "none")
  if text ~= profText then
    profText = text
    Trace(text)
  end
  return profs
end

--- "herb", "ore" or nil by the name of a game object.
function Mod.Classify(name)
  if IsSecret(name) or type(name) ~= "string" then
    return nil
  end
  if HERBS[name] then
    return "herb"
  end
  if name:find(" Vein$") or name:find(" Deposit$") then
    return "ore"
  end
end

-------------------------------------------------------------------------------
-- The icon
-------------------------------------------------------------------------------

local function Hide()
  shownPlate, shownKind = nil, nil
  if frame then
    frame:Hide()
    for _, group in ipairs(frame.anims) do
      pcall(group.Stop, group)
    end
  end
end

--- Loop one sparkle: it rises while it fades in and out again. Invisible (alpha 0) whenever it is not animating.
local function Rise(texture, delay)
  local group = texture:CreateAnimationGroup()
  local function Part(kind, start, duration)
    local a = group:CreateAnimation(kind)
    a:SetStartDelay(delay + start)
    a:SetDuration(duration)
    return a
  end
  Part("Translation", 0, SPARK_TIME):SetOffset(0, SPARK_RISE)
  local fadeIn = Part("Alpha", 0, 0.3)
  fadeIn:SetFromAlpha(0)
  fadeIn:SetToAlpha(1)
  local fadeOut = Part("Alpha", SPARK_TIME - 0.6, 0.6)
  fadeOut:SetFromAlpha(1)
  fadeOut:SetToAlpha(0)
  group:SetLooping("REPEAT")
  return group
end

local function EnsureFrame()
  if frame then
    return frame
  end
  local f = CreateFrame("Frame", nil, UIParent)
  f:SetSize(32, 32)
  f:SetFrameStrata("LOW")
  f:Hide()
  f.sparks, f.anims = {}, {}
  for i, s in ipairs(SPARKS) do
    local spark = f:CreateTexture(nil, "ARTWORK")
    spark:SetPoint("CENTER", f, "BOTTOM", s[1], -SPARK_DROP)
    spark:SetSize(s[2], s[2])
    spark:SetTexture("Interface\\Cooldown\\star4")
    spark:SetBlendMode("ADD")
    spark:SetVertexColor(1, 0.82, 0.25)
    spark:SetAlpha(0)
    f.sparks[i] = spark
    local ok, group = pcall(Rise, spark, s[3])
    if ok then
      f.anims[#f.anims + 1] = group
    end
  end
  frame = f
  return f
end

local function Plate(unit)
  if not (C_NamePlate and C_NamePlate.GetNamePlateForUnit) then
    return nil
  end
  local ok, plate = pcall(C_NamePlate.GetNamePlateForUnit, unit)
  if not ok or IsSecret(plate) or not plate then
    return nil
  end
  if plate.IsForbidden and plate:IsForbidden() then
    return nil
  end
  return plate
end

local function Show(plate, kind)
  if plate == shownPlate and kind == shownKind then
    return
  end
  local f = EnsureFrame()
  f:ClearAllPoints()
  if not pcall(f.SetPoint, f, "BOTTOM", plate, "TOP", 0, 6) then
    Hide()
    return
  end
  f:Show()
  for _, group in ipairs(f.anims) do
    pcall(group.Play, group)
  end
  shownPlate, shownKind = plate, kind
end

--- Look at the soft-interact object now: show the icon over a node of ours, else hide it.
local function Update()
  if not Cfg().enabled or InCombat() or not UnitGUID then
    return Hide()
  end
  local ok, guid = pcall(UnitGUID, "softinteract")
  if not ok or IsSecret(guid) then
    if ok and not seen.secret then
      seen.secret = true
      Trace("soft target with a secret guid")
    end
    return Hide()
  end
  if type(guid) ~= "string" then
    return Hide()
  end
  local unitType, _, _, _, _, id = strsplit("-", guid)
  if unitType ~= "GameObject" then
    return Hide()
  end
  local okName, name = pcall(UnitName, "softinteract")
  if not okName or IsSecret(name) or type(name) ~= "string" then
    name = nil
  end
  local kind = Mod.Classify(name)
  local plate = Plate("softinteract")
  local line = string.format("object %s '%s' recognised=%s plate=%s", tostring(id), name or "?", kind or "no",
    plate and "yes" or "no")
  if not seen[line] then
    seen[line] = true
    Trace(line)
  end
  if not (kind and plate and Professions()[kind]) then
    return Hide()
  end
  Show(plate, kind)
end

-------------------------------------------------------------------------------
-- Events
-------------------------------------------------------------------------------

local function OnEvent(_, event, arg1)
  if event == "PLAYER_SOFT_INTERACT_CHANGED" or event == "NAME_PLATE_UNIT_ADDED" then
    Update()
  elseif event == "NAME_PLATE_UNIT_REMOVED" then
    if shownPlate then
      local plate = Plate(arg1)
      if not plate or plate == shownPlate then
        Hide()
      end
    end
  elseif event == "PLAYER_REGEN_DISABLED" then
    Hide()
  elseif event == "PLAYER_REGEN_ENABLED" then
    if pending then
      Sync()
    end
    if Cfg().enabled then
      Update()
    else
      pcall(ev.UnregisterEvent, ev, "PLAYER_REGEN_ENABLED")
    end
  elseif event == "PLAYER_ENTERING_WORLD" then
    Hide()
    Schedule()
  elseif event == "CVAR_UPDATE" then
    if not IsSecret(arg1) and type(arg1) == "string" then
      local n = arg1:lower()
      if n == GLOW_CVAR:lower() or n:find("graphics", 1, true) or n:find("preset", 1, true) then
        Schedule()
      end
    end
  elseif event == "SKILL_LINES_CHANGED" or event == "SPELLS_CHANGED" then
    profs = nil
    Professions()
    Update()
  end
end

local function SetActive(on)
  if not ev then
    ev = CreateFrame("Frame")
    ev:SetScript("OnEvent", function(self, event, ...)
      Safe(event, OnEvent, self, event, ...)
    end)
  end
  for _, e in ipairs(EVENTS) do
    pcall(on and ev.RegisterEvent or ev.UnregisterEvent, ev, e)
  end
end

-------------------------------------------------------------------------------
-- Public API
-------------------------------------------------------------------------------

function Mod.Apply()
  if not started then
    return
  end
  Safe("apply", function()
    local db = rawget(_G, "WayfarerDB")
    if Cfg().enabled then
      SetActive(true)
      profs = nil
      Sync()
      Professions()
      Update()
    elseif ev or (type(db) == "table" and db.highlightRestore) then
      Hide()
      SetActive(false) -- the event frame stays: a restore may have to wait out a combat
      Sync()
    end
  end)
end

function Mod.Start()
  if started then
    return
  end
  started = true
  Mod.Apply()
end

function Mod.SetEnabled(on)
  Cfg().enabled = on and true or false
  Mod.Apply()
  if Wayfarer.Settings and Wayfarer.Settings.Refresh then
    pcall(Wayfarer.Settings.Refresh)
  end
end

function Mod.Status()
  local text = "enabled=" .. tostring(Cfg().enabled and true or false)
  if Cfg().enabled then
    local p, list = Professions(), {}
    if p.herb then
      list[#list + 1] = "herbalism"
    end
    if p.ore then
      list[#list + 1] = "mining"
    end
    text = text .. " professions=" .. (#list > 0 and table.concat(list, ",") or "none")
  end
  if pending then
    text = text .. " pending=after combat"
  end
  return text
end

--- For /wf selftest: "PASS" | "FAIL" | "SKIP" and a detail (English).
function Mod.SelfCheck()
  if not Cfg().enabled then
    return "SKIP", "off (/wf highlight on)"
  end
  if InCombat() then
    return "SKIP", "in combat"
  end
  local bad = {}
  for _, c in ipairs(CVARS) do
    local v = Read(c[1])
    if v == nil or not Same(c[2](v), v) then
      bad[#bad + 1] = c[1] .. "=" .. tostring(v)
    end
  end
  if #bad > 0 then
    return "FAIL", "game settings not in place: " .. table.concat(bad, ", ")
  end
  return "PASS", "game settings in place; " .. Mod.Status()
end

function Mod.Slash(rest)
  local cmd = (rest or ""):match("^%s*(%S*)"):lower()
  if cmd == "on" or cmd == "off" then
    Mod.SetEnabled(cmd == "on")
    local line = cmd == "on" and T("highlight: on") or T("highlight: off")
    Wayfarer.Print(pending and string.format(T("%s (applied after combat)"), line) or line)
  else
    Wayfarer.Print(T("usage: /wf highlight on/off"))
    Wayfarer.Print("highlight: " .. Mod.Status())
  end
end
