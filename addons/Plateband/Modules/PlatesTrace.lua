--[[ PlatesTrace — diagnostics in their own chunk (WoW 200-local / 60-upvalue caps): PAINT trace / sweep, the PLATEBAND_CARD
  snapshot (SnapshotDiagnose, /pb diag), /pb tree (DumpTree). Plates.lua hands its state over through Plateband.PlatesTraceDeps. ]]
Plateband = Plateband or {}
local D = Plateband.PlatesTraceDeps
if not D then
  return
end

local ns = Plateband
local Mod = ns.Modules and ns.Modules.Plates
local PB = D.PB
local lastChatSig = nil

function D.SilentTraceEnabled()
  local p = D.Profile()
  if p.silentTrace ~= true then
    return false
  end
  if p.paintTraceInCombat == false and D.PlayerInCombat() then
    return false
  end
  return true
end

local function SilentTraceEnabled()
  return D.SilentTraceEnabled()
end

local function BuildPaintTraceLine(why, unit, plate)
  if not SilentTraceEnabled() then
    return nil
  end
  unit = D.OverlayUnitKey(unit, plate) or tostring(unit or "?")
  local p = D.Profile()
  local lpd = D.lastPaintDebug or {}
  local fb = 0
  if unit and D.fallbacks[unit] then
    fb = tonumber(D.fallbacks[unit]._painted) or 0
  end
  local tgtSrc = D.ShouldUseTargetAuraSource(unit, plate) and 1 or 0
  local cfg = D.Config
  local ver = cfg and cfg.VERSION or "?"
  local gapW = lpd.gapW
  if not gapW and lpd.gapSpread then
    gapW = (tonumber(lpd.gapSz) or 18) * (tonumber(lpd.gapSpread) or 0)
  end
  return string.format(
    "PAINT ver=%s why=%s unit=%s tgt=%s merge=%s native=%s nativeVis=%s harv=%s miss=%s painted=%s tgtSrc=%s tfRows=%s friend=%s party=%s gapW=%s gapOff=%s gapOffY=%s gapRow=%s gapBand=%s",
    tostring(ver),
    tostring(why or "?"),
    tostring(unit),
    D.HasTarget() and "1" or "0",
    p.mergeMissing == true and "1" or "0",
    tostring(lpd.nativeN or "?"),
    tostring(lpd.nativeVis or "?"),
    tostring(lpd.harv or "?"),
    tostring(lpd.miss or "?"),
    tostring(math.max(tonumber(lpd.painted) or 0, fb)),
    tostring(tgtSrc),
    tostring(lpd.tfRows or "?"),
    tostring(lpd.friendPlate or "?"),
    tostring(lpd.partyTok or "?"),
    tostring(gapW or "?"),
    tostring(lpd.gapOffX or "?"),
    tostring(lpd.gapOffY or "?"),
    tostring(lpd.gapRow or "?"),
    tostring(lpd.gapBand or "?")
  )
end

function D.SilentTracePaint(why, unit, plate)
  if not SilentTraceEnabled() then
    return
  end
  why = tostring(why or "?")
  if why == "refresh" or why:match("^refresh") or why:match("^sweep") then
    return
  end
  if why == "paint_sample" then
    local lpd0 = D.lastPaintDebug or {}
    if (tonumber(lpd0.miss) or 0) > 0 or (tonumber(lpd0.tfRows) or 0) > 0 then
      why = "paint_gap"
    end
  end
  unit = D.OverlayUnitKey(unit, plate) or tostring(unit or "?")
  local now = GetTime and GetTime() or 0
  local minSec = (PB and PB.PAINT_TRACE_MIN_SEC) or 1.5
  if (now - (D.lastPaintTraceAt[unit] or 0)) < minSec then
    return
  end
  local lpd = D.lastPaintDebug or {}
  local sig = string.format(
    "%s:%s:%s:%s",
    tostring(lpd.miss or 0),
    tostring(lpd.painted or 0),
    tostring(lpd.harv or 0),
    tostring(lpd.cdN or 0)
  )
  if D.lastPaintTraceSig[unit] == sig and (tonumber(lpd.painted) or 0) == 0 and (tonumber(lpd.miss) or 0) == 0 then
    return
  end
  local friendP = tonumber(lpd.friendPlate) or 0
  local tfRows = tonumber(lpd.tfRows) or 0
  local missN = tonumber(lpd.miss) or 0
  local paintedN = tonumber(lpd.painted) or 0
  local fbN = 0
  if unit and D.fallbacks[unit] then
    fbN = tonumber(D.fallbacks[unit]._painted) or 0
  end
  if friendP == 1 and tfRows > 0 and paintedN == 0 and fbN > 0 then
    lpd.painted = fbN
    paintedN = fbN
    sig = string.format("%s:%s:%s:%s", tostring(missN), tostring(paintedN), tostring(lpd.harv or 0), tostring(lpd.cdN or 0))
  end
  if friendP == 1 and tfRows > 0 and paintedN == 0 and missN > 0 and why == "paint" and fbN == 0 then
    return
  end
  D.lastPaintTraceSig[unit] = sig
  D.lastPaintTraceAt[unit] = now
  local line = BuildPaintTraceLine(why, unit, plate)
  local slog = D.SessionLog
  if line and slog and slog.RecordPaint then
    pcall(slog.RecordPaint, line)
  end
  paintedN = tonumber(lpd.painted) or 0
  if friendP == 1 or paintedN >= 2 or (friendP == 1 and tfRows > 0 and paintedN == 0) then
    pcall(D.SnapshotDiagnose, "paint", {
      silent = true,
      forceSession = true,
      unit = unit,
      plate = plate,
    })
  end
end

function D.SilentTraceSweep(why)
  if not SilentTraceEnabled() then
    return
  end
  local now = GetTime and GetTime() or 0
  local sweepSec = (PB and PB.SILENT_SWEEP_SEC) or 2.0
  if (now - (D.lastSilentSweepAt or 0)) < sweepSec then
    return
  end
  D.lastSilentSweepAt = now
  local list = D.EnumerateLivePlates()
  local swept = {}
  if D.HasTarget() then
    local tp = D.PlateFor("target")
    local tu = D.NameplateUnitFor("target") or (tp and D.UnitTokenFromPlate(tp))
    tu = D.OverlayUnitKey(tu, tp)
    if tp then
      D.SilentTracePaint(why or "sweep_tgt", tu, tp)
      swept[tu or tostring(tp)] = true
    end
  end
  for i = 1, #list do
    if i > 3 then
      break
    end
    local entry = list[i]
    local u = D.OverlayUnitKey(entry.unit, entry.plate)
    if u and not swept[u] and entry.plate then
      if not D.IsPartyRaidMergePlate(u, entry.plate) and not D.IsTargetPlate(u, entry.plate) then
        -- skip ambient friendly NPC / passerby plates in trace sweep
      else
        D.SilentTracePaint((why or "sweep") .. "_np", u, entry.plate)
        swept[u] = true
      end
    end
  end
end

D.SnapshotDiagnose = function(reason, opts)
  opts = opts or {}
  local platesSeen, overlayUpdates, lastBlocked, acCreateFailed = D.TraceState()
  local targetYes = D.HasTarget()
  local plateUnit = nil
  local plate = nil
  local live = D.EnumerateLivePlates()
  local plateCount = #live
  local lpd = D.lastPaintDebug or {}

  if opts.plate then
    plate = opts.plate
  end
  if opts.unit then
    plateUnit = opts.unit
  end

  if targetYes then
    plate = D.PlateFor("target") or plate
    plateUnit = D.CanonicalPlateUnit(plate, D.NameplateUnitFor("target"))
    if not plateUnit and plate then
      plateUnit = D.UnitTokenFromPlate(plate)
    end
  end
  if not plate and plateCount == 1 and live[1] then
    plate = live[1].plate
    plateUnit = plateUnit or live[1].unit
  end
  if not plateUnit and plate then
    plateUnit = D.UnitTokenFromPlate(plate) or plateUnit
  end

  local ac = 0
  local native = 0
  if plateUnit and D.overlays[plateUnit] then
    ac = D.CountShownAuraKids(D.overlays[plateUnit])
  end
  -- Sum AC across overlays if target-specific is 0
  if ac == 0 then
    for _, holder in pairs(D.overlays) do
      local n = D.CountShownAuraKids(holder)
      if n > ac then
        ac = n
      end
    end
  end
  if plate then
    native = D.CountPlateHarmfulShown(plate)
  elseif plateCount > 0 then
    for i = 1, #live do
      local n = D.CountPlateHarmfulShown(live[i].plate)
      if n > native then
        native = n
      end
    end
  end

  local tf = tonumber(lpd.tfRows) or 0
  if tf == 0 and targetYes then
    tf = #D.CollectTargetHarmfulRows(D.MaxIcons())
    if tf == 0 then
      tf = D.CountTargetFrameAuras()
    end
  end

  local overlayN = 0
  for _ in pairs(D.overlays) do
    overlayN = overlayN + 1
  end

  local fb = 0
  local kids = 0
  if plateUnit and D.overlays[plateUnit] then
    kids = D.RawChildCount(D.overlays[plateUnit])
  end
  local diagUnit = plateUnit
  if plate then
    diagUnit = D.CanonicalPlateUnit(plate, plateUnit) or diagUnit
  end
  if diagUnit and D.fallbacks[diagUnit] then
    fb = tonumber(D.fallbacks[diagUnit]._painted) or 0
  end

  local mergeOn = D.Profile().mergeMissing == true and "1" or "0"
  local paintedDiag = fb
  if reason == "paint" and lpd.painted ~= nil then
    paintedDiag = tonumber(lpd.painted) or paintedDiag
  elseif diagUnit and tostring(lpd.unit or "") == tostring(diagUnit) then
    local lp = tonumber(lpd.painted) or 0
    if lp > paintedDiag then
      paintedDiag = lp
    end
  end
  local lpPaint = tonumber(lpd.painted) or 0
  if lpPaint > paintedDiag then
    local lpu = tostring(lpd.unit or "")
    local du = tostring(diagUnit or "")
    if lpu == "" or du == "" or lpu == du or D.OverlayUnitKey(diagUnit, plate) == lpu then
      paintedDiag = lpPaint
      fb = math.max(fb, lpPaint)
    end
  end
  local tgtSrcLive = lpd.tgtSrc
  if targetYes then
    local tu = plateUnit or D.NameplateUnitFor("target")
    local diagPlate = plate
    if not diagPlate and tu then
      diagPlate = D.PlateFor(tu)
    end
    if not diagPlate and D.HasTarget() then
      diagPlate = D.PlateFor("target")
    end
    if diagPlate and D.ShouldUseTargetAuraSource(tu, diagPlate) then
      tgtSrcLive = 1
    elseif tu and D.HasTarget() and D.IsTargetPlate(tu, diagPlate) then
      tgtSrcLive = 1
    else
      tgtSrcLive = 0
    end
  else
    tgtSrcLive = 0
  end
  local card = string.format(
    "PLATEBAND_CARD ver=%s reason=%s target=%s plate=%s plates=%s overlays=%s ac=%s fb=%s kids=%s tf=%s native=%s merge=%s harv=%s miss=%s painted=%s tgtSrc=%s friend=%s punit=%s acFail=%s enabled=%s safe=%s watch=%s seen=%s upd=%s blocked=%s pol=%s",
    tostring(ns.Config.VERSION),
    tostring(reason or "manual"),
    targetYes and "yes" or "no",
    (plateUnit or (plate and D.UnitTokenFromPlate(plate)) or "no"),
    tostring(plateCount),
    tostring(overlayN),
    tostring(ac),
    tostring(fb),
    tostring(kids),
    tostring(tf),
    tostring(native),
    mergeOn,
    tostring(lpd.harv or "?"),
    tostring(lpd.miss or "?"),
    tostring(paintedDiag),
    tostring(tgtSrcLive ~= nil and tgtSrcLive or "?"),
    tostring(lpd.friendPlate or "?"),
    tostring((plate and D.UnitTokenFromPlate(plate)) or plateUnit or lpd.unit or "?"),
    acCreateFailed and "1" or "0",
    tostring(D.Profile().enabled),
    tostring(D.Profile().safeMode),
    tostring(D.Profile().watchOn),
    tostring(platesSeen),
    tostring(overlayUpdates),
    tostring(lastBlocked),
    tostring(lpd.pol or "-")
  )

  local snap = {
    at = time and time() or 0,
    reason = tostring(reason or "manual"),
    card = card,
    target = targetYes and "yes" or "no",
    plate = plateUnit or (plate and "yes" or "no"),
    plates = plateCount,
    overlays = overlayN,
    ac = ac,
    fb = fb,
    kids = kids,
    tf = tf,
    native = native,
    merge = mergeOn,
    acFail = acCreateFailed and 1 or 0,
    seen = platesSeen,
    upd = overlayUpdates,
    blocked = lastBlocked,
  }

  local db = ns.Config.EnsureDB()
  db.lastDiagnose = snap
  db.lastDiag = snap -- alias for older readers

  if ns.SessionLog and ns.SessionLog.Append then
    if opts.forceSession or opts.forceChat or not D.SilentTraceEnabled() or reason == "manual" or reason == "watch" then
      pcall(ns.SessionLog.Append, card)
    end
  end

  local sig = string.format("%s|%s|%s|%s|%s|%s",
    snap.target, tostring(snap.plate), tostring(ac), tostring(tf), tostring(native), tostring(plateCount))

  local chatOnChange = D.Profile().chatOnChange
  if opts.forceChat then
    -- watch ticker always prints via caller
  elseif opts.silent or (D.SilentTraceEnabled() and reason ~= "manual" and reason ~= "watch") then
    -- session paint trace only — no chat
  elseif chatOnChange and sig ~= lastChatSig then
    lastChatSig = sig
    -- Only announce meaningful transitions (have plates or target), skip idle spam.
    if targetYes or plateCount > 0 or ac > 0 or native > 0 then
      if ns.Print then
        ns.Print(card)
      else
        print("|cff7ec8e3" .. card .. "|r")
      end
    end
  else
    lastChatSig = lastChatSig or sig
  end

  return card, snap
end

--- /pb tree — which frames of the TARGET plate draw aura icons: one short line per native AurasFrame child
--- (shown, alpha, names of the shown aura buttons inside) + our own row. The summary comes LAST.
function Mod.DumpTree()
  local P = ns.Print or print
  local _, _, lastBlocked = D.TraceState()
  local plate = D.PlateFor("target")
  if not plate then
    P("tree: no target nameplate")
    return
  end
  local unit = D.UnitTokenFromPlate(plate) or "?"
  local function short(f)
    local n
    pcall(function()
      n = (f.GetDebugName and f:GetDebugName()) or (f.GetName and f:GetName())
    end)
    n = tostring(n or "?")
    return (n:gsub("^NamePlate%d+%.UnitFrame%.", ""):gsub("^AurasFrame%.", "A."):sub(1, 28))
  end
  -- Names of the shown aura buttons below f (depth <= 3).
  local function auraNames(f, depth, out)
    if depth > 3 or #out >= 6 then
      return
    end
    local ok, kids = pcall(function()
      return { f:GetChildren() }
    end)
    if not ok or type(kids) ~= "table" then
      return
    end
    for i = 1, math.min(#kids, 16) do
      local k = kids[i]
      local shown = false
      pcall(function()
        shown = k:IsShown()
      end)
      if shown and not k._pbRow then
        local nm
        pcall(function()
          if k.GetAuraInstance then
            local _, d = k:GetAuraInstance()
            nm = d and tostring(d.name)
          end
        end)
        if nm then
          out[#out + 1] = nm
        else
          auraNames(k, depth + 1, out)
        end
      end
    end
  end
  local uf = plate.UnitFrame
  local af = uf and uf.AurasFrame
  P(string.format("tree: v%s unit=%s friendPlate=%s", tostring(ns.Config and ns.Config.VERSION), tostring(unit), tostring(D.IsPlayerOrFriendPlate(unit, plate))))
  if af then
    local ok, kids = pcall(function()
      return { af:GetChildren() }
    end)
    if ok and type(kids) == "table" then
      for i = 1, math.min(#kids, 10) do
        local k = kids[i]
        local shown, alpha = false, 0
        pcall(function()
          shown = k:IsShown()
          alpha = k:GetAlpha()
        end)
        local names = {}
        if shown and not k._pbRow then
          auraNames(k, 1, names)
        end
        if shown and (#names > 0 or not k._pbRow) then
          P(string.format("  %s a=%.1f%s [%s]", short(k), alpha, k._pbRow and " OURS" or "", table.concat(names, ",")))
        end
      end
    end
  else
    P("  no AurasFrame")
  end
  -- Every aura of the plate's unit and what the rules do with it: name, duration, flags and kept/dropped.
  do
    local PD = ns.PlatesPaintDeps
    local friend = D.IsPlayerOrFriendPlate(unit, plate) or D.PlateUsesFriendlyHarmfulFilter(plate)
    local seen = { HARMFUL = 0, HELPFUL = 0 }
    -- Friendly units return no auras through "target"/"nameplateN" on this client; the party/raid token works.
    local partyTok = D.ResolvePartyTokenForPlate and D.ResolvePartyTokenForPlate(plate)
    local tokens = {}
    if type(partyTok) == "string" then
      tokens[#tokens + 1] = partyTok
    end
    tokens[#tokens + 1] = unit
    tokens[#tokens + 1] = "target"
    for _, tok in ipairs(tokens) do
      if seen.HARMFUL + seen.HELPFUL > 0 then
        break
      end
      for _, filter in ipairs({ "HARMFUL", "HELPFUL" }) do
        for i = 1, 8 do
          local ok, data = pcall(C_UnitAuras.GetAuraDataByIndex, tok, i, filter)
          if not ok or type(data) ~= "table" then
            break
          end
          seen[filter] = seen[filter] + 1
          local line
          pcall(function()
            local row = { auraInstanceID = data.auraInstanceID, spellId = data.spellId, icon = data.icon }
            local helpful = PD and PD.GapRowIsHelpful and PD.GapRowIsHelpful(row, data, tok)
            local list = { row }
            local dropped = PD and PD.ApplyGapPolicy and PD.ApplyGapPolicy(list, tok, friend and true or false, true) or 0
            line = string.format("  %s %s dur=%s h/H=%s/%s type=%s -> %s",
              filter:sub(1, 4), tostring(data.name), tostring(data.duration), tostring(data.isHelpful),
              tostring(data.isHarmful), tostring(helpful), dropped == 0 and "KEPT" or "dropped")
          end)
          P(line or ("  " .. filter .. " " .. i .. " (unreadable)"))
        end
      end
      P(string.format("  auras read on %s: HARM=%d HELP=%d (friend rules=%s)", tok, seen.HARMFUL, seen.HELPFUL, tostring(friend and true or false)))
    end
    local oc = ns.PlatesPaintDeps and ns.PlatesPaintDeps.lastOwnCast
    P("  last own cast: " .. tostring(oc or "none (cast Power Word: Shield in combat)"))
    P("  last blocked: " .. tostring(lastBlocked))
    do
      local key = D.OverlayUnitKey(D.NameplateUnitFor("target"), plate)
      local fb = key and D.fallbacks[key]
      local np = 0
      pcall(function()
        np = fb and fb:GetNumPoints() or 0
      end)
      P(string.format("  our row: key=%s exists=%s anchored=%s points=%d painted=%s shown=%s shift=%s",
        tostring(key), tostring(fb ~= nil), tostring(fb and fb._pbAnchored), np, tostring(fb and fb._painted),
        tostring(fb and fb:IsShown()), tostring(fb and fb._pbShift)))
    end
    -- Event-path probes recorded during combat (UNIT_AURA), and a timer-path probe printed next frame.
    PB.probeWanted = true -- start recording the in-combat UNIT_AURA probe for the next /pb tree run
    for u, text in pairs(PB.probeEvent or {}) do
      P("  " .. text)
    end
    if C_Timer and C_Timer.After then
      C_Timer.After(0, function()
        for _, tk in ipairs(tokens) do
          local okT, resT = pcall(C_UnitAuras.GetAuraDataByIndex, tk, 1, "HELPFUL")
          P(string.format("  timer-path %s %s: %s", InCombatLockdown and InCombatLockdown() and "COMBAT" or "ooc", tk,
            okT and (resT and "OK data" or "OK nil") or ("ERR " .. tostring(resT):sub(1, 60))))
        end
      end)
    end
    -- Which read API works for this unit? Show the ERROR text (friendly units may be restricted).
    local combat = InCombatLockdown and InCombatLockdown() and "COMBAT" or "ooc"
    P("  state: " .. combat)
    for _, tok in ipairs(tokens) do
      local parts = {}
      for _, filter in ipairs({ "HARMFUL", "HELPFUL" }) do
        local function probe(label, fn)
          local ok, res = pcall(fn)
          if ok then
            return label .. "=" .. tostring(res)
          end
          return label .. "=ERR(" .. tostring(res):sub(1, 70) .. ")"
        end
        parts[#parts + 1] = filter:sub(1, 4) .. " "
          .. probe("byIndex", function()
            local d = C_UnitAuras.GetAuraDataByIndex(tok, 1, filter)
            return d and "data" or "nil"
          end)
          .. " "
          .. probe("slots", function()
            return select("#", C_UnitAuras.GetAuraSlots(tok, filter)) - 1
          end)
      end
      P("  API " .. tok .. ": " .. table.concat(parts, " | "))
    end
  end
  -- Our icons on this plate: what each one holds (explains a missing countdown).
  do
    local fbx = D.fallbacks[unit] or D.fallbacks["target"]
    P(string.format("  icons: row=%s slots=%s", fbx and "yes" or "NO", fbx and type(fbx.icons) == "table" and tostring(#fbx.icons) or "nil"))
    if fbx and type(fbx.icons) == "table" then
      for i = 1, #fbx.icons do
        local b = fbx.icons[i]
        local shown = false
        pcall(function()
          shown = b:IsShown()
        end)
        if shown then
          local r = b._pbRow or {}
          local function num(v)
            if v == nil then
              return "nil"
            end
            if D.IsSecret(v) then
              return "SECRET"
            end
            return tostring(v)
          end
          local cdShown = false
          pcall(function()
            cdShown = b.cooldown and b.cooldown:IsShown() or false
          end)
          local left = "?"
          if type(r.expirationTime) == "number" and not D.IsSecret(r.expirationTime) then
            left = string.format("%.1f", r.expirationTime - (GetTime and GetTime() or 0))
          end
          P(string.format("  icon%d spell=%s dur=%s exp=%s left=%s synthetic=%s cooldownShown=%s helpful=%s",
            i, num(r.spellId), num(r.duration), num(r.expirationTime), left, tostring(r._pbSynthetic),
            tostring(cdShown), tostring(r.isHelpful)))
        end
      end
    end
  end
  -- Experimental AuraContainer row of this plate (0.7.0): exists / bound / shown / buttons.
  do
    local acTree = ns.PlatesPaintDeps and ns.PlatesPaintDeps.AcTreeLines
    if acTree then
      local okT, lines = pcall(acTree, plate)
      if okT and type(lines) == "table" then
        for i = 1, #lines do
          P(lines[i])
        end
      elseif not okT then
        P("  AC: tree error " .. tostring(lines):sub(1, 100))
      end
    end
  end
  local fb = D.fallbacks[unit] or D.fallbacks["target"]
  local lpd = D.lastPaintDebug or {}
  P(string.format("tree: OUR painted=%s miss=%s pol=%s friend=%s fb=%s",
    tostring(lpd.painted), tostring(lpd.miss), tostring(lpd.pol or "-"), tostring(lpd.friendPlate),
    fb and "yes" or "no"))
end

function Mod.Diagnose()
  local card = D.SnapshotDiagnose("manual", {})
  return card
end
