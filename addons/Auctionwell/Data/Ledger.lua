--[[
  Auctionwell.Ledger — what this character bought and for how much, and the trading limit (SPEC parts 5, 6a).
  AuctionwellCharDB: pools[itemKey] = { u = units, c = cost, s = sunk fees }, ledger (bounded), tradeLimit, pendingBuy.
]]

Auctionwell = Auctionwell or {}

local Ledger = {}
Auctionwell.Ledger = Ledger

local MAX_EVENTS = 2000
Ledger.CUT = 0.05 -- the auction house cut of a sale

function Ledger.DB()
  local db = AuctionwellCharDB
  if type(db) ~= "table" then
    db = { schemaVersion = 1 }
    AuctionwellCharDB = db
  end
  if type(db.pools) ~= "table" then
    db.pools = {}
  end
  if type(db.ledger) ~= "table" then
    db.ledger = {}
  end
  if type(db.tradeLimit) ~= "number" then
    db.tradeLimit = 0
  end
  return db
end

local function Event(kind, key, q, amount)
  local ring = Ledger.DB().ledger
  ring[#ring + 1] = { t = time(), k = key, kind = kind, q = q, amount = amount }
  while #ring > MAX_EVENTS do
    table.remove(ring, 1)
  end
end

local function ItemName(key)
  local id = Auctionwell.ItemKey.ItemID(key)
  return id and ((C_Item and C_Item.GetItemNameByID and C_Item.GetItemNameByID(id)) or (GetItemInfo and (GetItemInfo(id))))
end

--- True while some held goods have no item name yet; asks the client to load it.
function Ledger.Unnamed()
  local missing = false
  for key, pool in pairs(Ledger.DB().pools) do
    pool.name = pool.name or ItemName(key)
    if not pool.name then
      missing = true
      local id = Auctionwell.ItemKey.ItemID(key)
      if id and C_Item and C_Item.RequestLoadItemDataByID then
        C_Item.RequestLoadItemDataByID(id)
      end
    end
  end
  return missing
end

--- The lowest price per unit that does not end in a loss (SPEC part 5): after the cut it covers what a unit cost
--- plus the fees already lost, and it is never below selling to a vendor. `qty` is the quantity being posted.
function Ledger.Floor(key, qty, vendorPrice)
  local pool = Ledger.DB().pools[key]
  local basis = 0
  if pool then
    if pool.u > 0 then
      basis = (pool.c + pool.s) / pool.u
    elseif qty and qty > 0 then
      basis = pool.s / qty
    end
  end
  local need = math.max(basis, vendorPrice or 0)
  if need <= 0 then
    return 1
  end
  local price = math.max(1, math.floor(need / (1 - Ledger.CUT)))
  while price - math.ceil(price * Ledger.CUT) < need do
    price = price + 1
  end
  return price
end

--- A deposit or fee that will not come back: the floor of the item rises by it.
function Ledger.Lose(key, amount, qty)
  if amount <= 0 then
    return
  end
  local pools = Ledger.DB().pools
  local pool = pools[key] or { u = 0, c = 0, s = 0, name = ItemName(key) }
  pool.s = pool.s + amount
  pools[key] = pool
  Event("lost", key, qty or 0, amount)
end

--- Book a sale of `count` units that brought `net` copper after the auction house cut. Only units bought here count:
--- returns their profit or loss and how many they were. The invoice names the item, not its id.
function Ledger.Sale(name, count, net)
  local pools = Ledger.DB().pools
  for key, pool in pairs(pools) do
    if (pool.name or ItemName(key)) == name and pool.u <= 0 and pool.s > 0 then
      local pl = net - pool.s
      pools[key] = nil
      Event("sale", key, count, net)
      local ring = Ledger.DB().ledger
      ring[#ring].pl = pl
      return pl, count
    end
    if (pool.name or ItemName(key)) == name and pool.u > 0 then
      local n = math.min(count, pool.u)
      local cost = math.floor(pool.c * n / pool.u + 0.5)
      local sunk = math.floor(pool.s * n / pool.u + 0.5)
      local income = math.floor(net * n / count + 0.5)
      pool.u, pool.c, pool.s = pool.u - n, pool.c - cost, pool.s - sunk
      if pool.u <= 0 and pool.s <= 0 then
        pools[key] = nil
      end
      local pl = income - cost - sunk
      Event("sale", key, n, income)
      local ring = Ledger.DB().ledger
      ring[#ring].pl = pl
      return pl, n
    end
  end
  return 0, 0
end

--- Profit or loss of the booked sales: all kept entries, and the last `days` days.
function Ledger.Profit(days)
  local total, recent, from = 0, 0, time() - days * 86400
  for _, e in ipairs(Ledger.DB().ledger) do
    if e.pl then
      total = total + e.pl
      if e.t >= from then
        recent = recent + e.pl
      end
    end
  end
  return total, recent
end

function Ledger.Buy(key, q, total, name)
  local pools = Ledger.DB().pools
  local pool = pools[key] or { u = 0, c = 0, s = 0 }
  pool.u, pool.c, pool.t = pool.u + q, pool.c + total, time()
  pool.name = pool.name or name or ItemName(key) -- sale invoices carry only the name
  pools[key] = pool
  Event("buy", key, q, total)
end

--- Stop counting an item (sold or used elsewhere). Returns the money released.
function Ledger.Forget(key)
  local pools = Ledger.DB().pools
  local pool = pools[key]
  if not pool then
    return 0
  end
  pools[key] = nil
  Event("writeoff", key, pool.u, pool.c + pool.s)
  return pool.c + pool.s
end

--- Money tied up: cost and fees of what is held, plus a purchase on its way.
function Ledger.Invested()
  local db = Ledger.DB()
  local sum = 0
  for _, pool in pairs(db.pools) do
    sum = sum + (pool.c or 0) + (pool.s or 0)
  end
  if db.pendingBuy then
    sum = sum + (db.pendingBuy.total or 0)
  end
  if db.pendingBid then
    sum = sum + (db.pendingBid.amount or 0)
  end
  return sum
end

--- What may still be spent under the trading limit; nil when there is no limit.
function Ledger.Free()
  local limit = Ledger.DB().tradeLimit
  if limit <= 0 then
    return nil
  end
  return math.max(0, limit - Ledger.Invested())
end
