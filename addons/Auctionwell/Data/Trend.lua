--[[
  Auctionwell.Trend — where the market price is heading right now: over its last 3 changes, every look counted.
  Three looks in a row without a change mean it stands still.
  One string per item: "lastTime:unchangedLooks:v1,v2,v3,v4" (the changed prices, oldest first).
]]

Auctionwell = Auctionwell or {}

local Trend = {}
Auctionwell.Trend = Trend

local POINTS = 4 -- three changes
local STILL = 3
local MAX_GAP = 48 * 3600

local function Parse(line)
  if type(line) ~= "string" then
    return nil
  end
  local at, same, list = line:match("^(%d+):(%d+):([%d,]+)$")
  if not at then
    return nil
  end
  local values = {}
  for v in list:gmatch("%d+") do
    values[#values + 1] = tonumber(v)
  end
  return tonumber(at), tonumber(same), values
end

--- Note the market price of a complete look. `t` is the scope's table.
function Trend.Look(t, key, market)
  local now = time()
  local at, same, values = Parse(t[key])
  if not at or now - at > MAX_GAP then
    same, values = 0, { market }
  elseif values[#values] == market then
    same = same + 1
  else
    same = 0
    values[#values + 1] = market
    while #values > POINTS do
      table.remove(values, 1)
    end
  end
  t[key] = string.format("%d:%d:%s", now, same, table.concat(values, ","))
end

--- "up" | "down" | "flat", or nil while there is nothing to compare.
function Trend.Of(t, key)
  local at, same, values = Parse(t[key])
  if not at or time() - at > MAX_GAP then
    return nil
  end
  if same >= STILL then
    return "flat"
  end
  if #values < 2 then
    return nil
  end
  local first, last = values[1], values[#values]
  if last > first then
    return "up"
  elseif last < first then
    return "down"
  end
  return "flat"
end
