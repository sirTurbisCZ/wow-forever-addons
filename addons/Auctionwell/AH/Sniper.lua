--[[
  Auctionwell.Sniper — opt-in rounds over watched goods; it only searches and alerts, it never buys.
  Watched: favourites and the cheap goods found in the saved prices (after a full scan). Off by default.
]]

Auctionwell = Auctionwell or {}

local Sniper = {}
Auctionwell.Sniper = Sniper

local Search = Auctionwell.Search
local T = Auctionwell.Lang.T

local MAX_WATCH = 40
local GAP = 0.6
local ROUND_PAUSE = 6
local SOUND_GAP = 10
local CHUNK = 200

local watch = {} -- item ids found cheap in the saved prices
local deals = {} -- [itemID] = { itemID, qty, price, max, rate, result }
local running, index, round = false, 0, {}
local seen = {} -- [itemID] = { low, max, reason, days, at }: what the last look said, for the list
local checking -- the item being searched now
local generation, soundAt = 0, 0
local listeners = {}

function Sniper.OnChange(fn)
  listeners[#listeners + 1] = fn
end

local function Notify()
  for _, fn in ipairs(listeners) do
    local ok, err = pcall(fn)
    if not ok then
      Auctionwell.RecordError("sniper", err)
    end
  end
end

local function Config()
  return Auctionwell.Config.GetProfile().sniper
end

function Sniper.Enabled()
  return Config().enabled == true
end

--- The deals still standing, cheapest relative to their limit first.
function Sniper.Deals()
  local out = {}
  for _, d in pairs(deals) do
    out[#out + 1] = d
  end
  table.sort(out, function(a, b)
    return a.price / a.max < b.price / b.max
  end)
  return out
end

function Sniper.Forget(itemID)
  deals[itemID] = nil
  Notify()
end

--- What the sniper knows about each watched good that is not a deal: { itemID, low, max, reason, days, at }.
function Sniper.Others()
  local out = {}
  for _, id in ipairs(Sniper.Watching()) do
    if not deals[id] then
      local s = seen[id]
      out[#out + 1] = s and { itemID = id, low = s.low, max = s.max, reason = s.reason, days = s.days, at = s.at }
        or { itemID = id }
    end
  end
  return out
end

--- running, the item being searched now (or nil).
function Sniper.Progress()
  return running, checking
end

function Sniper.Watching()
  local ids, have = {}, {}
  local db = Auctionwell.Config.EnsureDB()
  for _, source in ipairs({ db.favorites or {}, watch }) do
    for id in pairs(source) do
      if not have[id] and #ids < MAX_WATCH then
        have[id] = true
        ids[#ids + 1] = id
      end
    end
  end
  table.sort(ids)
  return ids
end

--- Look through the saved prices for goods whose last lowest price is under the buying limit (a chunk per frame).
function Sniper.FindCandidates()
  local keys = Auctionwell.History.Keys()
  local found, at = {}, 1
  local pct = Auctionwell.Config.GetProfile().buy.pct
  local function Step()
    for i = at, math.min(at + CHUNK - 1, #keys) do
      local key = keys[i]
      local info = Auctionwell.History.Get(key)
      local id = tonumber(key:match("^c:(%d+)$"))
      if id and info and info.average and info.low <= pct * info.average and (Auctionwell.History.Rate(key) or 0) >= 0.5 then
        found[#found + 1] = { id = id, share = info.low / info.average }
      end
    end
    at = at + CHUNK
    if at <= #keys then
      C_Timer.After(0, Step)
      return
    end
    table.sort(found, function(a, b)
      return a.share < b.share
    end)
    watch = {}
    for i = 1, math.min(#found, MAX_WATCH) do
      watch[found[i].id] = true
    end
    Notify()
  end
  Step()
end

local function Alert(deal)
  local now = GetTime()
  Auctionwell.Print(string.format(T("good deal: %s, %d units from %s"), Auctionwell.Book.Name(deal.itemID),
    deal.qty, Auctionwell.Money.Format(deal.price)))
  if Config().sound ~= false and now - soundAt >= SOUND_GAP and PlaySound and SOUNDKIT and SOUNDKIT.RAID_WARNING then
    soundAt = now
    PlaySound(SOUNDKIT.RAID_WARNING)
  end
end

--- Take a complete search result into account (from the rounds or from the player's own search).
function Sniper.Look(result)
  local qty, max, _, reason, profit, percent = Auctionwell.Deals.Judge(result)
  local old = deals[result.itemID]
  local history = Auctionwell.History.Get(Auctionwell.ItemKey.Commodity(result.itemID))
  seen[result.itemID] = { low = result.low, max = max, reason = not result.low and "nobody sells" or reason,
    days = history and history.days or 0, at = time() }
  if qty > 0 and result.low then
    deals[result.itemID] = { itemID = result.itemID, qty = qty, price = result.low, max = max, result = result,
      profit = profit, percent = percent }
    if not old or result.low < old.price then
      Alert(deals[result.itemID])
    end
  else
    deals[result.itemID] = nil
  end
  Notify()
end

local function Stop()
  running = false
  generation = generation + 1
  round, index, checking = {}, 0, nil
end

local Step

local function Later(delay)
  local mine = generation
  C_Timer.After(delay, function()
    if mine == generation and running then
      local ok, err = pcall(Step)
      if not ok then
        Auctionwell.RecordError("sniper", err)
      end
    end
  end)
end

Step = function()
  if not Sniper.Enabled() then -- e.g. the settings were reset
    Stop()
    deals = {}
    return Notify()
  end
  -- stand aside while the player searches, buys, posts or a full scan runs
  if Search.Busy() or Auctionwell.Buy.State() ~= "IDLE" or Auctionwell.Sell.State() ~= "IDLE"
    or Auctionwell.FullScan.Running() then
    return Later(1)
  end
  if index >= #round then
    round, index = Sniper.Watching(), 0
    if #round == 0 then
      return Later(ROUND_PAUSE)
    end
    index = 1
  else
    index = index + 1
  end
  local id = round[index]
  checking = id
  Notify()
  Search.Commodity(id, function(result)
    checking = nil
    if result and result.full and running then
      Sniper.Look(result)
    end
    if running then
      Later(index >= #round and ROUND_PAUSE or GAP)
    end
  end)
end

local function Start()
  if running or not Sniper.Enabled() or not Search.IsOpen() then
    return
  end
  running = true
  generation = generation + 1
  Later(1)
end

--- The player's switch.
function Sniper.SetEnabled(on)
  Config().enabled = on and true or false
  if on then
    Sniper.FindCandidates()
    Start()
  else
    Stop()
    deals, seen = {}, {}
  end
  Notify()
end

Search.OnChange(function(what)
  if what == "AUCTION_HOUSE_SHOW" then
    if Sniper.Enabled() then
      Sniper.FindCandidates()
      Start()
    end
  elseif what == "AUCTION_HOUSE_CLOSED" then
    Stop()
    deals, seen = {}, {}
  end
end)

Auctionwell.Buy.OnChange(function(state, message)
  if state == "IDLE" and message then
    deals = {} -- offers changed: judged again by the next look
    Notify()
  end
end)
