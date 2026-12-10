--[[
  Auctionwell.Advice — vendor, auction or disenchant (SPEC "Rada"). All values are copper for one piece.
  Reads only: nothing is written to the saved data.
]]

Auctionwell = Auctionwell or {}

local Advice = {}
Auctionwell.Advice = Advice

local Number = Auctionwell.Money.Number

local FRESH_DAYS = 7 -- an older price is stale
local MAIN_CHANCE = 0.2 -- without a price of such a material the disenchant value is unknown
local DEPOSIT = 0.15 -- of the vendor price: an estimate, the client tells it only for an item in the sell slot
local RATIO, MARGIN = 115, 1000 -- a recommendation needs 15 % and 10 silver more
local DISENCHANT_SPELL, ENCHANTING_LINE = 13262, 333
local BIND_PICKUP, BIND_QUEST = 1, 4

local function Text(v)
  if issecretvalue and issecretvalue(v) then
    return nil
  end
  if type(v) == "string" then
    return v
  end
end

local cache = {} -- item link -> the facts that never change

--- Facts about an item link, or nil while the client has not loaded the item.
function Advice.Item(link)
  link = Text(link)
  if not link then
    return nil
  end
  local item = cache[link]
  if item then
    return item
  end
  local fn = (C_Item and C_Item.GetItemInfo) or GetItemInfo
  if not fn then
    return nil
  end
  local ok, name, _, quality, itemLevel, _, _, _, stack, equipLoc, _, sellPrice, classID, _, bindType = pcall(fn, link)
  if not ok or not Text(name) then
    return nil
  end
  local itemID, fullName = Auctionwell.ItemKey.Link(link)
  quality, itemLevel, sellPrice, classID = Number(quality), Number(itemLevel), Number(sellPrice), Number(classID)
  if not (itemID and quality and itemLevel and sellPrice and classID) then
    return nil
  end
  item = {
    itemID = itemID, fullName = fullName, quality = quality, itemLevel = itemLevel, equipLoc = Text(equipLoc),
    sellPrice = sellPrice, classID = classID, bindType = Number(bindType), stack = Number(stack) or 1,
  }
  cache[link] = item
  return item
end

--- The own history of a key when it is fresh: price, or nil and true when there is only an old one.
local function OwnPrice(key)
  local info = key and Auctionwell.History.Get(key)
  if not info then
    return nil
  end
  if Auctionwell.History.Today() - info.lastDay > FRESH_DAYS then
    return nil, true
  end
  return Number(info.average) or Number(info.last)
end

--- The price of a material: own history, else auxForever's usual price. nil and "stale" or "missing" without one.
function Advice.MaterialPrice(itemID)
  local price, old = OwnPrice(Auctionwell.ItemKey.Commodity(itemID))
  if price then
    return price
  end
  local api = AuxForeverAPI
  if type(api) == "table" and type(api.GetUsualPrice) == "function" then
    local ok, usual, age = pcall(api.GetUsualPrice, itemID)
    usual, age = ok and Number(usual), ok and Number(age)
    if usual and usual > 0 then
      if age and age <= FRESH_DAYS then
        return usual
      end
      old = true
    end
  end
  return nil, old and "stale" or "missing"
end

--- The disenchant value after the cut, or nil and the item ids of the main materials without a fresh price.
function Advice.Value(rows)
  local sum, missing = 0, {}
  for _, row in ipairs(rows) do
    local price = Advice.MaterialPrice(row.itemID)
    if price then
      sum = sum + row.chance * (row.min + row.max) / 2 * price
    elseif row.chance >= MAIN_CHANCE then
      missing[#missing + 1] = row.itemID
    end
  end
  if #missing > 0 then
    return nil, missing
  end
  return math.floor(sum * (1 - Auctionwell.Scope.Cut())), missing
end

local function True(fn, ...)
  if not fn then
    return false
  end
  local ok, v = pcall(fn, ...)
  return ok and not (issecretvalue and issecretvalue(v)) and v == true
end

local function HasEnchanting()
  if not (GetProfessions and GetProfessionInfo) then
    return false
  end
  local list = { pcall(GetProfessions) }
  if not list[1] then
    return false
  end
  for i = 2, 6 do
    local index = Number(list[i])
    if index then
      local ok, _, _, _, _, _, _, line = pcall(GetProfessionInfo, index)
      if ok and Number(line) == ENCHANTING_LINE then
        return true
      end
    end
  end
  return false
end

--- True when this character can disenchant. Forever may keep the spell out of the spellbook: the profession counts too.
function Advice.CanDisenchant()
  return True(IsSpellKnown, DISENCHANT_SPELL) or True(C_SpellBook and C_SpellBook.IsSpellKnown, DISENCHANT_SPELL)
    or HasEnchanting()
end

--- What selling one piece on the auction house is worth, or nil without a fresh own price.
function Advice.AuctionValue(item)
  local key
  if item.stack > 1 then
    key = Auctionwell.ItemKey.Commodity(item.itemID)
  else
    key = Auctionwell.ItemKey.Item(item.itemID, item.fullName)
  end
  local price = OwnPrice(key)
  if not price then
    return nil
  end
  local rate = Number(Auctionwell.History.Rate(key))
  local s = rate and rate >= 1 and 1 or rate and rate > 0 and 0.6 or 0.4
  return math.floor(s * price * (1 - Auctionwell.Scope.Cut()) - (1 - s) * DEPOSIT * item.sellPrice)
end

local function Clearly(x, other)
  return x ~= nil and x * 100 >= other * RATIO and x - other >= MARGIN
end

--- "vendor", "auction", "disenchant" or "either" (both clearly beat the vendor and are close to each other).
--- a and d are nil when that way is not open to the player.
function Advice.Best(vendor, a, d)
  if Clearly(a, vendor) and Clearly(d, vendor) then
    return Clearly(a, d) and "auction" or Clearly(d, a) and "disenchant" or "either"
  end
  if Clearly(a, math.max(vendor, d or 0)) then
    return "auction"
  end
  if Clearly(d, math.max(vendor, a or 0)) then
    return "disenchant"
  end
  return "vendor"
end

--- The advice for an item link, or nil when the disenchant table does not cover it.
--- `soulbound`: the tooltip says this piece cannot be traded.
function Advice.For(link, soulbound)
  local item = Advice.Item(link)
  if not item then
    return nil
  end
  local rows = Auctionwell.Disenchant.Distribution(item.classID, item.equipLoc, item.quality, item.itemLevel)
  if not rows then
    return nil
  end
  local out = {
    rows = rows,
    vendor = item.sellPrice,
    bound = soulbound or item.bindType == BIND_PICKUP or item.bindType == BIND_QUEST,
    canDisenchant = Advice.CanDisenchant(),
  }
  out.disenchant, out.missing = Advice.Value(rows)
  if not out.bound then
    out.auction = Advice.AuctionValue(item)
  end
  if not out.bound and not out.auction then
    out.why = "no fresh auction price"
  elseif out.canDisenchant and not out.disenchant then
    out.why = "no fresh material price"
  else
    out.best = Advice.Best(out.vendor, out.auction, out.canDisenchant and out.disenchant or nil)
  end
  return out
end
