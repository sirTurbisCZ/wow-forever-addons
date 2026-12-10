--[[
  Auctionwell.History — compact price history per realm and faction.
  One string per item: "day:low:units:s1,s2,..;day:low:units:s;..", newest first. Only today keeps several samples.
]]

Auctionwell = Auctionwell or {}

local History = {}
Auctionwell.History = History

local Market = Auctionwell.Market
local MAX_SAMPLES = 5
local MAX_KEYS = 6000 -- a full scan records a few thousand goods
local CHUNK = 200

function History.Today()
  return math.floor(time() / 86400)
end

local function Scope()
  local name = Auctionwell.Scope.Name() -- faction or neutral auction house
  local db = Auctionwell.Config.EnsureDB()
  local s = db.scopes[name]
  if type(s) ~= "table" or type(s.h) ~= "table" then
    s = { h = {} }
    db.scopes[name] = s
  end
  if type(s.g) ~= "table" then
    s.g = {} -- 3-day series for the chart, see Data/Series.lua
  end
  if type(s.t) ~= "table" then
    s.t = {} -- price trend, see Data/Trend.lua
  end
  if type(s.v) ~= "table" then
    s.v = {} -- sales estimate, see Data/Liquidity.lua
  end
  return s
end

--- The scope's tables for reading, or nil: looking up a price never creates anything in the saved data.
local function Peek()
  local db = AuctionwellDB
  local s = type(db) == "table" and type(db.scopes) == "table" and db.scopes[Auctionwell.Scope.Name()]
  return type(s) == "table" and s or nil
end

--- A line that does not parse gives an empty list: only that item starts again.
function History.Parse(line)
  local days = {}
  if type(line) ~= "string" then
    return days
  end
  for entry in line:gmatch("[^;]+") do
    local day, low, units, samples = entry:match("^(%d+):(%d+):(%d+):([%d,]+)$")
    if not day then
      return {}
    end
    local list = {}
    for v in samples:gmatch("%d+") do
      list[#list + 1] = tonumber(v)
    end
    if #list == 0 then
      return {}
    end
    days[#days + 1] = { day = tonumber(day), low = tonumber(low), units = tonumber(units), samples = list, value = Market.Median(list) }
  end
  return days
end

local function Pack(days)
  local out = {}
  for i, d in ipairs(days) do
    out[i] = string.format("%d:%d:%d:%s", d.day, d.low, d.units, table.concat(d.samples, ","))
  end
  return table.concat(out, ";")
end

--- Add one snapshot of a complete search.
function History.Add(key, market, low, units, near)
  local cfg = Auctionwell.Config.GetProfile().history
  if cfg.enabled == false or not market then
    return
  end
  local scope = Scope()
  Auctionwell.Liquidity.Look(scope.v, key, near or units)
  Auctionwell.Trend.Look(scope.t, key, market)
  Auctionwell.Series.Add(scope.g, key, market)
  local h, today = scope.h, History.Today()
  local days = History.Parse(h[key])
  local d = days[1]
  if d and d.day == today then
    d.samples[#d.samples + 1] = market
    if #d.samples > MAX_SAMPLES then
      table.remove(d.samples, 1)
    end
    d.low, d.units = math.min(d.low, low), units
  else
    if d then
      d.samples = { d.value }
    end
    table.insert(days, 1, { day = today, low = low, units = units, samples = { market } })
  end
  while #days > cfg.days + 1 or (days[#days] and today - days[#days].day > cfg.days) do
    table.remove(days)
  end
  h[key] = Pack(days)
end

--- { average, days, low, last, lastDay } or nil when the item was never searched.
function History.Get(key)
  local scope = Peek()
  local days = History.Parse(scope and type(scope.h) == "table" and scope.h[key])
  if not days[1] then
    return nil
  end
  local cfg = Auctionwell.Config.GetProfile().history
  local average, count = Market.Average(days, History.Today(), cfg.days)
  return { average = average, days = count, low = days[1].low, last = days[1].samples[#days[1].samples], lastDay = days[1].day }
end

function History.Rate(key)
  local scope = Peek()
  return Auctionwell.Liquidity.Rate(scope and type(scope.v) == "table" and scope.v or nil, key)
end

function History.Bought(key, qty)
  Auctionwell.Liquidity.Bought(Scope().v, key, qty)
end

function History.Trend(key)
  return Auctionwell.Trend.Of(Scope().t, key)
end

function History.Series(key)
  return Auctionwell.Series.Parse(Scope().g[key])
end

function History.Keys()
  local keys = {}
  for key in pairs(Scope().h) do
    keys[#keys + 1] = key
  end
  return keys
end

--- Drop items not seen for forgetDays and keep at most MAX_KEYS, a chunk at a time.
function History.Prune()
  local h, v, t, g, today = Scope().h, Scope().v, Scope().t, Scope().g, History.Today()
  local forget = Auctionwell.Config.GetProfile().history.forgetDays
  local keys = {}
  for key in pairs(h) do
    keys[#keys + 1] = key
  end
  local index, kept = 1, {}
  local function Step()
    for i = index, math.min(index + CHUNK - 1, #keys) do
      local key = keys[i]
      local last = tonumber(type(h[key]) == "string" and h[key]:match("^%d+"))
      if not last or today - last > forget then
        h[key] = nil
        v[key] = nil
        t[key] = nil
        g[key] = nil
      else
        kept[#kept + 1] = { key = key, day = last }
      end
    end
    index = index + CHUNK
    if index <= #keys then
      C_Timer.After(0, Step)
    elseif #kept > MAX_KEYS then
      table.sort(kept, function(a, b)
        return a.day > b.day
      end)
      for i = MAX_KEYS + 1, #kept do
        h[kept[i].key] = nil
      end
    end
  end
  Step()
end
