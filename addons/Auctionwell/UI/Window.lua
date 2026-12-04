--[[
  Auctionwell.Window — the standalone trading window, laid out like the game's auction window:
  portrait, search bar with favourites and filter, categories, a sortable list, tabs at the bottom.
  Clicking a row opens the item view where commodities are bought; other items can only be looked at.
]]

Auctionwell = Auctionwell or {}

local Window = {}
Auctionwell.Window = Window

local T = Auctionwell.Lang.T
local Format = Auctionwell.Money.Format
local Search = Auctionwell.Search

local WIDTH, HEIGHT = 800, 538 -- the proportions of the game's auction window
local ROWS, ROW_H, CATS, TIERS = 20, 20, 20, 19
local TOP, BODY = -66, 442

local frame
local tab = "buy"
local rows, offset, selected, result = {}, 0, nil, nil
local sortKey, sortDown = "price", false
local category, subCategory, openClass, catOffset = nil, nil, nil, 0
local filters = {} -- { [filterKey] = true / false }, see Categories.FilterValues
local favoritesShown = false
local status = ""
local notice -- shown at the next opening
local scanText, scanValue, scanStarted -- the full scan bar
local ticking
local buyNote = ""
local judgeNext -- item opened from the shopping list: its quantity is judged again
local picked -- gear: the auction chosen in the item view

local Select, Run

local function Text(parent, font, x, y, width, justify)
  local fs = parent:CreateFontString(nil, "OVERLAY", font)
  fs:SetPoint("TOPLEFT", x, y)
  fs:SetWidth(width)
  fs:SetJustifyH(justify or "LEFT")
  fs:SetWordWrap(false)
  return fs
end

local function Button(parent, width, onClick, template)
  local b = CreateFrame("Button", nil, parent, template or "UIPanelButtonTemplate")
  b:SetSize(width, 22)
  b:SetScript("OnClick", onClick)
  return b
end

local function Inset(parent, x, y, width, height)
  local f = CreateFrame("Frame", nil, parent, "InsetFrameTemplate")
  f:SetPoint("TOPLEFT", x, y)
  f:SetSize(width, height)
  return f
end

local function Shown(widget, shown)
  if shown then
    widget:Show()
  else
    widget:Hide()
  end
end

local function Colored(data)
  local c = data.quality and ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[data.quality]
  if c then
    return c.r, c.g, c.b
  end
  return 1, 1, 1
end

local function ShowItemTooltip(owner, itemID)
  if GameTooltip and itemID then
    GameTooltip:SetOwner(owner, "ANCHOR_RIGHT")
    GameTooltip:SetHyperlink("item:" .. itemID)
    GameTooltip:Show()
  end
end

local function HideTooltip()
  if GameTooltip then
    GameTooltip:Hide()
  end
end

local function Favorites()
  local db = Auctionwell.Config.EnsureDB()
  db.favorites = db.favorites or {}
  return db.favorites
end

local function HasAtlas(name)
  return C_Texture and C_Texture.GetAtlasInfo and C_Texture.GetAtlasInfo(name) and true or false
end

--- `texture` shows the atlas, or the colour when the client does not have it (SetAtlas would silently draw nothing).
local function Art(texture, atlas, r, g, b, a)
  if HasAtlas(atlas) then
    texture:SetAtlas(atlas)
  else
    texture:SetColorTexture(r, g, b, a)
  end
end

--- A scroll bar with arrows, always visible as in the game's window; greyed when there is nothing to scroll.
local function ScrollBar(parent, x, y, height, onValue)
  local bar = CreateFrame("Slider", nil, parent)
  bar:SetPoint("TOPLEFT", x, y - 14)
  bar:SetSize(12, height - 28)
  bar:SetOrientation("VERTICAL")
  local back = bar:CreateTexture(nil, "BACKGROUND")
  back:SetAllPoints()
  back:SetColorTexture(0, 0, 0, 0.6)
  local thumb = bar:CreateTexture(nil, "OVERLAY")
  thumb:SetSize(8, 28)
  thumb:SetColorTexture(0.55, 0.45, 0.2, 0.95)
  bar:SetThumbTexture(thumb)
  bar:SetValueStep(1)
  bar:SetMinMaxValues(0, 0)
  local current, last = 0, 0
  local function Arrow(kind, point, relative, step)
    local b = CreateFrame("Button", nil, parent)
    b:SetSize(16, 14)
    b:SetPoint(point, bar, relative)
    local path = "Interface\\Buttons\\UI-ScrollBar-Scroll" .. kind .. "Button-"
    b:SetNormalTexture(path .. "Up")
    b:SetPushedTexture(path .. "Down")
    b:SetDisabledTexture(path .. "Disabled")
    for _, texture in ipairs({ b:GetNormalTexture(), b:GetPushedTexture(), b:GetDisabledTexture() }) do
      texture:SetTexCoord(0.2, 0.8, 0.25, 0.75) -- cut the empty margins, or only a dot is visible
    end
    b:SetScript("OnClick", function()
      onValue(math.max(0, math.min(last, current + step)))
    end)
    return b
  end
  local up = Arrow("Up", "BOTTOM", "TOP", -1)
  local down = Arrow("Down", "TOP", "BOTTOM", 1)
  bar:SetScript("OnValueChanged", function(self, value)
    if not self.setting then
      onValue(math.floor(value + 0.5))
    end
  end)
  bar.Set = function(self, value, max)
    current, last = value, math.max(0, max)
    self.setting = true
    self:SetMinMaxValues(0, last)
    self:SetValue(value)
    self.setting = false
    Shown(thumb, last > 0)
    if value > 0 then
      up:Enable()
    else
      up:Disable()
    end
    if value < last then
      down:Enable()
    else
      down:Disable()
    end
  end
  return bar
end

--- Add or remove a favourite, and say so.
local function ToggleFavorite(itemID, name)
  local fav = Favorites()
  fav[itemID] = not fav[itemID] or nil
  Auctionwell.Print(string.format(T(fav[itemID] and "added to favourites: %s" or "removed from favourites: %s"), name or "?"))
  if Auctionwell.Probe and Auctionwell.Probe.Log then
    Auctionwell.Probe.Log("favourite", itemID, fav[itemID] or false)
  end
  Window.Refresh()
end

---------------------------------------------------------------------------
-- Full scan bar
---------------------------------------------------------------------------

local function Clock(seconds)
  seconds = math.max(0, math.floor(seconds))
  return string.format("%d:%02d", math.floor(seconds / 60), seconds % 60)
end

--- The progress bar and the button. A one-second timer runs only while something here changes with time.
local function RefreshScan()
  if not frame or not frame:IsShown() then
    return
  end
  local running = Auctionwell.FullScan.Running()
  local left = Auctionwell.FullScan.Cooldown()
  local text, value = scanText or "", scanValue or 0
  if running then
    text = text .. "  " .. Clock(time() - (scanStarted or time()))
  elseif left > 0 then
    local wait = string.format(T("next full scan in %s"), Clock(left))
    text = scanText and (scanText .. "  \194\183  " .. wait) or wait
  elseif not scanText then
    text = T("full scan ready")
  end
  local message = Search.IsOpen() and status or T("open the auction house first")
  if message ~= "" and not running then
    text = message
  end
  frame.bar:SetValue(value)
  frame.barText:SetText(text)
  frame.scan:SetText(T("Full scan")) -- the countdown is on the bar only
  if running or left > 0 then
    frame.scan:Disable()
  else
    frame.scan:Enable()
  end
  if (running or left > 0) and not ticking then
    ticking = true
    C_Timer.After(1, function()
      ticking = false
      RefreshScan()
    end)
  end
end

local function Announce(text)
  Auctionwell.Print(text)
  if PlaySound and SOUNDKIT and SOUNDKIT.READY_CHECK then
    PlaySound(SOUNDKIT.READY_CHECK)
  end
end

--- Reading the list is the first half of the bar, saving the second.
local function ScanProgress(phase, a, b)
  if phase == "waiting" then
    scanStarted, scanValue = time(), 0
    scanText = T("full scan: waiting for the server")
  elseif phase == "arriving" then
    scanValue = 0
    scanText = string.format(T("full scan: receiving %d auctions"), a)
  elseif phase == "reading" then
    scanValue = 0.5 * a / math.max(1, b)
    scanText = string.format(T("full scan: reading %d / %d"), a, b)
  elseif phase == "saving" then
    scanValue = 0.5 + 0.5 * a / math.max(1, b)
    scanText = string.format(T("full scan: saving %d / %d"), a, b)
  elseif phase == "done" then
    scanValue = 1
    scanText = string.format(T("full scan done: %d goods, %d auctions"), a, b)
    Announce(scanText)
    if Auctionwell.Sniper.Enabled() then
      Auctionwell.Sniper.FindCandidates()
    end
  elseif phase == "failed" then
    scanValue = 0
    scanText = T("full scan failed: no usable answer")
    Announce(scanText)
  else
    scanValue = 0
    scanText = T("full scan stopped")
    notice = scanText
    Announce(scanText)
  end
  RefreshScan()
end

local function FullScanClick()
  local started, why = Auctionwell.FullScan.Start(ScanProgress)
  if not started then
    if why == "disabled" then
      status = T("the price history is switched off")
    elseif why == "closed" then
      status = T("open the auction house first")
    end
    Window.Refresh()
  end
end

---------------------------------------------------------------------------
-- Browse view
---------------------------------------------------------------------------

local function SortRows()
  local function Value(r)
    if sortKey == "name" then
      return r.name or ""
    elseif sortKey == "count" then
      return r.quantity or 0
    end
    return r.minPrice or 0
  end
  table.sort(rows, function(a, b)
    local x, y = Value(a), Value(b)
    if x == y then
      return a.itemID < b.itemID
    end
    if sortDown then
      return x > y
    end
    return x < y
  end)
end

local function ScrollTo(value)
  offset = math.max(0, math.min(value, math.max(0, #rows - ROWS)))
  if offset >= #rows - ROWS and #rows > 0 then
    Search.More() -- the next batch from the server, when there is one
  end
  Window.Refresh()
end

local function RefreshList()
  for i = 1, ROWS do
    local row, data = frame.rows[i], rows[offset + i]
    row.data = data
    if data then
      row.icon:SetTexture(data.icon)
      local level = not data.commodity and data.level and data.level > 0 and (" (" .. data.level .. ")") or ""
      row.name:SetText((data.name or "?") .. level)
      row.star:Paint(Favorites()[data.itemID])
      row.percent:SetText(data.commodity
        and Auctionwell.Percent.Text(data.minPrice, Auctionwell.Percent.Average(data.itemID)) or "")
      row.trend:Set(data.commodity and Auctionwell.History.Trend(Auctionwell.ItemKey.Commodity(data.itemID)) or nil)
      row.name:SetTextColor(Colored(data))
      local gold, silver, copper = Auctionwell.Money.Columns(data.minPrice)
      row.gold:SetText(gold)
      row.silver:SetText(silver)
      row.copper:SetText(copper)
      row.count:SetText(tostring(data.quantity or ""))
      row:Show()
    else
      row:Hide()
    end
  end
  frame.listBar:Set(offset, #rows - ROWS)
  local arrow = sortDown and " v" or " ^"
  frame.head.price:SetText(T("Price") .. (sortKey == "price" and arrow or ""))
  frame.head.name:SetText(T("Name") .. (sortKey == "name" and arrow or ""))
  frame.head.count:SetText(T("Available") .. (sortKey == "count" and arrow or ""))
  frame.head.percent:SetText("%")
  frame.empty:SetText(#rows == 0 and status == ""
    and T("Type a name or pick a category. Right-click a row to add it to favourites.") or "")
end

local function RefreshCategories()
  local lines = Auctionwell.Categories.Lines(openClass)
  catOffset = math.max(0, math.min(catOffset, math.max(0, #lines - CATS)))
  frame.catScroll:Set(catOffset, #lines - CATS)
  for i = 1, CATS do
    local button, line = frame.cats[i], lines[catOffset + i]
    button.line = line
    if line then
      local chosen = line.class == category and line.sub == subCategory
      button.text:SetText((line.sub and "    " or "") .. line.text)
      button.text:SetTextColor(chosen and 1 or 0.91, chosen and 1 or 0.72, chosen and 1 or 0.29)
      Shown(button.chosen, chosen)
      button:Show()
    else
      button:Hide()
    end
  end
end

local function Browsed(search, why)
  if not search then
    status = string.format(T("no answer from the auction house (%s)"), tostring(why))
    Window.Refresh()
    return
  end
  rows = Search.BrowseRows()
  SortRows()
  status = #rows == 0 and T("nothing found") or ""
  Window.Refresh()
end

local function Query()
  local list = Auctionwell.Categories.FilterValues(filters)
  local classes
  if category then
    classes = { { classID = category, subClassID = subCategory } }
  end
  return {
    filters = list,
    itemClassFilters = classes,
    minLevel = tonumber(frame.minLevel:GetText() or ""),
    maxLevel = tonumber(frame.maxLevel:GetText() or ""),
  }
end

local function Fresh()
  Auctionwell.Buy.Cancel()
  Search.ClearBrowse()
  buyNote = ""
  rows, offset, selected, result, status = {}, 0, nil, nil, T("searching...")
  tab = "buy"
  frame.filterBox:Hide()
  Window.Refresh()
end

--- Search by what is in the box, the chosen category and the filter.
Run = function()
  favoritesShown = false
  frame.box:ClearFocus()
  local query = Query()
  Fresh()
  Search.Browse(frame.box:GetText() or "", Browsed, query)
end

local function ShowFavorites()
  local ids = {}
  for itemID in pairs(Favorites()) do
    ids[#ids + 1] = itemID
  end
  favoritesShown = true
  category, subCategory = nil, nil
  Fresh()
  if #ids == 0 then
    status = T("no favourites yet: right-click a row in the list")
    Window.Refresh()
    return
  end
  Search.Items(ids, Browsed)
end

---------------------------------------------------------------------------
-- Item view (commodity buying)
---------------------------------------------------------------------------

local function Quantity()
  local text = frame.item.qty:GetText()
  return tonumber(text and text:match("^%s*(%d+)%s*$"))
end

local function RefreshBuy()
  if not frame or not frame:IsShown() then
    return
  end
  local d = frame.item
  local Buy = Auctionwell.Buy
  local state, order = Buy.State()
  local qty = Quantity()
  local commodity = selected and selected.commodity
  local usable = commodity and result and result.itemID == selected.itemID and #result.tiers > 0
  local estimate = usable and qty and qty > 0 and Buy.Estimate(result, qty) or nil
  local max, reference
  if usable then
    max, reference = Buy.MaxPrice(result)
  end
  local worth, cost = "", ""
  if usable then
    worth = max and string.format(T("Worth buying up to %s"), Format(max)) or T("No 3-day average yet: judge the price yourself")
    if estimate then
      cost = string.format(T("%d units cost %s"), qty, Format(estimate))
      local profit, percent = Buy.Profit(reference, qty, estimate)
      if profit then
        cost = cost .. " \194\183 " .. string.format(T("expected result %s (%d %%)"),
          (profit < 0 and "-" or "+") .. Format(math.abs(profit)), percent)
      end
      if max and estimate > qty * max then
        cost = "|cffff5555" .. cost .. "|r"
      end
    end
  end
  if selected and not commodity then
    worth, cost = "", T("Click an auction on the right, then buy it.")
  end
  d.max:SetText(worth)
  d.cost:SetText(cost)
  Shown(d.qty, commodity)
  Shown(d.qtyLabel, commodity)
  Shown(d.buy, selected ~= nil)
  if selected and not commodity then
    local BuyItem = Auctionwell.BuyItem
    local itemState, armed = BuyItem.State()
    local row
    for _, a in ipairs(result and result.rows or {}) do
      if a.auctionID == picked then
        row = a
      end
    end
    local why = row and BuyItem.Check(result, row)
    if itemState == "PLACING" then
      d.buy:SetText(T("Buying..."))
      d.buy:Disable()
    elseif itemState == "ARMED" then
      d.buy:SetText(string.format(T("Confirm: %s"), Format(armed.amount)))
      d.buy:Enable()
    else
      d.buy:SetText(row and row.buyout and string.format(T("Buy for %s"), Format(row.buyout)) or T("Buy"))
      if row and not why then
        d.buy:Enable()
      else
        d.buy:Disable()
      end
    end
    d.buyNote:SetText(buyNote ~= "" and buyNote or why or "")
    return
  end
  if state == "QUOTING" then
    d.buy:SetText(T("Asking the price..."))
    d.buy:Disable()
  elseif state == "QUOTED" and selected and order.itemID == selected.itemID then
    d.buy:SetText(string.format(T("Confirm %d for %s"), order.qty, Format(order.total)))
    d.buy:Enable()
  elseif state == "QUOTED" then
    -- the action key asked for another item's price: this button must not buy it
    d.buy:SetText(string.format(T("Waiting to confirm: %s"), Auctionwell.Book.Name(order.itemID)))
    d.buy:Disable()
  elseif state == "BUYING" then
    d.buy:SetText(T("Buying..."))
    d.buy:Disable()
  else
    d.buy:SetText(T("Buy"))
    if estimate then
      d.buy:Enable()
    else
      d.buy:Disable()
    end
  end
  d.buyNote:SetText(buyNote)
end

local function RefreshItem()
  local d = frame.item
  if not selected then
    return
  end
  d.icon:SetTexture(selected.icon)
  d.name:SetText(selected.name or "?")
  d.name:SetTextColor(Colored(selected))
  d.favorite:SetText(T(Favorites()[selected.itemID] and "Remove from favourites" or "Add to favourites"))
  local market, average, units, note = "", "", "", ""
  if not selected.commodity then
    -- the figures belong to the variant of the chosen auction (else the cheapest one)
    local key = result and result.key
    for _, a in ipairs(result and result.rows or {}) do
      if a.auctionID == picked and a.key then
        key = a.key
      end
    end
    local variant = key and result.byKey and result.byKey[key]
    market = Format(variant and variant.low or (result and result.low) or selected.minPrice)
    units = result and tostring(#result.rows) or tostring(selected.quantity or "")
    local history = key and Auctionwell.History.Get(key)
    average = history and history.average and Format(history.average)
      or string.format(T("%d of 3 days"), history and history.days or 0)
    note = result and not result.full and T("incomplete answer: not saved") or ""
  elseif result then
    local history = Auctionwell.History.Get(Auctionwell.ItemKey.Commodity(selected.itemID))
    market = Format(result.full and result.market or nil)
    average = history and history.average and Format(history.average)
      or string.format(T("%d of 3 days"), history and history.days or 0)
    units = tostring(result.units)
    note = result.full and "" or T("incomplete answer: not saved")
  end
  d.labels.market:SetText(selected.commodity and T("Market now") or T("Lowest price"))
  d.market:SetText(market)
  if selected.commodity and result then
    local normal = Auctionwell.Percent.Average(selected.itemID)
    d.market:SetText(market .. "  " .. Auctionwell.Percent.Text(result.full and result.market or nil, normal))
  end
  Shown(d.chart, selected.commodity)
  if selected.commodity then
    d.chart:Set(selected.itemID)
  end
  d.trend:Set(selected.commodity and Auctionwell.History.Trend(Auctionwell.ItemKey.Commodity(selected.itemID)) or nil)
  d.average:SetText(average)
  d.units:SetText(units)
  d.note:SetText(note)
  local tiers = selected.commodity and result and result.tiers or {}
  d.headQty:SetText(T(selected.commodity and "Units" or "Auction"))
  local auctions = not selected.commodity and result and result.rows or {}
  for i = 1, TIERS do
    local tier = tiers[i]
    d.tiers[i].price:SetText(tier and Format(tier.price) or "")
    d.tiers[i].percent:SetText(tier and Auctionwell.Percent.Text(tier.price, Auctionwell.Percent.Average(selected.itemID)) or "")
    d.tiers[i].qty:SetText(tier and tostring(tier.qty) or "")
    local auction, click = auctions[i], d.tiers[i].click
    if auction then
      -- a row that just changed under the cursor takes no click for a moment
      if click.shownID ~= auction.auctionID then
        click.shownID, click.since = auction.auctionID, GetTime()
      end
      click.auction = auction
      d.tiers[i].price:SetText(auction.buyout and Format(auction.buyout) or T("bid only"))
      d.tiers[i].qty:SetText(auction.own and T("yours") or "")
      d.tiers[i].percent:SetText(picked == auction.auctionID and "<<" or "")
      click:Show()
    else
      click.auction, click.shownID = nil, nil
      click:Hide()
    end
  end
  RefreshBuy()
end

local function SameVariant(a, b)
  return a and b and a.itemID == b.itemID
    and (not (a.ahKey and b.ahKey) or Auctionwell.ItemKey.AH(a.ahKey) == Auctionwell.ItemKey.AH(b.ahKey))
end

Select = function(data)
  if not SameVariant(selected, data) then
    picked = nil
    Auctionwell.BuyItem.Cancel()
    Auctionwell.Buy.Cancel()
    buyNote = ""
    frame.item.qty:SetText("1")
  end
  selected, result = data, nil
  status = T("searching...")
  Window.Refresh()
  if not data.commodity then
    local ahKey = data.ahKey or C_AuctionHouse.MakeItemKey(data.itemID)
    Search.Item(ahKey, function(answer, why)
      if not SameVariant(selected, data) then
        return
      end
      if not answer then
        status = string.format(T("no answer from the auction house (%s)"), tostring(why))
      else
        result, status = answer, ""
      end
      Window.Refresh()
    end)
    return
  end
  Search.Commodity(data.itemID, function(answer, why)
    if not selected or selected.itemID ~= data.itemID then
      return
    end
    if not answer then
      status = string.format(T("no answer from the auction house (%s)"), tostring(why))
    else
      result, status = answer, ""
      if judgeNext == data.itemID then
        judgeNext = nil
        local qty = answer.full and Auctionwell.Deals.Judge(answer) or 0
        frame.item.qty:SetText(tostring(math.max(1, qty)))
        if qty == 0 then
          buyNote = T("no longer a good deal: check before buying")
        end
      end
      if answer.full and Auctionwell.Sniper.Enabled() then
        Auctionwell.Sniper.Look(answer)
      end
    end
    Window.Refresh()
  end)
end

local function Back()
  Auctionwell.BuyItem.Cancel()
  picked = nil
  Auctionwell.Buy.Cancel()
  selected, result, status, buyNote = nil, nil, "", ""
  Window.Refresh()
end

--- The gear button. BuyItem.Place calls the protected function: nothing is redrawn before it.
local function ItemClick()
  local BuyItem = Auctionwell.BuyItem
  local row
  for _, a in ipairs(result and result.rows or {}) do
    if a.auctionID == picked then
      row = a
    end
  end
  if BuyItem.State() == "ARMED" then
    BuyItem.Place(result, row)
    return
  end
  buyNote = ""
  local ok, why = BuyItem.Arm(result, row)
  if not ok and why then
    if why == "stale" and selected then
      Select(selected)
      buyNote = T("prices refreshed: click Buy again")
    else
      buyNote = why
    end
    RefreshBuy()
  end
end

local function BuyClick()
  if selected and not selected.commodity then
    return ItemClick()
  end
  local Buy = Auctionwell.Buy
  if Buy.State() == "QUOTED" then
    Buy.Confirm()
    return
  end
  buyNote = ""
  local ok, why = Buy.Start(result, Quantity())
  if not ok then
    if why == "stale" and selected then
      Select(selected)
      buyNote = T("prices refreshed: click Buy again")
    else
      buyNote = why
    end
  end
  RefreshBuy()
end

---------------------------------------------------------------------------
-- Refresh
---------------------------------------------------------------------------

function Window.Refresh()
  if not frame or not frame:IsShown() then
    return
  end
  local browse = tab == "buy" and not selected
  local item = tab == "buy" and selected ~= nil
  for _, control in ipairs({ frame.fav, frame.box, frame.filter, frame.search }) do
    Shown(control, tab == "buy")
  end
  local changed = false
  for _, choice in ipairs(Auctionwell.Categories.Filters()) do
    if choice.quality then
      changed = changed or filters[choice.key] == false
    else
      changed = changed or filters[choice.key] == true
    end
  end
  changed = changed or (frame.minLevel:GetText() or "") ~= "" or (frame.maxLevel:GetText() or "") ~= ""
  Shown(frame.filterReset, tab == "buy" and changed)
  Shown(frame.catBox, browse)
  Shown(frame.list, browse)
  Shown(frame.item.box, item)
  Shown(frame.item.tierBox, item)
  Shown(frame.sell, tab == "sell")
  Shown(frame.owned, tab == "auctions")
  Shown(frame.sniper, tab == "sniper")
  Shown(frame.bookPanel, tab == "book")
  if browse then
    RefreshCategories()
    RefreshList()
  elseif item then
    RefreshItem()
  elseif tab == "sell" then
    Auctionwell.SellTab.Refresh()
  elseif tab == "auctions" then
    Auctionwell.AuctionsTab.Refresh()
  elseif tab == "sniper" then
    Auctionwell.SniperTab.Refresh()
  elseif tab == "book" then
    Auctionwell.Book.Refresh()
  end
  for _, b in ipairs(frame.tabs) do
    if b.native then
      pcall(b.key == tab and PanelTemplates_SelectTab or PanelTemplates_DeselectTab, b)
    elseif b.key == tab then
      b:LockHighlight()
    else
      b:UnlockHighlight()
    end
  end
  frame.playerMoney:SetText(Format(GetMoney and GetMoney() or 0))
  local limit = Auctionwell.Ledger.DB().tradeLimit
  local invested = Auctionwell.Ledger.Invested()
  frame.money:SetText(limit > 0 and string.format(T("Invested %s of %s"), Format(invested), Format(limit))
    or string.format(T("Invested %s (no limit)"), Format(invested)))
  RefreshScan()
end

local function SetTab(key)
  if key ~= tab then
    Auctionwell.Buy.Cancel()
    buyNote = ""
  end
  tab = key
  frame.filterBox:Hide()
  if key == "auctions" or key == "book" then
    Auctionwell.Owned.Refresh()
  end
  Window.Refresh()
end

---------------------------------------------------------------------------
-- Build
---------------------------------------------------------------------------

local function EditBox(parent, width, numeric)
  local box = CreateFrame("EditBox", nil, parent, "InputBoxTemplate")
  box:SetSize(width, 20)
  box:SetAutoFocus(false)
  box:SetNumeric(numeric and true or false)
  box:SetMaxLetters(numeric and 6 or 60)
  box:SetScript("OnEscapePressed", box.ClearFocus)
  return box
end

local function BuildBar(f)
  f.fav = Button(f, 30, function()
    if favoritesShown then
      favoritesShown = false
      Search.ClearBrowse()
      rows, offset, status = {}, 0, ""
      Window.Refresh()
    else
      ShowFavorites()
    end
  end)
  f.fav:SetPoint("TOPLEFT", 66, -32)
  local atlas = C_Texture and C_Texture.GetAtlasInfo and C_Texture.GetAtlasInfo("auctionhouse-icon-favorite")
  if atlas then
    local star = f.fav:CreateTexture(nil, "OVERLAY")
    star:SetSize(14, 14)
    star:SetPoint("CENTER")
    star:SetAtlas("auctionhouse-icon-favorite")
  else
    f.fav:SetText("*")
  end
  local ok, search = pcall(CreateFrame, "EditBox", nil, f, "SearchBoxTemplate")
  if ok and search then
    search:SetSize(300, 20)
    search:SetAutoFocus(false)
    search:SetMaxLetters(60)
    f.box = search
  else
    f.box = EditBox(f, 300)
  end
  f.box:SetPoint("TOPLEFT", 106, -33)
  f.box:SetScript("OnEnterPressed", function()
    Run()
  end)
  f.filter = Button(f, 80, function()
    Shown(f.filterBox, not f.filterBox:IsShown())
  end)
  f.filter:SetPoint("TOPLEFT", 416, -32)
  f.search = Button(f, 110, function()
    Run()
  end)
  f.search:SetPoint("TOPLEFT", 502, -32)
  f.scan = Button(f, 160, FullScanClick)
  f.scan:SetPoint("TOPRIGHT", -12, -32)

  local arrow = f.filter:CreateTexture(nil, "OVERLAY")
  arrow:SetSize(12, 12)
  arrow:SetPoint("RIGHT", -5, 0)
  arrow:SetTexture("Interface\\ChatFrame\\ChatFrameExpandArrow")

  local box = CreateFrame("Frame", nil, f, "BackdropTemplate")
  box:SetPoint("TOPLEFT", f.filter, "BOTTOMLEFT", 0, -2)
  box:SetSize(180, 300)
  box:SetFrameStrata("DIALOG")
  if box.SetBackdrop then
    box:SetBackdrop({
      bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
      edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
      tile = true, tileSize = 16, edgeSize = 16,
      insets = { left = 4, right = 4, top = 4, bottom = 4 },
    })
    box:SetBackdropColor(0.04, 0.04, 0.04, 0.98)
  end
  box:EnableMouse(true)
  f.filterBox = box
  f.levelLabel = Text(box, "GameFontNormal", 12, -10, 156)
  f.minLevel = EditBox(box, 34, true)
  f.minLevel:SetPoint("TOPLEFT", 20, -28)
  f.dash = Text(box, "GameFontNormal", 58, -32, 10, "CENTER")
  f.dash:SetText("-")
  f.maxLevel = EditBox(box, 34, true)
  f.maxLevel:SetPoint("TOPLEFT", 76, -28)

  f.checks = {}
  f.rarity = false -- the heading exists only when the client has quality filters
  local y = -58
  for _, choice in ipairs(Auctionwell.Categories.Filters()) do
    if choice.quality == 0 then
      f.rarity = Text(box, "GameFontNormal", 12, y - 8, 156)
      y = y - 28
    end
    local check = CreateFrame("CheckButton", nil, box, "UICheckButtonTemplate")
    check:SetSize(22, 22)
    check:SetPoint("TOPLEFT", 10, y)
    check:SetScript("OnClick", function(self)
      filters[choice.key] = self:GetChecked() and true or false
      Window.Refresh()
    end)
    check.label = Text(box, "GameFontHighlight", 36, y - 5, 140)
    local color = choice.quality and ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[choice.quality]
    if color then
      check.label:SetTextColor(color.r, color.g, color.b)
    end
    check.key, check.quality = choice.key, choice.quality
    check:SetChecked(choice.quality ~= nil)
    f.checks[#f.checks + 1] = check
    y = y - 23
  end
  box:SetHeight(-y + 10)
  box:Hide()

  f.filterReset = CreateFrame("Button", nil, f, "UIPanelCloseButton")
  f.filterReset:SetSize(22, 22)
  f.filterReset:SetPoint("CENTER", f.filter, "TOPRIGHT", 0, 0)
  f.filterReset:SetFrameLevel((f.filter:GetFrameLevel() or 1) + 5)
  f.filterReset:SetScript("OnClick", function()
    filters = {}
    f.minLevel:SetText("")
    f.maxLevel:SetText("")
    for _, check in ipairs(f.checks) do
      check:SetChecked(check.quality ~= nil)
    end
    Window.Refresh()
  end)
  f.filterReset:Hide()
end

local function BuildCategories(f)
  local box = Inset(f, 10, TOP, 170, BODY)
  f.catBox = box
  box:EnableMouseWheel(true)
  box:SetScript("OnMouseWheel", function(_, delta)
    catOffset = catOffset - delta
    Window.Refresh()
  end)
  f.cats = {}
  for i = 1, CATS do
    local b = CreateFrame("Button", nil, box)
    b:SetSize(148, 20)
    b:SetPoint("TOPLEFT", 5, -6 - (i - 1) * 20.5)
    local back = b:CreateTexture(nil, "BACKGROUND")
    back:SetPoint("TOPLEFT", -2, 0)
    back:SetPoint("TOPRIGHT", 2, 0)
    back:SetHeight(HasAtlas("auctionhouse-nav-button") and 32 or 18)
    Art(back, "auctionhouse-nav-button", 0.22, 0.19, 0.12, 0.55)
    b.chosen = b:CreateTexture(nil, "BORDER")
    b.chosen:SetPoint("TOPLEFT", -2, 0)
    b.chosen:SetPoint("TOPRIGHT", 2, 0)
    b.chosen:SetHeight(21)
    Art(b.chosen, "auctionhouse-nav-button-select", 0.91, 0.72, 0.29, 0.3)
    b:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight", "ADD")
    b.text = Text(b, "GameFontNormalSmall", 8, -5, 138)
    b:SetScript("OnClick", function(self)
      local line = self.line
      if not line then
        return
      end
      if not line.sub and openClass == line.class and category == line.class and not subCategory then
        openClass, category = nil, nil -- a second click closes the category
        Window.Refresh()
        return
      end
      openClass, category, subCategory = line.class, line.class, line.sub
      Run()
    end)
    f.cats[i] = b
  end
  f.catScroll = ScrollBar(box, 156, -6, BODY - 12, function(value)
    catOffset = value
    Window.Refresh()
  end)
end

local function BuildList(f)
  local list = Inset(f, 184, TOP, 606, BODY)
  f.list = list
  list:EnableMouseWheel(true)
  list:SetScript("OnMouseWheel", function(_, delta)
    ScrollTo(offset - delta * 3)
  end)
  local function Header(key, x, width)
    local b = CreateFrame("Button", nil, list)
    b:SetPoint("TOPLEFT", x, -4)
    b:SetSize(width, 20)
    local back = b:CreateTexture(nil, "BACKGROUND")
    back:SetAllPoints()
    back:SetColorTexture(0.25, 0.22, 0.16, 0.8)
    b:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight", "ADD")
    b:SetScript("OnClick", function()
      if sortKey == key then
        sortDown = not sortDown
      else
        sortKey, sortDown = key, false
      end
      SortRows()
      offset = 0
      Window.Refresh()
    end)
    return Text(b, "GameFontHighlightSmall", 6, -5, width - 12)
  end
  f.head = { price = Header("price", 4, 138), name = Header("name", 144, 372), count = Header("count", 518, 84) }
  f.head.percent = Text(list, "GameFontHighlightSmall", 468, -9, 50, "RIGHT")
  f.head.percent:SetDrawLayer("OVERLAY", 7)
  f.rows = {}
  for i = 1, ROWS do
    local row = CreateFrame("Button", nil, list)
    row:SetSize(584, ROW_H)
    row:SetPoint("TOPLEFT", 4, -26 - (i - 1) * ROW_H)
    row:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight", "ADD")
    row:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    if i % 2 == 0 then
      local stripe = row:CreateTexture(nil, "BACKGROUND")
      stripe:SetAllPoints()
      stripe:SetColorTexture(1, 1, 1, 0.05)
    end
    row.gold = Text(row, "NumberFontNormal", 2, -4, 44, "RIGHT")
    row.silver = Text(row, "NumberFontNormal", 46, -4, 40, "RIGHT")
    row.copper = Text(row, "NumberFontNormal", 86, -4, 40, "RIGHT")
    row.icon = row:CreateTexture(nil, "ARTWORK")
    row.icon:SetSize(16, 16)
    row.icon:SetPoint("LEFT", 146, 0)
    row.name = Text(row, "GameFontHighlight", 166, -4, 296)
    row.percent = Text(row, "GameFontHighlightSmall", 464, -4, 50, "RIGHT")
    row.trend = Auctionwell.TrendIcon.New(row, 129, -6) -- right after the price
    row.count = Text(row, "NumberFontNormal", 520, -4, 40)
    row:SetScript("OnClick", function(self, mouse)
      if not self.data then
        return
      end
      if mouse == "RightButton" then
        ToggleFavorite(self.data.itemID, self.data.name)
      else
        Select(self.data)
      end
    end)
    row:SetScript("OnEnter", function(self)
      ShowItemTooltip(self, self.data and self.data.itemID)
    end)
    row:SetScript("OnLeave", HideTooltip)
    -- a visible star: gold for a favourite, grey otherwise
    local star = CreateFrame("Button", nil, row)
    star:SetSize(18, 18)
    star:SetPoint("RIGHT", -3, 0)
    local icon = star:CreateTexture(nil, "OVERLAY")
    icon:SetAllPoints()
    if HasAtlas("auctionhouse-icon-favorite") then
      icon:SetAtlas("auctionhouse-icon-favorite")
    else
      icon:SetTexture("Interface\\COMMON\\ReputationStar")
      icon:SetTexCoord(0, 0.5, 0, 0.5)
    end
    star.Paint = function(_, on)
      icon:SetDesaturated(not on)
      icon:SetAlpha(on and 1 or 0.35)
    end
    star:SetScript("OnClick", function()
      if row.data then
        ToggleFavorite(row.data.itemID, row.data.name)
      end
    end)
    row.star = star
    f.rows[i] = row
  end
  f.listBar = ScrollBar(list, 592, -26, ROWS * ROW_H, function(value)
    ScrollTo(value)
  end)
  f.empty = Text(list, "GameFontNormal", 20, -150, 566, "CENTER")
  f.empty:SetWordWrap(true)
end

local function BuildItem(f)
  local box = Inset(f, 10, TOP, 480, BODY)
  local tierBox = Inset(f, 494, TOP, 296, BODY)
  local d = { box = box, tierBox = tierBox }
  f.item = d
  d.back = Button(box, 100, Back)
  d.back:SetPoint("TOPLEFT", 10, -10)
  d.favorite = Button(box, 200, function()
    if selected then
      ToggleFavorite(selected.itemID, selected.name)
    end
  end)
  d.favorite:SetPoint("TOPRIGHT", -10, -10)
  d.icon = box:CreateTexture(nil, "ARTWORK")
  d.icon:SetSize(36, 36)
  d.icon:SetPoint("TOPLEFT", 14, -44)
  d.name = Text(box, "GameFontNormalLarge", 60, -54, 400)
  local hover = CreateFrame("Frame", nil, box)
  hover:SetPoint("TOPLEFT", 12, -42)
  hover:SetSize(300, 40)
  hover:EnableMouse(true)
  hover:SetScript("OnEnter", function(self)
    ShowItemTooltip(self, selected and selected.itemID)
  end)
  hover:SetScript("OnLeave", HideTooltip)
  d.labels = {}
  for i, key in ipairs({ "market", "average", "units" }) do
    local y = -96 - (i - 1) * 20
    d.labels[key] = Text(box, "GameFontNormal", 16, y, 160)
    d[key] = Text(box, "GameFontHighlight", 180, y, 160, "RIGHT")
  end
  d.trend = Auctionwell.TrendIcon.New(box, 346, -98)
  d.note = Text(box, "GameFontRedSmall", 16, -160, 450)
  d.max = Text(box, "GameFontNormal", 16, -196, 450)
  d.qtyLabel = Text(box, "GameFontNormal", 16, -224, 80)
  d.qty = EditBox(box, 70, true)
  d.qty:SetPoint("TOPLEFT", 100, -220)
  d.qty:SetText("1")
  d.qty:SetScript("OnEnterPressed", d.qty.ClearFocus)
  d.qty:SetScript("OnTextChanged", function(_, byUser)
    if byUser then
      judgeNext = nil -- the player's own number stays
      Auctionwell.Buy.Cancel()
      buyNote = ""
      RefreshBuy()
    end
  end)
  d.cost = Text(box, "GameFontHighlight", 16, -250, 450)
  d.buy = Button(box, 260, BuyClick)
  d.buy:SetPoint("TOPLEFT", 16, -274)
  d.buyNote = Text(box, "GameFontRedSmall", 16, -306, 450)
  d.chart = Auctionwell.Chart.New(box, 16, -330)
  d.headPrice = Text(tierBox, "GameFontNormalSmall", 10, -10, 170, "RIGHT")
  d.headQty = Text(tierBox, "GameFontNormalSmall", 190, -10, 90, "RIGHT")
  d.tiers = {}
  for i = 1, TIERS do
    local y = -30 - (i - 1) * 20
    d.tiers[i] = {
      price = Text(tierBox, "GameFontHighlightSmall", 10, y, 130, "RIGHT"),
      percent = Text(tierBox, "GameFontHighlightSmall", 142, y, 56, "RIGHT"),
      qty = Text(tierBox, "GameFontHighlightSmall", 190, y, 90, "RIGHT"),
    }
    local click = CreateFrame("Button", nil, tierBox)
    click:SetPoint("TOPLEFT", 6, y + 4)
    click:SetSize(284, 20)
    click:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight", "ADD")
    click:SetScript("OnClick", function(self)
      if self.auction and GetTime() - (self.since or 0) >= 0.35 then
        Auctionwell.BuyItem.Cancel()
        picked, buyNote = self.auction.auctionID, ""
        Window.Refresh()
      end
    end)
    click:SetScript("OnEnter", function(self)
      if self.auction and self.auction.link and GameTooltip then
        GameTooltip:SetOwner(self, "ANCHOR_LEFT")
        GameTooltip:SetHyperlink(self.auction.link)
        GameTooltip:Show()
      end
    end)
    click:SetScript("OnLeave", HideTooltip)
    click:Hide()
    d.tiers[i].click = click
  end
end

local function BuildOtherTabs(f)
  f.sell = Auctionwell.SellTab.Build(f, TOP, BODY)
  f.owned = Auctionwell.AuctionsTab.Build(f, TOP, BODY)
  f.sniper = Auctionwell.SniperTab.Build(f, TOP, BODY, function(itemID)
    tab = "buy"
    Select({ itemID = itemID, commodity = true, name = Auctionwell.Book.Name(itemID),
      icon = C_Item and C_Item.GetItemIconByID and C_Item.GetItemIconByID(itemID) })
    judgeNext = itemID -- the quantity comes from the fresh offers, not from the old list
    Window.Refresh()
  end, function(key, qty)
    Auctionwell.Buy.Cancel()
    tab = "sell"
    Window.Refresh()
    Auctionwell.SellTab.Open(key, qty)
  end)
  f.bookPanel = Auctionwell.Book.Build(f, TOP, BODY)

  f.tabs = {}
  for i, key in ipairs({ "buy", "sell", "auctions", "sniper", "book" }) do
    -- the game's own bottom tabs when the template exists, plain buttons otherwise
    local ok, b = pcall(CreateFrame, "Button", "AuctionwellWindowTab" .. i, f, "PanelTabButtonTemplate")
    if ok and b then
      b.native = type(PanelTemplates_SelectTab) == "function"
      b:SetScript("OnClick", function()
        SetTab(key)
      end)
    else
      b = Button(f, 110, function()
        SetTab(key)
      end)
    end
    if i == 1 then
      b:SetPoint("TOPLEFT", f, "BOTTOMLEFT", 14, 2)
    else
      b:SetPoint("TOPLEFT", f.tabs[i - 1], "TOPRIGHT", 3, 0) -- the game's tabs size themselves to their text
    end
    b.key = key
    f.tabs[i] = b
  end
end

local function CreateShell()
  local ok, f = pcall(CreateFrame, "Frame", "AuctionwellWindow", UIParent, "PortraitFrameTemplate")
  if not ok or not f then
    f = CreateFrame("Frame", "AuctionwellWindow", UIParent, "BasicFrameTemplateWithInset")
  end
  return f
end

local function SetPortrait(f)
  local container = f.PortraitContainer
  local portrait = (type(container) == "table" and container.portrait) or f.portrait
  if type(portrait) == "table" and SetPortraitTexture then
    pcall(SetPortraitTexture, portrait, UnitExists and UnitExists("npc") and "npc" or "player")
  end
end

local function SavePosition(f)
  f:StopMovingOrSizing()
  local point, _, relative, x, y = f:GetPoint(1)
  if point then
    Auctionwell.Config.GetProfile().window = { point = point, relative = relative, x = x, y = y }
  end
end

local function Build()
  local f = CreateShell()
  f:SetSize(WIDTH, HEIGHT)
  local pos = Auctionwell.Config.GetProfile().window
  if type(pos) == "table" and pos.point then
    f:SetPoint(pos.point, UIParent, pos.relative, pos.x, pos.y)
  else
    f:SetPoint("CENTER")
  end
  f:SetFrameStrata("HIGH")
  f:SetToplevel(true)
  f:SetMovable(true)
  f:EnableMouse(true)
  f:SetClampedToScreen(true)
  f:RegisterForDrag("LeftButton")
  f:SetScript("OnDragStart", f.StartMoving)
  f:SetScript("OnDragStop", SavePosition)
  tinsert(UISpecialFrames, "AuctionwellWindow")
  f.title = Text(f, "GameFontNormal", 0, -6, WIDTH, "CENTER")

  frame = f
  BuildBar(f)
  BuildCategories(f)
  BuildList(f)
  BuildItem(f)
  BuildOtherTabs(f)
  f.filterBox:SetFrameLevel((f:GetFrameLevel() or 1) + 30)

  local purse = Inset(f, 8, -(HEIGHT - 27), 172, 22)
  local ok, gold = pcall(CreateFrame, "Frame", nil, purse, "ThinGoldEdgeTemplate")
  if ok and gold then
    gold:SetPoint("TOPLEFT", 2, -1)
    gold:SetPoint("BOTTOMRIGHT", -2, 1)
  else
    gold = purse
  end
  f.playerMoney = Text(gold, "NumberFontNormal", 4, -4, 156, "RIGHT")
  f.money = Text(f, "GameFontNormalSmall", 192, -(HEIGHT - 21), 230)
  f.bar = CreateFrame("StatusBar", nil, f)
  f.bar:SetPoint("BOTTOMRIGHT", -10, 7)
  f.bar:SetSize(360, 18)
  f.bar:SetStatusBarTexture("Interface\\TargetingFrame\\UI-StatusBar")
  f.bar:SetStatusBarColor(0.72, 0.55, 0.18)
  f.bar:SetMinMaxValues(0, 1)
  local back = f.bar:CreateTexture(nil, "BACKGROUND")
  back:SetAllPoints()
  back:SetColorTexture(0, 0, 0, 0.55)
  f.barText = f.bar:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  f.barText:SetPoint("CENTER")

  Auctionwell.Key.Build(f)

  f.Update = function()
    if type(f.SetTitle) == "function" and pcall(f.SetTitle, f, "Auctionwell") then
      f.title:SetText("")
    else
      f.title:SetText("Auctionwell")
    end
    f.search:SetText(T("Search"))
    local hint = f.box.Instructions -- the grey text of the game's search box
    if type(hint) == "table" then
      hint:SetText(T("Search"))
    end
    f.filter:SetText(T("Filter"))
    f.levelLabel:SetText(T("Level range"))
    if f.rarity then
      f.rarity:SetText(T("Rarity"))
    end
    for i, choice in ipairs(Auctionwell.Categories.Filters()) do
      if f.checks[i] then
        f.checks[i].label:SetText(choice.label)
      end
    end
    local names = { buy = T("Buy"), sell = T("Sell"), auctions = T("Auctions"), sniper = T("Shopping"), book = T("My trades") }
    for _, b in ipairs(f.tabs) do
      b:SetText(names[b.key])
      if b.native and PanelTemplates_TabResize then
        pcall(PanelTemplates_TabResize, b, 0)
      end
    end
    local d = f.item
    d.back:SetText(T("Back"))
    d.labels.average:SetText(T("100 % (average)"))
    d.labels.units:SetText(T("Others' units"))
    d.headPrice:SetText(T("Price per unit"))
    d.headQty:SetText(T("Units"))
    d.qtyLabel:SetText(T("Quantity"))
  end
  f:SetScript("OnShow", function()
    SetPortrait(f)
    Auctionwell.Key.Apply()
    f.Update()
    Window.Refresh()
  end)
  f:SetScript("OnHide", function()
    Auctionwell.Buy.Cancel()
    Auctionwell.Key.Apply()
  end)
  f:Hide()
  return f
end

function Window.Show()
  frame = frame or Build()
  frame:Show()
  SetPortrait(frame)
  frame.Update()
  Window.Refresh()
end

function Window.Toggle()
  if frame and frame:IsShown() then
    frame:Hide()
  else
    Window.Show()
  end
end

Auctionwell.Buy.OnChange(function(state, message)
  if message then
    buyNote = message
  end
  if state == "IDLE" and message and selected then
    local note = buyNote
    result = nil -- the offers changed: never buy again from the old list
    Select(selected)
    buyNote = note
  end
  if state == "QUOTED" and frame then
    frame.item.buy:Enable()
  end
  Window.Refresh()
end)

Auctionwell.BuyItem.OnChange(function(state, message)
  if message then
    buyNote = message
  end
  if state == "IDLE" and message and selected and not selected.commodity then
    local note = buyNote
    picked, result = nil, nil -- the offers changed
    Select(selected)
    buyNote = note
  end
  Window.Refresh()
end)

Auctionwell.Owned.OnChange(function()
  Window.Refresh()
end)

Search.OnChange(function(what)
  if what == "AUCTION_HOUSE_SHOW" then
    status, notice = notice or status, nil
    Window.Show()
  elseif what == "AUCTION_HOUSE_CLOSED" then
    rows, offset, selected, result, status, tab, favoritesShown = {}, 0, nil, nil, "", "buy", false
    if frame then
      frame:Hide()
    end
  elseif what == "INFO" then
    rows = Search.BrowseRows()
    SortRows()
    if #rows > 0 then
      status = "" -- the names arrived after the answer
    end
    Window.Refresh()
  end
end)

Auctionwell.Lang.OnChange(function()
  if frame then
    frame.Update()
    Window.Refresh()
  end
end)
