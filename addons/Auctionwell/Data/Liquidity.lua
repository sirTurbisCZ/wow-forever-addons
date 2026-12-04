--[[
  Auctionwell.Liquidity — an estimate of how many units of a good leave the auction house per day (SPEC 6b).
  The client reports no sales: units that disappear between two complete looks are counted, which also includes
  cancelled and expired auctions. One string per item: "firstDay:lastTime:lastUnits:gone:looks".
]]

Auctionwell = Auctionwell or {}

local Liquidity = {}
Auctionwell.Liquidity = Liquidity

local WINDOW = 7 * 86400 -- the estimate starts again after this long
local MAX_GAP = 48 * 3600 -- two looks further apart say nothing about what left in between
local MIN_SPAN = 2 * 86400 -- data from at least three different days
local MIN_LOOKS = 3
local MIN_GAP = 3600 -- closer looks would count cancel-and-repost churn as sales again and again
local OWN_DAYS = 7

local function Parse(line)
  if type(line) ~= "string" then
    return nil
  end
  local first, at, units, gone, looks = line:match("^(%d+):(%d+):(%d+):(%d+):(%d+)$")
  if first then
    return { first = tonumber(first), at = tonumber(at), units = tonumber(units), gone = tonumber(gone), looks = tonumber(looks) }
  end
end

--- A complete look at an item found `units` on sale. `v` is the scope's table.
function Liquidity.Look(v, key, units)
  local now = time()
  local d = Parse(v[key])
  if not d or now - d.first > WINDOW or now - d.at > MAX_GAP then
    d = { first = now, at = now, units = units, gone = 0, looks = 1 }
  elseif now - d.at < MIN_GAP then
    return -- keep the older baseline
  else
    d.gone = d.gone + math.max(0, d.units - units)
    d.at, d.units, d.looks = now, units, d.looks + 1
  end
  v[key] = string.format("%d:%d:%d:%d:%d", d.first, d.at, d.units, d.gone, d.looks)
end

--- Units the player bought leave the market without being a sale to others.
function Liquidity.Bought(v, key, qty)
  local d = Parse(v[key])
  if d then
    v[key] = string.format("%d:%d:%d:%d:%d", d.first, d.at, math.max(0, d.units - qty), d.gone, d.looks)
  end
end

--- Units per day, or nil when unknown. Own sales of the last week count as proof too.
function Liquidity.Rate(v, key)
  local own, from = 0, time() - OWN_DAYS * 86400
  for _, e in ipairs(Auctionwell.Ledger.DB().ledger) do
    if e.k == key and e.kind == "sale" and e.t >= from then
      own = own + e.q
    end
  end
  local rate = own > 0 and own / OWN_DAYS or nil
  local d = v and Parse(v[key])
  if d and d.looks >= MIN_LOOKS and d.at - d.first >= MIN_SPAN then
    local seen = d.gone / ((d.at - d.first) / 86400)
    rate = math.max(rate or 0, seen)
  end
  return rate
end
