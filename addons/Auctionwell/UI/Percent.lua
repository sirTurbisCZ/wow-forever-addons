--[[
  Auctionwell.Percent — a price as a share of the average price of the last 14 days (= 100 %).
  Green: at or under the buying limit; white: up to 100 %; red: above the average. A dash without an average.
]]

Auctionwell = Auctionwell or {}

local Percent = {}
Auctionwell.Percent = Percent

--- The average price of a good (needs 3 days of data), or nil.
function Percent.Average(item)
  -- an item id means the commodity; a string is a key as it is
  local history = Auctionwell.History.Get(type(item) == "string" and item or Auctionwell.ItemKey.Commodity(item))
  return history and history.average or nil
end

--- Coloured "72 %" of `price` against `average`; "\226\128\148" when either is unknown.
function Percent.Text(price, average)
  if not price or not average or average <= 0 then
    return "|cff777777\226\128\148|r"
  end
  local share = math.floor(price / average * 100 + 0.5)
  local limit = math.floor(Auctionwell.Config.GetProfile().buy.pct * 100 + 0.5)
  local color = share <= limit and "ff33ff33" or share <= 100 and "ffffffff" or "ffff4444"
  return "|c" .. color .. share .. " %|r"
end
