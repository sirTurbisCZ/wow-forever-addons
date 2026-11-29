--[[
  Wayfarer.ProcHUD — procs and time-based triggers of the player's own class (mage: meter + procs; every other class: proc icons).
  - Arcane Blast meter: pips + timer. In combat the player's own aura stacks may be secret, so the count is
    predicted from UNIT_SPELLCAST_SUCCEEDED and re-synced from the real aura whenever it is readable.
  - At max stacks: pulse + "dump" hint (Arcane Wrath / Arcane Missiles icons, optional action button glow).
  - Proc icons (Clearcasting, Missile Barrage, Presence of Mind) from a per-class whitelist; every spell id is
    verified at runtime and unknown ids are skipped.
  Proc icons are drawn by Wayfarer.ProcContainer (a Blizzard AuraContainer, works in combat) when it is available;
  ProcHUD's own icons are the fallback (and test mode). Procs are still read here for the dump hint and the glows.
  Own frames only, parented and anchored to UIParent. Blizzard frames are only read (action button geometry,
  out of combat), never anchored to or changed. The ticker runs only while the HUD is shown.
  /wf proc help|on|off|test|unlock|lock|reset|status
]]

Wayfarer = Wayfarer or {}
Wayfarer.Modules = Wayfarer.Modules or {}

local Mod = {}
Wayfarer.Modules.ProcHUD = Mod

local T = Wayfarer.Lang.T

-- Arcane Blast constants. NOT verified in the Forever client (taken from an earlier addon):
-- the real duration and refresh rule are learned from the aura whenever it is readable (saved in the profile).
local AB_MAX_STACKS = 4
local AB_WINDOW_DEFAULT = 18 -- seconds; an earlier addon used 18 s, SoD tooltips say 6 s. The aura duration wins once read.
local AB_REFRESH_ON_CAST_DEFAULT = false -- earlier addon: "window from first application, not refreshed"
local TICK = 0.1
local UNLOCK_MAX_SEC = 90 -- unlocked HUD locks itself again
local ABSENT_SEC = 3 -- aura missing this long (in combat) = stacks are gone
local TEST_MAX_SEC = 30 -- test mode switches itself off
local TEST_STEP = 1.2 -- seconds per fake stack in test mode
local ICON_SIZE, PIP_W, PIP_H, PIP_GAP = 28, 18, 10, 3
local LEARN_CAP = 40 -- saved proc aura ids learned out of combat (profile.procHUD.learnedIds)
local CONTAINER_MAX = 8 -- icons the container row is sized for

local COLOR_PIP_EMPTY = { 0.22, 0.22, 0.26 }
local COLOR_PIP_ON = { 0.45, 0.75, 1.00 }
local COLOR_PIP_MAX = { 1.00, 0.82, 0.20 }
local COLOR_PIP_INCOMING = { 0.45, 0.75, 1.00, 0.35 } -- the next stack while its cast is running

--[[
  Per-class whitelist. kind:
    "stacks" — stacking aura built by casts (meter); ids = cast spell ids (ranks), auras = aura ids
    "proc"   — aura shown as an icon while present; glow = key of a "dump" entry to highlight
    "dump"   — spender shown / highlighted at max stacks of the "stacks" entry (ids = ranks)
  Ids are the Forever ranks. Each id is checked with C_Spell.GetSpellInfo at runtime.
]]
local TRIGGERS = {
  MAGE = {
    {
      key = "arcaneBlast", kind = "stacks", name = "Arcane Blast", spellID = 400574,
      ids = { 30451, 1239700, 1239699, 1239697, 1239696, 400574 },
      auras = { 36032, 400573, 400586 },
      maxStacks = AB_MAX_STACKS, dump = { "arcaneWrath", "arcaneMissiles" },
    },
    {
      key = "arcaneMissiles", kind = "dump", name = "Arcane Missiles", spellID = 5143,
      ids = { 25345, 10212, 10211, 8417, 8416, 5145, 5144, 5143 },
    },
    -- Arcane Wrath (talent, 3.5 s cast, 6 s cooldown): the spender to use at max stacks on WoW Forever (id seen in game).
    { key = "arcaneWrath", kind = "dump", name = "Arcane Wrath", spellID = 1326079, ids = { 1326079 } },
    {
      -- the free-cast buff of the Arcane Concentration talent (Forever shows it as Clearcasting / Arcane Concentration)
      key = "clearcasting", kind = "proc", name = "Clearcasting", spellID = 12536, auras = { 12536 },
      names = { "Clearcasting", "Arcane Concentration", "Jasn\195\161 mysl", "Ark\195\161nn\195\173 koncentrace" },
    },
    {
      -- names: the aura is also found by name (ids differ between client builds; English and Czech client text)
      key = "missileBarrage", kind = "proc", name = "Missile Barrage", spellID = 400589, auras = { 400589 },
      names = { "Missile Barrage", "Palba st\197\153el" }, glow = "arcaneMissiles",
      -- in combat auras are secret, but the game lights up Arcane Missiles while the proc is up (readable)
      overlay = { 5143, 5144, 5145, 8416, 8417, 10211, 10212, 25345 },
    },
    {
      key = "presenceOfMind", kind = "proc", name = "Presence of Mind", spellID = 12043, auras = { 12043 },
      names = { "Duchap\197\153\195\173tomnost" },
    },
    -- #75: ids below come from a public source (ProcDoc, Forever build 1.60.1.70862) and are UNVERIFIED in game:
    -- check each with /wf proc auras while the buff is up. The Czech names are the fallback.
    -- Crits stack and cut the next Pyroblast cast time; the game lights up Pyroblast meanwhile.
    {
      key = "heatingUp", kind = "proc", name = "Heating Up", spellID = 400625, auras = { 400625 },
      names = { "Rozpalov\195\161n\195\173" }, overlay = { 11366, 12505, 12522, 12523, 12524, 12525, 12526, 18809 },
    },
    -- 2 charges, 15 s (400647 = rune/talent id)
    {
      key = "fingersOfFrost", kind = "proc", name = "Fingers of Frost", spellID = 400670, auras = { 400670, 400669, 400647 },
      names = { "Mraziv\195\169 prsty" },
    },
  },
  -- Presence-only proc icons (#34). Aura ids are UNVERIFIED (from memory); the name list (English + Czech client
  -- text) is the fallback, so a wrong id is harmless. Names confirmed on Forever (ForeverDB talents/coach data).
  SHAMAN = {
    {
      key = "elementalFocus", kind = "proc", name = "Clearcasting", spellID = 16246, auras = { 16246, 12536 },
      names = { "Elemental Focus", "Jasn\195\161 mysl", "\197\189iveln\195\169 soust\197\153ed\196\155n\195\173" },
    },
    {
      key = "flurry", kind = "proc", name = "Flurry", spellID = 16257, auras = { 16257, 16277, 16278, 16279, 16280 },
      names = { "P\197\153\195\173val" },
    },
    {
      key = "naturesSwiftness", kind = "proc", name = "Nature's Swiftness", spellID = 16188, auras = { 16188 },
      names = { "Rychlost p\197\153\195\173rody" },
    },
    -- #75 (unverified id): stacks to 5, each -20% Lightning Bolt cast time and mana
    {
      key = "maelstromWeapon", kind = "proc", name = "Maelstrom Weapon", spellID = 408505, auras = { 408505 },
      names = { "Zbra\197\136 v\195\173ru" },
    },
  },
  DRUID = {
    {
      key = "clearcasting", kind = "proc", name = "Clearcasting", spellID = 16870, auras = { 16870 },
      names = { "Omen of Clarity", "Jasn\195\161 mysl", "Znamen\195\173 jasnosti" },
    },
    {
      key = "naturesGrace", kind = "proc", name = "Nature's Grace", spellID = 16886, auras = { 16886 },
      names = { "Milost p\197\153\195\173rody" },
    },
    {
      key = "naturesSwiftness", kind = "proc", name = "Nature's Swiftness", spellID = 17116, auras = { 17116 },
      names = { "Rychlost p\197\153\195\173rody" },
    },
    -- #75 (unverified id): Wrath charges the next Starfires, up to 4
    {
      key = "eclipse", kind = "proc", name = "Eclipse", spellID = 408255, auras = { 408255 },
      names = { "Zatm\196\155n\195\173" },
    },
  },
  PRIEST = {
    {
      key = "innerFocus", kind = "proc", name = "Inner Focus", spellID = 14751, auras = { 14751 },
      names = { "Vnit\197\153n\195\173 soust\197\153ed\196\155n\195\173" },
    },
    {
      key = "spiritTap", kind = "proc", name = "Spirit Tap", spellID = 15271, auras = { 15271 },
      names = { "\196\140erp\195\161n\195\173 ducha" },
    },
    {
      key = "powerInfusion", kind = "proc", name = "Power Infusion", spellID = 10060, auras = { 10060 },
      names = { "P\197\153\195\173liv moci" },
    },
    -- #75 (unverified id): Searing Light, the next Holy Nova costs no mana
    {
      key = "holyPurpose", kind = "proc", name = "Holy Purpose", spellID = 1284536, auras = { 1284536 },
      names = { "Searing Light", "Pal\196\141iv\195\169 Sv\196\155tlo", "Svat\195\189 \195\186\196\141el" },
    },
  },
  WARLOCK = {
    {
      key = "shadowTrance", kind = "proc", name = "Shadow Trance", spellID = 17941, auras = { 17941 },
      overlay = { 686, 695, 705, 1088, 1106, 7641, 11659, 11660, 11661, 25307 }, -- Shadow Bolt lights up
      names = { "Nightfall", "St\195\173nov\195\189 trans" },
    },
    -- #75 (unverified id): 10 s window that empowers Soul Fire
    {
      key = "decimation", kind = "proc", name = "Decimation", spellID = 440873, auras = { 440873 },
      names = { "Decimace" },
    },
  },
  -- #75: classes without a table before. All ids below are UNVERIFIED (public source, see the note above).
  PALADIN = {
    -- next Holy Light is faster
    {
      key = "infusionOfLight", kind = "proc", name = "Infusion of Light", spellID = 437063, auras = { 437063 },
      names = { "P\197\153\195\173liv Sv\196\155tla" },
    },
    -- +block chance for 10 s after being hit (Classic id, medium confidence)
    {
      key = "redoubt", kind = "proc", name = "Redoubt", spellID = 20128, auras = { 20128 },
      names = { "Reduta" },
    },
    -- LOW confidence, left out: Vengeance (Classic ids 20050-20055, Czech name unknown):
    -- { key = "vengeance", kind = "proc", name = "Vengeance", spellID = 20053, auras = { 20050, 20052, 20053, 20054, 20055 }, names = { "Pomsta" } },
  },
  WARRIOR = {
    -- 30% chance after any damaging hit
    {
      key = "enrage", kind = "proc", name = "Enrage", spellID = 12880, auras = { 12880, 14201, 14202, 14203, 14204 },
      names = { "Rozzu\197\153en\195\173" },
    },
    -- +10% attack speed for 15 s (12967-12970 inferred)
    {
      key = "flurry", kind = "proc", name = "Flurry", spellID = 12966, auras = { 12966, 12967, 12968, 12969, 12970 },
      names = { "P\197\153\195\173val" },
    },
  },
  HUNTER = {
    -- +30% ranged haste for 12 s
    {
      key = "quickShots", kind = "proc", name = "Quick Shots", spellID = 6150, auras = { 6150 },
      names = { "Deadly Aspects", "Rychl\195\169 v\195\189st\197\153ely" },
    },
    -- the next shot after a kill hits harder, 20 s
    {
      key = "rapidKilling", kind = "proc", name = "Rapid Killing", spellID = 415407, auras = { 415407 },
      names = { "Rychl\195\169 zab\195\173jen\195\173" },
    },
  },
  ROGUE = {
    -- +crit on the next Sinister Strike / Backstab / ... for 20 s after a kill
    {
      key = "remorseless", kind = "proc", name = "Remorseless", spellID = 14143, auras = { 14143, 14149 },
      names = { "Remorseless Attacks", "Nel\195\173tostn\195\189", "Nel\195\173tostn\195\169 \195\186toky" },
    },
  },
  -- Left out on purpose (low confidence, no confirmed id or name): Wake of Fire (mage, 1312934, Czech "Br\195\161zda ohn\196\155")
  -- and Revelation (weapon enchant proc, all casters, 1248808 and 1323377..1323419, Czech "Zjeven\195\173").
}
Mod.TRIGGERS = TRIGGERS

local BAR_PREFIXES = {
  "ActionButton", "BonusActionButton", "MultiBarBottomLeftButton", "MultiBarBottomRightButton",
  "MultiBarRightButton", "MultiBarLeftButton",
}

local started = false
local active = false
local whyInactive = "not started"
local classFile
local eventFrame, root, meter, ticker
local procIcons, dumpIcons, glows = {}, {}, {}
local entries = {} -- verified entries of the player's class
local byKey = {}
local stacksEntry -- the verified "stacks" entry or nil
local castIds, castNames = {}, {} -- for the stacks entry
local buttonCache = {} -- { { cx, cy, size, ids = {[spellID]=true}, name = spellName } } (UIParent coords)
local buttonsDirty = true
local test = { on = false, start = 0 }
local ab = { stacks = 0, expires = 0, source = "none", auraExp = nil, auraStacks = nil, pendingCheck = nil }
local seenAuraInCombat = false
local debugOn = false
local dbg = { casts = 0, matched = 0, lastId = nil, lastName = nil, auraSeen = false, starts = 0, startMatched = 0,
  startUnreadable = 0, lastStartName = nil }
local unlockedAt
local lastTrace
local procCount = 0 -- proc entries of the player's class (VerifyTriggers)

local function Cfg()
  return Wayfarer.Config.GetProfile().procHUD
end

local function IsSecret(v)
  return issecretvalue and issecretvalue(v) or false
end

local function Num(v)
  if type(v) ~= "number" or IsSecret(v) then
    return nil
  end
  return v
end

local function Str(v)
  if type(v) ~= "string" or IsSecret(v) then
    return nil
  end
  return v
end

local function InCombat()
  if InCombatLockdown and InCombatLockdown() then
    return true
  end
  local ok, v = pcall(UnitAffectingCombat, "player")
  return ok and not IsSecret(v) and v and true or false
end

local function Now()
  return GetTime and GetTime() or 0
end

local function Report(context, err)
  if Wayfarer.RecordError then
    Wayfarer.RecordError("prochud:" .. tostring(context), err)
  end
end

local function Guard(context, fn, ...)
  local ok, err = pcall(fn, ...)
  if not ok then
    Report(context, err)
  end
end

--- The AuraContainer module (Modules/ProcContainer.lua); nil when it is not loaded.
local function PCm()
  return Wayfarer.ProcContainer
end

--- name, icon of a spell id, or nil when the client does not know it.
local function SpellInfo(id)
  local name, icon
  if C_Spell and C_Spell.GetSpellInfo then
    local ok, info = pcall(C_Spell.GetSpellInfo, id)
    if ok and type(info) == "table" then
      name, icon = Str(info.name), info.iconID or info.originalIconID
    end
  end
  if not name and GetSpellInfo then
    local ok, n, _, ic = pcall(GetSpellInfo, id)
    if ok then
      name, icon = Str(n), ic
    end
  end
  if name and not icon and C_Spell and C_Spell.GetSpellTexture then
    local ok, tex = pcall(C_Spell.GetSpellTexture, id)
    if ok then
      icon = tex
    end
  end
  if IsSecret(icon) then
    icon = nil
  end
  return name, icon
end

local NAME_RETRY = 1 -- seconds between aura-list scans while nothing was found by name

--[[
  One aura pass per Update, shared by every entry: the player's auras are read into two reusable maps
  (spell id -> data, name -> data), cleared and refilled in place. The pass is lazy: it only runs when an entry
  cannot be answered by GetPlayerAuraBySpellID (the by-name fallback, or no id API). While the last pass found
  nothing, a ticker update repeats it at most every NAME_RETRY seconds; an event-driven update (forceScan) always
  does, so a buff that appears while the HUD is hidden (no ticker) is still seen at once.
]]
local pass = { seq = 0, doneSeq = -1, help = false, harm = false, skipped = false, at = -100, hit = false,
  byId = {}, byName = {} }
local forceScan = false

local function ScanFilter(filter)
  local byId, byName = pass.byId, pass.byName
  for n = 1, 40 do
    local ok, data = pcall(C_UnitAuras.GetAuraDataByIndex, "player", n, filter)
    if not ok or type(data) ~= "table" then
      break
    end
    local id = Num(data.spellId)
    if id and byId[id] == nil then
      byId[id] = data
    end
    local nm = Str(data.name)
    if nm and byName[nm] == nil then
      byName[nm] = data
    end
  end
end

--- Make the maps of this Update ready; false when there is nothing to look in (no API, or the scan is rate-limited).
local function EnsurePass(harmful, mustScan)
  if not (C_UnitAuras and C_UnitAuras.GetAuraDataByIndex) then
    return false
  end
  if pass.doneSeq ~= pass.seq then
    pass.doneSeq = pass.seq
    pass.help, pass.harm, pass.skipped = false, false, false
    for k in pairs(pass.byId) do
      pass.byId[k] = nil
    end
    for k in pairs(pass.byName) do
      pass.byName[k] = nil
    end
    if not mustScan and not forceScan and not pass.hit and Now() - pass.at < NAME_RETRY then
      pass.skipped = true
    else
      pass.at, pass.hit = Now(), false
      ScanFilter("HELPFUL")
      pass.help = true
    end
  end
  if pass.skipped then
    return false
  end
  if harmful and not pass.harm then
    pass.harm = true
    ScanFilter("HARMFUL")
  end
  return true
end

-- Spells the game lights up (proc glow) while a proc is up: readable in combat although the auras are secret there.
local overlays = {}

local function OverlayUp(e)
  if not e.overlay then
    return false
  end
  for i = 1, #e.overlay do
    local id = e.overlay[i]
    if overlays[id] then
      return true
    end
    local f = C_SpellActivationOverlay and C_SpellActivationOverlay.IsSpellOverlayed
    if f then
      local ok, v = pcall(f, id)
      if ok and v == true then
        return true
      end
    end
  end
  return false
end

--- The client says the player's auras are secret right now (C_Secrets.ShouldAurasBeSecret, #78): reading them would only
--- throw, so the poll is skipped. False when the API does not exist or fails (then the reads are tried as before).
local function AuraPollBlocked()
  local f = C_Secrets and C_Secrets.ShouldAurasBeSecret
  if not f then
    return false
  end
  local ok, v = pcall(f)
  return ok and v == true
end

--- Aura data of the first present aura id (table, id) or nil. Presence is trusted; fields may be secret.
--- harmful: also look through the debuffs in the shared pass (only the stack aura needs that; procs are buffs).
local function ReadAura(ids, auraName, harmful)
  local names = type(auraName) == "table" and auraName or (auraName and { auraName }) or nil
  if not ids or AuraPollBlocked() then
    return nil
  end
  local api = C_UnitAuras and C_UnitAuras.GetPlayerAuraBySpellID
  for i = 1, #ids do
    local id = ids[i]
    if api then
      local ok, data = pcall(api, id)
      if ok and type(data) == "table" then
        return data, id
      end
    elseif EnsurePass(harmful, true) then
      local data = pass.byId[id]
      if data then
        pass.hit = true
        return data, id
      end
    end
  end
  if names and #names > 0 and EnsurePass(harmful) then
    -- ids differ between client builds: fall back to the aura name
    for k = 1, #names do
      local data = pass.byName[names[k]]
      if data then
        pass.hit = true
        return data, Num(data.spellId)
      end
    end
  end
  return nil
end

-- ---------------------------------------------------------------------------
-- Trigger verification
-- ---------------------------------------------------------------------------

local function UserIds()
  local cfg = Cfg()
  if type(cfg.userIds) ~= "table" then
    cfg.userIds = {}
  end
  return cfg.userIds
end

local function LearnedIds()
  local cfg = Cfg()
  if type(cfg.learnedIds) ~= "table" then
    cfg.learnedIds = {}
  end
  return cfg.learnedIds
end

local function ContainsId(list, id)
  for i = 1, #list do
    if list[i] == id then
      return true
    end
  end
  return false
end

--- One proc entry per buff the player ticked in Settings > Procs (any class, own icons when the container is off).
local function AddUserEntries(known)
  local ids = {}
  for id in pairs(UserIds()) do
    if type(id) == "number" and not known[id] then
      ids[#ids + 1] = id
    end
  end
  table.sort(ids)
  for _, id in ipairs(ids) do
    local saved = UserIds()[id]
    local n, ic = SpellInfo(id)
    local name = n or (type(saved) == "string" and saved) or ("Spell " .. id)
    local e = { key = "user" .. id, kind = "proc", name = name, ids = {}, auras = { id }, names = { name }, user = true,
      icon = ic or "Interface\\Icons\\INV_Misc_QuestionMark" }
    entries[#entries + 1] = e
    byKey[e.key] = e
  end
end

local function VerifyTriggers()
  entries, byKey, stacksEntry, castIds, castNames = {}, {}, nil, {}, {}
  procCount = 0
  local list = classFile and TRIGGERS[classFile] or {}
  local total = #list
  for i = 1, total do
    local t = list[i]
    local e = { key = t.key, kind = t.kind, name = t.name, ids = {}, auras = {}, maxStacks = t.maxStacks,
      dump = t.dump, glow = t.glow, names = {}, overlay = t.overlay }
    if t.kind == "proc" then
      e.names[1] = t.name
      for _, nm in ipairs(t.names or {}) do
        e.names[#e.names + 1] = nm
      end
    end
    for _, id in ipairs(t.ids or {}) do
      local n, ic = SpellInfo(id)
      if n then
        e.ids[#e.ids + 1] = id
        e.localName = e.localName or n
        e.icon = e.icon or ic
      end
    end
    for _, id in ipairs(t.auras or {}) do
      local n, ic = SpellInfo(id)
      if n then
        e.auras[#e.auras + 1] = id
        e.localName = e.localName or n
        e.icon = e.icon or ic
      end
    end
    if not e.icon and t.spellID then
      local _, ic = SpellInfo(t.spellID)
      e.icon = ic
    end
    if not e.icon and t.overlay then
      for _, id in ipairs(t.overlay) do
        local n, ic = SpellInfo(id)
        if n and ic then
          e.icon = ic -- the icon of the spell the proc makes glow is better than a question mark
          break
        end
      end
    end
    if (e.kind == "stacks" or e.kind == "proc") and #e.auras == 0 and t.auras then
      -- aura spells are often hidden from spell lookups; the cast ids decide, the aura is read by id or name
      for _, id in ipairs(t.auras) do
        e.auras[#e.auras + 1] = id
      end
    end
    if e.kind == "proc" and e.localName then
      e.names[#e.names + 1] = e.localName
    end
    local usable = (e.kind == "dump" and #e.ids > 0) or (e.kind == "proc" and (#e.auras > 0 or #e.names > 0 or e.overlay ~= nil))
      or (e.kind == "stacks" and #e.ids > 0 and #e.auras > 0)
    if usable then
      e.icon = e.icon or "Interface\\Icons\\INV_Misc_QuestionMark"
      entries[#entries + 1] = e
      byKey[e.key] = e
      if e.kind == "stacks" and not stacksEntry then
        stacksEntry = e
        for _, id in ipairs(e.ids) do
          castIds[id] = true
        end
        if e.localName then
          castNames[e.localName] = true
        end
      end
    end
  end
  local known = {}
  for _, e in ipairs(entries) do
    for _, id in ipairs(e.auras) do
      known[id] = true
    end
  end
  AddUserEntries(known)
  -- the container follows the aura ids of the proc entries plus the ids learned or ticked earlier (saved)
  local seed = {}
  for _, e in ipairs(entries) do
    if e.kind == "proc" then
      procCount = procCount + 1
      for _, id in ipairs(e.auras) do
        seed[id] = true
      end
    end
  end
  for _, id in ipairs(LearnedIds()) do
    seed[id] = true
  end
  local pcm = PCm()
  if pcm then
    pcm.SetIds(seed)
  end
  return #entries, total
end

--- Remember a proc aura id seen out of combat (readable): the container needs ids, it cannot match by name.
--- Returns "added", "known", "full" or "invalid"; the id is saved (bounded) and applied to the container.
local function RememberId(id)
  local pcm = PCm()
  id = Num(id)
  if not pcm or not id or id <= 0 then
    return "invalid"
  end
  if pcm.HasId(id) then
    return "known"
  end
  local cfg = Cfg()
  if type(cfg.learnedIds) ~= "table" then
    cfg.learnedIds = {}
  end
  local saved = cfg.learnedIds
  if #saved >= LEARN_CAP then
    return "full"
  end
  saved[#saved + 1] = id
  pcm.AddId(id)
  return "added"
end

-- ---------------------------------------------------------------------------
-- Arcane Blast state (prediction + re-sync)
-- ---------------------------------------------------------------------------

local function Window()
  return Num(Cfg().abWindow) or AB_WINDOW_DEFAULT
end

local function RefreshOnCast()
  local v = Cfg().abRefresh
  if v == nil then
    return AB_REFRESH_ON_CAST_DEFAULT
  end
  return v and true or false
end

local function MaxStacks()
  return (stacksEntry and stacksEntry.maxStacks) or AB_MAX_STACKS
end

-- The stack aura is applied when the cast finishes: while the next Arcane Blast is being cast its pip is shown dimmed.
-- incoming = time the cast started (cleared on success / stop / failure; a stuck value ends after INCOMING_MAX seconds).
local incoming
local incomingSid, incomingGuid -- identity of the cast that set incoming (nil when unreadable)
local INCOMING_MAX = 6

local function ClearAB()
  ab.stacks, ab.expires, ab.source, ab.auraExp, ab.auraStacks, ab.pendingCheck, ab.absentSince = 0, 0, "none", nil, nil, nil, nil
end

local function NoteCast()
  local now = Now()
  if ab.stacks <= 0 or now >= ab.expires then
    ab.stacks = 1
    ab.expires = now + Window()
  else
    ab.stacks = math.min(MaxStacks(), ab.stacks + 1)
    if RefreshOnCast() then
      ab.expires = now + Window()
    end
  end
  ab.source = "predict"
  ab.lastCast = now
  -- remember the last readable aura so the next readable sync can learn whether casts refresh the timer
  if ab.auraExp and ab.auraStacks and ab.auraStacks < MaxStacks() then
    ab.pendingCheck = { exp = ab.auraExp, stacks = ab.auraStacks, at = now }
  end
end

local function Trace(msg)
  if debugOn and msg ~= lastTrace then
    lastTrace = msg
    Wayfarer.Print("procs debug: " .. msg)
  end
end

local function SyncAB()
  if not stacksEntry then
    ClearAB()
    return
  end
  local now = Now()
  if ab.stacks > 0 and ab.expires > 0 and now >= ab.expires then
    ClearAB()
  end
  local data = ReadAura(stacksEntry.auras, stacksEntry.localName, true)
  if ab.stacks > 0 and (now - (ab.lastCast or 0)) < 1.5 and not data then
    return -- just cast: give the aura time to appear before trusting its absence
  end
  if data then
    -- the aura can linger in the list for a moment after it ran out: an expiry in the past means "gone",
    -- never "start a new window"
    local rawExp = Num(data.expirationTime)
    if rawExp and rawExp > 0 and rawExp <= now + 0.05 then
      data = nil
      if ab.stacks > 0 then
        ClearAB()
      end
    end
  end
  local combat = InCombat()
  Trace(string.format("sync aura=%s apps=%s dur=%s combat=%s predicted=%d",
    tostring(data ~= nil), tostring(data and Num(data.applications)), tostring(data and Num(data.duration)),
    tostring(combat), ab.stacks))
  if data then
    ab.absentSince = nil
    dbg.auraSeen = true
    if combat then
      seenAuraInCombat = true
    end
    local apps = Num(data.applications)
    local exp = Num(data.expirationTime)
    local dur = Num(data.duration)
    if exp and exp <= now + 0.05 then
      exp = nil -- stale or "no expiry" value: ignore it, keep the predicted window
    end
    if dur and dur > 0 then
      Cfg().abWindow = dur -- learned real window
    end
    if apps then
      local stacks = math.min(MaxStacks(), math.max(1, apps))
      local pc = ab.pendingCheck
      if pc and exp and stacks > pc.stacks then
        Cfg().abRefresh = exp > pc.exp + 0.25
        ab.pendingCheck = nil
      end
      ab.stacks = stacks
      if exp and exp > 0 then
        ab.expires = exp
      elseif ab.expires <= now then
        ab.expires = now + Window()
      end
      ab.auraExp, ab.auraStacks = exp, stacks
      ab.source = "aura"
    else
      -- present but secret: keep the prediction, at least one stack
      if ab.stacks <= 0 then
        ab.stacks = 1
        ab.expires = now + Window()
      end
      if exp and exp > 0 then
        ab.expires = exp
      end
      ab.source = "predict"
    end
    return
  end
  -- no aura: gone for sure out of combat, or in combat once lookups proved to work in this fight
  -- A missing aura never clears the meter: on this client the aura read is unreliable (also out of combat, e.g.
  -- right after the target died) while the buff is still there. The stacks end with the 18 s window instead
  -- (counted from the first cast, see above); whenever the aura is readable the real values win.
end

-- ---------------------------------------------------------------------------
-- Action button overlay (own frames on UIParent at the button's screen position)
-- ---------------------------------------------------------------------------

local function ScanButtons()
  if InCombatLockdown and InCombatLockdown() then
    buttonsDirty = true
    return
  end
  buttonsDirty = false
  buttonCache = {}
  if not (UIParent and GetActionInfo) then
    return
  end
  local us = Num(UIParent:GetEffectiveScale())
  if not us or us <= 0 then
    return
  end
  for p = 1, #BAR_PREFIXES do
    for i = 1, 12 do
      local btn = _G[BAR_PREFIXES[p] .. i]
      if btn then
        pcall(function()
          if not btn:IsVisible() then
            return
          end
          local action = Num(btn.action)
          if not action then
            return
          end
          local kind, id = GetActionInfo(action)
          id = Num(id)
          if kind ~= "spell" or not id then
            return
          end
          local cx, cy = btn:GetCenter()
          local w, bs = Num(btn:GetWidth()), Num(btn:GetEffectiveScale())
          cx, cy = Num(cx), Num(cy)
          if not (cx and cy and w and bs) then
            return
          end
          local name = SpellInfo(id)
          buttonCache[#buttonCache + 1] = { cx = cx * bs / us, cy = cy * bs / us, size = w * bs / us, id = id, name = name }
        end)
      end
    end
  end
end

local function GlowFrame(i)
  local g = glows[i]
  if g then
    return g
  end
  g = CreateFrame("Frame", nil, UIParent)
  g:SetFrameStrata("HIGH")
  g:EnableMouse(false)
  g.tex = g:CreateTexture(nil, "OVERLAY")
  g.tex:SetPoint("TOPLEFT", -8, 8)
  g.tex:SetPoint("BOTTOMRIGHT", 8, -8)
  g.tex:SetTexture("Interface\\Buttons\\UI-ActionButton-Border")
  g.tex:SetBlendMode("ADD")
  g:Hide()
  glows[i] = g
  return g
end

--- Rebuild the button cache now when it is stale, glow is on and we are not in lockdown.
local function MaybeScan()
  if buttonsDirty and active and Cfg().actionGlow then
    ScanButtons()
  end
end

local function HideGlows()
  for i = 1, #glows do
    glows[i]:Hide()
  end
end

--- Glow every cached button whose spell belongs to one of the given entries.
local function ShowGlows(list)
  local n = 0
  if buttonsDirty then
    ScanButtons()
  end
  for _, b in ipairs(buttonCache) do
    for _, e in ipairs(list) do
      local hit = (b.name and b.name == e.localName)
      if not hit then
        for _, id in ipairs(e.ids) do
          if id == b.id then
            hit = true
          end
        end
      end
      if hit then
        n = n + 1
        local g = GlowFrame(n)
        g:ClearAllPoints()
        g:SetPoint("CENTER", UIParent, "BOTTOMLEFT", b.cx, b.cy)
        g:SetSize(b.size, b.size)
        local c = e.glowColor or COLOR_PIP_MAX
        g.tex:SetVertexColor(c[1], c[2], c[3], 1)
        g:Show()
        break
      end
    end
  end
  for i = n + 1, #glows do
    glows[i]:Hide()
  end
end

-- ---------------------------------------------------------------------------
-- HUD frames
-- ---------------------------------------------------------------------------

local function SavePosition()
  if not root then
    return
  end
  local cx, cy = root:GetCenter()
  local ux, uy = UIParent:GetCenter()
  local rs, us = Num(root:GetEffectiveScale()), Num(UIParent:GetEffectiveScale())
  cx, cy, ux, uy = Num(cx), Num(cy), Num(ux), Num(uy)
  if not (cx and cy and ux and uy and rs and us and us > 0) then
    return
  end
  local cfg = Cfg()
  cfg.x = math.floor((cx * rs - ux * us) / us + 0.5)
  cfg.y = math.floor((cy * rs - uy * us) / us + 0.5)
end

local function Place()
  if not root then
    return
  end
  local cfg = Cfg()
  local scale = math.max(50, math.min(200, tonumber(cfg.scale) or 100)) / 100
  root:SetScale(scale)
  root:ClearAllPoints()
  root:SetPoint("CENTER", UIParent, "CENTER", (tonumber(cfg.x) or 0) / scale, (tonumber(cfg.y) or 0) / scale)
end

local function MakeIcon(parent, size)
  local f = CreateFrame("Frame", nil, parent)
  f:SetSize(size, size)
  f:EnableMouse(false)
  f.bg = f:CreateTexture(nil, "BACKGROUND")
  f.bg:SetAllPoints()
  f.bg:SetColorTexture(0, 0, 0, 0.8)
  f.icon = f:CreateTexture(nil, "ARTWORK")
  f.icon:SetPoint("TOPLEFT", 1, -1)
  f.icon:SetPoint("BOTTOMRIGHT", -1, 1)
  f.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
  local ok, cd = pcall(CreateFrame, "Cooldown", nil, f, "CooldownFrameTemplate")
  if ok and cd then
    cd:SetAllPoints(f.icon)
    pcall(cd.SetDrawEdge, cd, false)
    pcall(cd.SetHideCountdownNumbers, cd, true)
    f.cd = cd
  end
  f.count = f:CreateFontString(nil, "OVERLAY", "NumberFontNormalSmall")
  f.count:SetPoint("BOTTOMRIGHT", -1, 1)
  f:Hide()
  return f
end

local function BuildHUD()
  if root then
    return root
  end
  root = CreateFrame("Frame", "WayfarerProcHUD", UIParent)
  root:SetSize(PIP_W * AB_MAX_STACKS + PIP_GAP * 3 + 40, PIP_H + 8)
  root:SetFrameStrata("MEDIUM")
  root:SetClampedToScreen(true)
  root:SetMovable(true)
  root:EnableMouse(false)
  root:RegisterForDrag("LeftButton")
  root:SetScript("OnDragStart", function(self)
    Guard("drag", function()
      if not Cfg().locked then
        self:StartMoving()
      end
    end)
  end)
  root:SetScript("OnDragStop", function(self)
    Guard("drag", function()
      self:StopMovingOrSizing()
      SavePosition()
      Place()
    end)
  end)
  root.bg = root:CreateTexture(nil, "BACKGROUND")
  root.bg:SetAllPoints()
  root.bg:SetColorTexture(0.1, 0.4, 0.9, 0.25)
  root.label = root:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  root.label:SetPoint("BOTTOM", root, "TOP", 0, 2)
  root.label:SetText("")

  meter = CreateFrame("Frame", nil, root)
  meter:SetPoint("TOPLEFT", 0, 0)
  meter:SetSize(PIP_W * AB_MAX_STACKS + PIP_GAP * (AB_MAX_STACKS - 1) + 40, PIP_H + 8)
  meter.bg = meter:CreateTexture(nil, "BACKGROUND")
  meter.bg:SetAllPoints()
  meter.bg:SetColorTexture(0, 0, 0, 0.55)
  meter.pips = {}
  for i = 1, AB_MAX_STACKS do
    local pip = meter:CreateTexture(nil, "ARTWORK")
    pip:SetSize(PIP_W, PIP_H)
    pip:SetPoint("LEFT", meter, "LEFT", 4 + (i - 1) * (PIP_W + PIP_GAP), 0)
    pip:SetColorTexture(COLOR_PIP_EMPTY[1], COLOR_PIP_EMPTY[2], COLOR_PIP_EMPTY[3], 1)
    meter.pips[i] = pip
  end
  meter.timer = meter:CreateFontString(nil, "OVERLAY", "NumberFontNormalSmall")
  meter.timer:SetPoint("RIGHT", meter, "RIGHT", -4, 0)
  meter.glow = meter:CreateTexture(nil, "OVERLAY")
  meter.glow:SetPoint("TOPLEFT", -4, 4)
  meter.glow:SetPoint("BOTTOMRIGHT", 4, -4)
  meter.glow:SetColorTexture(COLOR_PIP_MAX[1], COLOR_PIP_MAX[2], COLOR_PIP_MAX[3], 0.35)
  meter.glow:SetBlendMode("ADD")
  meter.glow:Hide()
  if meter.glow.CreateAnimationGroup then
    local ok = pcall(function()
      local ag = meter.glow:CreateAnimationGroup()
      ag:SetLooping("BOUNCE")
      local a = ag:CreateAnimation("Alpha")
      a:SetFromAlpha(1)
      a:SetToAlpha(0.25)
      a:SetDuration(0.45)
      meter.pulse = ag
    end)
    if not ok then
      meter.pulse = nil
    end
  end
  meter.dumpLabel = meter:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
  meter.dumpLabel:SetPoint("LEFT", meter, "RIGHT", 6 + 2 * 24, 0)
  meter.dumpLabel:SetTextColor(COLOR_PIP_MAX[1], COLOR_PIP_MAX[2], COLOR_PIP_MAX[3])
  meter.dumpLabel:SetText(T("dump"))
  meter.dumpLabel:Hide()
  for i = 1, 2 do
    local d = MakeIcon(meter, 22)
    d:SetPoint("LEFT", meter, "RIGHT", 4 + (i - 1) * 24, 0)
    dumpIcons[i] = d
  end
  root:Hide()
  Place()
  return root
end

local function SetPip(i, c)
  meter.pips[i]:SetColorTexture(c[1], c[2], c[3], c[4] or 1)
end

--- Is the dump spell worth showing right now? Wrath: off cooldown (secret = assume ready). Missiles: only with a
--- Missile Barrage proc up (the proc icon itself is shown separately).
local function DumpUsable(e, procs)
  if e.key == "arcaneMissiles" then
    for _, p in ipairs(procs or {}) do
      if p.e.key == "missileBarrage" then
        return true
      end
    end
    return false
  end
  local id = e.ids[1]
  if id and C_Spell and C_Spell.GetSpellCooldown then
    local ok, cd = pcall(C_Spell.GetSpellCooldown, id)
    if ok and type(cd) == "table" then
      local dur, start = Num(cd.duration), Num(cd.startTime)
      if dur and start and dur > 1.6 and start + dur > Now() then
        return false
      end
    end
  end
  return true
end

local function RenderMeter(stacks, remain, show, procs, upcoming)
  if not show then
    meter:Hide()
    return false
  end
  local maxS = MaxStacks()
  for i = 1, AB_MAX_STACKS do
    if i > maxS then
      meter.pips[i]:Hide()
    else
      meter.pips[i]:Show()
      if i <= stacks then
        SetPip(i, stacks >= maxS and COLOR_PIP_MAX or COLOR_PIP_ON)
      elseif upcoming and i == stacks + 1 then
        SetPip(i, COLOR_PIP_INCOMING)
      else
        SetPip(i, COLOR_PIP_EMPTY)
      end
    end
  end
  meter.timer:SetText(remain and remain > 0 and string.format("%.1f", remain) or "")
  local maxed = stacks >= maxS
  meter.glow:SetShown(maxed)
  if meter.pulse then
    if maxed and not meter.pulse:IsPlaying() then
      meter.pulse:Play()
    elseif not maxed and meter.pulse:IsPlaying() then
      meter.pulse:Stop()
    end
  end
  local cfg = Cfg()
  local n = 0
  local dumps = {}
  if maxed and cfg.dumpHint ~= false and stacksEntry and stacksEntry.dump then
    for _, k in ipairs(stacksEntry.dump) do
      local e = byKey[k]
      if e and n < #dumpIcons and DumpUsable(e, procs) then
        n = n + 1
        dumpIcons[n].icon:SetTexture(e.icon)
        dumpIcons[n]:Show()
        dumps[#dumps + 1] = e
      end
    end
  end
  for i = n + 1, #dumpIcons do
    dumpIcons[i]:Hide()
  end
  meter.dumpLabel:SetShown(n > 0)
  meter:Show()
  return true, dumps
end

local function ProcIcon(i)
  if not procIcons[i] then
    procIcons[i] = MakeIcon(root, ICON_SIZE)
  end
  return procIcons[i]
end

--- Show the given proc list ({ e = entry, data = aura data or nil }) below the meter.
local function RenderProcs(list, below)
  local y = below and -(PIP_H + 8 + 4) or 0
  for i = 1, #list do
    local f = ProcIcon(i)
    local e, data = list[i].e, list[i].data
    f:ClearAllPoints()
    f:SetPoint("TOPLEFT", root, "TOPLEFT", (i - 1) * (ICON_SIZE + 4), y)
    local tex = e.icon
    if (not tex or tex == "Interface\\Icons\\INV_Misc_QuestionMark") and data then
      local ic = data.icon
      if ic and not IsSecret(ic) then
        tex = ic
      end
    end
    f.icon:SetTexture(tex)
    local apps = data and Num(data.applications)
    f.count:SetText(apps and apps > 1 and tostring(apps) or "")
    if f.cd then
      local exp, dur = data and Num(data.expirationTime), data and Num(data.duration)
      if exp and dur and dur > 0 and exp > 0 then
        pcall(f.cd.SetCooldown, f.cd, exp - dur, dur)
      else
        pcall(f.cd.Clear, f.cd)
      end
    end
    f:Show()
  end
  for i = #list + 1, #procIcons do
    procIcons[i]:Hide()
  end
  return #list
end

-- ---------------------------------------------------------------------------
-- Update loop
-- ---------------------------------------------------------------------------

local Update, RefreshSettings -- forward

local function StopTicker()
  if ticker then
    ticker:Cancel()
    ticker = nil
  end
end

local function StartTicker()
  if ticker or not (C_Timer and C_Timer.NewTicker) then
    return
  end
  ticker = C_Timer.NewTicker(TICK, function()
    Guard("tick", Update)
  end)
end

local function StopPulse()
  if meter and meter.pulse and meter.pulse:IsPlaying() then
    meter.pulse:Stop()
  end
end

local function HideAll()
  StopTicker()
  HideGlows()
  local pcm = PCm()
  if pcm then
    pcm.Hide() -- our own container: hiding it is allowed in combat
  end
  if root then
    StopPulse()
    root:Hide()
  end
end

--- Root size while the container row is in use: fixed (meter slot + one icon row), so the position never jumps.
local function containerSize()
  local w = math.max(stacksEntry and (meter:GetWidth() or 0) or 0, math.min(procCount, CONTAINER_MAX) * (ICON_SIZE + 4))
  local h = (stacksEntry and (PIP_H + 8 + 4) or 0) + ICON_SIZE
  return w, h
end

Update = function()
  local cfg = Cfg()
  pass.seq = pass.seq + 1
  if not active then
    HideAll()
    return
  end
  BuildHUD()
  if cfg.locked == false and unlockedAt and Now() - unlockedAt > UNLOCK_MAX_SEC then
    cfg.locked = true
    Wayfarer.Print(T("procs: HUD locked again"))
    RefreshSettings()
  end
  local unlocked = cfg.locked == false
  local stacks, remain = 0, nil
  local procs = {}
  local pcm = PCm()
  if test.on and Now() - test.start > TEST_MAX_SEC then
    test.on = false
    Wayfarer.Print(T("procs: test mode ended"))
    RefreshSettings()
  end
  if test.on then
    local nProcEntries = 0
    for _, e in ipairs(entries) do
      if e.kind == "proc" then
        nProcEntries = nProcEntries + 1
      end
    end
    local cycle = math.max(MaxStacks(), nProcEntries) + 1
    local step = math.floor((Now() - test.start) / TEST_STEP) % cycle
    stacks = math.min(step, MaxStacks())
    remain = Window() - ((Now() - test.start) % (TEST_STEP * cycle))
    local n = 0
    for _, e in ipairs(entries) do
      if e.kind == "proc" then
        n = n + 1
        if step >= n then -- icons light up one by one with the fake stacks
          procs[#procs + 1] = { e = e }
        end
      end
    end
  else
    SyncAB()
    stacks = ab.stacks
    remain = ab.expires > 0 and (ab.expires - Now()) or nil
    if cfg.procs ~= false then
      for _, e in ipairs(entries) do
        if e.kind == "proc" then
          local data = ReadAura(e.auras, e.names)
          if data then
            procs[#procs + 1] = { e = e, data = data }
            local sid = Num(data.spellId)
            if sid and pcm and not pcm.HasId(sid) and not InCombat() then
              RememberId(sid) -- readable out of combat: the container follows this id from now on
            end
          elseif OverlayUp(e) then
            procs[#procs + 1] = { e = e } -- no aura data (secret in combat): the proc glow tells it is up
          end
        end
      end
    end
  end
  if incoming and Now() - incoming > INCOMING_MAX then
    incoming = nil
  end
  local upcoming = incoming and cfg.upcoming ~= false and not test.on and stacks < MaxStacks()
  local meterOn = cfg.meter ~= false and stacksEntry ~= nil and (stacks > 0 or upcoming or test.on or unlocked)
  local shown, dumps = RenderMeter(stacks, remain, meterOn, procs, upcoming)
  -- The container draws the proc icons when it is there (built out of combat only); then our own icons stay hidden.
  local useContainer = false
  if pcm and procCount > 0 and cfg.container ~= false and cfg.procs ~= false and not test.on then
    if not pcm.IsBuilt() and not pcm.Failed() and not InCombat() then
      Guard("container build", pcm.Build, root, { size = ICON_SIZE, x = 0, y = stacksEntry and -(PIP_H + 8 + 4) or 0 })
    end
    useContainer = pcm.IsActive()
  end
  if pcm then
    pcm.SetShown(useContainer)
  end
  local nProcs = RenderProcs((cfg.procs ~= false and not useContainer) and procs or {}, shown)
  -- glow targets: dump spenders at max stacks + spenders named by present procs
  local glowList = {}
  if cfg.actionGlow and not test.on then
    for _, e in ipairs(dumps or {}) do
      glowList[#glowList + 1] = e
    end
    for _, p in ipairs(procs) do
      local g = p.e.glow and byKey[p.e.glow]
      if g then
        glowList[#glowList + 1] = g
      end
    end
  end
  if #glowList > 0 then
    ShowGlows(glowList)
  else
    HideGlows()
  end
  local any = shown or nProcs > 0 or unlocked or test.on
  root.bg:SetShown(unlocked)
  root.label:SetShown(unlocked)
  root:EnableMouse(unlocked)
  if any then
    local w, h
    if useContainer then
      w, h = containerSize()
    else
      w = math.max(shown and (meter:GetWidth() or 0) or 0, nProcs * (ICON_SIZE + 4))
      h = (shown and (PIP_H + 8) or 0) + (nProcs > 0 and (ICON_SIZE + (shown and 4 or 0)) or 0)
    end
    root:SetSize(math.max(w, 40), math.max(h, PIP_H + 8))
    root:Show()
    StartTicker()
  elseif useContainer then
    -- Nothing of ours to draw, but the container row lives in the root: keep it shown, no ticker needed.
    StopTicker()
    StopPulse()
    local w, h = containerSize()
    root:SetSize(math.max(w, 40), math.max(h, PIP_H + 8))
    root:Show()
  else
    HideAll()
  end
end

local function SafeUpdate()
  forceScan = true -- event-driven: always look at the real auras (the ticker is rate-limited instead)
  Guard("update", Update)
  forceScan = false
end

-- ---------------------------------------------------------------------------
-- Events
-- ---------------------------------------------------------------------------

local EVENTS = {
  "UNIT_SPELLCAST_SUCCEEDED", "UNIT_SPELLCAST_START", "UNIT_SPELLCAST_STOP", "UNIT_SPELLCAST_FAILED",
  "UNIT_SPELLCAST_INTERRUPTED", "UNIT_AURA", "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED",
  "PLAYER_ENTERING_WORLD", "ACTIONBAR_SLOT_CHANGED", "ACTIONBAR_PAGE_CHANGED", "UPDATE_BONUS_ACTIONBAR",
  "SPELLS_CHANGED", "SPELL_ACTIVATION_OVERLAY_GLOW_SHOW", "SPELL_ACTIVATION_OVERLAY_GLOW_HIDE",
}

local function IsStacksCast(spellID)
  spellID = Num(spellID)
  if not spellID then
    return false
  end
  if castIds[spellID] then
    return true
  end
  local name = SpellInfo(spellID)
  return name and castNames[name] or false
end

local function OnEvent(_, event, a1, a2, a3)
  if event == "UNIT_SPELLCAST_SUCCEEDED" then
    if a1 ~= "player" then
      return
    end
    -- (unit, castGUID, spellID); legacy clients: (unit, spellName, rank)
    local sid = Num(a3) or Num(a2)
    dbg.casts = dbg.casts + 1
    dbg.lastId = sid
    dbg.lastName = sid and SpellInfo(sid) or nil
    if stacksEntry and IsStacksCast(sid) then
      dbg.matched = dbg.matched + 1
    end
    if debugOn then
      Wayfarer.Print(string.format("procs debug: cast id=%s name=%s match=%s", tostring(sid), tostring(sid and SpellInfo(sid)), tostring(IsStacksCast(sid))))
    end
    if stacksEntry and IsStacksCast(sid) then
      incoming = nil
      NoteCast()
      SafeUpdate()
    elseif stacksEntry and incoming and not sid then
      -- The spell id is secret (combat) but the START of an Arcane Blast was matched: count the stack here.
      -- Assumes the successful cast is the one that started (an instant spell succeeding mid-cast with a secret
      -- id would be miscounted; the next readable aura sync corrects it).
      incoming = nil
      NoteCast()
      SafeUpdate()
    end
  elseif event == "UNIT_SPELLCAST_START" then
    if a1 ~= "player" or not stacksEntry then
      return
    end
    dbg.starts = dbg.starts + 1
    local sid = Num(a3) or Num(a2)
    local match = sid and IsStacksCast(sid) or false
    if not sid and UnitCastingInfo then
      -- the spell id of the event is unreadable (secret in combat): ask the cast itself (name or spell id)
      local ok, name, _, _, _, _, _, _, _, castSpell = pcall(UnitCastingInfo, "player")
      if ok then
        local nm = Str(name)
        dbg.lastStartName = nm
        if nm and castNames[nm] then
          match = true
        elseif Num(castSpell) then
          match = IsStacksCast(Num(castSpell))
        end
        if not nm and not Num(castSpell) then
          dbg.startUnreadable = dbg.startUnreadable + 1
        end
      end
    end
    if match then
      dbg.startMatched = dbg.startMatched + 1
      incoming = Now()
      incomingSid, incomingGuid = sid, Str(a2)
      SafeUpdate()
    end
  elseif event == "UNIT_SPELLCAST_STOP" or event == "UNIT_SPELLCAST_FAILED" or event == "UNIT_SPELLCAST_INTERRUPTED" then
    -- STOP also arrives right after a successful cast (the stack was already counted) and for every other spell
    -- of the player: only the stop of the cast that set incoming clears it.
    if a1 == "player" and incoming then
      local guid, sid = Str(a2), Num(a3) or Num(a2)
      local same
      if guid and incomingGuid then
        same = guid == incomingGuid
      elseif sid and incomingSid then
        same = sid == incomingSid
      elseif UnitCastingInfo then
        -- unreadable: keep it unless nothing is being cast any more
        local ok, name = pcall(UnitCastingInfo, "player")
        same = ok and name == nil
      else
        same = true
      end
      if same then
        incoming = nil
        SafeUpdate()
      end
    end
  elseif event == "SPELL_ACTIVATION_OVERLAY_GLOW_SHOW" or event == "SPELL_ACTIVATION_OVERLAY_GLOW_HIDE" then
    local id = Num(a1)
    dbg.overlayRaw = (dbg.overlayRaw or 0) + 1 -- every glow event, also when the spell id is unreadable (secret)
    if debugOn then
      Wayfarer.Print(string.format("procs debug: %s spell=%s", event == "SPELL_ACTIVATION_OVERLAY_GLOW_SHOW" and "glow ON" or "glow OFF",
        id and (tostring(id) .. " " .. tostring(SpellInfo(id))) or "unreadable (secret)"))
    end
    if id then
      overlays[id] = event == "SPELL_ACTIVATION_OVERLAY_GLOW_SHOW" or nil
      dbg.overlayEvents = (dbg.overlayEvents or 0) + 1
      SafeUpdate()
    end
  elseif event == "UNIT_AURA" then
    if a1 == "player" and not ticker then -- the 0.1 s ticker already refreshes while the HUD is shown
      SafeUpdate()
    end
  elseif event == "PLAYER_REGEN_DISABLED" then
    seenAuraInCombat = false
    MaybeScan()
    if test.on then
      test.on = false
      Wayfarer.Print(T("procs: test mode off (combat)"))
    end
    SafeUpdate()
  elseif event == "PLAYER_REGEN_ENABLED" then
    seenAuraInCombat = false
    local pcm = PCm()
    if pcm then
      pcm.Flush() -- ids added during combat
    end
    MaybeScan()
    SafeUpdate() -- also builds the container when it is not built yet
  elseif event == "SPELLS_CHANGED" then
    Mod.Apply()
  elseif event == "ACTIONBAR_SLOT_CHANGED" or event == "ACTIONBAR_PAGE_CHANGED" or event == "UPDATE_BONUS_ACTIONBAR" then
    buttonsDirty = true
    MaybeScan()
  else
    buttonsDirty = true
    MaybeScan()
    SafeUpdate()
    local pcm = PCm()
    if event == "PLAYER_ENTERING_WORLD" and pcm then
      pcm.Refresh()
    end
  end
end

local function SetEvents(on)
  if not eventFrame then
    return
  end
  if on then
    for _, e in ipairs(EVENTS) do
      if e:find("^UNIT_SPELLCAST_") or e == "UNIT_AURA" then
        if not (eventFrame.RegisterUnitEvent and pcall(eventFrame.RegisterUnitEvent, eventFrame, e, "player")) then
          pcall(eventFrame.RegisterEvent, eventFrame, e)
        end
      else
        pcall(eventFrame.RegisterEvent, eventFrame, e)
      end
    end
  else
    pcall(eventFrame.UnregisterAllEvents, eventFrame)
  end
  -- Always listen: an inactive module ("none of N spells known" while spell data loads) must re-check.
  pcall(eventFrame.RegisterEvent, eventFrame, "SPELLS_CHANGED")
end

-- ---------------------------------------------------------------------------
-- Module API
-- ---------------------------------------------------------------------------

local function ResolveClass()
  local ok, _, f = pcall(UnitClass, "player")
  if ok and Str(f) then
    classFile = f
  end
  return classFile
end

--- Apply the current settings: (de)activate, register events, place and redraw.
function Mod.Apply()
  if not started then
    return
  end
  ResolveClass()
  local cfg = Cfg()
  local n, total = VerifyTriggers()
  if not cfg.enabled then
    active, whyInactive = false, "disabled"
  elseif not classFile then
    active, whyInactive = false, "class unknown"
  elseif (not TRIGGERS[classFile] or #TRIGGERS[classFile] == 0) and n == 0 then
    active, whyInactive = false, "no triggers for " .. classFile
  elseif n == 0 then
    active, whyInactive = false, string.format("none of %d %s spells known to this client", total, classFile)
  else
    active, whyInactive = true, nil
  end
  if not active then
    test.on = false
    ClearAB()
  end
  SetEvents(active)
  if root then
    Place()
  end
  if active then
    buttonsDirty = true
    MaybeScan()
  end
  SafeUpdate()
end

function Mod.Start()
  if started then
    return
  end
  started = true
  Cfg().locked = true -- always start locked: the empty bar is only for placing the HUD
  eventFrame = CreateFrame("Frame")
  eventFrame:SetScript("OnEvent", function(self, event, ...)
    local ok, err = pcall(OnEvent, self, event, ...)
    if not ok then
      Report(event, err)
    end
  end)
  Mod.Apply()
end

Wayfarer.Lang.OnChange(function()
  if meter and meter.dumpLabel then
    meter.dumpLabel:SetText(T("dump"))
  end
end)

function Mod.SetTest(on)
  if on and not active then
    Wayfarer.Print(string.format(T("procs: test mode unavailable — %s"), tostring(whyInactive)))
    test.on = false
    return false, true
  end
  if on and InCombat() then
    Wayfarer.Print(T("procs: test mode only out of combat"))
    return false, true
  end
  test.on = on and true or false
  test.start = Now()
  SafeUpdate()
  return test.on
end

function Mod.HasIncoming()
  return incoming ~= nil
end

function Mod.IsTesting()
  return test.on
end

function Mod.SetLocked(locked)
  Cfg().locked = locked and true or false
  unlockedAt = (not locked) and Now() or nil
  SafeUpdate()
end

function Mod.ResetPosition()
  local d = Wayfarer.Config.ProfileDefaults().procHUD
  local cfg = Cfg()
  cfg.x, cfg.y, cfg.scale = d.x, d.y, d.scale
  Place()
  SafeUpdate()
end

function Mod.Status()
  local cfg = Cfg()
  if not active then
    return string.format("off (%s)", tostring(whyInactive))
  end
  local learned = Num(cfg.abWindow)
  local refresh = cfg.abRefresh
  local pcm = PCm()
  return (string.format(
    "on class=%s triggers=%d meter=%s stacks=%d (%s) window=%.1fs (%s) refresh=%s locked=%s test=%s scale=%d%% | casts seen %d, matched %d, last id=%s name=%s, aura ever read=%s | casts starting %d, matched %d, unreadable %d, last name=%s | glow events %d",
    tostring(classFile), #entries, stacksEntry and (cfg.meter ~= false and "on" or "off") or "n/a", ab.stacks,
    ab.source, Window(), learned and "learned" or "default", refresh == nil and "default-" .. tostring(AB_REFRESH_ON_CAST_DEFAULT) or tostring(refresh),
    tostring(cfg.locked ~= false), tostring(test.on), tonumber(cfg.scale) or 100,
    dbg.casts, dbg.matched, tostring(dbg.lastId), tostring(dbg.lastName), tostring(dbg.auraSeen),
    dbg.starts, dbg.startMatched, dbg.startUnreadable, tostring(dbg.lastStartName), dbg.overlayEvents or 0))
    .. (pcm and (" | " .. pcm.Status() .. (cfg.container == false and " (off)" or "")) or "")
end

-- ---------------------------------------------------------------------------
-- Buffs the player can tick as procs (Settings > Procs, /wf proc add)
-- ---------------------------------------------------------------------------

--- The player's auras cannot be read right now (combat, or the client says they are secret).
local function AurasSecret()
  if InCombat() then
    return true
  end
  local f = C_Secrets and C_Secrets.ShouldAurasBeSecret
  if f then
    local ok, v = pcall(f)
    return ok and v == true
  end
  return false
end

--- The player's current buffs as { { id, name, icon } }, read out of combat only. nil, why when they cannot be read
--- ("combat" while the auras are secret, "unavailable" when the client has no aura list).
function Mod.ListBuffs()
  if AurasSecret() then
    return nil, "combat"
  end
  local fn = C_UnitAuras and C_UnitAuras.GetAuraDataByIndex
  if not fn then
    return nil, "unavailable"
  end
  local list, seen = {}, {}
  for n = 1, 40 do
    local ok, data = pcall(fn, "player", n, "HELPFUL")
    if not ok then
      if n == 1 then
        return nil, "combat"
      end
      break
    end
    if type(data) ~= "table" then
      break
    end
    local id = Num(data.spellId)
    if id and not seen[id] then
      seen[id] = true
      local nm, ic = SpellInfo(id)
      local icon = data.icon
      if IsSecret(icon) or not icon then
        icon = ic
      end
      list[#list + 1] = { id = id, name = Str(data.name) or nm or string.format(T("Spell %d"), id), icon = icon }
    end
  end
  return list
end

--- "builtin" (a trigger of the player's class, or learned automatically: always on), "user" (ticked by the player) or nil.
function Mod.IdState(id)
  if UserIds()[id] then
    return "user"
  end
  ResolveClass()
  for _, t in ipairs(classFile and TRIGGERS[classFile] or {}) do
    if t.kind == "proc" and ContainsId(t.auras or {}, id) then
      return "builtin"
    end
  end
  return ContainsId(LearnedIds(), id) and "builtin" or nil
end

--- The ids the player ticked, sorted: { { id, name = saved name or nil } }.
function Mod.UserList()
  local out = {}
  for id, v in pairs(UserIds()) do
    if type(id) == "number" then
      out[#out + 1] = { id = id, name = type(v) == "string" and v or nil }
    end
  end
  table.sort(out, function(a, b)
    return a.id < b.id
  end)
  return out
end

--- Tick (on) or untick one buff as a proc. Saved in learnedIds (what the container follows) and userIds (what the player
--- may remove again); applied to the container filters (deferred to the end of combat) and to the proc entries.
--- Returns "added", "removed", "known" (already followed), "full", "invalid" or "missing" (nothing to remove).
function Mod.SetUserId(id, on, name)
  id = Num(id)
  if not id or id <= 0 or id ~= math.floor(id) or not PCm() then
    return "invalid"
  end
  local users, saved = UserIds(), LearnedIds()
  if on then
    if Mod.IdState(id) or PCm().HasId(id) then
      return "known"
    end
    if #saved >= LEARN_CAP then
      return "full"
    end
    saved[#saved + 1] = id
    users[id] = Str(name) or true
  else
    if not users[id] then
      return "missing"
    end
    users[id] = nil
    for i = #saved, 1, -1 do
      if saved[i] == id then
        table.remove(saved, i)
      end
    end
  end
  Mod.Apply()
  return on and "added" or "removed"
end

RefreshSettings = function()
  if Wayfarer.Settings and Wayfarer.Settings.Refresh then
    Wayfarer.Settings.Refresh()
  end
end

local AURA_FILTERS = { "HELPFUL", "HARMFUL" } -- /wf proc auras (was an undefined global)

local function HelpLines()
  return {
    T("/wf proc on/off — procs and timers module"),
    T("/wf proc test — fake 0-4 stacks to place the HUD (again to stop)"),
    T("/wf proc unlock/lock — drag the HUD / fix it"),
    T("/wf proc reset — default position and scale"),
    T("/wf proc status — what is running and why"),
    T("/wf proc debug — print id and name of each cast (to find the right spell ids)"),
    T("/wf proc auras — list your current auras with ids"),
    T("/wf proc diag — run in combat with a proc up: shows what the client lets the addon read"),
    T("/wf proc add <spellId> — let the combat proc icons (container) follow one more aura id"),
    T("/wf proc ids — the aura ids the container follows"),
    T("/wf proc container on/off/refresh — container proc icons (works in combat) or own icons only"),
  }
end

function Mod.Slash(rest)
  rest = (rest or ""):match("^%s*(.-)%s*$") or ""
  local cfg = Cfg()
  local P = Wayfarer.Print
  local addId = rest:match("^add%s+(%d+)$")
  local cmode = rest:match("^container%s*(%a*)$")
  if rest == "" or rest == "help" then
    for _, l in ipairs(HelpLines()) do
      P(l)
    end
  elseif rest == "on" or rest == "off" then
    cfg.enabled = rest == "on"
    Mod.Apply()
    P((cfg.enabled and T("procs: on") or T("procs: off"))
      .. (active and "" or (cfg.enabled and (" — " .. tostring(whyInactive)) or "")))
  elseif rest == "test" then
    local on, refused = Mod.SetTest(not test.on)
    if on then
      P(T("procs: test mode on (/wf proc test to stop)"))
    elseif active and not refused then
      P(T("procs: test mode off"))
    end
  elseif rest == "unlock" or rest == "lock" then
    Mod.SetLocked(rest == "lock")
    P(rest == "lock" and T("procs: HUD locked") or T("procs: HUD unlocked — drag it, then /wf proc lock"))
  elseif rest == "reset" then
    Mod.ResetPosition()
    P(T("procs: position reset"))
  elseif rest == "status" then
    P("procs: " .. Mod.Status())
  elseif rest == "debug" then
    debugOn = not debugOn
    P("procs: debug " .. (debugOn and "on — every cast of yours prints id and name (/wf proc debug to stop)" or "off"))
  elseif rest == "diag" then
    -- Run this IN COMBAT with the proc up: what the client lets the addon read right now.
    local function flagv(fn)
      local f = C_Secrets and C_Secrets[fn]
      if not f then
        return "n/a"
      end
      local ok, v = pcall(f)
      return ok and tostring(v) or "error"
    end
    P(string.format("diag: combat=%s ShouldAurasBeSecret=%s ShouldCooldownsBeSecret=%s",
      tostring(InCombat()), flagv("ShouldAurasBeSecret"), flagv("ShouldCooldownsBeSecret")))
    P(string.format("diag: GetPlayerAuraBySpellID=%s GetAuraDataByIndex=%s IsSpellOverlayed=%s glow events readable=%d (all=%d)",
      tostring(C_UnitAuras and C_UnitAuras.GetPlayerAuraBySpellID ~= nil), tostring(C_UnitAuras and C_UnitAuras.GetAuraDataByIndex ~= nil),
      tostring(C_SpellActivationOverlay and C_SpellActivationOverlay.IsSpellOverlayed ~= nil), dbg.overlayEvents or 0, dbg.overlayRaw or 0))
    local pcm = PCm()
    if pcm then
      P("diag: " .. pcm.Status() .. (cfg.container == false and " (switched off)" or ""))
      local list, parts = pcm.GetIds(), {}
      for _, id in ipairs(list) do
        parts[#parts + 1] = tostring(id)
        if #parts == 14 or id == list[#list] then
          P("diag: container ids " .. table.concat(parts, ","))
          parts = {}
        end
      end
      for _, l in ipairs(pcm.Details()) do
        P("diag: " .. l)
      end
    end
    for _, e in ipairs(entries) do
      if e.kind == "proc" then
        local byId, byIdErr = "-", ""
        for _, id in ipairs(e.auras) do
          local ok, d = pcall(C_UnitAuras.GetPlayerAuraBySpellID, id)
          byId = ok and (type(d) == "table" and "table" or tostring(d)) or "error"
          if not ok then
            byIdErr = tostring(d):sub(1, 60)
          end
          if ok and type(d) == "table" then
            break
          end
        end
        local data = ReadAura(e.auras, e.names)
        P(string.format("diag: %s aura-by-id=%s%s found=%s glow=%s", e.key, byId, byIdErr ~= "" and (" (" .. byIdErr .. ")") or "",
          tostring(data ~= nil), tostring(OverlayUp(e))))
      end
    end
    -- Blizzard's Cooldown Manager (tracked buffs) shows procs in combat: can the addon see its icons?
    local V = rawget(_G, "BuffIconCooldownViewer")
    P(string.format("diag: C_CooldownViewer=%s BuffIconCooldownViewer=%s", tostring(C_CooldownViewer ~= nil), tostring(V ~= nil)))
    if V then
      local frames = {}
      local okF, list = pcall(function()
        if V.GetItemFrames then
          return V:GetItemFrames()
        end
        return { V:GetChildren() }
      end)
      if okF and type(list) == "table" then
        frames = list
      end
      local shown, lines = 0, 0
      for _, f in ipairs(frames) do
        local okS, vis = pcall(function()
          return f:IsShown()
        end)
        if okS and vis then
          shown = shown + 1
          if lines < 6 then
            lines = lines + 1
            local okI, sid = pcall(function()
              if f.GetSpellID then
                return f:GetSpellID()
              end
              return f.cooldownInfo and f.cooldownInfo.spellID
            end)
            P(string.format("diag: viewer icon shown spell=%s", okI and (Num(sid) and tostring(Num(sid)) or "unreadable") or "error"))
          end
        end
      end
      P(string.format("diag: viewer frames=%d shown=%d (turn the Cooldown Manager on in the game options and track the buff)", #frames, shown))
    end
    local listed, secretN = 0, 0
    local ok0, d0 = pcall(C_UnitAuras.GetAuraDataByIndex, "player", 1, "HELPFUL")
    P("diag: GetAuraDataByIndex(player,1,HELPFUL) -> " .. (ok0 and (type(d0) == "table" and ("table id=" .. tostring(Num(d0.spellId)) .. " name=" .. tostring(Str(d0.name))) or tostring(d0)) or ("ERROR " .. tostring(d0):sub(1, 80))))
  elseif addId then
    local r = Mod.SetUserId(tonumber(addId), true, (SpellInfo(tonumber(addId))))
    local pcm = PCm()
    local msgs = {
      added = InCombat() and T("added (applied to the container after combat)") or T("added (applied to the container)"),
      known = T("already followed"),
      full = string.format(T("list full (%d saved ids)"), LEARN_CAP),
      invalid = T("not usable (container module missing or bad id)"),
    }
    P(string.format(T("procs: aura id %s %s"), addId, msgs[r] or r))
    if pcm and r == "added" then
      P("procs: " .. pcm.Status())
    end
  elseif rest == "ids" then
    local pcm = PCm()
    local list = pcm and pcm.GetIds() or {}
    local parts = {}
    for _, id in ipairs(list) do
      parts[#parts + 1] = tostring(id) .. "=" .. tostring(SpellInfo(id) or "?")
    end
    P(string.format(T("procs: container ids (%d): %s"), #list, #parts > 0 and table.concat(parts, ", ") or T("none")))
  elseif cmode then
    local pcm = PCm()
    if not pcm then
      P(T("procs: container module missing"))
    elseif cmode == "on" or cmode == "off" then
      cfg.container = cmode == "on"
      if cmode == "on" then
        pcm.Reset() -- a failed build is tried again out of combat
      end
      SafeUpdate()
      P(string.format(T("procs: container %s — %s"), cmode, pcm.Status()))
    elseif cmode == "refresh" then
      P(string.format(T("procs: container refresh %s — %s"), pcm.Refresh() and T("done") or T("not possible"), pcm.Status()))
    else
      P("procs: " .. pcm.Status() .. (cfg.container == false and " (switched off)" or ""))
    end
  elseif rest == "auras" then
    local n = 0
    for _, filter in ipairs(AURA_FILTERS) do
      for i = 1, 40 do
        local ok, d = pcall(C_UnitAuras.GetAuraDataByIndex, "player", i, filter)
        if not ok or type(d) ~= "table" then
          break
        end
        n = n + 1
        P(string.format("aura %s id=%s name=%s stacks=%s", filter, tostring(Num(d.spellId)), tostring(Str(d.name)), tostring(Num(d.applications))))
      end
    end
    P(string.format("procs: %d auras listed; stacks entry: %s", n, stacksEntry and (stacksEntry.localName or "?") or "none"))
  else
    P(T("usage: /wf proc on/off/test/unlock/lock/reset/status/diag/add <id>/ids/container"))
  end
  RefreshSettings()
end

--- Settings section (Settings.lua calls this once with H = helpers); returns the content height.
function Mod.BuildSettings(sec, H)
  local y = 0
  H.Heading(sec, T("Procs and timers"), y)
  y = y - 30
  H.Check(sec, T("Enable procs and timers"), y, function()
    return H.Profile().procHUD.enabled
  end, function(on)
    H.Profile().procHUD.enabled = on
    Mod.Apply()
    RefreshSettings()
  end, T("Switch the whole procs and timers module on or off."))
  y = y - 28
  H.Check(sec, T("Arcane Blast stack meter (mage only)"), y, function()
    return H.Profile().procHUD.meter ~= false
  end, function(on)
    H.Profile().procHUD.meter = on
    SafeUpdate()
  end, T("Show the Arcane Blast stack meter (pips and timer) while you have stacks."))
  y = y - 28
  H.Check(sec, T("Show the next stack dimmed while the cast runs"), y, function()
    return H.Profile().procHUD.upcoming ~= false
  end, function(on)
    H.Profile().procHUD.upcoming = on
    SafeUpdate()
  end, T("Show the next Arcane Blast stack dimmed while its cast is still running."))
  y = y - 28
  H.Check(sec, T("Proc icons (Clearcasting, Missile Barrage, Flurry, ...)"), y, function()
    return H.Profile().procHUD.procs ~= false
  end, function(on)
    H.Profile().procHUD.procs = on
    SafeUpdate()
  end, T("Show an icon for each proc buff of your class (and the buffs you tick below) while it is on you."))
  y = y - 28
  H.Check(sec, T("Dump hint at max stacks (Arcane Wrath, Missiles)"), y, function()
    return H.Profile().procHUD.dumpHint ~= false
  end, function(on)
    H.Profile().procHUD.dumpHint = on
    SafeUpdate()
  end, T("At 4 stacks, show the spells to spend them on (Arcane Wrath, Arcane Missiles)."))
  y = y - 28
  H.Check(sec, T("Glow on action bar buttons (own overlay)"), y, function()
    return H.Profile().procHUD.actionGlow and true or false
  end, function(on)
    H.Profile().procHUD.actionGlow = on
    buttonsDirty = true
    MaybeScan()
    SafeUpdate()
  end, T("Draw an extra glow over the matching action bar buttons; the buttons themselves are not changed."))
  y = y - 46
  H.Slider(sec, T("Scale %"), y, 50, 200, function()
    return tonumber(H.Profile().procHUD.scale) or 100
  end, function(v)
    H.Profile().procHUD.scale = v
    Place()
    SafeUpdate()
  end, T("Size of the whole procs HUD in percent, from 50 to 200."))
  y = y - 40
  H.Check(sec, T("Unlock position (drag the HUD)"), y, function()
    return not H.Profile().procHUD.locked
  end, function(on)
    Mod.SetLocked(not on)
  end, T("Unlock the HUD so you can drag it to a new place; it locks itself again after 90 seconds."))
  y = y - 28
  H.Check(sec, T("Test mode (fake 0-4 stacks, out of combat)"), y, function()
    return test.on
  end, function(on)
    Mod.SetTest(on)
    RefreshSettings()
  end, T("Show fake stacks and proc icons out of combat to place the HUD; it ends by itself after 30 seconds."))
  y = y - 32
  local btn = CreateFrame("Button", nil, sec, "UIPanelButtonTemplate")
  btn:SetSize(140, 22)
  btn:SetPoint("TOPLEFT", 18, y)
  H.Bind(function(s)
    btn:SetText(s)
  end, T("Reset position"))
  H.Tip(btn, T("Put the procs HUD back to its default position and scale."))
  btn:SetScript("OnClick", function()
    Guard("settings reset", function()
      Mod.ResetPosition()
      RefreshSettings()
    end)
  end)
  y = y - 32
  local status = H.Note(sec, "", y)
  H.Register(function()
    status:SetText(string.format(T("Status: %s"), Mod.Status()))
  end)
  y = y - 30
  H.Note(sec, T("Only your own class is tracked. Mage: stack meter, dump hint and proc icons. Every other class: proc icons only (for example Clearcasting, Flurry, Enrage, Quick Shots, Shadow Trance), shown while the buff is up. Some spell ids are not confirmed in game yet: if an icon is missing, run /wf proc auras while the buff is up. Any other buff can be added in the list below, for every class. In combat the stack count is predicted from your casts and corrected from the real aura whenever the game lets addons read it. Chat: /wf proc help."), y)
  y = y - 124
  local list = Wayfarer.ProcList
  if list and list.Build then
    y = list.Build(sec, H, y)
  end
  return -y + 40
end
