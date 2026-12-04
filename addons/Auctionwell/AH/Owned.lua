--[[ Auctionwell.Owned — a snapshot of the player's own auctions, loaded while the auction house is open. Queries only. ]]

Auctionwell = Auctionwell or {}

local Owned = {}
Auctionwell.Owned = Owned

local Requests = Auctionwell.Requests
local Search = Auctionwell.Search
local Number = Auctionwell.Money.Number

local listeners = {}

function Owned.OnChange(fn)
  listeners[#listeners + 1] = fn
end

--- { { id, itemID, qty, price, sold } } as last seen, and when.
function Owned.List()
  local db = Auctionwell.Ledger.DB()
  return db.listings or {}, db.listingsAt
end

function Owned.Refresh()
  if not Search.IsOpen() or not C_AuctionHouse.QueryOwnedAuctions then
    return
  end
  Requests.Add({
    kind = "owned",
    send = function()
      C_AuctionHouse.QueryOwnedAuctions({})
    end,
  })
end

local function Read()
  local list = {}
  for i = 1, C_AuctionHouse.GetNumOwnedAuctions() or 0 do
    local a = C_AuctionHouse.GetOwnedAuctionInfo(i)
    local itemID = a and a.itemKey and Number(a.itemKey.itemID)
    if itemID then
      local qty = Number(a.quantity) or 1
      local size = C_Item and C_Item.GetItemMaxStackSizeByID and Number(C_Item.GetItemMaxStackSizeByID(itemID))
      local key, name = Auctionwell.ItemKey.Commodity(itemID), nil
      if size == 1 then
        local _, full = Auctionwell.ItemKey.Link(a.itemLink)
        key, name = (full and Auctionwell.ItemKey.Item(itemID, full)) or ("i:" .. itemID), full
      end
      list[#list + 1] = {
        key = key, name = name, single = size == 1 or nil, ahKey = size == 1 and a.itemKey or nil,
        id = Number(a.auctionID), itemID = itemID, qty = qty,
        -- per unit: for a commodity this client gives the unit price in buyoutAmount (8 posted at 63 each read 63)
        price = Number(a.unitPrice) or Number(a.buyoutAmount), sold = Number(a.status) == 1 or nil,
      }
    end
  end
  local db = Auctionwell.Ledger.DB()
  db.listings, db.listingsAt = list, time()
  for _, a in ipairs(list) do
    if a.sold and a.id and Auctionwell.Sell then
      Auctionwell.Sell.ListedSale(a.id, a.qty)
    end
  end
  for _, fn in ipairs(listeners) do
    local ok, err = pcall(fn)
    if not ok then
      Auctionwell.RecordError("owned", err)
    end
  end
end

local events = CreateFrame("Frame")
pcall(events.RegisterEvent, events, "OWNED_AUCTIONS_UPDATED")
pcall(events.RegisterEvent, events, "AUCTION_CANCELED")
pcall(events.RegisterEvent, events, "AUCTION_HOUSE_AUCTION_CREATED")
events:SetScript("OnEvent", function(_, event)
  local ok, err = pcall(function()
    if event == "OWNED_AUCTIONS_UPDATED" then
      Requests.Done("owned")
      Read()
    else
      Owned.Refresh() -- the event does not say which auction: load the list again
    end
  end)
  if not ok then
    Auctionwell.RecordError("owned", err)
  end
end)

Search.OnChange(function(what)
  if what == "AUCTION_HOUSE_SHOW" then
    Owned.Refresh()
  end
end)
