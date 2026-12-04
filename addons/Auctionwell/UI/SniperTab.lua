--[[ Auctionwell.SniperTab — the shopping list made by the sniper: only goods that are cheap and sell. ]]

Auctionwell = Auctionwell or {}

local Tab = {}
Auctionwell.SniperTab = Tab

local T = Auctionwell.Lang.T
local Format = Auctionwell.Money.Format
local Sniper = Auctionwell.Sniper

local ROWS = 17
local panel
local offset = 0
local mode = "deals" -- or "sell"
local openDeal, openSell
local note = ""

local function Text(parent, font, x, y, width, justify)
  local fs = parent:CreateFontString(nil, "OVERLAY", font)
  fs:SetPoint("TOPLEFT", x, y)
  fs:SetWidth(width)
  fs:SetJustifyH(justify or "LEFT")
  fs:SetWordWrap(false)
  return fs
end

local REASONS = {
  ["no average"] = "prices from %d of 3 days",
  ["unknown sales"] = "not known yet whether it sells",
  ["too expensive"] = "not cheap enough",
  ["sells too slowly"] = "sells too slowly, or you hold enough",
  ["no money"] = "no money or over the limit",
  ["nobody sells"] = "nobody sells it now",
}

local function Why(d)
  if not d.reason then
    return T("waiting for its turn")
  end
  local text = T(REASONS[d.reason] or d.reason)
  if d.reason == "no average" then
    text = string.format(text, d.days or 0)
  end
  return "|cff999999" .. text .. "|r"
end

local function Button(parent, width, onClick)
  local b = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
  b:SetSize(width, 20)
  b:SetScript("OnClick", onClick)
  return b
end

--- The row button of a deal: first click asks the price of everything worth buying, the second confirms.
--- Buy.Start / Buy.Confirm run directly in the click, before anything is redrawn.
local function BuyClick(self)
  local Buy = Auctionwell.Buy
  local d = self.deal
  if not d then
    return
  end
  local state, order = Buy.State()
  if state == "QUOTED" and order.itemID == d.itemID then
    Buy.Confirm()
    return
  end
  local ok, why = Buy.Start(d.result, d.qty)
  if ok then
    note = ""
  elseif why == "stale" then
    note = T("checking the price again: click once more")
    Auctionwell.Search.Commodity(d.itemID, function(result)
      if result and result.full then
        Sniper.Look(result)
      end
    end)
  else
    note = why or ""
  end
  Tab.Refresh()
end

local function SellRows()
  local rows = Auctionwell.ToSell.Rows()
  local total = #rows
  offset = math.max(0, math.min(offset, total - ROWS))
  panel.head.name:SetText(T("Item"))
  panel.head.price:SetText(T("Sell for about"))
  panel.head.percent:SetText("%")
  panel.head.max:SetText(T("Expected result"))
  panel.head.qty:SetText(T("Units"))
  for i = 1, ROWS do
    local row, d = panel.rows[i], rows[offset + i]
    row.deal, row.sell = nil, d
    if d then
      row.name:SetText(d.name or Auctionwell.Book.Name(d.itemID))
      row.trend:Set(Auctionwell.History.Trend(d.key))
      row.price:SetText(d.price and Format(d.price) or "")
      row.percent:SetText(Auctionwell.Percent.Text(d.price, Auctionwell.Percent.Average(d.key)))
      row.why:SetWidth(218)
      row.max:SetText(d.profit and ((d.profit < 0 and "-" or "+") .. Format(math.abs(d.profit))) or "")
      row.qty:SetText(tostring(d.held))
      local state = {}
      if d.bags > 0 then
        state[#state + 1] = "|cff55ff55" .. string.format(T("%d ready to post (click)"), d.bags) .. "|r"
      end
      if d.listed > 0 then
        state[#state + 1] = string.format(T("%d on auction"), d.listed)
      end
      if d.away > 0 then
        state[#state + 1] = "|cff999999" .. string.format(T("%d in mail or elsewhere"), d.away) .. "|r"
      end
      if d.vendor then
        table.insert(state, 1, "|cffff4040" .. T("VENDOR PAYS MORE") .. "|r")
      end
      row.why:SetText(table.concat(state, ", "))
      row.buy:Hide()
      row:Show()
    else
      row:Hide()
    end
  end
  panel.empty:SetText(total == 0 and T("Nothing bought here waits to be sold.") or "")
  panel.status:SetText(note)
end

function Tab.Refresh()
  if not panel or not panel:IsShown() then
    return
  end
  panel.toggle:SetText(T(Sniper.Enabled() and "Sniper: on" or "Sniper: off"))
  panel.mode:SetText(T(mode == "deals" and "Show: to sell" or "Show: offers"))
  if mode == "sell" then
    return SellRows()
  end
  local deals = Sniper.Deals()
  local status = string.format(T("watching %d goods (favourites and cheap ones from saved prices)"), #Sniper.Watching())
  local running, checking = Sniper.Progress()
  if running and checking then
    status = string.format(T("%d watched \194\183 checking %s"), #Sniper.Watching(), Auctionwell.Book.Name(checking))
  end
  panel.status:SetText(note ~= "" and note or status)
  panel.head.name:SetText(T("Item"))
  panel.head.price:SetText(T("Lowest price"))
  panel.head.percent:SetText("%")
  panel.head.max:SetText(T("100 % (average)"))
  panel.head.qty:SetText(T("Buy"))
  local others = Sniper.Enabled() and Sniper.Others() or {}
  local total = #deals + #others
  offset = math.max(0, math.min(offset, total - ROWS))
  for i = 1, ROWS do
    local row, n = panel.rows[i], offset + i
    local d = deals[n] or others[n - #deals]
    local deal = n <= #deals
    row.deal, row.sell = d, nil
    local state, order = Auctionwell.Buy.State()
    row.buy.deal = deal and d or nil
    if deal then
      if state == "QUOTED" and order.itemID == d.itemID then
        row.buy:SetText(string.format(T("Confirm %d"), order.qty))
      else
        row.buy:SetText(string.format(T("Buy %d"), d.qty))
      end
      if state == "IDLE" or (state == "QUOTED" and order.itemID == d.itemID) then
        row.buy:Enable()
      else
        row.buy:Disable()
      end
      row.buy:Show()
    else
      row.buy:Hide()
    end
    if d then
      row.name:SetText(Auctionwell.Book.Name(d.itemID))
      row.trend:Set(Auctionwell.History.Trend(Auctionwell.ItemKey.Commodity(d.itemID)))
      row.price:SetText((deal and Format(d.price)) or (d.low and Format(d.low)) or "")
      local normal = Auctionwell.Percent.Average(d.itemID)
      row.percent:SetText(Auctionwell.Percent.Text((deal and d.price) or d.low, normal))
      row.max:SetText(normal and Format(normal) or "")
      row.why:SetWidth(128)
      row.qty:SetText(deal and tostring(d.qty) or "")
      local gain = deal and d.profit
        and string.format("+%s (%d %%)", Format(d.profit), d.percent) or T("good deal")
      row.why:SetText(deal and ("|cff55ff55" .. gain .. "|r") or Why(d))
      if deal and state == "QUOTED" and order.itemID == d.itemID then
        row.qty:SetText(tostring(order.qty)) -- the quoted amount, even if a later look found another
        row.why:SetText("|cffffd100= " .. Format(order.total) .. "|r")
      end
      row:Show()
    else
      row:Hide()
    end
  end
  panel.empty:SetText(not Sniper.Enabled() and T("The sniper is off.")
    or (total == 0 and T("Nothing to watch: add favourites with the star, or do a full scan.") or ""))
end

function Tab.Build(window, top, height, open, sell)
  openDeal, openSell = open, sell
  panel = CreateFrame("Frame", nil, window, "InsetFrameTemplate")
  panel:SetPoint("TOPLEFT", 10, top)
  panel:SetSize(780, height)
  panel.toggle = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
  panel.toggle:SetSize(140, 22)
  panel.toggle:SetPoint("TOPLEFT", 10, -8)
  panel.toggle:SetScript("OnClick", function()
    Sniper.SetEnabled(not Sniper.Enabled())
  end)
  panel.mode = Button(panel, 150, function()
    mode, offset, note = mode == "deals" and "sell" or "deals", 0, ""
    Tab.Refresh()
  end)
  panel.mode:SetPoint("TOPRIGHT", -10, -8)
  panel.status = Text(panel, "GameFontDisable", 164, -13, 440)
  panel.head = {
    name = Text(panel, "GameFontNormalSmall", 12, -40, 165),
    price = Text(panel, "GameFontNormalSmall", 185, -40, 105, "RIGHT"),
    percent = Text(panel, "GameFontNormalSmall", 310, -40, 48, "RIGHT"),
    max = Text(panel, "GameFontNormalSmall", 360, -40, 92, "RIGHT"),
    qty = Text(panel, "GameFontNormalSmall", 456, -40, 40, "RIGHT"),
  }
  panel.rows = {}
  for i = 1, ROWS do
    local row = CreateFrame("Button", nil, panel)
    row:SetSize(760, 21)
    row:SetPoint("TOPLEFT", 10, -58 - (i - 1) * 22)
    row:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight", "ADD")
    row.name = Text(row, "GameFontHighlight", 2, -4, 170)
    row.price = Text(row, "NumberFontNormal", 175, -4, 105, "RIGHT")
    row.trend = Auctionwell.TrendIcon.New(row, 284, -6) -- right after the price
    row.percent = Text(row, "GameFontHighlightSmall", 300, -5, 48, "RIGHT")
    row.max = Text(row, "NumberFontNormal", 350, -4, 92, "RIGHT")
    row.qty = Text(row, "NumberFontNormal", 446, -4, 40, "RIGHT")
    row.why = Text(row, "GameFontHighlightSmall", 492, -5, 128)
    row.buy = Button(row, 130, BuyClick)
    row.buy:SetPoint("RIGHT", -2, 0)
    row:SetScript("OnClick", function(self)
      if self.sell then
        if self.sell.bags > 0 then
          openSell(self.sell.key, self.sell.bags)
        end
      elseif self.deal and self.deal.itemID then
        openDeal(self.deal.itemID)
      end
    end)
    panel.rows[i] = row
  end
  panel.empty = Text(panel, "GameFontNormal", 20, -180, 740, "CENTER")
  panel.empty:SetWordWrap(true)
  panel:EnableMouseWheel(true)
  panel:SetScript("OnMouseWheel", function(_, delta)
    offset = offset - delta * 3
    Tab.Refresh()
  end)
  panel:SetScript("OnShow", Tab.Refresh)
  panel:Hide()
  return panel
end

Sniper.OnChange(Tab.Refresh)
Auctionwell.Buy.OnChange(function(_, message)
  if message then
    note = message
  end
  Tab.Refresh()
end)
