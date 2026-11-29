--[[
  Wayfarer.ProcDiag — diagnostics of the procs module, split out of ProcHUD.lua (that file was running out of
  top-level locals): /wf proc diag, /wf proc auras, the /wf proc help lines and the Cooldown Manager probe
  (/wf probe cdm, #90). Everything here is read-only: it never changes a frame, a setting or a saved value and
  never calls a protected function. Output is English on purpose (it is pasted into issues).
  ProcHUD hands over its internals through ProcHUD.DiagApi.
]]

Wayfarer = Wayfarer or {}
Wayfarer.Modules = Wayfarer.Modules or {}

local D = {}
Wayfarer.ProcDiag = D
Wayfarer.Modules.ProcDiag = D

local T = Wayfarer.Lang.T

local AURA_FILTERS = { "HELPFUL", "HARMFUL" } -- /wf proc auras (was an undefined global)

local function X()
  local hud = Wayfarer.Modules.ProcHUD
  return hud and hud.DiagApi
end

function D.HelpLines()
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

--- /wf proc diag. Run this IN COMBAT with the proc up: what the client lets the addon read right now.
function D.Diag(P)
  local x = X()
  local cfg, dbg, entries, Num, Str = x.Cfg(), x.Dbg(), x.Entries(), x.Num, x.Str
  local function flagv(fn)
    local f = C_Secrets and C_Secrets[fn]
    if not f then
      return "n/a"
    end
    local ok, v = pcall(f)
    return ok and tostring(v) or "error"
  end
  P(string.format("diag: combat=%s ShouldAurasBeSecret=%s ShouldCooldownsBeSecret=%s",
    tostring(x.InCombat()), flagv("ShouldAurasBeSecret"), flagv("ShouldCooldownsBeSecret")))
  P(string.format("diag: GetPlayerAuraBySpellID=%s GetAuraDataByIndex=%s IsSpellOverlayed=%s glow events readable=%d (all=%d)",
    tostring(C_UnitAuras and C_UnitAuras.GetPlayerAuraBySpellID ~= nil), tostring(C_UnitAuras and C_UnitAuras.GetAuraDataByIndex ~= nil),
    tostring(C_SpellActivationOverlay and C_SpellActivationOverlay.IsSpellOverlayed ~= nil), dbg.overlayEvents or 0, dbg.overlayRaw or 0))
  local pcm = x.PCm()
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
      local data = x.ReadAura(e.auras, e.names)
      P(string.format("diag: %s aura-by-id=%s%s found=%s glow=%s", e.key, byId, byIdErr ~= "" and (" (" .. byIdErr .. ")") or "",
        tostring(data ~= nil), tostring(x.OverlayUp(e))))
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
  local ok0, d0 = pcall(C_UnitAuras.GetAuraDataByIndex, "player", 1, "HELPFUL")
  P("diag: GetAuraDataByIndex(player,1,HELPFUL) -> " .. (ok0 and (type(d0) == "table" and ("table id=" .. tostring(Num(d0.spellId)) .. " name=" .. tostring(Str(d0.name))) or tostring(d0)) or ("ERROR " .. tostring(d0):sub(1, 80))))
end

--- /wf proc auras: the player's buffs and debuffs with ids.
function D.Auras(P)
  local x = X()
  local Num, Str = x.Num, x.Str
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
  local se = x.StacksEntry()
  P(string.format("procs: %d auras listed; stacks entry: %s", n, se and (se.localName or "?") or "none"))
end

-- ---------------------------------------------------------------------------
-- /wf probe cdm — what the client lets the addon see of the Cooldown Manager (#90)
-- ---------------------------------------------------------------------------

local VIEWERS = { "BuffIconCooldownViewer", "BuffBarCooldownViewer", "EssentialCooldownViewer", "UtilityCooldownViewer" }
-- Enum.CooldownViewerCategory (warcraft.wiki.gg); the numbers are only used when the enum is missing
local CATEGORIES = { { "Essential", 0 }, { "Utility", 1 }, { "TrackedBuff", 2 }, { "TrackedBar", 3 } }
local MAX_ITEMS = 6 -- item frames described per viewer
local MAX_INFOS = 3 -- cooldown ids per category whose info is read
local STATUSBAR_CANDIDATES = { "GameTooltipStatusBar", "PlayerFrameHealthBar", "TargetFrameHealthBar", "CastingBarFrame", "MainMenuExpBar" }
local COOLDOWN_CANDIDATES = { "ActionButton1Cooldown", "MultiBarBottomLeftButton1Cooldown", "ActionButton2Cooldown" }

local function Secret(v)
  return issecretvalue and issecretvalue(v) or false
end

local function Describe(v)
  local t = type(v)
  if t == "table" then
    return "table n=" .. #v
  elseif t == "number" or t == "boolean" then
    return tostring(v)
  elseif t == "string" then
    return '"' .. v:sub(1, 30) .. '"'
  end
  return t
end

local function Pack(...)
  return { n = select("#", ...), ... }
end

--- Status of a pcall result: "ok" (readable), "secret", "nil" or "error: msg"; second value describes an ok result.
local function Judge(r)
  if not r[1] then
    return "error: " .. tostring(r[2]):sub(1, 90)
  end
  for i = 2, r.n do
    if Secret(r[i]) then
      return "secret"
    end
  end
  if r[2] == nil then
    return "nil"
  end
  return "ok", Describe(r[2])
end

local function Field(tbl, key)
  if type(tbl) == "table" then
    return tbl[key]
  end
end

local function Line(out, name, status, detail)
  out[#out + 1] = string.format("%s %s = %s%s", status == "ok" and "PASS" or "INFO", name, status,
    detail and (" (" .. detail .. ")") or "")
end

--- pcall fn(...), add one line, return status, first result.
local function Call(out, name, fn, ...)
  if type(fn) ~= "function" then
    Line(out, name, "nil", "not present")
    return "nil"
  end
  local r = Pack(pcall(fn, ...))
  local status, detail = Judge(r)
  Line(out, name, status, detail)
  return status, r[2]
end

--- Call obj:method(...) (the method is looked up under pcall as well).
local function Method(out, name, obj, method, ...)
  local okF, fn = pcall(function()
    return obj[method]
  end)
  if not okF or type(fn) ~= "function" then
    Line(out, name, "nil", "method not present")
    return "nil"
  end
  return Call(out, name, fn, obj, ...)
end

--- Only existence (never called): PASS when the value is there.
local function Exists(out, name, v, note)
  if v == nil then
    Line(out, name, "nil", "not present")
  else
    Line(out, name, "ok", (type(v) == "function" and "function" or type(v)) .. (note and (", " .. note) or ""))
  end
end

--- Short status of a pcall(fn) for the composite viewer-item lines, e.g. "ok(true)", "secret", "nil".
local function Short(fn)
  local r = Pack(pcall(fn))
  local status, detail = Judge(r)
  return status .. (detail and ("(" .. detail .. ")") or ""), status, r[2]
end

local function FirstGlobal(names)
  for _, n in ipairs(names) do
    local v = rawget(_G, n)
    if v ~= nil then
      return v, n
    end
  end
end

local function Categories()
  local list = {}
  local enum = Field(rawget(_G, "Enum"), "CooldownViewerCategory")
  for _, c in ipairs(CATEGORIES) do
    list[#list + 1] = { c[1], Field(enum, c[1]) or c[2] }
  end
  return list
end

local function ProbeViewers(out)
  local anyItem
  for _, vname in ipairs(VIEWERS) do
    local V = rawget(_G, vname)
    if V == nil then
      Line(out, vname, "nil", "global not present")
    else
      Line(out, vname, "ok", type(V))
      Method(out, vname .. ":IsShown()", V, "IsShown")
      local st, frames = Method(out, vname .. ":GetItemFrames()", V, "GetItemFrames")
      if st == "ok" and type(frames) == "table" then
        for i = 1, math.min(#frames, MAX_ITEMS) do
          local f = frames[i]
          anyItem = anyItem or f
          local shownS, shownSt = Short(function()
            return f:IsShown()
          end)
          local idS, idSt, cid = Short(function()
            return f:GetCooldownID()
          end)
          local spellS, spellSt = "skipped", "skip"
          local getInfo = Field(rawget(_G, "C_CooldownViewer"), "GetCooldownViewerCooldownInfo")
          if idSt == "ok" and type(cid) == "number" and getInfo then
            spellS, spellSt = Short(function()
              local info = getInfo(cid)
              if info == nil then
                return nil
              end
              return info.spellID
            end)
          end
          local fieldS = Short(function()
            local ci = f.cooldownInfo
            if ci == nil then
              return nil
            end
            return ci.spellID
          end)
          out[#out + 1] = string.format("%s %s item %d: IsShown()=%s GetCooldownID()=%s info.spellID=%s frame.cooldownInfo.spellID=%s",
            (shownSt == "ok" and idSt == "ok" and spellSt == "ok") and "PASS" or "INFO", vname, i, shownS, idS, spellS, fieldS)
        end
        if #frames > MAX_ITEMS then
          out[#out + 1] = string.format("INFO %s: %d more item frames not listed", vname, #frames - MAX_ITEMS)
        end
      end
    end
  end
  return anyItem
end

--- One sample of everything. Returns the lines (nothing is printed here).
function D.Sample(label)
  local x = X()
  local out = {}
  local combat = x and x.InCombat() or false
  local build = ""
  if GetBuildInfo then
    local ok, v, b = pcall(GetBuildInfo)
    if ok and v then
      build = " build=" .. tostring(v) .. (b and ("." .. tostring(b)) or "")
    end
  end
  out[#out + 1] = string.format("INFO probe cdm [%s]: combat=%s issecretvalue=%s%s", label, tostring(combat),
    issecretvalue and "present" or "missing (nothing is secret on this client)", build)

  -- C_CooldownViewer
  local CV = rawget(_G, "C_CooldownViewer")
  Exists(out, "C_CooldownViewer", CV)
  Call(out, "C_CooldownViewer.IsCooldownViewerAvailable()", Field(CV, "IsCooldownViewerAvailable"))
  local getSet, getInfo = Field(CV, "GetCooldownViewerCategorySet"), Field(CV, "GetCooldownViewerCooldownInfo")
  Exists(out, "C_CooldownViewer.GetCooldownViewerCooldownInfo", getInfo, "existence")
  for _, c in ipairs(Categories()) do
    local st, ids = Call(out, string.format("C_CooldownViewer.GetCooldownViewerCategorySet(%s)", c[1]), getSet, c[2], true)
    if st == "ok" and type(ids) == "table" then
      for i = 1, math.min(#ids, MAX_INFOS) do
        local id = ids[i]
        if Secret(id) or type(id) ~= "number" then
          Line(out, string.format("  %s[%d] cooldownID", c[1], i), Secret(id) and "secret" or "nil")
        else
          local ist, info = Call(out, string.format("  GetCooldownViewerCooldownInfo(%d)", id), getInfo, id)
          if ist == "ok" and type(info) == "table" then
            local s = Short(function()
              return info.spellID
            end)
            out[#out + 1] = string.format("%s   info.spellID = %s", s:sub(1, 2) == "ok" and "PASS" or "INFO", s)
          end
        end
      end
    end
  end

  -- the viewers and their item frames
  local item = ProbeViewers(out)

  -- secrecy flags
  local CS = rawget(_G, "C_Secrets")
  Call(out, "C_Secrets.ShouldAurasBeSecret()", Field(CS, "ShouldAurasBeSecret"))
  Call(out, "C_Secrets.ShouldCooldownsBeSecret()", Field(CS, "ShouldCooldownsBeSecret"))

  -- APIs a mirror would draw with (existence only, never called)
  Exists(out, "C_UnitAuras.GetAuraDuration", Field(rawget(_G, "C_UnitAuras"), "GetAuraDuration"), "existence")
  local sb, sbName = FirstGlobal(STATUSBAR_CANDIDATES)
  if sb == nil then
    out[#out + 1] = "INFO StatusBar.SetTimerDuration = unknown (no Blizzard StatusBar frame found to inspect)"
  else
    local okM, fn = pcall(function()
      return sb.SetTimerDuration
    end)
    Exists(out, "StatusBar.SetTimerDuration", okM and fn or nil, "existence, on " .. sbName)
  end
  local cd, cdName = FirstGlobal(COOLDOWN_CANDIDATES)
  if cd == nil and item then
    local okC, c = pcall(function()
      return item.Cooldown
    end)
    if okC and c ~= nil then
      cd, cdName = c, "a viewer item Cooldown"
    end
  end
  if cd == nil then
    out[#out + 1] = "INFO Cooldown.SetCooldownFromDurationObject = unknown (no Cooldown frame found to inspect)"
  else
    local okM, fn = pcall(function()
      return cd.SetCooldownFromDurationObject
    end)
    Exists(out, "Cooldown.SetCooldownFromDurationObject", okM and fn or nil, "existence, on " .. cdName)
  end

  -- add-on profiler and tooltip data
  local AP = rawget(_G, "C_AddOnProfiler")
  Call(out, "C_AddOnProfiler.IsEnabled()", Field(AP, "IsEnabled"))
  local metric = Field(Field(rawget(_G, "Enum"), "AddOnProfilerMetric"), "RecentAverageTime")
  if metric == nil then
    out[#out + 1] = "INFO C_AddOnProfiler.GetAddOnMetric() = nil (Enum.AddOnProfilerMetric.RecentAverageTime missing, call skipped)"
  else
    Call(out, "C_AddOnProfiler.GetAddOnMetric(Wayfarer, RecentAverageTime)", Field(AP, "GetAddOnMetric"), "Wayfarer", metric)
  end
  Exists(out, "C_TooltipInfo.GetBagItem", Field(rawget(_G, "C_TooltipInfo"), "GetBagItem"), "existence")

  local pass, info = 0, 0
  for i = 2, #out do
    if out[i]:sub(1, 4) == "PASS" then
      pass = pass + 1
    else
      info = info + 1
    end
  end
  out[#out + 1] = string.format("INFO probe cdm [%s]: %d PASS, %d INFO", label, pass, info)
  return out
end

-- one-shot sampling around the next combat ---------------------------------------------------------------

local armed -- { token, timerSet, first } while waiting for combat
local armFrame
local armToken = 0

local function Disarm()
  armed = nil
  if armFrame then
    armFrame:UnregisterEvent("PLAYER_REGEN_DISABLED")
    armFrame:UnregisterEvent("PLAYER_REGEN_ENABLED")
  end
end

local PROBE_KEEP = 6 -- sample runs kept in WayfarerDB.probeRuns (#93)

--- keeps the lines of a sample in the saved variables (newest last, capped) so they can be read from the file after /reload
local function KeepRun(label, lines)
  pcall(function()
    local db = rawget(_G, "WayfarerDB")
    if type(db) ~= "table" then
      return
    end
    db.probeRuns = type(db.probeRuns) == "table" and db.probeRuns or {}
    local copy = {}
    for i, l in ipairs(lines) do
      copy[i] = tostring(l):sub(1, 300)
    end
    db.probeRuns[#db.probeRuns + 1] = {
      label = label,
      time = date and date("%Y-%m-%d %H:%M:%S") or "",
      combat = (InCombatLockdown and InCombatLockdown()) and true or false,
      lines = copy,
    }
    while #db.probeRuns > PROBE_KEEP do
      table.remove(db.probeRuns, 1)
    end
  end)
end

local function SafeSample(label)
  local ok, res = pcall(D.Sample, label)
  if ok then
    KeepRun(label, res)
    return res
  end
  if Wayfarer.RecordError then
    Wayfarer.RecordError("probe:sample", res)
  end
  return { "INFO probe cdm [" .. label .. "]: error: " .. tostring(res):sub(1, 90) }
end

local function OnArmEvent(_, event)
  if not armed then
    return
  end
  if event == "PLAYER_REGEN_DISABLED" then
    if armed.timerSet then
      return
    end
    armed.timerSet = true
    local token = armed.token
    local function sampleFirst()
      if armed and armed.token == token and not armed.first then
        armed.first = SafeSample("in combat, 2 s after it started")
      end
    end
    if C_Timer and C_Timer.After then
      C_Timer.After(2, sampleFirst)
    else
      sampleFirst()
    end
  elseif event == "PLAYER_REGEN_ENABLED" then
    if not armed.timerSet then
      return -- armed during combat: wait for the next combat start
    end
    local first = armed.first or { "INFO probe cdm [in combat, 2 s after it started]: skipped, combat ended before 2 s" }
    local second = SafeSample("combat ended")
    Disarm()
    local P = Wayfarer.Print
    for _, l in ipairs(first) do
      P(l)
    end
    for _, l in ipairs(second) do
      P(l)
    end
  end
end

function D.IsArmed()
  return armed ~= nil
end

--- /wf probe cdm [arm|cancel]
function D.Probe(arg, P)
  arg = (arg or ""):match("^%s*(.-)%s*$") or ""
  if arg == "" or arg == "now" then
    for _, l in ipairs(SafeSample("now")) do
      P(l)
    end
  elseif arg == "arm" then
    if armed then
      P("probe cdm: already armed (/wf probe cdm cancel to stop)")
      return
    end
    if not armFrame then
      armFrame = CreateFrame("Frame")
      armFrame:SetScript("OnEvent", OnArmEvent)
    end
    armToken = armToken + 1
    armed = { token = armToken, timerSet = false, first = nil }
    armFrame:RegisterEvent("PLAYER_REGEN_DISABLED")
    armFrame:RegisterEvent("PLAYER_REGEN_ENABLED")
    P("probe cdm: armed. It samples 2 s into the next combat and again when that combat ends, then prints both here.")
  elseif arg == "cancel" then
    P(armed and "probe cdm: disarmed" or "probe cdm: was not armed")
    Disarm()
  else
    P("usage: /wf probe cdm [arm|cancel]")
  end
end

--- /wf probe <what> ...  (routed by Core)
function D.Slash(rest)
  rest = (rest or ""):match("^%s*(.-)%s*$") or ""
  local what, arg = rest:match("^(%S+)%s*(.*)$")
  local P = Wayfarer.Print
  if what == "cdm" then
    D.Probe(arg, P)
  else
    P("usage: /wf probe cdm [arm|cancel] — what the client lets the addon see of the Cooldown Manager (read-only)")
  end
end
