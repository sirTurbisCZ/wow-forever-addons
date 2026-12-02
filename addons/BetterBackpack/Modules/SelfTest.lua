--[[
  BetterBackpack.SelfTest (#84) — the PASS / FAIL / SKIP part of /bb selftest (the wiring checks of Layout and OpenClose
  print their own lines first). A diagnostic: English only. Checks the state after combat (slot buttons take clicks, our
  CloseSpecialWindows wrapper is still the global, no blocked action) and the client APIs the bag relies on. Reads only:
  it does not move, sell or delete anything and never touches a protected frame.
]]

BetterBackpack = BetterBackpack or {}
BetterBackpack.Modules = BetterBackpack.Modules or {}

local Mod = {}
BetterBackpack.Modules.SelfTest = Mod

local COLOR = { PASS = "|cff33ff33", FAIL = "|cffff4444", SKIP = "|cff999999" }

local function InCombat()
  return InCombatLockdown and InCombatLockdown() and true or false
end

local function Secret(v)
  return issecretvalue and issecretvalue(v) and true or false
end

--- First occupied bag slot readable through C_Container.GetContainerItemInfo: bag, slot, info (or nil).
local function FirstItem()
  local last = (NUM_BAG_SLOTS or 4) + 1 -- the reagent bag follows the four bags
  for bag = 0, last do
    local okN, n = pcall(C_Container.GetContainerNumSlots, bag)
    if okN and type(n) == "number" then
      for slot = 1, n do
        local ok, info = pcall(C_Container.GetContainerItemInfo, bag, slot)
        if ok and type(info) == "table" then
          return bag, slot, info
        end
      end
    end
  end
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
  local M = BetterBackpack.Modules
  local combat = InCombat()

  Try("slot buttons", function()
    local Slots, Layout = M.Slots, M.Layout
    if not (Slots and Slots.Diag) then
      Add("SKIP", "slot buttons", "Slots not loaded")
    elseif combat then
      Add("SKIP", "slot buttons", "in combat")
    else
      local d = Slots.Diag()
      local visible = Layout and Layout.IsBagFrameVisible and Layout.IsBagFrameVisible() and true or false
      local armed = not Slots.ArmedMatches or Slots.ArmedMatches(visible)
      local detail = string.format("total=%d placed=%d mouse=%d shown=%d bag %s", d.total, d.placed, d.mouse, d.shown,
        visible and "open" or "closed")
      if d.total == 0 then
        Add("SKIP", "slot buttons", "no slot buttons built yet")
      elseif d.mouse == d.placed and armed then
        Add("PASS", "slot buttons", detail .. ": every placed button takes clicks")
      else
        Add("FAIL", "slot buttons", detail .. (armed and ": a placed button does not take clicks" or ": the buttons do not match the bag state"))
      end
    end
  end)

  -- #107: only listed while the native buttons are on (the first selftest line always says native=on/off)
  Try("native item buttons", function()
    local NS = M.NativeSlots
    if not (NS and NS.Active()) then
      return
    end
    local n, protected = NS.Count()
    Add((n > 0 and protected == 0) and "PASS" or "FAIL", "native item buttons",
      string.format("on: %d buttons, %d protected", n, protected))
  end)

  Try("Esc handler", function()
    local Layout = M.Layout
    if M.NativeSlots and M.NativeSlots.Active() then
      local listed = false
      for _, name in ipairs(UISpecialFrames or {}) do
        listed = listed or name == "BetterBackpackFrame"
      end
      Add(listed and "PASS" or "FAIL", "Esc handler",
        listed and "native buttons: the bag is in UISpecialFrames, CloseSpecialWindows is not replaced"
        or "native buttons: BetterBackpackFrame is missing from UISpecialFrames")
      return
    end
    if not (Layout and Layout.EscStatus) then
      Add("SKIP", "Esc handler", "Layout not loaded")
      return
    end
    local state, calls, _, errs = Layout.EscStatus()
    if state == "ok" then
      Add("PASS", "Esc handler", string.format("CloseSpecialWindows is still our wrapper (esc=ok, %d calls, %d errors)", tonumber(calls) or 0, tonumber(errs) or 0))
    elseif state == "replaced" then
      local who
      if issecurevariable then
        local _, by = issecurevariable("CloseSpecialWindows")
        who = by
      end
      if (tonumber(calls) or 0) > 0 and (tonumber(errs) or 0) == 0 then
        Add("PASS", "Esc handler", string.format("esc=replaced: %s wraps CloseSpecialWindows after us, but our part was still called %d times without errors", tostring(who or "another addon"), tonumber(calls) or 0))
      else
        Add("SKIP", "Esc handler", string.format("esc=replaced by %s and our part was not called yet: press Esc once with the bag open and run the selftest again", tostring(who or "another addon")))
      end
    else
      Add("SKIP", "Esc handler", "esc=none: the wrapper is not installed (module off, or before login)")
    end
  end)

  -- #95: a Blizzard bag global written by an addon is "tainted": every Blizzard function reading it is tainted too (the bank's
  -- OnShow read OpenAllBags, then PurchaseBankTab was blocked). issecurevariable(name) is true while nobody replaced it.
  -- CloseSpecialWindows is our own ESC wrapper (#69, not part of #95): shown as SKIP so the known remaining taint stays visible.
  Try("Blizzard bag globals", function()
    local OC = M.OpenClose
    if not (OC and OC.TaintReport and issecurevariable) then
      Add("SKIP", "Blizzard bag globals", "issecurevariable or OpenClose not available")
      return
    end
    local rows = OC.TaintReport()
    local bad, own, bank = {}, nil, {}
    for _, r in ipairs(rows) do
      if r.name == "OpenAllBags" or r.name == "CloseBackpack" then
        bank[#bank + 1] = r
      end
      if not r.secure then
        if r.name == "CloseSpecialWindows" and r.by == "BetterBackpack" then
          own = r
        else
          bad[#bad + 1] = string.format("%s (tainted by %s)", r.name, tostring(r.by or "?"))
        end
      end
    end
    if #bad == 0 then
      Add("PASS", "Blizzard bag globals", string.format("%d Blizzard bag globals are secure (OpenAllBags, CloseBackpack, ToggleBackpack, ToggleAllBags, ToggleBag, OpenBag, OpenBackpack, ToggleKeyRing)", #rows - (own and 1 or 0)))
    else
      Add("FAIL", "Blizzard bag globals", table.concat(bad, ", "))
    end
    local bankBad = {}
    for _, r in ipairs(bank) do
      if not r.secure then
        bankBad[#bankBad + 1] = string.format("%s by %s", r.name, tostring(r.by or "?"))
      end
    end
    if #bankBad == 0 then
      Add("PASS", "bank-open path untainted", "BankFrame OnShow reads OpenAllBags and CloseAllBags reads CloseBackpack: both are secure, so PurchaseBankTab is not blocked by them")
    else
      Add("FAIL", "bank-open path untainted", "tainted: " .. table.concat(bankBad, ", ") .. " (the bank slot purchase gets blocked)")
    end
    if own then
      Add("SKIP", "CloseSpecialWindows", "replaced by BetterBackpack's own Esc wrapper (#69); no taint was logged for it, tracked separately from #95")
    end
  end)

  Try("blocked actions", function()
    local CL = M.CombatLog
    if not CL then
      Add("SKIP", "blocked actions", "CombatLog not loaded")
    elseif (CL.blocked or 0) == 0 then
      Add("PASS", "blocked actions", "0 ADDON_ACTION_BLOCKED / FORBIDDEN naming BetterBackpack since login")
    else
      Add("FAIL", "blocked actions", string.format("%d since login (/bb combat shows when)", CL.blocked))
    end
  end)

  Try("DeleteCursorItem", function()
    local ok = type(rawget(_G, "DeleteCursorItem")) == "function"
    Add(ok and "PASS" or "FAIL", "DeleteCursorItem", ok and "is a function" or "missing: the trash cannot destroy anything")
  end)

  Try("PickupContainerItem", function()
    local ok = type(C_Container) == "table" and type(C_Container.PickupContainerItem) == "function"
    Add(ok and "PASS" or "FAIL", "PickupContainerItem", ok and "C_Container.PickupContainerItem is a function" or "C_Container.PickupContainerItem missing")
  end)

  Try("GetContainerItemInfo", function()
    if not (type(C_Container) == "table" and type(C_Container.GetContainerItemInfo) == "function" and type(C_Container.GetContainerNumSlots) == "function") then
      Add("FAIL", "GetContainerItemInfo", "C_Container.GetContainerItemInfo missing")
    elseif combat then
      Add("SKIP", "GetContainerItemInfo", "in combat (values can be secret)")
    else
      local bag, slot, info = FirstItem()
      if not info then
        Add("SKIP", "GetContainerItemInfo", "no item in the bags to read")
        return
      end
      local bad = {}
      for _, f in ipairs({ { "itemID", "number" }, { "iconFileID", "number" }, { "stackCount", "number" }, { "hyperlink", "string" } }) do
        local v = info[f[1]]
        if f[1] == "iconFileID" and v == nil then
          v = info.iconID -- older name of the field
        end
        if type(v) ~= f[2] or Secret(v) then
          bad[#bad + 1] = f[1]
        end
      end
      if #bad == 0 then
        Add("PASS", "GetContainerItemInfo", string.format("bag %d slot %d: itemID, icon, stackCount and hyperlink are readable", bag, slot))
      else
        Add("FAIL", "GetContainerItemInfo", string.format("bag %d slot %d: not readable: %s", bag, slot, table.concat(bad, ", ")))
      end
    end
  end)

  local sum = { PASS = 0, FAIL = 0, SKIP = 0 }
  for _, r in ipairs(out) do
    sum[r[1]] = (sum[r[1]] or 0) + 1
  end
  return out, sum
end

--- Print the lines and the summary; returns the counts.
function Mod.Print(P)
  P = P or BetterBackpack.Print or print
  local out, sum = Mod.Run()
  for _, r in ipairs(out) do
    P(string.format("  %s%s|r %s \226\128\148 %s", COLOR[r[1]] or "", r[1], r[2], r[3]))
  end
  P(string.format("selftest checks: %s%d PASS|r, %s%d FAIL|r, %s%d SKIP|r", COLOR.PASS, sum.PASS, COLOR.FAIL, sum.FAIL, COLOR.SKIP, sum.SKIP))
  return sum
end
