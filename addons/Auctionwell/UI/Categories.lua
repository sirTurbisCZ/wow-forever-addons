--[[ Auctionwell.Categories — the item categories of the left list, as in the game's auction window. ]]

Auctionwell = Auctionwell or {}

local Categories = {}
Auctionwell.Categories = Categories

local CLASSES = { 2, 4, 1, 0, 7, 6, 9, 12, 15 } -- weapons, armour, bags, consumables, trade goods, projectiles, recipes, quest, misc
-- the names the game's auction window uses (global strings); the item class name when one is missing
local GLOBAL = {
  [2] = "AUCTION_CATEGORY_WEAPONS", [4] = "AUCTION_CATEGORY_ARMOR", [1] = "AUCTION_CATEGORY_CONTAINERS",
  [0] = "AUCTION_CATEGORY_CONSUMABLES", [7] = "AUCTION_CATEGORY_TRADE_GOODS", [6] = "AUCTION_CATEGORY_PROJECTILE",
  [9] = "AUCTION_CATEGORY_RECIPES", [12] = "AUCTION_CATEGORY_QUEST_ITEMS", [15] = "AUCTION_CATEGORY_MISCELLANEOUS",
}

local function ClassName(class)
  local own = GLOBAL[class] and _G[GLOBAL[class]]
  if type(own) == "string" and own ~= "" then
    return Auctionwell.Lang.T(own) -- the client's text is English even where a translation addon renames its own window
  end
  local fn = (C_Item and C_Item.GetItemClassInfo) or GetItemClassInfo
  return fn and fn(class)
end

local function SubClassName(class, sub)
  local fn = (C_Item and C_Item.GetItemSubClassInfo) or GetItemSubClassInfo
  return fn and (fn(class, sub))
end

local function SubClasses(class)
  if C_AuctionHouse and C_AuctionHouse.GetAuctionItemSubClasses then
    local ok, list = pcall(C_AuctionHouse.GetAuctionItemSubClasses, class)
    if ok and type(list) == "table" then
      return list
    end
  end
  return {}
end

--- The visible lines: { text, class, sub }; the subclasses of `open` follow it.
function Categories.Lines(open)
  local out = {}
  for _, class in ipairs(CLASSES) do
    local name = ClassName(class)
    if name then
      out[#out + 1] = { text = name, class = class }
      if class == open then
        for _, sub in ipairs(SubClasses(class)) do
          local subName = SubClassName(class, sub)
          if subName then
            out[#out + 1] = { text = subName, class = class, sub = sub }
          end
        end
      end
    end
  end
  return out
end

-- quality filters in the order of the item quality numbers 0..5
local QUALITIES = { "PoorQuality", "CommonQuality", "UncommonQuality", "RareQuality", "EpicQuality", "LegendaryQuality" }
local QUALITY_NAMES = { "Poor", "Common", "Uncommon", "Rare", "Epic", "Legendary" }

--- Filter choices that exist on this client, as in the game's filter: { key, value, label, quality = 0..5 or nil }.
function Categories.Filters()
  local out = {}
  local enum = Enum and Enum.AuctionHouseFilter
  if not enum then
    return out
  end
  local T = Auctionwell.Lang.T
  local function Add(key, label, quality)
    if enum[key] ~= nil then
      out[#out + 1] = { key = key, value = enum[key], label = label, quality = quality }
    end
  end
  Add("UncollectedOnly", T("Uncollected only"))
  Add("UsableOnly", T("Usable only"))
  for i, key in ipairs(QUALITIES) do
    -- the client's own quality names, as its filter shows them
    Add(key, _G["ITEM_QUALITY" .. (i - 1) .. "_DESC"] or QUALITY_NAMES[i], i - 1)
  end
  return out
end

--- The filter values to send. checked[key] is true / false; qualities count as checked until unticked.
--- All qualities ticked sends none of them (the same as no restriction).
function Categories.FilterValues(checked)
  local out, qualities, all = {}, {}, true
  for _, f in ipairs(Categories.Filters()) do
    if f.quality then
      if checked[f.key] == false then
        all = false
      else
        qualities[#qualities + 1] = f.value
      end
    elseif checked[f.key] then
      out[#out + 1] = f.value
    end
  end
  if not all then
    for _, v in ipairs(qualities) do
      out[#out + 1] = v
    end
  end
  return out
end
