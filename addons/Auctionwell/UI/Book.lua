--[[ Auctionwell.Book — the "My trades" tab: goods held, own auctions, profit and the latest entries. Read only. ]]

Auctionwell = Auctionwell or {}

local Book = {}
Auctionwell.Book = Book

local T = Auctionwell.Lang.T
local Format = Auctionwell.Money.Format

local LINES = 13
local panel

local function Name(itemID)
  local name = (C_Item and C_Item.GetItemNameByID and C_Item.GetItemNameByID(itemID))
    or (GetItemInfo and GetItemInfo(itemID))
  return name or ("#" .. tostring(itemID))
end
Book.Name = Name

local function Signed(v)
  return (v < 0 and "|cffff5555-" or "|cff55ff55+") .. Format(math.abs(v)) .. "|r"
end

local function Holdings()
  local out = {}
  for key, pool in pairs(Auctionwell.Ledger.DB().pools) do
    local id = Auctionwell.ItemKey.ItemID(key)
    out[#out + 1] = { (pool.name or Name(id)) .. " x" .. pool.u, Format(pool.c + pool.s) }
  end
  table.sort(out, function(a, b)
    return a[1] < b[1]
  end)
  return out
end

local function Auctions()
  local out = {}
  for _, a in ipairs((Auctionwell.Owned.List())) do
    out[#out + 1] = { Name(a.itemID) .. " x" .. a.qty .. (a.sold and (" " .. T("(sold)")) or ""), Format(a.price) }
  end
  return out
end

local function Entries()
  local ring, out = Auctionwell.Ledger.DB().ledger, {}
  local kinds = { buy = T("bought"), sale = T("sold"), writeoff = T("removed"), lost = T("lost fee") }
  for i = #ring, math.max(1, #ring - LINES + 1), -1 do
    local e = ring[i]
    local id = Auctionwell.ItemKey.ItemID(e.k)
    out[#out + 1] = {
      (kinds[e.kind] or e.kind) .. " " .. Name(id) .. " x" .. e.q,
      e.pl and Signed(e.pl) or Format(e.amount),
    }
  end
  return out
end

function Book.Refresh()
  if not panel or not panel:IsShown() then
    return
  end
  local total, week = Auctionwell.Ledger.Profit(7)
  panel.profit:SetText(string.format(T("Result of sales: %s in total, %s in 7 days"), Signed(total), Signed(week)))
  panel.titles[1]:SetText(T("Goods bought here"))
  panel.titles[2]:SetText(T("My auctions (as last seen)"))
  panel.titles[3]:SetText(T("Latest entries"))
  for column, data in ipairs({ Holdings(), Auctions(), Entries() }) do
    for i = 1, LINES do
      local line, entry = panel.columns[column][i], data[i]
      if entry and i == LINES and #data > LINES then
        entry = { string.format(T("and %d more"), #data - LINES + 1), "" }
      end
      line.left:SetText(entry and entry[1] or "")
      line.right:SetText(entry and entry[2] or "")
    end
  end
end

local function Text(parent, font, x, y, width, justify)
  local fs = parent:CreateFontString(nil, "OVERLAY", font)
  fs:SetPoint("TOPLEFT", x, y)
  fs:SetWidth(width)
  fs:SetJustifyH(justify or "LEFT")
  fs:SetWordWrap(false)
  return fs
end

--- A view of the trading window; the window decides when it is shown.
function Book.Build(window, top, height)
  panel = CreateFrame("Frame", nil, window, "InsetFrameTemplate")
  panel:SetPoint("TOPLEFT", 10, top)
  panel:SetSize(780, height)
  panel.profit = Text(panel, "GameFontHighlight", 12, -10, 700)
  panel.titles, panel.columns = {}, {}
  for column = 1, 3 do
    local x = 12 + (column - 1) * 256
    panel.titles[column] = Text(panel, "GameFontNormal", x, -36, 240)
    panel.columns[column] = {}
    for i = 1, LINES do
      local y = -60 - (i - 1) * 22
      panel.columns[column][i] = {
        left = Text(panel, "GameFontHighlightSmall", x, y, 158),
        right = Text(panel, "GameFontHighlightSmall", x + 160, y, 82, "RIGHT"),
      }
    end
  end
  panel:SetScript("OnShow", Book.Refresh)
  panel:Hide()
  return panel
end

Auctionwell.Lang.OnChange(Book.Refresh)
