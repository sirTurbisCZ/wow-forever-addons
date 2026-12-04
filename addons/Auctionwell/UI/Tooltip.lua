--[[ Auctionwell.Tooltip — price lines on item tooltips, only for items found in the history. ]]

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

local function Safe(tooltip, itemID)
  local ok, err = pcall(Add, tooltip, itemID)
  if not ok then
    Auctionwell.RecordError("tooltip", err)
  end
end

Tooltip.shown = 0 -- tooltips that got price lines since login (for /aw selftest)
Tooltip.mode = nil

function Tooltip.Register()
  Tooltip.mode = TooltipDataProcessor and Enum and Enum.TooltipDataType and "processor" or "hook"
  if TooltipDataProcessor and Enum and Enum.TooltipDataType then
    TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Item, function(tooltip, data)
      if (tooltip == GameTooltip or tooltip == ItemRefTooltip) and data then
        Safe(tooltip, data.id)
      end
    end)
  elseif GameTooltip and GameTooltip.HookScript then
    GameTooltip:HookScript("OnTooltipSetItem", function(tooltip)
      local _, link = tooltip:GetItem()
      Safe(tooltip, tonumber(link and link:match("item:(%d+)")))
    end)
  end
end
