--[[
  Auctionwell.Chart — the price changes of one item over the last 3 days: one bar per change, newest on the right
  (green higher than the one before, red lower), and a yellow line at the average (100 %).
]]

Auctionwell = Auctionwell or {}

local Chart = {}
Auctionwell.Chart = Chart

local T = Auctionwell.Lang.T
local Format = Auctionwell.Money.Format
local Series = Auctionwell.Series

local STEP, HEIGHT = 6, 70

local function Age(minutes)
  if minutes < 60 then
    return string.format(T("%d min ago"), minutes)
  elseif minutes < 48 * 60 then
    return string.format(T("%d h ago"), math.floor(minutes / 60))
  end
  return string.format(T("%d days ago"), math.floor(minutes / 1440))
end

--- A chart widget; call :Set(itemID).
function Chart.New(parent, x, y)
  local f = CreateFrame("Frame", nil, parent)
  f:SetPoint("TOPLEFT", x, y)
  f:SetSize(STEP * Series.MAX, HEIGHT + 30)
  local function Text(px, py, width, justify)
    local fs = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    fs:SetPoint("TOPLEFT", px, py)
    fs:SetWidth(width)
    fs:SetJustifyH(justify or "LEFT")
    return fs
  end
  local back = f:CreateTexture(nil, "BACKGROUND")
  back:SetPoint("TOPLEFT", 0, -14)
  back:SetSize(STEP * Series.MAX, HEIGHT)
  back:SetColorTexture(0, 0, 0, 0.45)
  local title = Text(0, 0, 200)
  local range = Text(150, 0, STEP * Series.MAX - 150, "RIGHT")
  local oldest = Text(0, -HEIGHT - 16, 200)
  local newest = Text(STEP * Series.MAX - 200, -HEIGHT - 16, 200, "RIGHT")
  local empty = Text(0, -40, STEP * Series.MAX, "CENTER")
  local average = f:CreateTexture(nil, "OVERLAY")
  average:SetSize(STEP * Series.MAX, 1)
  average:SetColorTexture(1, 0.82, 0, 0.9)
  local bars = {}
  for i = 1, Series.MAX do
    local bar = f:CreateTexture(nil, "ARTWORK")
    bar:SetPoint("BOTTOMLEFT", f, "TOPLEFT", (i - 1) * STEP, -14 - HEIGHT)
    bar:SetWidth(STEP - 1)
    bar:Hide()
    bars[i] = bar
  end

  function f:Set(itemID)
    local points, low, high = Series.Recent(itemID and Auctionwell.History.Series(Auctionwell.ItemKey.Commodity(itemID)) or {})
    local normal = itemID and Auctionwell.Percent.Average(itemID)
    title:SetText(T("Price changes, last 3 days"))
    local first = points[1]
    oldest:SetText(first and Age(math.floor(time() / 60) - first.minute) or "")
    newest:SetText(first and T("latest") or "")
    empty:SetText(low and "" or T("no data yet: it fills with each search and scan"))
    range:SetText(low and string.format(T("%s to %s"), Format(low), Format(high)) or "")
    -- the scale does not start at zero: the range above says what the picture covers
    local bottom = low and math.min(low, normal or low) * 0.9 or 0
    local top = low and math.max(high, normal or high) or 1
    local function Height(price)
      return math.max(2, (price - bottom) / math.max(1, top - bottom) * HEIGHT)
    end
    -- newest on the right
    local shift = Series.MAX - #points
    for i = 1, Series.MAX do
      local point, bar = points[i - shift], bars[i]
      if point then
        local previous = points[i - shift - 1]
        bar:SetHeight(Height(point.price))
        if previous and point.price > previous.price then
          bar:SetColorTexture(0.2, 0.85, 0.2, 1)
        elseif previous and point.price < previous.price then
          bar:SetColorTexture(0.9, 0.25, 0.25, 1)
        else
          bar:SetColorTexture(0.6, 0.6, 0.6, 1)
        end
        bar:Show()
      else
        bar:Hide()
      end
    end
    if low and normal then
      average:ClearAllPoints()
      average:SetPoint("BOTTOMLEFT", f, "TOPLEFT", 0, -14 - HEIGHT + Height(normal))
      average:Show()
    else
      average:Hide()
    end
  end
  return f
end
