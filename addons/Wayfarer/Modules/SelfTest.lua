--[[
  Wayfarer.SelfTest (#84) — /wf selftest: checks the pieces inside the running game and prints one PASS / FAIL / SKIP
  line each plus a summary. A diagnostic command: its output stays English. Out of combat it sets and clears one
  override binding of its own (a key nobody uses); it changes nothing else and never touches the fishing binding.
  Counts ADDON_ACTION_BLOCKED / FORBIDDEN events naming Wayfarer since login (one event frame, nothing per frame).
]]

Wayfarer = Wayfarer or {}
Wayfarer.Modules = Wayfarer.Modules or {}

local Mod = {}
Wayfarer.Modules.SelfTest = Mod

local COLOR = { PASS = "|cff33ff33", FAIL = "|cffff4444", SKIP = "|cff999999" }
local PROBE_KEY = "CTRL-ALT-SHIFT-F23"
local PROBE_ACTION = "INTERACTTARGET"
local blocked, lastBlocked = 0, nil
local probeOwner

local function InCombat()
  return InCombatLockdown and InCombatLockdown() and true or false
end

local function Plain(v)
  if type(v) ~= "string" or (issecretvalue and issecretvalue(v)) then
    return nil
  end
  return v
end

local evFrame = CreateFrame("Frame")
for _, e in ipairs({ "ADDON_ACTION_BLOCKED", "ADDON_ACTION_FORBIDDEN" }) do
  pcall(evFrame.RegisterEvent, evFrame, e)
end
evFrame:SetScript("OnEvent", function(_, _, addon, func)
  local ok, mine = pcall(function()
    return addon == "Wayfarer"
  end)
  if ok and mine then
    blocked = blocked + 1
    lastBlocked = Plain(func) or "?"
  end
end)

--- Spell name for an id through C_Spell.GetSpellInfo or GetSpellInfo; nil when unknown, false when neither API exists.
local function SpellName(id)
  local have = false
  if C_Spell and C_Spell.GetSpellInfo then
    have = true
    local ok, info = pcall(C_Spell.GetSpellInfo, id)
    if ok and type(info) == "table" and Plain(info.name) then
      return info.name, true
    end
  end
  if GetSpellInfo then
    have = true
    local ok, n = pcall(GetSpellInfo, id)
    if ok and Plain(n) then
      return n, true
    end
  end
  return nil, have
end

local function NameMatches(t, name)
  if name == t.name then
    return true
  end
  for _, n in ipairs(t.names or {}) do
    if n == name then
      return true
    end
  end
  return false
end

--- Runs every check: returns { { status, name, detail } } and the counts { PASS = n, FAIL = n, SKIP = n }.
function Mod.Run()
  local out = {}
  local function Add(status, name, detail)
    out[#out + 1] = { status, name, detail or "" }
  end
  local function Try(name, fn)
    local ok, err = pcall(fn)
    if not ok then
      Add("FAIL", name, "error: " .. tostring(err))
    end
  end
  local combat = InCombat()
  local M = Wayfarer.Modules

  Try("proc ids", function()
    local H = M.ProcHUD
    local triggers = H and H.TRIGGERS
    if type(triggers) ~= "table" then
      Add("SKIP", "proc ids", "ProcHUD not loaded")
      return
    end
    local _, have = SpellName(1)
    if not have then
      Add("SKIP", "proc ids", "neither C_Spell.GetSpellInfo nor GetSpellInfo exists")
      return
    end
    local classes = {}
    for class in pairs(triggers) do
      classes[#classes + 1] = class
    end
    table.sort(classes)
    for _, class in ipairs(classes) do
      local total, bad = 0, {}
      for _, t in ipairs(triggers[class]) do
        if t.spellID then
          total = total + 1
          local name = SpellName(t.spellID)
          if not name then
            bad[#bad + 1] = string.format("%s %d does not resolve", tostring(t.key), t.spellID)
          elseif not NameMatches(t, name) then
            bad[#bad + 1] = string.format("%s %d is '%s', not '%s'", tostring(t.key), t.spellID, name, tostring(t.name))
          end
        end
      end
      if #bad == 0 then
        Add("PASS", "proc ids " .. class, string.format("%d ids resolve and the names match", total))
      else
        Add("FAIL", "proc ids " .. class, string.format("%d of %d: %s", #bad, total, table.concat(bad, "; ")))
      end
    end
  end)

  Try("AuraContainer", function()
    local PC = Wayfarer.ProcContainer
    if not (PC and PC.Available) then
      Add("SKIP", "AuraContainer", "ProcContainer not loaded")
    elseif combat and not PC.IsBuilt() then
      Add("SKIP", "AuraContainer", "not probed yet, run it out of combat")
    elseif PC.Available() then
      Add("PASS", "AuraContainer", "CreateFrame('AuraContainer') works (" .. tostring(PC.Status and PC.Status() or "ok") .. ")")
    else
      Add("FAIL", "AuraContainer", tostring(PC.Status and PC.Status() or "no AuraContainer"))
    end
  end)

  Try("override binding", function()
    if not (SetOverrideBinding and ClearOverrideBindings and GetBindingAction) then
      Add("SKIP", "override binding", "binding API missing")
      return
    end
    if combat then
      Add("SKIP", "override binding", "in combat")
      return
    end
    probeOwner = probeOwner or CreateFrame("Frame", "WayfarerSelfTestOwner", UIParent)
    SetOverrideBinding(probeOwner, true, PROBE_KEY, PROBE_ACTION)
    local set = GetBindingAction(PROBE_KEY, true)
    ClearOverrideBindings(probeOwner)
    local after = GetBindingAction(PROBE_KEY, true)
    if set == PROBE_ACTION and after ~= PROBE_ACTION then
      Add("PASS", "override binding", PROBE_KEY .. " set and cleared")
    else
      Add("FAIL", "override binding", string.format("after set: %s, after clear: %s", tostring(set), tostring(after)))
    end
  end)

  Try("SKTools conflict", function()
    local F = M.EasyFish
    if not (F and F.SKToolsActive) then
      Add("SKIP", "SKTools conflict", "EasyFish not loaded")
      return
    end
    local cfg = Wayfarer.Config.GetProfile().easyFish
    if not F.SKToolsActive() then
      Add("PASS", "SKTools conflict", "no other one-key fishing addon active")
    elseif cfg and cfg.enabled and cfg.key then
      Add("FAIL", "SKTools conflict", "SKTools Easy Fishing is active and Wayfarer fishing has a key: use only one on the same key")
    else
      Add("PASS", "SKTools conflict", "SKTools Easy Fishing is active, Wayfarer fishing has no key: no overlap")
    end
  end)

  Try("highlight", function()
    local H = M.Highlight
    if not H then
      Add("SKIP", "highlight", "Highlight not loaded")
      return
    end
    local status, detail = H.SelfCheck()
    Add(status, "highlight", detail)
  end)

  Add(blocked == 0 and "PASS" or "FAIL", "blocked actions",
    blocked == 0 and "0 ADDON_ACTION_BLOCKED / FORBIDDEN naming Wayfarer since login"
      or string.format("%d since login, last: %s", blocked, tostring(lastBlocked)))

  local sum = { PASS = 0, FAIL = 0, SKIP = 0 }
  for _, r in ipairs(out) do
    sum[r[1]] = (sum[r[1]] or 0) + 1
  end
  return out, sum
end

function Mod.Print()
  local P = Wayfarer.Print
  local out, sum = Mod.Run()
  P("selftest v" .. tostring(Wayfarer.Config.VERSION) .. ":")
  for _, r in ipairs(out) do
    P(string.format("  %s%s|r %s \226\128\148 %s", COLOR[r[1]] or "", r[1], r[2], r[3]))
  end
  P(string.format("selftest: %s%d PASS|r, %s%d FAIL|r, %s%d SKIP|r", COLOR.PASS, sum.PASS, COLOR.FAIL, sum.FAIL, COLOR.SKIP, sum.SKIP))
  return out, sum
end

--- /wf selftest
function Mod.Slash()
  Mod.Print()
end
