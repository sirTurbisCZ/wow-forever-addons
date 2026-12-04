--[[
  Auctionwell.BuyItem — buying one auction of gear or another single item at its buyout. Two clicks:
  the first only arms (no server call), the second calls PlaceBid directly, with the amount that was shown.
  IDLE -> ARMED -> PLACING -> IDLE.
]]

Auctionwell = Auctionwell or {}

local BuyItem = {}
Auctionwell.BuyItem = BuyItem

local Ledger = Auctionwell.Ledger
local Number = Auctionwell.Money.Number
local Search = Auctionwell.Search
local T = Auctionwell.Lang.T

local ARM, ARM_BIG, BIG = 0.35, 1, 10000
local FRESH = 20
local TIMEOUT = 10

local state = "IDLE"
local order -- { seq, auctionID, amount, key, name, since }
local used = {} -- auctions already bought from the current answer
local token = 0
local listeners = {}

function BuyItem.State()
  return state, order
end

function BuyItem.OnChange(fn)
  listeners[#listeners + 1] = fn
end

local function Notify(message)
  for _, fn in ipairs(listeners) do
    local ok, err = pcall(fn, state, message)
    if not ok then
      Auctionwell.RecordError("buyitem", err)
    end
  end
end

local function Enter(new)
  state = new
  token = token + 1
  if new == "IDLE" then
    order = nil
  end
  return token
end

local function Set(new, message)
  Enter(new)
  Notify(message)
end

--- Why this auction cannot be bought, or nil.
function BuyItem.Check(result, row)
  if not Search.IsOpen() then
    return T("open the auction house first")
  end
  if Auctionwell.Buy.State() ~= "IDLE" or Auctionwell.Sell.State() ~= "IDLE" then
    return T("wait for the previous action")
  end
  if not row or not row.buyout or row.buyout <= 0 then
    return T("this auction has no buyout price")
  end
  if row.own then
    return T("this is your own auction")
  end
  if (row.qty or 1) ~= 1 then
    return T("a stack of single items cannot be bought here yet")
  end
  if not result or not row.key or used[row.auctionID] then
    return T("search again")
  end
  if row.buyout > (GetMoney() or 0) then
    return T("not enough money")
  end
  local free = Ledger.Free()
  if free and row.buyout > free then
    return T("over the trading limit")
  end
end

--- First click: remember what is to be bought. Returns false and why ("stale": search again).
function BuyItem.Arm(result, row)
  if state ~= "IDLE" and state ~= "ARMED" then
    return false
  end
  local why = BuyItem.Check(result, row)
  if why then
    return false, why
  end
  if GetTime() - result.at > FRESH then
    return false, "stale"
  end
  order = { seq = result.seq, auctionID = row.auctionID, amount = row.buyout, key = row.key, name = row.name, since = GetTime() }
  Set("ARMED")
  return true
end

function BuyItem.Cancel()
  if state == "ARMED" then
    Set("IDLE")
  end
end

local function Record(pending)
  Ledger.DB().pendingBid = nil
  Ledger.Buy(pending.key, 1, pending.amount, pending.name)
  Auctionwell.Print(string.format(T("bought %s for %s (arrives by mail)"), pending.name or "?",
    Auctionwell.Money.Format(pending.amount)))
end

function BuyItem.Unknown()
  local pending = Ledger.DB().pendingBid
  if pending then
    Record(pending)
    Auctionwell.Print(T("the purchase had no answer: counted as bought, check your mail"))
  end
  if state == "PLACING" then
    Set("IDLE")
  end
end

--- Second click. `result` and `row` are what is on screen now: they must still be what was armed.
function BuyItem.Place(result, row)
  if state ~= "ARMED" or GetTime() - order.since < (order.amount >= BIG and ARM_BIG or ARM) then
    return false
  end
  if not result or not row or result.seq ~= order.seq or row.auctionID ~= order.auctionID or row.buyout ~= order.amount
    or BuyItem.Check(result, row) then
    Set("IDLE", T("the list changed: click again"))
    return false
  end
  local auctionID, amount = order.auctionID, order.amount
  Ledger.DB().pendingBid = { id = auctionID, key = order.key, name = order.name, amount = amount, t = time() }
  used[auctionID] = true
  local mine = Enter("PLACING")
  C_Timer.After(TIMEOUT, function()
    if state == "PLACING" and token == mine then
      BuyItem.Unknown()
    end
  end)
  C_AuctionHouse.PlaceBid(auctionID, amount)
  if state == "PLACING" then
    Notify()
  end
  return true
end

local function OnEvent(_, event, a)
  if event == "AUCTION_HOUSE_SHOW" then
    used = {}
    if state == "IDLE" then
      BuyItem.Unknown()
    end
  elseif event == "AUCTION_HOUSE_CLOSED" then
    BuyItem.Cancel()
  elseif state ~= "PLACING" then
    return
  elseif event == "AUCTION_HOUSE_PURCHASE_COMPLETED" then
    local pending = Ledger.DB().pendingBid
    if pending and Number(a) == pending.id then
      Record(pending)
      Set("IDLE", T("bought: arrives by mail"))
    end
  elseif event == "AUCTION_HOUSE_SHOW_ERROR" then
    used = {} -- nothing was bought: the auction may be tried again after a new search
    Ledger.DB().pendingBid = nil
    Set("IDLE", T("the purchase failed: nothing bought"))
  elseif event == "ADDON_ACTION_BLOCKED" or event == "ADDON_ACTION_FORBIDDEN" then
    local ok, mine = pcall(function()
      return a == "Auctionwell"
    end)
    if ok and mine then
      used = {}
      Ledger.DB().pendingBid = nil
      Set("IDLE", T("the game blocked the purchase: nothing bought"))
    end
  end
end

local events = CreateFrame("Frame")
for _, e in ipairs({
  "AUCTION_HOUSE_SHOW", "AUCTION_HOUSE_CLOSED", "AUCTION_HOUSE_PURCHASE_COMPLETED", "AUCTION_HOUSE_SHOW_ERROR",
  "ADDON_ACTION_BLOCKED", "ADDON_ACTION_FORBIDDEN",
}) do
  pcall(events.RegisterEvent, events, e)
end
events:SetScript("OnEvent", function(...)
  local ok, err = pcall(OnEvent, ...)
  if not ok then
    Auctionwell.RecordError("buyitem", err)
  end
end)
