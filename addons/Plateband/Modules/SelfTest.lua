--[[
  Plateband selftest — real wiring checks, results printed to chat (and sessionLog when dev telemetry is on).
  /pb selftest — wiring checks (silent unless FAIL) and live-client checks (always one PASS / FAIL / SKIP line each)
]]

Plateband = Plateband or {}
Plateband.Modules = Plateband.Modules or {}

local ns = Plateband
local Mod = {}
ns.Modules.SelfTest = Mod

-- Functions PlatesPaint.lua / PlatesTrace.lua call through the Deps tables: nil here = a load-order bug.
local PAINT_DEPS = {
  "ClearFallback", "EnsureFallback", "ApplyGapAuraVisual", "LayoutMergeBesideNative", "CollectForeignAuraGaps",
  "CollectPersonalAuraGaps", "AuraUnitForPlate", "GapAuraLive", "SilentTracePaint", "NativeShownKeySet",
}
local TRACE_DEPS = { "SnapshotDiagnose", "EnumerateLivePlates", "PlateFor", "Profile" }

local function Log(line)
  if ns.SessionLog and ns.SessionLog.Append then
    pcall(ns.SessionLog.Append, line)
  end
end

local function MissingFunctions(deps, names)
  local missing = {}
  for i = 1, #names do
    if type(deps and deps[names[i]]) ~= "function" then
      missing[#missing + 1] = names[i]
    end
  end
  return missing
end

function Mod.Run()
  local ver = ns.Config and ns.Config.VERSION or "?"
  local Plates = ns.Modules.Plates
  local nPass, nFail = 0, 0
  Log(string.format("SELFTEST begin ver=%s", tostring(ver)))

  local function check(name, ok, detail)
    detail = detail or (ok and "ok" or "fail")
    Log(string.format("SELFTEST case=%s ok=%s detail=%s", name, ok and "1" or "0", tostring(detail)))
    if ok then
      nPass = nPass + 1
    else
      nFail = nFail + 1
      if ns.Print then
        ns.Print("selftest FAIL " .. name .. ": " .. tostring(detail))
      end
    end
  end

  check("plates_load", Plates ~= nil and type(Plates.Diagnose) == "function", "Plates.Diagnose")

  local paintDeps = ns.PlatesPaintDeps
  local missing = MissingFunctions(paintDeps, PAINT_DEPS)
  check("paint_deps", #missing == 0 and type(paintDeps and paintDeps.PaintMergeMissing) == "function",
    #missing == 0 and "ok" or ("missing " .. table.concat(missing, ",")))

  missing = MissingFunctions(ns.PlatesTraceDeps, TRACE_DEPS)
  check("trace_deps", #missing == 0, #missing == 0 and "ok" or ("missing " .. table.concat(missing, ",")))

  local sl = ns.SessionLog
  check("session_api", sl ~= nil and type(sl.Append) == "function" and type(sl.RecordPaint) == "function"
    and type(sl.BeginSession) == "function", "SessionLog")

  local cfg = ns.Config
  local okCfg = false
  if cfg and cfg.EnsureDB then
    local db = cfg.EnsureDB()
    okCfg = type(db) == "table" and db.schemaVersion == cfg.CURRENT_SCHEMA and type(db.profile) == "table"
  end
  check("config_schema", okCfg, "schema=" .. tostring(cfg and cfg.CURRENT_SCHEMA))

  -- TOC version must equal the running Config version (a stale /reload shows up here).
  local meta
  if C_AddOns and C_AddOns.GetAddOnMetadata then
    local ok, v = pcall(C_AddOns.GetAddOnMetadata, "Plateband", "Version")
    if ok then
      meta = v
    end
  end
  check("version_match", meta == nil or tostring(meta) == tostring(ver),
    string.format("toc=%s config=%s", tostring(meta), tostring(ver)))

  -- Facts only the live client can answer (#84). Each prints PASS, FAIL or SKIP (SKIP: the precondition is missing).
  local nSkip = 0
  local function live(name, status, detail)
    detail = tostring(detail or "")
    Log(string.format("SELFTEST live=%s %s %s", name, status, detail))
    if status == "PASS" then
      nPass = nPass + 1
    elseif status == "FAIL" then
      nFail = nFail + 1
    else
      nSkip = nSkip + 1
    end
    if ns.Print then
      ns.Print(string.format("selftest %s %s: %s", status, name, detail))
    end
  end

  live("target_auracontainer", Mod.CheckTargetContainer())
  local okSec, sec = false, nil
  if C_Secrets and type(C_Secrets.ShouldAurasBeSecret) == "function" then
    okSec, sec = pcall(C_Secrets.ShouldAurasBeSecret)
  end
  live("secrets_api", okSec and type(sec) == "boolean" and "PASS" or "FAIL",
    okSec and ("C_Secrets.ShouldAurasBeSecret() = " .. tostring(sec)) or "C_Secrets.ShouldAurasBeSecret missing or failing")
  local tipOk = GameTooltip ~= nil and type(GameTooltip.SetUnitAuraByAuraInstanceID) == "function"
  live("aura_tooltip_api", tipOk and "PASS" or "FAIL",
    tipOk and "GameTooltip:SetUnitAuraByAuraInstanceID exists" or "GameTooltip:SetUnitAuraByAuraInstanceID missing (hover tooltips cannot use it)")
  local pb = ns.PlatesTraceDeps and ns.PlatesTraceDeps.PB
  if type(pb) ~= "table" then
    live("blocked_actions", "SKIP", "plates module not loaded")
  else
    local n = tonumber(pb.blockedN) or 0
    live("blocked_actions", n == 0 and "PASS" or "FAIL",
      n == 0 and "ADDON_ACTION_BLOCKED count 0 this session" or string.format("ADDON_ACTION_BLOCKED count %d this session (see /pb diagnose blocked=)", n))
  end

  Log(string.format("SELFTEST end ver=%s pass=%d fail=%d skip=%d", tostring(ver), nPass, nFail, nSkip))
  return nPass, nFail, nSkip
end

--- Does the target's nameplate hold one of our AuraContainers? Returns status, detail.
function Mod.CheckTargetContainer()
  local D = ns.PlatesPaintDeps
  if not (D and D.AC and D.Profile and D.PlateFor) then
    return "SKIP", "plates module not loaded"
  end
  local okP, p = pcall(D.Profile)
  if not okP or type(p) ~= "table" or p.useAuraContainer ~= true then
    return "SKIP", "AuraContainer row is switched off (/pb ac on)"
  end
  if D.AC.api == false then
    return "FAIL", "this client has no AuraContainer: " .. tostring(D.AC.apiWhy)
  end
  local okF, plate = pcall(D.PlateFor, "target")
  if not okF or not plate then
    return "SKIP", "no target nameplate (target a unit with a visible plate)"
  end
  local host = D.AC.hosts and D.AC.hosts[plate]
  if host and host._pbBuilt and type(host._pbC) == "table" and (host._pbC.friend or host._pbC.enemy) then
    return "PASS", string.format("target plate has an AuraContainer (side=%s)", tostring(host._pbSide))
  end
  if InCombatLockdown and InCombatLockdown() then
    return "SKIP", "in combat: containers are built out of combat"
  end
  return "FAIL", string.format("target plate has no AuraContainer (host=%s built=%s, why=%s)", tostring(host ~= nil),
    tostring(host and host._pbBuilt), tostring(host and host._pbWhy or D.AC.buildFailed or "-"))
end
