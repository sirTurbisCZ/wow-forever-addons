--[[ Auctionwell.SellTab — the Sell tab: goods in the bags on the left, price, floor and Post on the right. ]]

Auctionwell = Auctionwell or {}

local Tab = {}
Auctionwell.SellTab = Tab

local T = Auctionwell.Lang.T
local Format = Auctionwell.Money.Format
local Sell = Auctionwell.Sell
local Search = Auctionwell.Search

local ROWS, TIERS = 20, 18
local panel
local items, offset, selected, result, note, duration = {}, 0, nil, nil, "", 2

local function Text(parent, font, x, y, width, justify)
  local fs = parent:CreateFontString(nil, "OVERLAY", font)
  fs:SetPoint("TOPLEFT", x, y)
  fs:SetWidth(width)
  fs:SetJustifyH(justify or "LEFT")
  fs:SetWordWrap(false)
  return fs
end

local function Number(box)
  return tonumber((box:GetText() or "") ~= "" and box:GetText() or nil)
end

local function Price()
  local g, s, c = Number(panel.gold), Number(panel.silver), Number(panel.copper)
  if not (g or s or c) then
    return nil
  end
  return (g or 0) * 10000 + (s or 0) * 100 + (c or 0)
end

local function SetPrice(copper)
  panel.gold:SetText(tostring(math.floor(copper / 10000)))
  panel.silver:SetText(tostring(math.floor(copper / 100) % 100))
  panel.copper:SetText(tostring(copper % 100))
end

local STRATEGIES = {
  { key = "undercut", label = "Undercut by 1" },
  { key = "match", label = "Match the cheapest" },
  { key = "average", label = "Average (100 %)" },
  { key = "floor", label = "Floor (no loss)" },
}

local function Strategy()
  return Auctionwell.Config.GetProfile().sell.strategy
end

--- Fill in the price of the chosen strategy from the offers just seen.
local function Apply()
  if not selected or not result then
    return
  end
  local average = Auctionwell.Percent.Average(selected.key)
  local qty = Number(panel.qty) or selected.count
  local price, how = Sell.Price(Strategy(), selected.itemID, qty, result, average, selected.key)
  -- gear nobody else sells and without an average: no number to go by, the player types it
  if selected.single and not result.low and not average then
    note = T("nobody else sells this: type a price")
    return
  end
  if not price then -- no average yet
    price, how = Sell.Price("undercut", selected.itemID, qty, result, average, selected.key)
    note = T("no average yet: undercutting instead")
  end
  SetPrice(price)
  if how == "floor" then
    note = T("that price is under your floor: the floor is used")
  elseif how == "alone" then
    note = T("nobody else sells this: check the price")
  end
end

local function Duration(i)
  local name = _G[({ "AUCTION_DURATION_ONE", "AUCTION_DURATION_TWO", "AUCTION_DURATION_THREE" })[i]]
  return type(name) == "string" and name or ({ "12 h", "24 h", "48 h" })[i]
end

function Tab.Refresh()
  if not panel or not panel:IsShown() then
    return
  end
  offset = math.max(0, math.min(offset, #items - ROWS))
  for i = 1, ROWS do
    local row, item = panel.rows[i], items[offset + i]
    row.item = item
    if item then
      row.icon:SetTexture(item.icon)
      row.name:SetText(item.name)
      row.count:SetText(tostring(item.count))
      if selected and selected.uid == item.uid then
        row.chosen:Show()
      else
        row.chosen:Hide()
      end
      row:Show()
    else
      row:Hide()
    end
  end
  panel.empty:SetText(#items == 0 and T("nothing to sell in the bags") or "")
  local state = Sell.State()
  panel.name:SetText(selected and selected.name or T("Click an item in your bags."))
  local qty = Number(panel.qty)
  local price = Price()
  local floor = selected and Sell.Floor(selected.itemID, qty or selected.count, selected.key)
  for _, b in ipairs(panel.strategies) do
    b:SetText((b.key == Strategy() and "> " or "") .. T(b.label))
  end
  panel.floor:SetText(floor and string.format(T("Floor (no loss): %s"), Format(floor)) or "")
  panel.low:SetText(result and string.format(T("Cheapest other: %s"), Format(result.low)) or "")
  local deposit, income = "", ""
  if selected and qty and price then
    deposit = string.format(T("Deposit: %s"), Format(Sell.EntryDeposit(selected, duration, qty)))
    income = string.format(T("You get after the cut: %s"),
      Format(qty * price - math.ceil(qty * price * Auctionwell.Ledger.CUT)))
  end
  panel.deposit:SetText(deposit)
  panel.income:SetText(income)
  for i, b in ipairs(panel.durations) do
    b:SetText((i == duration and "> " or "") .. Duration(i))
  end
  local why = selected and Sell.Check(selected, qty, price, duration)
  local verdict, detail = "", ""
  if selected and result and qty then
    local kind, net, vendor, needed = Sell.Verdict(selected.itemID, qty, price, result, selected.key)
    if kind == "vendor" then
      verdict = "|cffff4040" .. T("SELL TO A VENDOR: you get more") .. "|r"
      detail = string.format(T("vendor pays %s, the auction brings %s per unit"), Format(vendor), Format(net))
    elseif kind == "loss" then
      verdict = "|cffff4040" .. T("NOT WORTH SELLING NOW: a loss") .. "|r"
      detail = string.format(T("you need at least %s per unit, others sell cheaper"), Format(needed))
    elseif kind == "ok" then
      verdict = "|cff40ff40" .. T("WORTH SELLING") .. "|r"
      detail = vendor > 0 and string.format(T("%s more per unit than a vendor pays"), Format(net - vendor))
        or T("a vendor does not buy this")
    end
  end
  panel.verdict:SetText(verdict)
  panel.detail:SetText(detail)
  if state == "WARNED" then
    panel.post:SetText(T("Post despite the warning"))
    panel.post:Enable()
  elseif state == "POSTING" then
    panel.post:SetText(T("Posting..."))
    panel.post:Disable()
  else
    panel.post:SetText(T("Post"))
    if selected and result and not why and state == "IDLE" then
      panel.post:Enable()
    else
      panel.post:Disable()
    end
  end
  panel.note:SetText(note ~= "" and note or (result and why) or "")
  for i = 1, TIERS do
    local tier = result and result.tiers[i]
    panel.tiers[i].price:SetText(tier and Format(tier.price) or "")
    panel.tiers[i].qty:SetText(tier and tostring(tier.qty) or "")
  end
end

local wanted -- quantity asked for when the tab is opened from the "to sell" list

local function Choose(item)
  Sell.Abort()
  selected, result, note = item, nil, T("searching...")
  local qty = wanted and math.min(wanted, item.count) or item.count
  if item.single then
    qty = 1 -- one single item per auction
  end
  wanted = nil
  panel.qty:SetText(tostring(qty))
  panel.gold:SetText("")
  panel.silver:SetText("")
  panel.copper:SetText("")
  Tab.Refresh()
  local function Answer(answer, why)
    if not selected or selected.uid ~= item.uid then
      return
    end
    if not answer or not answer.full then
      note = string.format(T("no answer from the auction house (%s)"), tostring(why or "incomplete"))
    else
      result, note = answer, ""
      if not Price() then -- a price typed while searching stays
        Apply()
      end
    end
    Tab.Refresh()
  end
  if not item.single then
    return Search.Commodity(item.itemID, Answer)
  end
  local ahKey = C_AuctionHouse.GetItemKeyFromItem
    and C_AuctionHouse.GetItemKeyFromItem(ItemLocation:CreateFromBagAndSlot(item.bag, item.slot))
    or C_AuctionHouse.MakeItemKey(item.itemID)
  Search.Item(ahKey, function(found, why)
    if not found then
      return Answer(nil, why)
    end
    -- the same shape as a commodity result: the other sellers' buyouts of this variant
    local tiers, low = {}, nil
    for _, a in ipairs(found.rows) do
      if a.buyout and not a.own and a.key == item.key then
        tiers[#tiers + 1] = { price = a.buyout, qty = 1 }
        low = math.min(low or a.buyout, a.buyout)
      end
    end
    Answer({ full = found.full, tiers = tiers, low = low, at = found.at })
  end)
end

--- Open the form for one good with `qty` units (the tab is shown by the window).
function Tab.Open(key, qty)
  if not panel then
    return
  end
  items = Sell.Bags()
  for _, item in ipairs(items) do
    if item.key == key then
      wanted = qty
      Choose(item)
      return
    end
  end
end

--- Read the bags again; keeps the chosen item while it is still there.
function Tab.Reload()
  if not panel then
    return
  end
  items = Sell.Bags()
  local still
  for _, item in ipairs(items) do
    if selected and item.uid == selected.uid then
      still = item
    end
  end
  selected = still
  if not still then
    result = nil
  end
  Tab.Refresh()
end

local function PostClick()
  local ok, why = Sell.Post(selected, Number(panel.qty), Price(), duration)
  if not ok and why then
    note = why
  end
  Tab.Refresh()
end

local function EditBox(parent, x, y, width, label)
  local box = CreateFrame("EditBox", nil, parent, "InputBoxTemplate")
  box:SetSize(width, 20)
  box:SetPoint("TOPLEFT", x, y)
  box:SetAutoFocus(false)
  box:SetNumeric(true)
  box:SetMaxLetters(6)
  box:SetScript("OnEscapePressed", box.ClearFocus)
  box:SetScript("OnEnterPressed", box.ClearFocus)
  box:SetScript("OnTextChanged", function(_, byUser)
    if byUser then
      Sell.Abort()
      note = ""
      Tab.Refresh()
    end
  end)
  if label then
    Text(parent, "GameFontHighlight", x + width + 2, y - 4, 16):SetText(label)
  end
  return box
end

local function Inset(parent, x, width, height)
  local f = CreateFrame("Frame", nil, parent, "InsetFrameTemplate")
  f:SetPoint("TOPLEFT", x, 0)
  f:SetSize(width, height)
  return f
end

function Tab.Build(window, top, height)
  panel = CreateFrame("Frame", nil, window)
  panel:SetPoint("TOPLEFT", 10, top)
  panel:SetSize(780, height)

  local list = Inset(panel, 0, 250, height)
  list:EnableMouseWheel(true)
  list:SetScript("OnMouseWheel", function(_, delta)
    offset = offset - delta * 3
    Tab.Refresh()
  end)
  panel.rows = {}
  for i = 1, ROWS do
    local row = CreateFrame("Button", nil, list)
    row:SetSize(240, 20)
    row:SetPoint("TOPLEFT", 5, -8 - (i - 1) * 21)
    row:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight", "ADD")
    row.chosen = row:CreateTexture(nil, "BORDER")
    row.chosen:SetAllPoints()
    row.chosen:SetColorTexture(0.91, 0.72, 0.29, 0.25)
    row.icon = row:CreateTexture(nil, "ARTWORK")
    row.icon:SetSize(16, 16)
    row.icon:SetPoint("LEFT", 2, 0)
    row.name = Text(row, "GameFontHighlightSmall", 24, -5, 172)
    row.count = Text(row, "GameFontHighlightSmall", 198, -5, 38, "RIGHT")
    row:SetScript("OnClick", function(self)
      if self.item then
        Choose(self.item)
      end
    end)
    row:SetScript("OnEnter", function(self)
      if self.item and self.item.link and GameTooltip then
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetHyperlink(self.item.link)
        GameTooltip:Show()
      end
    end)
    row:SetScript("OnLeave", function()
      if GameTooltip then
        GameTooltip:Hide()
      end
    end)
    panel.rows[i] = row
  end
  panel.empty = Text(list, "GameFontDisable", 12, -20, 226)

  local form = Inset(panel, 254, 300, height)
  panel.name = Text(form, "GameFontNormalLarge", 14, -14, 276)
  panel.qtyLabel = Text(form, "GameFontNormal", 14, -50, 90)
  panel.qty = EditBox(form, 110, -46, 60)
  panel.priceLabel = Text(form, "GameFontNormal", 14, -80, 90)
  panel.gold = EditBox(form, 110, -76, 46, Auctionwell.Money.GOLD)
  panel.silver = EditBox(form, 180, -76, 28, Auctionwell.Money.SILVER)
  panel.copper = EditBox(form, 232, -76, 28, Auctionwell.Money.COPPER)
  panel.durations = {}
  for i = 1, 3 do
    local b = CreateFrame("Button", nil, form, "UIPanelButtonTemplate")
    b:SetSize(90, 22)
    b:SetPoint("TOPLEFT", 12 + (i - 1) * 92, -108)
    b:SetScript("OnClick", function()
      Sell.Abort()
      duration, note = i, ""
      Tab.Refresh()
    end)
    panel.durations[i] = b
  end
  panel.strategies = {}
  for i, strategy in ipairs(STRATEGIES) do
    local b = CreateFrame("Button", nil, form, "UIPanelButtonTemplate")
    b:SetSize(136, 22)
    b:SetPoint("TOPLEFT", 12 + ((i - 1) % 2) * 139, -134 - math.floor((i - 1) / 2) * 24)
    b.key, b.label = strategy.key, strategy.label
    b:SetScript("OnClick", function(self)
      Sell.Abort()
      Auctionwell.Config.GetProfile().sell.strategy = self.key
      note = ""
      Apply()
      Tab.Refresh()
    end)
    panel.strategies[i] = b
  end
  panel.floor = Text(form, "GameFontNormal", 14, -190, 276)
  panel.low = Text(form, "GameFontHighlight", 14, -210, 276)
  panel.deposit = Text(form, "GameFontHighlight", 14, -230, 276)
  panel.income = Text(form, "GameFontHighlight", 14, -250, 276)
  panel.post = CreateFrame("Button", nil, form, "UIPanelButtonTemplate")
  panel.post:SetSize(270, 24)
  panel.post:SetPoint("TOPLEFT", 14, -274)
  panel.post:SetScript("OnClick", PostClick)
  panel.verdict = Text(form, "GameFontNormalLarge", 14, -308, 276)
  panel.verdict:SetWordWrap(true)
  panel.detail = Text(form, "GameFontHighlight", 14, -346, 276)
  panel.detail:SetWordWrap(true)
  panel.note = Text(form, "GameFontRedSmall", 14, -384, 276)
  panel.note:SetWordWrap(true)

  local market = Inset(panel, 558, 222, height)
  panel.headPrice = Text(market, "GameFontNormalSmall", 8, -10, 130, "RIGHT")
  panel.headQty = Text(market, "GameFontNormalSmall", 146, -10, 60, "RIGHT")
  panel.tiers = {}
  for i = 1, TIERS do
    local y = -30 - (i - 1) * 21
    panel.tiers[i] = {
      price = Text(market, "GameFontHighlightSmall", 8, y, 130, "RIGHT"),
      qty = Text(market, "GameFontHighlightSmall", 146, y, 60, "RIGHT"),
    }
  end

  panel.Update = function()
    panel.qtyLabel:SetText(T("Quantity"))
    panel.priceLabel:SetText(T("Price per unit"))
    panel.headPrice:SetText(T("Price per unit"))
    panel.headQty:SetText(T("Units"))
  end
  panel:SetScript("OnShow", function()
    note = ""
    panel.Update()
    Tab.Reload()
    result = nil -- old offers are not used: search again
    if selected and Search.IsOpen() then
      Choose(selected)
    end
  end)
  panel:SetScript("OnHide", function()
    Sell.Abort()
  end)
  panel:Hide()
  return panel
end

Sell.OnChange(function(state, message)
  if message then
    note = message
  end
  if state == "IDLE" and message then
    -- after a post or cancel the item is chosen again by hand: the form must not re-arm with the whole rest
    selected, result = nil, nil
    if panel and panel:IsShown() then
      Tab.Reload()
      note = message
    end
  end
  Tab.Refresh()
end)

local events = CreateFrame("Frame")
pcall(events.RegisterEvent, events, "BAG_UPDATE_DELAYED")
events:SetScript("OnEvent", function()
  local ok, err = pcall(function()
    if panel and panel:IsShown() then
      Tab.Reload()
    end
  end)
  if not ok then
    Auctionwell.RecordError("selltab", err)
  end
end)
