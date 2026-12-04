--[[
  Auctionwell.Deals — is an offer worth buying: cheap enough AND the good actually sells (SPEC 6b).
]]

Auctionwell = Auctionwell or {}

local Deals = {}
Auctionwell.Deals = Deals


--- How many units to buy from a complete commodity result: qty, maxPrice, rate. qty 0 comes with a reason.
function Deals.Judge(result)
  local key = Auctionwell.ItemKey.Commodity(result.itemID)
  local max, reference = Auctionwell.Buy.MaxPrice(result)
  if not max then
    return 0, nil, nil, "no average"
  end
  local rate = Auctionwell.History.Rate(key)
  if not rate then
    return 0, max, nil, "unknown sales"
  end
  local cheap = 0
  for _, t in ipairs(result.tiers) do
    if t.price <= max then
      cheap = cheap + t.qty
    end
  end
  if cheap == 0 then
    return 0, max, rate, "too expensive"
  end
  -- the player's choice: all cheap units. An optional cap keeps it to what sells in so many days (0 = none).
  local qty = cheap
  local days = Auctionwell.Config.GetProfile().buy.sellDays or 0
  if days > 0 then
    local pool = Auctionwell.Ledger.DB().pools[key]
    qty = math.min(qty, math.floor(rate * days) - (pool and pool.u or 0))
  end
  if qty < 1 then
    return 0, max, rate, "sells too slowly"
  end
  -- the most that the money and the trading limit allow
  local budget = math.min(GetMoney() or 0, Auctionwell.Ledger.Free() or math.huge)
  local low, high = 0, qty
  while low < high do
    local mid = math.ceil((low + high) / 2)
    if (Auctionwell.Buy.Estimate(result, mid) or math.huge) <= budget then
      low = mid
    else
      high = mid - 1
    end
  end
  qty = low
  if qty < 1 then
    return 0, max, rate, "no money"
  end
  local profit, percent = Auctionwell.Buy.Profit(reference, qty, Auctionwell.Buy.Estimate(result, qty))
  return qty, max, rate, nil, profit, percent
end
