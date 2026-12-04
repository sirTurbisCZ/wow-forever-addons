--[[
  Auctionwell.ItemKey — the string key of an item in the saved data.
  Commodities: "c:<itemID>". Gear and other single items: "i:<itemID>", or "i:<itemID>:<name ending>" for a variant
  such as "of the Bear": on this client a variant is told apart by its name.
]]

Auctionwell = Auctionwell or {}

local ItemKey = {}
Auctionwell.ItemKey = ItemKey

function ItemKey.Commodity(itemID)
  return "c:" .. tostring(itemID)
end

local function BaseName(itemID)
  return (C_Item and C_Item.GetItemNameByID and C_Item.GetItemNameByID(itemID)) or (GetItemInfo and (GetItemInfo(itemID)))
end

--- The key of a single item with its full name; nil while the base name is not loaded.
function ItemKey.Item(itemID, fullName)
  local base = BaseName(itemID)
  if not base or not fullName then
    return nil
  end
  local ending = ""
  if #fullName > #base and fullName:sub(1, #base):lower() == base:lower() then
    ending = fullName:sub(#base + 1):match("^%s*(.-)%s*$"):lower()
  end
  if ending == "" then
    return "i:" .. itemID
  end
  return "i:" .. itemID .. ":" .. ending
end

--- The item id and full name of an item link.
function ItemKey.Link(link)
  if type(link) ~= "string" then
    return nil
  end
  return tonumber(link:match("item:(%d+)")), link:match("|h%[(.-)%]|h")
end

--- The item id of any key.
function ItemKey.ItemID(key)
  return tonumber(type(key) == "string" and key:match("^[ci]:(%d+)"))
end

function ItemKey.IsItem(key)
  return type(key) == "string" and key:sub(1, 2) == "i:"
end

--- Tells two item keys of the auction house apart (to match a search answer).
function ItemKey.AH(ahKey)
  return table.concat({ tostring(ahKey.itemID), tostring(ahKey.itemLevel or 0), tostring(ahKey.itemSuffix or 0) }, ":")
end
