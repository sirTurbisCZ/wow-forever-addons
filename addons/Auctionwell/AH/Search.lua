--[[ Auctionwell.Search — browse by name and one commodity's price tiers. Queries only. ]]

Auctionwell = Auctionwell or {}

local Search = {}
Auctionwell.Search = Search

local Requests = Auctionwell.Requests
local Market = Auctionwell.Market
local Number = Auctionwell.Money.Number

local MAX_PAGES = 20

local open = false
local browse -- { seq, results = {}, full, done = fn, sent }
local sequence = 0 -- tells searches apart: category searches all have the same (empty) text
local commodity -- { itemID, pages, done = fn }
local single -- the item search: { ahKey, id, pages, done }
local answers = 0
local listeners = {}

function Search.IsOpen()
  return open
end

--- True while a commodity or item search is waiting for its answer.
function Search.Busy()
  return commodity ~= nil or single ~= nil
end

--- fn(event) on AUCTION_HOUSE_SHOW / CLOSED and when item names arrive ("INFO").
function Search.OnChange(fn)
  listeners[#listeners + 1] = fn
end

local function Notify(what)
  for _, fn in ipairs(listeners) do
    local ok, err = pcall(fn, what)
    if not ok then
      Auctionwell.RecordError("search", err)
    end
  end
end

--- A failed commodity request: nothing is waiting any more. A superseded search was already told, never twice.
local function FailCommodity(search)
  return function(why)
    if commodity == search then
      commodity = nil
      search.done(nil, why)
    end
  end
end

local function Fail(done)
  return function(why)
    done(nil, why)
  end
end

--- The browse results; `commodity` tells which can be traded. Items whose info has not arrived yet are skipped until it does.
function Search.BrowseRows()
  local rows = {}
  for _, r in ipairs(browse and browse.results or {}) do
    local info = C_AuctionHouse.GetItemKeyInfo(r.itemKey)
    if info then
      rows[#rows + 1] = {
        commodity = info.isCommodity and true or false,
        ahKey = r.itemKey,
        level = Number(r.itemKey.itemLevel),
        itemID = r.itemKey.itemID, name = info.itemName, icon = info.iconFileID, quality = info.quality,
        minPrice = Number(r.minPrice), quantity = Number(r.totalQuantity),
      }
    end
  end
  return rows
end

local function TakeBrowse()
  browse.results = C_AuctionHouse.GetBrowseResults() or {}
  browse.full = not C_AuctionHouse.HasFullBrowseResults or C_AuctionHouse.HasFullBrowseResults()
end

--- done(search) with search.full, or done(nil, why). `query` adds filters, itemClassFilters, minLevel, maxLevel.
function Search.Browse(text, done, query)
  if not open then
    return done(nil, "closed")
  end
  sequence = sequence + 1
  browse = { seq = sequence, results = {}, done = done }
  local mine = browse
  Requests.Add({
    kind = "browse", id = sequence, fail = Fail(done),
    send = function()
      mine.sent = true
      local q = { searchString = text, sorts = {}, filters = {} }
      for k, v in pairs(query or {}) do
        q[k] = v
      end
      C_AuctionHouse.SendBrowseQuery(q)
    end,
  })
end

--- The listed items (favourites), answered like a browse.
function Search.Items(itemIDs, done)
  if not open then
    return done(nil, "closed")
  end
  sequence = sequence + 1
  browse = { seq = sequence, results = {}, done = done }
  local mine = browse
  Requests.Add({
    kind = "browse", id = sequence, fail = Fail(done),
    send = function()
      mine.sent = true
      local keys = {}
      for i = 1, math.min(#itemIDs, 100) do
        local id = itemIDs[i]
        keys[i] = C_AuctionHouse.MakeItemKey(id)
      end
      C_AuctionHouse.SearchForItemKeys(keys, {})
    end,
  })
end

--- Forget the browse: late answers and item names must not bring its rows back.
function Search.ClearBrowse()
  browse = nil
end

function Search.More()
  if not open or not browse or browse.full ~= false then -- nil: the first answer has not arrived
    return
  end
  Requests.Add({
    kind = "browse", id = browse.seq, fail = Fail(browse.done),
    send = function()
      C_AuctionHouse.RequestMoreBrowseResults()
    end,
  })
end

--- The tiers of other sellers (own units left out), whether the answer is complete, and the market snapshot.
local function ReadCommodity(itemID)
  local tiers = {}
  for i = 1, C_AuctionHouse.GetNumCommoditySearchResults(itemID) or 0 do
    local r = C_AuctionHouse.GetCommoditySearchResultInfo(itemID, i)
    local price, qty = r and Number(r.unitPrice), r and Number(r.quantity)
    if price and qty then
      local others = qty - (Number(r.numOwnerItems) or (r.containsOwnerItem and qty) or 0)
      if others > 0 then
        tiers[#tiers + 1] = { price = price, qty = others }
      end
    end
  end
  local full = not C_AuctionHouse.HasFullCommoditySearchResults or C_AuctionHouse.HasFullCommoditySearchResults(itemID)
  local market, low, units, near = Market.Snapshot(tiers)
  return { itemID = itemID, at = GetTime(), tiers = tiers, full = full and true or false, market = market, low = low,
    units = units, near = near }
end

--- done(result) or done(nil, why). A complete result is added to the price history.
function Search.Commodity(itemID, done)
  if not open then
    return done(nil, "closed")
  end
  local old = commodity
  commodity = nil
  if old then
    old.done(nil, "replaced") -- the caller of the superseded search must not wait for ever
  end
  commodity = { itemID = itemID, pages = 1, done = done }
  local mine = commodity
  Requests.Add({
    kind = "commodity", id = itemID, fail = FailCommodity(mine),
    send = function()
      C_AuctionHouse.SendSearchQuery(C_AuctionHouse.MakeItemKey(itemID), {}, true)
    end,
  })
end

local function OnCommodity(itemID)
  -- the client reports the same answer twice: only the one we are waiting for counts
  if not Requests.Done("commodity", itemID) or not commodity or commodity.itemID ~= itemID then
    return
  end
  local result = ReadCommodity(itemID)
  if not result.full and commodity.pages < MAX_PAGES then
    local search = commodity
    search.pages = search.pages + 1
    -- next frame: the doubled event of this answer must not be taken for the next page
    C_Timer.After(0, function()
      if commodity == search then
        Requests.Add({
          kind = "commodity", id = itemID, fail = FailCommodity(search),
          send = function()
            C_AuctionHouse.RequestMoreCommoditySearchResults(itemID)
          end,
        })
      end
    end)
    return
  end
  local done = commodity.done
  commodity = nil
  if result.full then
    Auctionwell.History.Add(Auctionwell.ItemKey.Commodity(itemID), result.market, result.low, result.units, result.near)
  end
  done(result)
end

--- One answer of an item search: every auction of that variant.
local function ReadItem(ahKey)
  local rows, groups = {}, {}
  for i = 1, C_AuctionHouse.GetNumItemSearchResults(ahKey) or 0 do
    local a = C_AuctionHouse.GetItemSearchResultInfo(ahKey, i)
    if a and Number(a.auctionID) then
      local _, name = Auctionwell.ItemKey.Link(a.itemLink)
      local owners = a.owners
      local own = a.containsOwnerItem and (not owners or #owners <= 1) and true or false
      local row = {
        auctionID = a.auctionID, link = a.itemLink, name = name, qty = Number(a.quantity) or 1,
        buyout = Number(a.buyoutAmount), bid = Number(a.bidAmount), own = own,
        key = Auctionwell.ItemKey.Item(ahKey.itemID, name), -- nil while the name is not loaded: not tradable
      }
      rows[#rows + 1] = row
      if row.buyout and not own and row.key then
        groups[row.key] = groups[row.key] or {}
        table.insert(groups[row.key], { price = row.buyout, qty = 1 })
      end
    end
  end
  table.sort(rows, function(x, y)
    return (x.buyout or math.huge) < (y.buyout or math.huge)
  end)
  local full = not C_AuctionHouse.HasFullItemSearchResults or C_AuctionHouse.HasFullItemSearchResults(ahKey)
  -- one answer can hold several variants: each gets its own market
  local byKey = {}
  for key, tiers in pairs(groups) do
    local market, low, units = Market.Snapshot(tiers)
    byKey[key] = { market = market, low = low, units = units }
  end
  local key
  for _, row in ipairs(rows) do
    if row.key and byKey[row.key] then
      key = row.key
      break
    end
  end
  answers = answers + 1
  local first = key and byKey[key] or {}
  return { seq = answers, itemID = ahKey.itemID, ahKey = ahKey, at = GetTime(), full = full and true or false,
    rows = rows, byKey = byKey, key = key, market = first.market, low = first.low, units = first.units }
end

local function FailItem(search)
  return function(why)
    if single == search then
      single = nil
      search.done(nil, why)
    end
  end
end

--- All auctions of one single-item variant. done(result) or done(nil, why).
function Search.Item(ahKey, done)
  if not open then
    return done(nil, "closed")
  end
  local old = single
  single = nil
  if old then
    old.done(nil, "replaced")
  end
  single = { ahKey = ahKey, id = Auctionwell.ItemKey.AH(ahKey), pages = 1, done = done }
  local mine = single
  Requests.Add({
    kind = "item", id = mine.id, fail = FailItem(mine),
    send = function()
      local order = Enum and Enum.AuctionHouseSortOrder and Enum.AuctionHouseSortOrder.Price
      C_AuctionHouse.SendSearchQuery(ahKey, order and { { sortOrder = order, reverseSort = false } } or {}, true)
    end,
  })
end

local function OnItem(ahKey)
  local id = type(ahKey) == "table" and Auctionwell.ItemKey.AH(ahKey)
  if not id or not Requests.Done("item", id) or not single or single.id ~= id then
    return
  end
  local result = ReadItem(single.ahKey)
  if not result.full and single.pages < MAX_PAGES then
    local search = single
    search.pages = search.pages + 1
    C_Timer.After(0, function()
      if single == search then
        Requests.Add({
          kind = "item", id = id, fail = FailItem(search),
          send = function()
            C_AuctionHouse.RequestMoreItemSearchResults(search.ahKey)
          end,
        })
      end
    end)
    return
  end
  local done = single.done
  single = nil
  if result.full then
    for key, v in pairs(result.byKey) do
      -- a thin market has no median: the cheapest offer is the sample
      Auctionwell.History.Add(key, v.market or v.low, v.low, v.units)
    end
  end
  done(result)
end

local function OnEvent(_, event, arg)
  if event == "AUCTION_HOUSE_SHOW" then
    open = true
    Auctionwell.History.Prune()
    Notify(event)
  elseif event == "AUCTION_HOUSE_CLOSED" then
    open, browse, commodity, single = false, nil, nil, nil
    Requests.Clear()
    Notify(event)
  elseif event == "AUCTION_HOUSE_THROTTLED_MESSAGE_DROPPED" then
    Requests.Dropped()
  elseif event == "AUCTION_HOUSE_BROWSE_RESULTS_UPDATED" or event == "AUCTION_HOUSE_BROWSE_RESULTS_ADDED" then
    local request = Requests.Done("browse")
    if request and browse and request.id == browse.seq then
      TakeBrowse()
      browse.done(browse)
    end
  elseif event == "COMMODITY_SEARCH_RESULTS_UPDATED" or event == "COMMODITY_SEARCH_RESULTS_ADDED" then
    OnCommodity(arg)
  elseif event == "ITEM_SEARCH_RESULTS_UPDATED" or event == "ITEM_SEARCH_RESULTS_ADDED" then
    OnItem(arg)
  elseif event == "ITEM_KEY_ITEM_INFO_RECEIVED" then
    if browse then
      Notify("INFO")
    end
  end
end

local events = CreateFrame("Frame")
for _, e in ipairs({
  "AUCTION_HOUSE_SHOW", "AUCTION_HOUSE_CLOSED", "AUCTION_HOUSE_THROTTLED_MESSAGE_DROPPED",
  "AUCTION_HOUSE_BROWSE_RESULTS_UPDATED", "AUCTION_HOUSE_BROWSE_RESULTS_ADDED",
  "COMMODITY_SEARCH_RESULTS_UPDATED", "COMMODITY_SEARCH_RESULTS_ADDED", "ITEM_KEY_ITEM_INFO_RECEIVED",
  "ITEM_SEARCH_RESULTS_UPDATED", "ITEM_SEARCH_RESULTS_ADDED",
}) do
  pcall(events.RegisterEvent, events, e)
end
events:SetScript("OnEvent", function(...)
  local ok, err = pcall(OnEvent, ...)
  if not ok then
    Auctionwell.RecordError("search", err)
  end
end)
