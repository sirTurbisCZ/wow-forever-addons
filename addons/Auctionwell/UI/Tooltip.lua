--[[
  Auctionwell.Tooltip — price lines on item tooltips for items found in the history, and the vendor / auction /
  disenchant advice for green to epic weapons and armor.
]]

Auctionwell = Auctionwell or {}

local Tooltip = {}
Auctionwell.Tooltip = Tooltip

local T = Auctionwell.Lang.T
local Format = Auctionwell.Money.Format

--- The lines for an item: { { left, right } } or nil.
function Tooltip.Lines(itemID, key)
  key = key or Auctionwell.ItemKey.Commodity(itemID)
  local info = Auctionwell.History.Get(key)
  if not info then
    return nil
  end
  local age = Auctionwell.History.Today() - info.lastDay
  local trend = Auctionwell.History.Trend(key)
  local lines = {
    { T("Auction average"), info.average and (Format(info.average) .. "  = 100 %") or string.format(T("%d of 3 days"), info.days) },
    { T("Last market price"), Format(info.last) .. "  " .. Auctionwell.Percent.Text(info.last, info.average) },
    { T("Last lowest price"), Format(info.low) .. "  " .. Auctionwell.Percent.Text(info.low, info.average) },
    { T("Last searched"), age == 0 and T("today") or string.format(T("%d days ago"), age) },
  }
  if trend then
    local text = trend == "up" and "|cff33ff33" .. T("rising") or trend == "down" and "|cffff4444" .. T("falling")
      or "|cffffa020" .. T("steady")
    lines[#lines + 1] = { T("Price trend"), text .. "|r" }
  end
  return lines
end

local BEST = { vendor = "Vendor", auction = "Auction", disenchant = "Disenchant", either = "Auction or disenchant" }
-- the client's own words on a tooltip of a piece that cannot be traded
local BOUND = { "ITEM_SOULBOUND", "ITEM_ACCOUNTBOUND", "ITEM_BNETACCOUNTBOUND", "ITEM_BIND_QUEST", "ITEM_BIND_ON_PICKUP" }

local function MaterialName(itemID)
  local name = C_Item and C_Item.GetItemNameByID and C_Item.GetItemNameByID(itemID)
  if (issecretvalue and issecretvalue(name)) or type(name) ~= "string" then
    return Auctionwell.Disenchant.NAMES[itemID]
  end
  return name
end

--- "|T<icon>:14|t " of a material, or "" while the client does not know it (the icon needs no server cache)
local function MaterialIcon(itemID)
  local fn = (C_Item and C_Item.GetItemIconByID) or GetItemIcon
  local ok, icon = pcall(fn, itemID)
  if not ok or (issecretvalue and issecretvalue(icon)) or not icon then
    return ""
  end
  return "|T" .. tostring(icon) .. ":14:14|t "
end

local function Soulbound(data)
  for _, line in ipairs(data and data.lines or {}) do
    local text = line.leftText
    if not (issecretvalue and issecretvalue(text)) and type(text) == "string" then
      for _, name in ipairs(BOUND) do
        if text == _G[name] then
          return true
        end
      end
    end
  end
  return false
end

--- Lines { left, right } for a piece of gear: value, auction / vendor, the best choice, then every material with its icon
--- and chance; nil for anything else.
function Tooltip.AdviceLines(link, soulbound)
  local advice = Auctionwell.Advice.For(link, soulbound)
  if not advice then
    return nil
  end
  local value
  if advice.disenchant then
    value = "~" .. Format(advice.disenchant)
  else
    local names = {}
    for i, itemID in ipairs(advice.missing) do
      names[i] = MaterialName(itemID)
    end
    value = "? (" .. string.format(T("no price: %s"), table.concat(names, ", ")) .. ")"
  end
  local auction = advice.bound and T("bound") or advice.auction and "~" .. Format(math.max(0, advice.auction)) or "?"
  local lines = {
    { T("Average from disenchanting"), value },
    { T("Auction") .. ": " .. auction, T("Vendor") .. ": " .. Format(advice.vendor) },
    { T("Best"), advice.best and T(BEST[advice.best]) or "? (" .. T(advice.why) .. ")" },
  }
  -- icons and names line up on the left, money on the right; each amount is what that result is worth on average
  local keep = 1 - Auctionwell.Scope.Cut()
  for _, row in ipairs(advice.rows) do
    local qty = row.min == row.max and tostring(row.min) or row.min .. "-" .. row.max
    local price = Auctionwell.Advice.MaterialPrice(row.itemID)
    lines[#lines + 1] = {
      string.format("%s%s %sx · %g %%", MaterialIcon(row.itemID), MaterialName(row.itemID), qty, row.chance * 100),
      price and "~" .. Format(math.floor((row.min + row.max) / 2 * price * keep)) or "?",
    }
  end
  return lines
end

local function AddAdvice(tooltip, data)
  if Auctionwell.Config.GetProfile().tooltip.advice == false then
    return
  end
  local link
  if tooltip.GetItem then
    local _, shown = tooltip:GetItem()
    link = shown
  end
  link = link or data.hyperlink
  for _, line in ipairs(Tooltip.AdviceLines(link, Soulbound(data)) or {}) do
    tooltip:AddDoubleLine(line[1], line[2], 0.91, 0.72, 0.29, 1, 1, 1)
  end
end

local function Add(tooltip, itemID)
  if Auctionwell.Config.GetProfile().tooltip.enabled == false then
    return
  end
  if not Auctionwell.Money.Number(itemID) then
    return
  end
  -- gear is kept per variant: its key comes from the name in the link
  local key
  if C_Item and C_Item.GetItemMaxStackSizeByID and C_Item.GetItemMaxStackSizeByID(itemID) == 1 and tooltip.GetItem then
    local _, link = tooltip:GetItem()
    local _, full = Auctionwell.ItemKey.Link(link)
    key = full and Auctionwell.ItemKey.Item(itemID, full)
  end
  local lines = Tooltip.Lines(itemID, key)
  if lines then
    Tooltip.shown = Tooltip.shown + 1
  end
  for _, line in ipairs(lines or {}) do
    tooltip:AddDoubleLine(line[1], line[2], 0.91, 0.72, 0.29, 1, 1, 1)
  end
end

--- data: the processor's tooltip data. Without it a soulbound piece cannot be told, so no advice.
local function Safe(tooltip, itemID, data)
  local ok, err = pcall(Add, tooltip, itemID)
  if not ok then
    Auctionwell.RecordError("tooltip", err)
  end
  if data then
    ok, err = pcall(AddAdvice, tooltip, data)
    if not ok then
      Auctionwell.RecordError("advice", err)
    end
  end
end

Tooltip.shown = 0 -- tooltips that got price lines since login (for /aw selftest)
Tooltip.mode = nil

function Tooltip.Register()
  Tooltip.mode = TooltipDataProcessor and Enum and Enum.TooltipDataType and "processor" or "hook"
  if TooltipDataProcessor and Enum and Enum.TooltipDataType then
    TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Item, function(tooltip, data)
      if (tooltip == GameTooltip or tooltip == ItemRefTooltip) and data then
        Safe(tooltip, data.id, data)
      end
    end)
  elseif GameTooltip and GameTooltip.HookScript then
    GameTooltip:HookScript("OnTooltipSetItem", function(tooltip)
      local _, link = tooltip:GetItem()
      Safe(tooltip, tonumber(link and link:match("item:(%d+)")))
    end)
  end
end
