--[[
  Auctionwell.Foreign — deposits of auctions posted outside this addon (the game's own window), so their loss still
  raises the floor. Told from the money that left around the "auction created" event. No function is hooked.
]]

Auctionwell = Auctionwell or {}

local Foreign = {}
Auctionwell.Foreign = Foreign

local Number = Auctionwell.Money.Number
local NEAR = 3 -- seconds between the money leaving and the event

local lastMoney
local drops = {} -- { at, amount }
local created = {} -- { id, at, deposit = nil until settled }

local function Ours()
  return Auctionwell.Sell.State() ~= "IDLE" or Auctionwell.Buy.State() ~= "IDLE" or Auctionwell.BuyItem.State() == "PLACING"
end

--- A few seconds after the event: share the money that left near it among the auctions created then.
local function Settle(entry)
  if Auctionwell.Sell.Posts()[entry.id] then
    entry.skip = true -- posted by this addon after all
    return
  end
  local sum, used = 0, {}
  for i, drop in ipairs(drops) do
    if math.abs(drop.at - entry.at) <= NEAR then
      sum = sum + drop.amount
      used[#used + 1] = i
    end
  end
  local group = {}
  for _, other in ipairs(created) do
    if not other.deposit and not other.skip and math.abs(other.at - entry.at) <= NEAR then
      group[#group + 1] = other
    end
  end
  for _, other in ipairs(group) do
    other.deposit = math.floor(sum / #group)
  end
  for i = #used, 1, -1 do
    table.remove(drops, used[i])
  end
  Auctionwell.Owned.Refresh()
end

--- Once the list shows the auction, remember it like one of our own.
local function Adopt()
  local posts = Auctionwell.Sell.Posts()
  for i = #created, 1, -1 do
    local entry = created[i]
    if entry.skip or posts[entry.id] then
      table.remove(created, i)
    elseif entry.deposit then
      for _, a in ipairs((Auctionwell.Owned.List())) do
        if a.id == entry.id then
          posts[a.id] = {
            k = a.key, name = a.name or Auctionwell.Book.Name(a.itemID), qty = a.qty, price = a.price or 0,
            deposit = entry.deposit, t = time(), sc = Auctionwell.Scope.Letter(), foreign = true,
          }
          table.remove(created, i)
          break
        end
      end
    end
  end
end

local function OnEvent(_, event, a)
  if event == "PLAYER_MONEY" then
    local money = Number(GetMoney())
    if money and lastMoney and money < lastMoney and not Ours() then
      drops[#drops + 1] = { at = GetTime(), amount = lastMoney - money }
      while #drops > 20 do
        table.remove(drops, 1)
      end
    end
    lastMoney = money
  elseif event == "AUCTION_HOUSE_SHOW" then
    lastMoney, drops, created = Number(GetMoney()), {}, {}
  elseif event == "AUCTION_HOUSE_CLOSED" then
    created = {}
  elseif event == "AUCTION_HOUSE_AUCTION_CREATED" then
    local id = Number(a)
    if id and not Ours() then
      local entry = { id = id, at = GetTime() }
      created[#created + 1] = entry
      C_Timer.After(NEAR, function()
        local ok, err = pcall(Settle, entry)
        if not ok then
          Auctionwell.RecordError("foreign", err)
        end
      end)
    end
  end
end

Auctionwell.Owned.OnChange(Adopt)

local events = CreateFrame("Frame")
for _, e in ipairs({ "PLAYER_MONEY", "AUCTION_HOUSE_SHOW", "AUCTION_HOUSE_CLOSED", "AUCTION_HOUSE_AUCTION_CREATED" }) do
  pcall(events.RegisterEvent, events, e)
end
events:SetScript("OnEvent", function(...)
  local ok, err = pcall(OnEvent, ...)
  if not ok then
    Auctionwell.RecordError("foreign", err)
  end
end)
