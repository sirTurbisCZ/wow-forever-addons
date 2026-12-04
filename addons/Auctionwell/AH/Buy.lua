--[[
  Auctionwell.Buy — buying a commodity, one click per step: ask the price, then confirm it.
  Nothing here runs without the player's click except cancelling. IDLE -> QUOTING -> QUOTED -> BUYING -> IDLE.
]]

Auctionwell = Auctionwell or {}

local Buy = {}
Auctionwell.Buy = Buy

local Ledger = Auctionwell.Ledger
local Market = Auctionwell.Market
local Number = Auctionwell.Money.Number
local Search = Auctionwell.Search
local T = Auctionwell.Lang.T

local ARM = 0.35 -- the confirm button must be shown this long: a double click does not buy
local ARM_BIG, BIG = 1, 10000 -- from 1 gold a full second
local FRESH = 20 -- seconds a search result may be used for buying
local QUOTE_TIMEOUT = 10
local CONFIRM_TIMEOUT = 60
local DURATION = 2 -- 24 hours, for the deposit estimate

local state = "IDLE"
local order -- { itemID, qty, shown, total, since }
local token = 0
local listeners = {}
local staleUntil = 0 -- a price asked for and cancelled may still arrive

--- Into the diagnostic log, so a refused or unanswered step can be told apart from the saved file.
local function Note(...)
  if Auctionwell.Probe and Auctionwell.Probe.Log then
    Auctionwell.Probe.Log(...)
  end
end

-- StartCommoditiesPurchase and ConfirmCommoditiesPurchase are called directly, first thing in the click: no pcall,
-- no hooks and no redraw before them (the client blocked buying with those in the way). Verified in game with a mouse click, 0.4.2.

function Buy.State()
  return state, order
end

function Buy.OnChange(fn)
  listeners[#listeners + 1] = fn
end

local function Notify(new, message)
  for _, fn in ipairs(listeners) do
    local ok, err = pcall(fn, new, message)
    if not ok then
      Auctionwell.RecordError("buy", err)
    end
  end
end

--- Change the state without telling anyone yet; returns the token of this state.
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
  Notify(new, message)
end

--- Price of the cheapest `qty` units of the others; nil when fewer are offered.
function Buy.Estimate(result, qty)
  local tiers = {}
  for i, t in ipairs(result.tiers) do
    tiers[i] = t
  end
  table.sort(tiers, function(a, b)
    return a.price < b.price
  end)
  local left, total = qty, 0
  for _, t in ipairs(tiers) do
    local n = math.min(left, t.qty)
    total, left = total + n * t.price, left - n
    if left <= 0 then
      return total
    end
  end
end

--- Expected result of buying `qty` units for `cost` and selling at `reference` after the cut:
--- profit in copper and in percent of the money put in. A lost deposit would come off this.
function Buy.Profit(reference, qty, cost)
  if not reference or not cost or cost <= 0 then
    return nil
  end
  local income = qty * reference - math.ceil(qty * reference * Ledger.CUT)
  return income - cost, math.floor((income - cost) / cost * 100 + 0.5)
end

--- The highest price per unit worth paying for resale (SPEC part 6) and the selling price it assumes;
--- nil without a 3-day average.
function Buy.MaxPrice(result)
  local history = Auctionwell.History.Get(Auctionwell.ItemKey.Commodity(result.itemID))
  local average = history and history.average
  if not average then
    return nil
  end
  local cfg = Auctionwell.Config.GetProfile().buy
  local deposit = 0
  if C_AuctionHouse.CalculateCommodityDeposit then
    local ok, d = pcall(C_AuctionHouse.CalculateCommodityDeposit, result.itemID, DURATION, 1)
    deposit = ok and Number(d) or 0
  end
  local function Limit(reference)
    return math.floor(math.min(cfg.pct * reference,
      reference * (1 - Ledger.CUT) - deposit - math.max(cfg.minProfit, cfg.minProfitPct * reference)))
  end
  -- the market without the offers being judged, so a falling market lowers the limit
  local rest = {}
  for _, t in ipairs(result.tiers) do
    if t.price > Limit(average) then
      rest[#rest + 1] = t
    end
  end
  local now = Market.Snapshot(rest)
  local reference = math.min(average, now or average)
  return math.max(0, Limit(reference)), reference
end

--- Why `total` cannot be spent, or nil.
local function Refusal(total)
  if total > (GetMoney() or 0) then
    return T("not enough money")
  end
  local free = Ledger.Free()
  if free and total > free then
    return T("over the trading limit")
  end
end

local function Abort(message)
  if state == "QUOTING" then
    staleUntil = GetTime() + QUOTE_TIMEOUT
  end
  if C_AuctionHouse.CancelCommoditiesPurchase then
    Note("buy cancel", state)
    C_AuctionHouse.CancelCommoditiesPurchase()
  end
  Set("IDLE", message)
end

--- First click: ask the server for the price. Returns false and a message when nothing was sent.
function Buy.Start(result, qty)
  if state ~= "IDLE" or (Auctionwell.BuyItem and Auctionwell.BuyItem.State() == "PLACING") then
    return false, T("a purchase is already running")
  end
  if not Search.IsOpen() then
    return false, T("open the auction house first")
  end
  if GetTime() < staleUntil then
    return false, T("wait a moment: the previous price is still on its way")
  end
  if not result or GetTime() - (result.at or 0) > FRESH then
    return false, "stale"
  end
  local shown = qty and qty > 0 and qty == math.floor(qty) and Buy.Estimate(result, qty)
  if not shown then
    return false, T("not that many on sale")
  end
  local why = Refusal(shown)
  if why then
    return false, why
  end
  order = { itemID = result.itemID, qty = qty, shown = shown }
  local mine = Enter("QUOTING")
  C_Timer.After(QUOTE_TIMEOUT, function()
    if state == "QUOTING" and token == mine then
      Abort(T("the server did not send a price"))
    end
  end)
  Note("buy call", "StartCommoditiesPurchase", result.itemID, qty)
  C_AuctionHouse.StartCommoditiesPurchase(result.itemID, qty)
  if state == "IDLE" then -- refused inside the call
    return false, T("the game blocked the purchase: nothing bought")
  end
  Notify(state)
  return true
end

--- Second click.
function Buy.Confirm()
  if state ~= "QUOTED" or GetTime() - order.since < (order.total >= BIG and ARM_BIG or ARM) then
    return false
  end
  local why = Refusal(order.total)
  if why then
    Abort(why)
    return false
  end
  Ledger.DB().pendingBuy = { id = order.itemID, qty = order.qty, total = order.total, t = time() }
  local itemID, qty = order.itemID, order.qty
  local mine = Enter("BUYING")
  C_Timer.After(CONFIRM_TIMEOUT, function()
    if state == "BUYING" and token == mine then
      Buy.Unknown()
    end
  end)
  Note("buy call", "ConfirmCommoditiesPurchase", itemID, qty)
  C_AuctionHouse.ConfirmCommoditiesPurchase(itemID, qty)
  if state == "BUYING" then
    Notify(state)
  end
  return true
end

--- Drop a quote that has not been confirmed.
function Buy.Cancel()
  if state == "QUOTING" or state == "QUOTED" then
    Abort()
  end
end

local function Record(pending)
  Ledger.DB().pendingBuy = nil
  local key = Auctionwell.ItemKey.Commodity(pending.id)
  Ledger.Buy(key, pending.qty, pending.total)
  if Auctionwell.History.Bought then
    Auctionwell.History.Bought(key, pending.qty)
  end
end

--- The outcome of a confirmed purchase cannot be known: count it as bought (the safe side for the limit).
function Buy.Unknown()
  local pending = Ledger.DB().pendingBuy
  local message
  if pending then
    Record(pending)
    message = string.format(T("a purchase of %d units had no answer: counted as bought, check your mail"), pending.qty)
    Auctionwell.Print(message)
  end
  if state ~= "IDLE" then
    Set("IDLE", message)
  end
end

local function OnEvent(_, event, a, b)
  if event == "ADDON_ACTION_BLOCKED" or event == "ADDON_ACTION_FORBIDDEN" then
    local ok, mine = pcall(function()
      return a == "Auctionwell"
    end)
    if ok and mine and state ~= "IDLE" then
      Ledger.DB().pendingBuy = nil -- the call never reached the server
      Set("IDLE", T("the game blocked the purchase: nothing bought"))
    end
    return
  end
  if state ~= "IDLE" and event:find("^COMMODITY_") then
    Note(event, state, a, b)
  end
  if event == "AUCTION_HOUSE_SHOW" then
    if state == "IDLE" then
      Buy.Unknown() -- a purchase left over from before a /reload or disconnect
    end
  elseif event == "AUCTION_HOUSE_CLOSED" then
    Buy.Cancel()
  elseif event == "COMMODITY_PRICE_UPDATED" and (state == "QUOTING" or state == "QUOTED") then
    local unit, total = Number(a), Number(b)
    -- the event names no item: a price that does not fit our quantity belongs to an older question
    if unit and total and math.abs(unit * order.qty - total) >= order.qty then
      return
    end
    staleUntil = 0
    if not total or total > order.shown then
      Abort(T("the price went up: nothing bought, search again"))
      return
    end
    local why = Refusal(total)
    if why then
      Abort(why)
      return
    end
    if state == "QUOTING" or total ~= order.total then
      order.total, order.since = total, GetTime()
      Set("QUOTED")
    end
  elseif event == "COMMODITY_PRICE_UNAVAILABLE" and (state == "QUOTING" or state == "QUOTED") then
    Abort(T("these units are no longer on sale"))
  elseif event == "COMMODITY_PURCHASE_SUCCEEDED" and state == "BUYING" then
    local pending = Ledger.DB().pendingBuy
    local message
    if pending then
      Record(pending)
      message = string.format(T("bought %d for %s (arrives by mail)"), pending.qty, Auctionwell.Money.Format(pending.total))
      local name = Auctionwell.Book and Auctionwell.Book.Name(pending.id)
      if name then
        message = name .. ": " .. message
      end
      Auctionwell.Print(message)
    end
    Set("IDLE", message)
  elseif event == "COMMODITY_PURCHASE_FAILED" and state == "BUYING" then
    Ledger.DB().pendingBuy = nil
    Set("IDLE", T("the purchase failed: nothing bought"))
  elseif event == "COMMODITY_PURCHASE_FAILED" and state ~= "IDLE" then
    Abort(T("the purchase failed: nothing bought"))
  end
end

local events = CreateFrame("Frame")
for _, e in ipairs({
  "AUCTION_HOUSE_SHOW", "AUCTION_HOUSE_CLOSED", "COMMODITY_PRICE_UPDATED", "COMMODITY_PRICE_UNAVAILABLE",
  "COMMODITY_PURCHASE_SUCCEEDED", "COMMODITY_PURCHASE_FAILED", "ADDON_ACTION_BLOCKED", "ADDON_ACTION_FORBIDDEN",
}) do
  pcall(events.RegisterEvent, events, e)
end
events:SetScript("OnEvent", function(...)
  local ok, err = pcall(OnEvent, ...)
  if not ok then
    Auctionwell.RecordError("buy", err)
  end
end)
