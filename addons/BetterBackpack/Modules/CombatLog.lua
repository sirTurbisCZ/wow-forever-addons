--[[
  BetterBackpack.CombatLog — combat timeline for /bb combat (#70).
  A fixed ring of the last 40 combat-related events (combat start / end, bag open / close, ESC, blocked actions, the
  after-combat re-sync). One entry is a snapshot of the bag at that moment: in combat?, bag visible?, parked?, slot
  buttons placed / shown / mouse-enabled, pending deferred work, blocked-action count, state-driver state.
  Cost: nothing runs per frame and nothing is allocated per event (the 40 entries are reused); an event costs one pass
  over the slot buttons, and only the few events listed above call it. Nothing here touches a protected frame.
  The text contains no item, lane or character names, so it is safe to paste into a bug report.
]]

BetterBackpack = BetterBackpack or {}
BetterBackpack.Modules = BetterBackpack.Modules or {}

local CL = {}
BetterBackpack.Modules.CombatLog = CL

local SIZE = 40
local MAX_FUNCS = 12

local ring = {}
for i = 1, SIZE do
  ring[i] = { seq = 0, t = 0, ev = "", d = "", combat = false, vis = false, park = false, placed = 0, shown = 0, mouse = 0,
    pend = 0, blk = 0, drv = "-" }
end
local head, filled, seq = 0, 0, 0

CL.combats = 0       -- PLAYER_REGEN_DISABLED seen
CL.blocked = 0       -- ADDON_ACTION_BLOCKED + ADDON_ACTION_FORBIDDEN naming this addon
CL.blockedBy = {}    -- function name -> count (at most MAX_FUNCS names)
CL.pendingFn = nil   -- set by Core: returns the number of deferred jobs waiting (refresh stages, layout, placement)
CL.nFuncs = 0
CL.counts = {}       -- free counters (deferred refreshes and similar), see CL.Count

local function Mod(name)
  return BetterBackpack.Modules and BetterBackpack.Modules[name]
end

local function Snapshot(e)
  local Layout, Slots = Mod("Layout"), Mod("Slots")
  e.combat = (InCombatLockdown and InCombatLockdown()) and true or false
  e.vis = (Layout and Layout.IsBagFrameVisible and Layout.IsBagFrameVisible()) and true or false
  e.park = (Layout and Layout.IsParked and Layout.IsParked()) and true or false
  if Slots and Slots.CombatCounts then
    e.placed, e.shown, e.mouse = Slots.CombatCounts()
  end
  e.drv = Slots and Slots.DriverState and Slots.DriverState() or "-"
  local n = 0
  if CL.pendingFn then
    local ok, v = pcall(CL.pendingFn)
    n = ok and tonumber(v) or 0
  end
  e.pend = n
  e.blk = CL.blocked
end

local function Record(ev, detail)
  head = head % SIZE + 1
  local e = ring[head]
  seq = seq + 1
  e.seq = seq
  e.t = GetTime and GetTime() or 0
  e.ev = ev
  e.d = detail
  Snapshot(e)
  if filled < SIZE then
    filled = filled + 1
  end
end

--- Add one event to the timeline. Never raises.
function CL.Note(ev, detail)
  if type(detail) ~= "string" and type(detail) ~= "number" then
    detail = detail ~= nil and tostring(detail) or ""
  end
  pcall(Record, ev, detail)
end

--- Increment a free counter (no ring entry): for events too frequent to log one by one.
function CL.Count(key)
  CL.counts[key] = (CL.counts[key] or 0) + 1
end

--- A blocked / forbidden action of this addon: counted per function, and put on the timeline.
function CL.Blocked(kind, func)
  CL.blocked = CL.blocked + 1
  func = tostring(func or "?")
  local by = CL.blockedBy
  if by[func] then
    by[func] = by[func] + 1
  elseif CL.nFuncs < MAX_FUNCS then
    CL.nFuncs = CL.nFuncs + 1
    by[func] = 1
  else
    by["(other)"] = (by["(other)"] or 0) + 1
  end
  CL.Note(kind, func)
end

--- Entries oldest first, as plain tables (copies).
function CL.Entries(limit)
  local out = {}
  local n = math.min(filled, limit or SIZE)
  for i = n - 1, 0, -1 do
    local e = ring[(head - 1 - i) % SIZE + 1]
    local c = {}
    for k, v in pairs(e) do
      c[k] = v
    end
    out[#out + 1] = c
  end
  return out
end

local function B(v)
  return v and "1" or "0"
end

--- One text line per entry, oldest first. Time is seconds before now.
function CL.Lines(limit)
  local now = GetTime and GetTime() or 0
  local list = CL.Entries(limit)
  local lines = {}
  for i = 1, #list do
    local e = list[i]
    lines[i] = string.format("-%.1fs %s%s cb=%s vis=%s park=%s mouse=%d/%d shown=%d pend=%d blk=%d drv=%s",
      math.max(0, now - e.t), e.ev, (e.d ~= nil and e.d ~= "") and (" " .. tostring(e.d)) or "",
      B(e.combat), B(e.vis), B(e.park), e.mouse, e.placed, e.shown, e.pend, e.blk, tostring(e.drv))
  end
  return lines
end

--- Counters in one line: combats seen, blocked actions by function, ESC wrapper state, cooldown fallbacks.
function CL.Summary()
  local Layout, Slots = Mod("Layout"), Mod("Slots")
  local names = {}
  for k in pairs(CL.blockedBy) do
    names[#names + 1] = k
  end
  table.sort(names)
  local parts = {}
  for i = 1, #names do
    parts[i] = names[i] .. "=" .. CL.blockedBy[names[i]]
  end
  local esc = "?"
  if Layout and Layout.EscStatus then
    local state, calls, cc, errs = Layout.EscStatus()
    esc = string.format("%s calls=%d combat=%d err=%d", tostring(state), calls or 0, cc or 0, errs or 0)
  end
  local st = Slots and Slots.Stats or {}
  local extra = {}
  local keys = {}
  for k in pairs(CL.counts) do
    keys[#keys + 1] = k
  end
  table.sort(keys)
  for i = 1, #keys do
    extra[i] = keys[i] .. "=" .. CL.counts[keys[i]]
  end
  return string.format("combats=%d blocked=%d%s esc=[%s] secretCd=%d/%d%s",
    CL.combats, CL.blocked, #parts > 0 and (" (" .. table.concat(parts, ",") .. ")") or "", esc,
    st.cdSecretSet or 0, st.cdSecretFail or 0, #extra > 0 and (" " .. table.concat(extra, " ")) or "")
end

--- The whole report: header, summary, timeline. Used by /bb combat copy and the "Report a problem" text.
function CL.Text(limit)
  local out = { "Combat timeline (v" .. tostring(BetterBackpack.Config and BetterBackpack.Config.VERSION or "?") .. "):",
    CL.Summary() }
  local lines = CL.Lines(limit)
  if #lines == 0 then
    out[#out + 1] = "(no combat events recorded yet)"
  end
  for i = 1, #lines do
    out[#out + 1] = lines[i]
  end
  return table.concat(out, "\n")
end

function CL.Clear()
  head, filled = 0, 0
  CL.combats, CL.blocked = 0, 0
  CL.blockedBy, CL.counts, CL.nFuncs = {}, {}, 0
  local Slots = Mod("Slots")
  if Slots and Slots.Stats then
    Slots.Stats.cdSecretSet, Slots.Stats.cdSecretFail = 0, 0
  end
end

--- Second look 0.3 s after combat started / ended: the secure driver and the re-sync have run by then, the first
--- snapshot (taken in the event itself) may still show the state from before.
local checkToken = 0
function CL.NoteLater(ev, detail, delay)
  if not (C_Timer and C_Timer.After) then
    return
  end
  checkToken = checkToken + 1
  local mine = checkToken
  C_Timer.After(delay or 0.3, function()
    if mine == checkToken then
      CL.Note(ev, detail)
    end
  end)
end
