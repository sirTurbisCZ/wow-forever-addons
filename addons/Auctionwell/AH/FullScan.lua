--[[
  Auctionwell.FullScan — prices of the whole auction house at once (ReplicateItems), started by the player's click.
  The server allows it about once in 15 minutes. Only stackable goods are kept (weapons and armour are left out).
  The list is read and saved a chunk per frame. Seller names are only compared with the player's own, never stored.
]]

Auctionwell = Auctionwell or {}

local FullScan = {}
Auctionwell.FullScan = FullScan

local Number = Auctionwell.Money.Number
local Search = Auctionwell.Search

local COOLDOWN = 15 * 60
local WAIT = 10 * 60 -- the first answer can take minutes
local SETTLE = 2 -- the list arrives in parts: read it once it stops growing
local READ_CHUNK, SAVE_CHUNK = 500, 100
local RETRIES = 5
local STABLE = 2 -- equal readings of the list size before it is read
local EMPTY_LIMIT = 30 -- readings of an empty list before giving up

local scan -- { phase, count, done, items, partial, retry, tries, progress }

local function Stamp()
  local db = Auctionwell.Config.EnsureDB()
  return db.diag
end

--- Seconds until the server should allow another scan, 0 when it can be tried.
function FullScan.Cooldown()
  local at = Stamp().scanAt
  if type(at) ~= "number" then
    return 0
  end
  return math.max(0, math.min(COOLDOWN, at + COOLDOWN - time()))
end

function FullScan.Running()
  return scan ~= nil
end

local function Report(s, phase, a, b)
  s.phase = phase
  if s.progress then
    local ok, err = pcall(s.progress, phase, a, b) -- a broken display must not stall the scan
    if not ok then
      Auctionwell.RecordError("fullscan.progress", err)
    end
  end
end

local function Finish(s, phase, a, b)
  if scan == s then
    scan = nil
    Report(s, phase, a, b)
  end
end

--- Run fn next frame while this scan is still the current one.
local function Later(s, delay, fn)
  C_Timer.After(delay, function()
    if scan ~= s then
      return
    end
    local ok, err = pcall(fn)
    if not ok then
      Auctionwell.RecordError("fullscan", err)
      Finish(s, "failed")
    end
  end)
end

--- Only goods that stack are commodities.
local function Stackable(itemID)
  local size = C_Item and C_Item.GetItemMaxStackSizeByID and Number(C_Item.GetItemMaxStackSizeByID(itemID))
  if size then
    return size > 1
  end
  local info = (C_Item and C_Item.GetItemInfoInstant) or GetItemInfoInstant
  if not info then
    return true
  end
  local class = select(6, info(itemID))
  return class ~= 2 and class ~= 4 -- weapons, armour
end

--- One auction of the list. False when what the price needs is not loaded yet. `last` stops waiting for the seller.
local function Take(s, index, last)
  local _, _, count, _, _, _, _, _, _, buyout, _, _, _, owner, _, _, itemID, complete = C_AuctionHouse.GetReplicateItemInfo(index)
  itemID, count, buyout = Number(itemID), Number(count), Number(buyout)
  if not itemID or not count or count <= 0 or not buyout or (not complete and not owner and not last) then
    return false, itemID
  end
  if buyout > 0 and owner ~= s.me and Stackable(itemID) then
    local tiers = s.items[itemID]
    if not tiers then
      tiers = {}
      s.items[itemID] = tiers
    end
    local price = math.ceil(buyout / count)
    tiers[price] = (tiers[price] or 0) + count
  end
  return true
end

local function Save(s)
  local ids = {}
  for itemID in pairs(s.items) do
    if not s.partial[itemID] then
      ids[#ids + 1] = itemID
    end
  end
  local index, saved = 1, 0
  local function Step()
    for i = index, math.min(index + SAVE_CHUNK - 1, #ids) do
      local tiers = {}
      for price, qty in pairs(s.items[ids[i]]) do
        tiers[#tiers + 1] = { price = price, qty = qty }
      end
      local market, low, units, near = Auctionwell.Market.Snapshot(tiers)
      if market then
        Auctionwell.History.Add(Auctionwell.ItemKey.Commodity(ids[i]), market, low, units, near)
        saved = saved + 1
      end
    end
    index = index + SAVE_CHUNK
    if index <= #ids then
      Report(s, "saving", index - 1, #ids)
      Later(s, 0, Step)
    else
      Auctionwell.History.Prune()
      Finish(s, "done", saved, s.count)
    end
  end
  Step()
end

--- Ask again for the auctions the client had not loaded, a chunk per frame; items still missing some are not saved.
local function Retry(s, from, waiting)
  local last = s.tries + 1 >= RETRIES
  local stop = math.min(from + READ_CHUNK - 1, #s.retry)
  for i = from, stop do
    local index = s.retry[i]
    local ok, itemID = Take(s, index, last)
    if not ok then
      if not last then
        waiting[#waiting + 1] = index
      elseif itemID then
        s.partial[itemID] = true
      end
    end
  end
  if stop < #s.retry then
    Later(s, 0, function()
      Retry(s, stop + 1, waiting)
    end)
    return
  end
  s.retry, s.tries = waiting, s.tries + 1
  if #waiting > 0 then
    Later(s, 1, function()
      Retry(s, 1, {})
    end)
    return
  end
  Save(s)
end

local function Read(s)
  local stop = math.min(s.done + READ_CHUNK, s.count)
  for index = s.done, stop - 1 do -- the list is 0-based
    if not Take(s, index) then
      s.retry[#s.retry + 1] = index
    end
  end
  s.done = stop
  if stop < s.count then
    Report(s, "reading", stop, s.count)
    Later(s, 0, function()
      Read(s)
    end)
  else
    Retry(s, 1, {})
  end
end

local function Settle(s)
  local count = C_AuctionHouse.GetNumReplicateItems()
  if count ~= s.count then
    s.count, s.stable = count, 0
    Report(s, "arriving", count)
  else
    s.stable = s.stable + 1
  end
  if count > 0 and s.stable >= STABLE then
    Read(s)
  elseif count == 0 and s.stable >= EMPTY_LIMIT then
    Finish(s, "failed")
  else
    Later(s, SETTLE, function()
      Settle(s)
    end)
  end
end

--- Call only from the player's click. progress(phase, a, b). Returns false and the reason when it cannot start.
function FullScan.Start(progress)
  if not Search.IsOpen() then
    return false, "closed"
  end
  if scan then
    return false, "running"
  end
  if Auctionwell.Config.GetProfile().history.enabled == false then
    return false, "disabled"
  end
  if FullScan.Cooldown() > 0 then
    return false, "cooldown"
  end
  local s = { items = {}, partial = {}, retry = {}, tries = 0, done = 0, progress = progress, me = UnitName and UnitName("player") }
  scan = s
  Report(s, "waiting")
  Later(s, WAIT, function()
    if s.phase == "waiting" then
      Finish(s, "failed")
    end
  end)
  local ok, err = pcall(C_AuctionHouse.ReplicateItems)
  if not ok then
    Auctionwell.RecordError("fullscan", err)
    Finish(s, "failed")
    return true
  end
  Stamp().scanAt = time()
  return true
end

local events = CreateFrame("Frame")
pcall(events.RegisterEvent, events, "REPLICATE_ITEM_LIST_UPDATE")
events:SetScript("OnEvent", function()
  local s = scan
  if s and s.phase == "waiting" then
    s.phase, s.count, s.stable = "arriving", -1, 0
    Later(s, 0, function()
      Settle(s)
    end)
  end
end)

Search.OnChange(function(what)
  if what == "AUCTION_HOUSE_CLOSED" and scan and scan.phase ~= "saving" then
    Finish(scan, "aborted")
  end
end)
