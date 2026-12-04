--[[
  Auctionwell.Sell — posting a commodity and cancelling an auction, one click each.
  PostCommodity, ConfirmPostCommodity and CancelAuction are called directly, first thing in the click.
  Auctions posted here are remembered with their deposit, so lost deposits raise the floor price.
  AuctionwellCharDB.posts[auctionID] = { k, name, qty, price, deposit, t, cancelled }
]]

Auctionwell = Auctionwell or {}

local Sell = {}
Auctionwell.Sell = Sell

local Ledger = Auctionwell.Ledger
local Number = Auctionwell.Money.Number
local Search = Auctionwell.Search
local T = Auctionwell.Lang.T

local ARM = 0.35
local TIMEOUT = 30
local MAX_BAG = 4

local state = "IDLE" -- IDLE, POSTING, WARNED, CANCELLING
local job
local token = 0
local listeners = {}

function Sell.State()
  return state, job
end

function Sell.OnChange(fn)
  listeners[#listeners + 1] = fn
end

local function Notify(message)
  for _, fn in ipairs(listeners) do
    local ok, err = pcall(fn, state, message)
    if not ok then
      Auctionwell.RecordError("sell", err)
    end
  end
end

local function Enter(new)
  state = new
  token = token + 1
  if new == "IDLE" then
    job = nil
  end
  return token
end

local function Set(new, message)
  Enter(new)
  Notify(message)
end

local function Note(...)
  if Auctionwell.Probe and Auctionwell.Probe.Log then
    Auctionwell.Probe.Log(...)
  end
end

local function Expire(mine, message)
  C_Timer.After(TIMEOUT, function()
    if token == mine and state == "POSTING" then
      Set("IDLE", message)
      Auctionwell.Owned.Refresh()
    end
  end)
end

-- set below: ends a cancel that got no clear answer
local ExpireCancel

local function Posts()
  local db = Ledger.DB()
  db.posts = db.posts or {}
  return db.posts
end
Sell.Posts = Posts

---------------------------------------------------------------------------
-- Bags
---------------------------------------------------------------------------

local function Stacks(itemID)
  local size = C_Item and C_Item.GetItemMaxStackSizeByID and Number(C_Item.GetItemMaxStackSizeByID(itemID))
  return not size or size > 1
end

--- The goods in the bags that may be sold, by name. Commodities are stacked up per item; gear and other single
--- items are listed per variant (`single`). { key, itemID, count, bag, slot, icon, name, quality, single }
function Sell.Bags()
  local byKey, list = {}, {}
  for bag = 0, MAX_BAG do
    for slot = 1, C_Container.GetContainerNumSlots(bag) or 0 do
      local info = C_Container.GetContainerItemInfo(bag, slot)
      if info and info.itemID and not info.isBound then
        local key, name, single
        if Stacks(info.itemID) then
          key = Auctionwell.ItemKey.Commodity(info.itemID)
        else
          local _, full = Auctionwell.ItemKey.Link(info.hyperlink)
          key, name, single = full and Auctionwell.ItemKey.Item(info.itemID, full), full, true
        end
        if key then
          -- single items are listed copy by copy: an enchanted one must never go for a plain one
          local uid = single and (bag .. ":" .. slot) or key
          local entry = byKey[uid]
          if not entry then
            entry = {
              uid = uid, link = single and info.hyperlink or nil,
              key = key, single = single, itemID = info.itemID, count = 0, bag = bag, slot = slot,
              icon = info.iconFileID, quality = info.quality, name = name or Auctionwell.Book.Name(info.itemID),
            }
            byKey[uid] = entry
            list[#list + 1] = entry
          end
          entry.count = entry.count + (info.stackCount or 1)
        end
      end
    end
  end
  table.sort(list, function(a, b)
    return a.name < b.name
  end)
  return list
end

--- The slot still holds what the entry says (for gear: the same variant).
local function SlotHolds(entry, bag, slot)
  if C_Container.GetContainerItemID(bag, slot) ~= entry.itemID then
    return false
  end
  if not entry.single then
    return true
  end
  local info = C_Container.GetContainerItemInfo(bag, slot)
  return info ~= nil and info.hyperlink == entry.link
end

function Sell.VendorPrice(itemID)
  if not GetItemInfo then
    return 0
  end
  return Number((select(11, GetItemInfo(itemID)))) or 0
end

function Sell.Floor(itemID, qty, key)
  return Ledger.Floor(key or Auctionwell.ItemKey.Commodity(itemID), qty, Sell.VendorPrice(itemID))
end

--- The floor an auction would have after cancelling it: its deposit would be lost.
function Sell.FloorAfterCancel(a)
  local floor = Sell.Floor(a.itemID, a.qty, a.key)
  local post = Ledger.DB().posts and Ledger.DB().posts[a.id]
  local pool = Ledger.DB().pools[a.key or Auctionwell.ItemKey.Commodity(a.itemID)]
  if post and pool and pool.u > 0 then
    local after = (pool.c + pool.s + post.deposit) / pool.u
    floor = math.max(floor, math.ceil(after / (1 - Ledger.CUT)))
  end
  return floor
end

function Sell.Deposit(itemID, duration, qty)
  if not C_AuctionHouse.CalculateCommodityDeposit then
    return 0
  end
  local ok, d = pcall(C_AuctionHouse.CalculateCommodityDeposit, itemID, duration, qty)
  return ok and Number(d) or 0
end

--- The price to offer: one copper under the cheapest other seller, never under the floor.
--- Returns price, "undercut" | "floor" (others are cheaper than the floor) | "alone" (nobody else sells).
function Sell.Suggest(itemID, qty, result, average, key)
  local floor = Sell.Floor(itemID, qty, key)
  local low = result and result.low
  if not low then
    return math.max(floor, average or 0), "alone"
  end
  if low - 1 < floor then
    return floor, "floor"
  end
  return low - 1, "undercut"
end

--- The price for a chosen strategy: "undercut" the cheapest other seller by one copper, "match" it, ask the
--- "average", or the "floor". Never under the floor. Returns price, how ("floor" when it had to be raised,
--- "alone" when nobody else sells), or nil for "average" without an average.
function Sell.Price(strategy, itemID, qty, result, average, key)
  local floor = Sell.Floor(itemID, qty, key)
  local low = result and result.low
  local price
  if strategy == "floor" then
    return floor
  elseif strategy == "average" then
    price = average
  elseif not low then
    return math.max(floor, average or 0), "alone"
  elseif strategy == "match" then
    price = low
  else
    price = low - 1
  end
  if not price then
    return nil
  end
  if price < floor then
    return floor, "floor"
  end
  return price
end

--- Is it worth putting on the auction at all? `price` is the one in the form.
--- Returns kind, net, vendor, floor: "vendor" (a vendor pays at least as much), "loss" (others sell under the floor),
--- "ok", or nil without a price to judge. `net` is what one unit brings after the cut at the price that would sell.
function Sell.Verdict(itemID, qty, price, result, key)
  local sells = result and result.low and math.max(1, result.low - 1)
  if price and (not sells or price < sells) then
    sells = price
  end
  if not sells then
    return nil
  end
  local net = sells - math.ceil(sells * Ledger.CUT)
  local vendor, floor = Sell.VendorPrice(itemID), Sell.Floor(itemID, qty, key)
  if vendor > 0 and net <= vendor then
    return "vendor", net, vendor, floor
  end
  if sells < floor then
    return "loss", net, vendor, floor
  end
  return "ok", net, vendor, floor
end

---------------------------------------------------------------------------
-- Posting
---------------------------------------------------------------------------

function Sell.EntryDeposit(entry, duration, qty)
  if not entry.single then
    return Sell.Deposit(entry.itemID, duration, qty)
  end
  if not C_AuctionHouse.CalculateItemDeposit then
    return 0
  end
  local ok, d = pcall(C_AuctionHouse.CalculateItemDeposit, ItemLocation:CreateFromBagAndSlot(entry.bag, entry.slot), duration, 1)
  return ok and Number(d) or 0
end

--- Why this cannot be posted, or nil.
function Sell.Check(entry, qty, price, duration)
  if not Search.IsOpen() then
    return T("open the auction house first")
  end
  if not entry or not qty or qty < 1 or qty ~= math.floor(qty) or qty > entry.count
    or not SlotHolds(entry, entry.bag, entry.slot) or (entry.single and qty ~= 1) then
    return T("not that many in the bags")
  end
  if not price or price < 1 then
    return T("set a price")
  end
  if price < Sell.Floor(entry.itemID, qty, entry.key) then
    return T("below the floor price: you would lose money")
  end
  if entry.single and C_AuctionHouse.IsSellItemValid
    and not C_AuctionHouse.IsSellItemValid(ItemLocation:CreateFromBagAndSlot(entry.bag, entry.slot), false) then
    return T("the auction house does not take this item (damaged?)")
  end
  if Sell.EntryDeposit(entry, duration, qty) > (GetMoney() or 0) then
    return T("not enough money for the deposit")
  end
end

local function Remember(auctionID)
  Posts()[auctionID] = { sc = Auctionwell.Scope.Letter(), k = job.key, name = job.name, qty = job.qty, price = job.price, deposit = job.deposit, t = time() }
end

--- The form changed: a warned post must not be confirmed any more.
function Sell.Abort()
  if state == "WARNED" then
    Set("IDLE")
  end
end

--- The player's click. Returns false and why when nothing was sent.
function Sell.Post(entry, qty, price, duration)
  if state == "WARNED" then
    if GetTime() - job.since < ARM then
      return false
    end
    local a = job.args
    -- the confirm uses the location of the first click: it must still hold the same item
    local there = C_Item and C_Item.GetItemID and a[1] and C_Item.GetItemID(a[1])
    if (C_Item and C_Item.GetItemID and there ~= job.itemID) or not SlotHolds(job.entry, job.entry.bag, job.entry.slot)
      or not entry or entry.key ~= job.key or qty ~= job.qty or price ~= job.price or duration ~= a[2]
      or Sell.Check(entry, qty, price, duration) then
      Set("IDLE")
      return false, T("something changed: check the form and post again")
    end
    local mine = Enter("POSTING")
    Expire(mine, T("no answer to the post: check your auctions"))
    if job.entry.single then
      C_AuctionHouse.ConfirmPostItem(a[1], a[2], 1, nil, a[4])
    else
      C_AuctionHouse.ConfirmPostCommodity(a[1], a[2], a[3], a[4])
    end
    Notify()
    return true
  end
  if state ~= "IDLE" then
    return false, T("wait for the previous action")
  end
  local why = Sell.Check(entry, qty, price, duration)
  if why then
    return false, why
  end
  local location = ItemLocation:CreateFromBagAndSlot(entry.bag, entry.slot)
  job = { itemID = entry.itemID, key = entry.key, entry = entry, name = entry.name, qty = qty, price = price,
    deposit = Sell.EntryDeposit(entry, duration, qty) }
  local mine = Enter("POSTING")
  Expire(mine, T("no answer to the post: check your auctions")) -- before the call: an error must not leave it stuck
  Note("sell call", entry.single and "PostItem" or "PostCommodity", entry.itemID, qty, price)
  local needsConfirm
  if entry.single then
    needsConfirm = C_AuctionHouse.PostItem(location, duration, 1, nil, price) -- buyout only, no start bid
  else
    needsConfirm = C_AuctionHouse.PostCommodity(location, duration, qty, price)
  end
  if state ~= "POSTING" or token ~= mine then
    return true -- answered inside the call
  end
  if needsConfirm then
    job.args, job.since = { location, duration, qty, price }, GetTime()
    Set("WARNED", T("the game warns about this price: click again to post"))
    return true
  end
  Notify()
  return true
end

---------------------------------------------------------------------------
-- Cancelling
---------------------------------------------------------------------------

--- The player's click on an own auction.
function Sell.Cancel(auction)
  if state ~= "IDLE" then
    return false, T("wait for the previous action")
  end
  if not Search.IsOpen() then
    return false, T("open the auction house first")
  end
  if not auction or auction.sold or not C_AuctionHouse.CanCancelAuction(auction.id) then
    return false, T("this auction cannot be cancelled (list refreshed)")
  end
  local fee = C_AuctionHouse.GetCancelCost and Number(C_AuctionHouse.GetCancelCost(auction.id)) or 0
  if fee > (GetMoney() or 0) then
    return false, T("not enough money")
  end
  job = { id = auction.id, itemID = auction.itemID, key = auction.key, qty = auction.qty, fee = fee }
  local mine = Enter("CANCELLING")
  ExpireCancel(mine)
  Note("sell call", "CancelAuction", auction.id)
  C_AuctionHouse.CancelAuction(auction.id)
  if state == "CANCELLING" and token == mine then
    Notify()
  end
  return true
end

--- The deposit share of the unsold units, plus the cancel fee.
local function Cancelled()
  local post = Posts()[job.id]
  local lost = job.fee
  local key = job.key or Auctionwell.ItemKey.Commodity(job.itemID)
  if post and not post.cancelled then
    lost = lost + math.floor(post.deposit * math.min(job.qty, post.qty) / post.qty + 0.5)
    post.cancelled = true -- the "cancelled" mail must not count it again
  elseif not post then
    -- posted elsewhere: a marker, so its "cancelled" mail is not charged to another auction of the item
    Posts()[job.id] = { k = key, name = Auctionwell.Book.Name(job.itemID), qty = job.qty, price = 0, deposit = 0, t = time(), cancelled = true }
  end
  Ledger.Lose(key, lost, job.qty)
end

local function Listed(id)
  for _, a in ipairs((Auctionwell.Owned.List())) do
    if a.id == id and not a.sold then
      return true
    end
  end
  return false
end

local function Done()
  Cancelled()
  Set("IDLE", T("cancelled: the items come back by mail"))
end

--- The cancel event names no auction, so it is booked once the auction is gone from a freshly loaded list.
Auctionwell.Owned.OnChange(function()
  if state ~= "CANCELLING" then
    return
  end
  if not Listed(job.id) then
    if job.confirmed or job.late then
      Done()
    end
  elseif job.confirmed then
    local mine = token
    C_Timer.After(1, function() -- the first list after a change can still be the old one
      if token == mine then
        Auctionwell.Owned.Refresh()
      end
    end)
  end
end)

ExpireCancel = function(mine)
  C_Timer.After(TIMEOUT, function()
    if token ~= mine or state ~= "CANCELLING" then
      return
    end
    if job.confirmed then
      return Done()
    end
    job.late = true
    Auctionwell.Owned.Refresh() -- gone from the list means it was cancelled
    C_Timer.After(TIMEOUT, function()
      if token == mine and state == "CANCELLING" then
        Set("IDLE", T("no answer to the cancel: check your auctions"))
      end
    end)
  end)
end

---------------------------------------------------------------------------
-- Outcomes read from the mailbox (Data/Mail.lua)
---------------------------------------------------------------------------

local function Find(name, wanted)
  local best
  for id, post in pairs(Posts()) do
    if post.name:sub(1, 1) == "#" then -- the name was not loaded when it was posted
      post.name = Auctionwell.Book.Name(Auctionwell.ItemKey.ItemID(post.k))
    end
    if post.name == name and wanted(post) and (not best or post.t < Posts()[best].t) then
      best = id
    end
  end
  return best
end

--- A returned auction: "expired" or "removed" (cancelled), with `qty` units.
function Sell.Returned(name, qty, kind)
  local posts = Posts()
  if kind == "removed" then
    local done = Find(name, function(p)
      return p.cancelled
    end)
    if done then
      posts[done] = nil
      return
    end
  end
  local id = Find(name, function(p)
    return not p.cancelled
  end)
  local post = id and posts[id]
  if not post then
    return
  end
  local n = math.min(qty or 1, post.qty) -- the subject omits the count for a single unit
  local lost = math.floor(post.deposit * n / post.qty + 0.5)
  Ledger.Lose(post.k, lost, n)
  post.qty, post.deposit = post.qty - n, post.deposit - lost
  if post.qty <= 0 then
    posts[id] = nil
  end
end

local BOOKED_DAYS = 3 -- how long a sale waits for the other source (mail or list) to report it too

local function Booked()
  local db = Ledger.DB()
  db.booked = db.booked or {}
  local old = time() - BOOKED_DAYS * 86400
  for i = #db.booked, 1, -1 do
    if (db.booked[i].t or 0) < old or #db.booked > 200 then
      table.remove(db.booked, i)
    end
  end
  return db.booked
end

local function Shrink(id, n)
  local post = Posts()[id]
  post.deposit = post.deposit - math.floor(post.deposit * n / post.qty + 0.5)
  post.qty = post.qty - n
  if post.qty <= 0 then
    Posts()[id] = nil
  end
end

--- A sale the own-auctions list shows (status sold): booked at once for auctions posted here.
function Sell.ListedSale(id, qty)
  local post = Posts()[id]
  if not post or post.cancelled then
    return
  end
  local booked = Booked()
  local mark = id .. "|" .. qty
  for _, b in ipairs(booked) do
    if b.mark == mark then
      return
    end
  end
  local n = math.min(qty, post.qty)
  local bid, name = post.price * n, post.name
  for _, b in ipairs(booked) do
    if b.fromMail and not b.mark and b.name == name and b.bid == bid then
      b.mark = mark -- its mail was read first
      Shrink(id, n)
      return
    end
  end
  if name:sub(1, 1) == "#" then
    return -- the name is not loaded yet: later, or by its mail
  end
  local pl, sold = Ledger.Sale(name, n, bid - math.ceil(bid * Ledger.CUT))
  if sold == 0 and Ledger.Unnamed() then
    return
  end
  booked[#booked + 1] = { mark = mark, name = name, bid = bid, t = time(), sc = post.sc }
  Shrink(id, n)
  if sold > 0 then
    Auctionwell.Print(string.format(T("sale booked: %s x%d, result %s"), name, sold,
      (pl < 0 and "-" or "+") .. Auctionwell.Money.Format(math.abs(pl))))
  end
end

--- True when the sale in a mail was already booked from the list.
function Sell.WasBooked(name, bid, consignment)
  for _, b in ipairs(Booked()) do
    if not b.fromMail and not b.mailed and b.name == name and b.bid == bid then
      b.mailed = true
      if b.sc then
        Auctionwell.Scope.LearnCut(b.sc, bid, consignment)
      end
      return true
    end
  end
  return false
end

--- A sale booked from its mail: the list must not book it again.
function Sell.MailBooked(name, bid)
  local booked = Booked()
  booked[#booked + 1] = { fromMail = true, name = name, bid = bid, t = time() }
end

--- A sale of `qty` units for `bid` copper: its deposit comes back, the post shrinks.
function Sell.Sold(name, qty, bid, consignment)
  local posts = Posts()
  local id = Find(name, function(p)
    return not p.cancelled and p.price * qty == bid
  end)
  local post = id and posts[id]
  if post then
    if post.sc then
      Auctionwell.Scope.LearnCut(post.sc, bid, consignment)
    end
    local n = math.min(qty, post.qty)
    post.deposit = post.deposit - math.floor(post.deposit * n / post.qty + 0.5)
    post.qty = post.qty - n
    if post.qty <= 0 then
      posts[id] = nil
    end
  end
end

local function OnEvent(_, event, a)
  if event == "AUCTION_HOUSE_CLOSED" then
    if state == "WARNED" then
      Set("IDLE")
    end
  elseif event == "AUCTION_HOUSE_AUCTION_CREATED" and state == "POSTING" then
    local id = Number(a)
    if id then
      Remember(id)
    end
    Set("IDLE", T("posted"))
  elseif event == "AUCTION_HOUSE_POST_ERROR" and state == "POSTING" then
    Set("IDLE", T("the post failed"))
  elseif event == "AUCTION_CANCELED" and state == "CANCELLING" then
    job.confirmed = true -- the payload is not the auction id: wait for the list to lose ours
    Auctionwell.Owned.Refresh()
  elseif event == "AUCTION_HOUSE_SHOW_ERROR" and state ~= "IDLE" then
    Set("IDLE", T("the auction house refused it"))
  elseif (event == "ADDON_ACTION_BLOCKED" or event == "ADDON_ACTION_FORBIDDEN") and state ~= "IDLE" then
    local ok, mine = pcall(function()
      return a == "Auctionwell"
    end)
    if ok and mine then
      Set("IDLE", T("the game blocked it: nothing happened"))
    end
  end
end

local events = CreateFrame("Frame")
for _, e in ipairs({
  "AUCTION_HOUSE_CLOSED", "AUCTION_HOUSE_AUCTION_CREATED", "AUCTION_HOUSE_POST_ERROR", "AUCTION_CANCELED",
  "AUCTION_HOUSE_SHOW_ERROR", "ADDON_ACTION_BLOCKED", "ADDON_ACTION_FORBIDDEN",
}) do
  pcall(events.RegisterEvent, events, e)
end
events:SetScript("OnEvent", function(...)
  local ok, err = pcall(OnEvent, ...)
  if not ok then
    Auctionwell.RecordError("sell", err)
  end
end)
