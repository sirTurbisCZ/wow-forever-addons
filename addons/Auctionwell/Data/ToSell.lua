--[[
  Auctionwell.ToSell — where every good bought through the addon is: on the way, in the bags, or on the auction.
]]

Auctionwell = Auctionwell or {}

local ToSell = {}
Auctionwell.ToSell = ToSell

local T = Auctionwell.Lang.T
local Sell = Auctionwell.Sell

local function Listed(key)
  local n = 0
  for _, post in pairs(Sell.Posts()) do
    if post.k == key and not post.cancelled then
      n = n + post.qty
    end
  end
  return n
end

local function InBags()
  local out = {}
  for _, entry in ipairs(Sell.Bags()) do
    out[entry.key] = (out[entry.key] or 0) + entry.count
  end
  return out
end

--- { itemID, held, listed, bags (ready to post), away, price, profit } for every held good, ready ones first.
--- `price` is a suggestion from the saved prices; `profit` assumes a sale at it, after the cut.
function ToSell.Rows()
  local bags, rows = InBags(), {}
  for key, pool in pairs(Auctionwell.Ledger.DB().pools) do
    local id = Auctionwell.ItemKey.ItemID(key)
    if id and pool.u > 0 then
      local listed = math.min(pool.u, Listed(key))
      local ready = math.min(bags[key] or 0, pool.u - listed)
      local row = { key = key, name = pool.name, itemID = id, held = pool.u, listed = listed, bags = ready, away = pool.u - listed - ready }
      local history = Auctionwell.History.Get(key)
      if history then
        row.price = Sell.Suggest(id, pool.u, { low = history.low }, history.average, key)
        local income = pool.u * row.price - math.ceil(pool.u * row.price * Auctionwell.Ledger.CUT)
        row.profit = income - pool.c - pool.s
        local low = history.low and math.max(1, history.low - 1) or row.price
        local vendor = Sell.VendorPrice(id)
        row.vendor = vendor > 0 and low - math.ceil(low * Auctionwell.Ledger.CUT) <= vendor or nil
      end
      rows[#rows + 1] = row
    end
  end
  table.sort(rows, function(a, b)
    if (a.bags > 0) ~= (b.bags > 0) then
      return a.bags > 0
    end
    return a.itemID < b.itemID
  end)
  return rows
end

-- tell once when bought goods arrive in the bags
local before

local function Arrivals()
  local now = {}
  for _, row in ipairs(ToSell.Rows()) do
    now[row.key] = row.bags
    if before and row.bags > (before[row.key] or 0) then
      Auctionwell.Print(string.format(T("%s x%d is in your bags, ready to post (Shopping > To sell)"),
        row.name or Auctionwell.Book.Name(row.itemID), row.bags))
    end
  end
  before = now
end

local events = CreateFrame("Frame")
pcall(events.RegisterEvent, events, "BAG_UPDATE_DELAYED")
pcall(events.RegisterEvent, events, "PLAYER_ENTERING_WORLD")
events:SetScript("OnEvent", function()
  local ok, err = pcall(Arrivals)
  if not ok then
    Auctionwell.RecordError("tosell", err)
  end
end)
