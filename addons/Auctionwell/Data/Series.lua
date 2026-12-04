--[[
  Auctionwell.Series — every change of the market price in the last 3 days, for the chart.
  One string per item: "minute:price;minute:price" (minute = time / 60), oldest first, at most 72 changes.
]]

Auctionwell = Auctionwell or {}

local Series = {}
Auctionwell.Series = Series

Series.MAX = 72
local KEEP = 3 * 24 * 60 -- minutes

function Series.Parse(line)
  local out = {}
  if type(line) ~= "string" then
    return out
  end
  for minute, price in line:gmatch("(%d+):(%d+)") do
    out[#out + 1] = { minute = tonumber(minute), price = tonumber(price) }
  end
  return out
end

--- Note a complete look: a new point only when the price changed. `g` is the scope's table.
function Series.Add(g, key, market)
  local minute = math.floor(time() / 60)
  local points = {}
  for _, p in ipairs(Series.Parse(g[key])) do
    if p.minute <= minute and minute - p.minute < KEEP then
      points[#points + 1] = p
    end
  end
  local last = points[#points]
  if not last or last.price ~= market then
    if last and last.minute == minute then
      last.price = market
    else
      points[#points + 1] = { minute = minute, price = market }
    end
  end
  while #points > Series.MAX do
    table.remove(points, 1)
  end
  local out = {}
  for i, p in ipairs(points) do
    out[i] = p.minute .. ":" .. p.price
  end
  g[key] = table.concat(out, ";")
end

--- The points still inside the 3 days, and the lowest and highest price among them.
function Series.Recent(points)
  local minute = math.floor(time() / 60)
  local out, low, high = {}, nil, nil
  for _, p in ipairs(points) do
    if minute - p.minute < KEEP then
      out[#out + 1] = p
      low = math.min(low or p.price, p.price)
      high = math.max(high or p.price, p.price)
    end
  end
  return out, low, high
end
