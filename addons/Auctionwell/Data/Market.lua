--[[ Auctionwell.Market — pure price math (SPEC part 6). No client API here. ]]

Auctionwell = Auctionwell or {}

local Market = {}
Auctionwell.Market = Market

local MIN_UNITS = 3
local MIN_DAYS = 3
local SHARE, SHARE_MIN = 0.15, 10
local BAIT = 0.5
local HALF_LIFE = 7

--- Median of a list of numbers (not modified).
function Market.Median(list)
  local n = #list
  if n == 0 then
    return nil
  end
  local s = {}
  for i = 1, n do
    s[i] = list[i]
  end
  table.sort(s)
  if n % 2 == 1 then
    return s[(n + 1) / 2]
  end
  return math.floor((s[n / 2] + s[n / 2 + 1]) / 2)
end

--- Unit-weighted median of the cheapest share of the tiers (sorted by price).
local function CheapMedian(tiers)
  local n = 0
  for _, t in ipairs(tiers) do
    n = n + t.qty
  end
  local w = math.min(n, math.max(math.ceil(SHARE * n), math.min(n, SHARE_MIN)))
  local half, seen = w / 2, 0
  for _, t in ipairs(tiers) do
    seen = seen + math.min(t.qty, w - seen)
    if seen >= half then
      return t.price
    end
  end
end

--- tiers: { { price, qty } } of other sellers. Returns market, lowest price, units; market is nil for a thin market.
function Market.Snapshot(tiers)
  local sorted, units = {}, 0
  for _, t in ipairs(tiers) do
    if t.qty > 0 then
      sorted[#sorted + 1] = t
      units = units + t.qty
    end
  end
  table.sort(sorted, function(a, b)
    return a.price < b.price
  end)
  local low = sorted[1] and sorted[1].price or nil
  if units < MIN_UNITS then
    return nil, low, units
  end
  local first = CheapMedian(sorted)
  local kept = {}
  for _, t in ipairs(sorted) do
    if t.price >= BAIT * first then
      kept[#kept + 1] = t
    end
  end
  local market = CheapMedian(kept)
  -- units offered near the market: the ones whose disappearance says something about sales
  local near = 0
  for _, t in ipairs(kept) do
    if t.price <= market * 1.2 then
      near = near + t.qty
    end
  end
  return market, low, units, near
end

--- days: { { day, value } }. Average market of the last `window` days: outliers dropped, newer days weigh more.
function Market.Average(days, today, window)
  local list, values = {}, {}
  for _, d in ipairs(days) do
    local age = today - d.day
    if age >= 0 and age < window then
      list[#list + 1] = { value = d.value, weight = 0.5 ^ (age / HALF_LIFE) }
      values[#values + 1] = d.value
    end
  end
  if #list < MIN_DAYS then
    return nil, #list
  end
  local med = Market.Median(values)
  local dev = {}
  for i, v in ipairs(values) do
    dev[i] = math.abs(v - med)
  end
  -- Hampel filter; the 10 % floor keeps ordinary wobble when most days are identical (MAD = 0)
  local limit = math.max(3 * 1.4826 * Market.Median(dev), 0.1 * med)
  local kept, total = {}, 0
  for _, e in ipairs(list) do
    if math.abs(e.value - med) <= limit then
      kept[#kept + 1] = e
      total = total + e.weight
    end
  end
  table.sort(kept, function(a, b)
    return a.value < b.value
  end)
  local seen = 0
  for _, e in ipairs(kept) do
    seen = seen + e.weight
    if seen >= total / 2 then
      return e.value, #list
    end
  end
  return nil, #list
end
