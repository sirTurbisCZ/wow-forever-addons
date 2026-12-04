--[[
  Auctionwell.AuctionsTab — the player's auctions: undercut check on request and one Cancel button per row.
  "Check prices" only searches; nothing is cancelled without a click on that auction's button.
]]

Auctionwell = Auctionwell or {}

local Tab = {}
Auctionwell.AuctionsTab = Tab

local T = Auctionwell.Lang.T
local Format = Auctionwell.Money.Format
local Sell = Auctionwell.Sell
local Search = Auctionwell.Search

local ROWS = 18
local ARM = 0.5 -- a row that just changed under the cursor does not take a click
local panel
local offset, note = 0, ""
local lows = {} -- { [itemID] = { low = cheapest other or false, at } }

local function Text(parent, font, x, y, width, justify)
  local fs = parent:CreateFontString(nil, "OVERLAY", font)
  fs:SetPoint("TOPLEFT", x, y)
  fs:SetWidth(width)
  fs:SetJustifyH(justify or "LEFT")
  fs:SetWordWrap(false)
  return fs
end

--- What the last check says about one auction.
local function Verdict(a)
  if a.sold then
    return T("(sold)")
  end
  local seen = lows[a.key or a.itemID]
  if not seen then
    return ""
  end
  if not seen.low or not a.price or seen.low >= a.price then
    return "|cff55ff55" .. T("cheapest") .. "|r"
  end
  -- cancelling loses the deposit: is there still room to undercut afterwards?
  local floor = Sell.FloorAfterCancel(a)
  if seen.low - 1 < floor then
    return "|cffffaa00" .. string.format(T("undercut at %s: below your floor, keep"), Format(seen.low)) .. "|r"
  end
  return "|cffff5555" .. string.format(T("undercut at %s"), Format(seen.low)) .. "|r"
end

function Tab.Refresh()
  if not panel or not panel:IsShown() then
    return
  end
  local list = Auctionwell.Owned.List()
  offset = math.max(0, math.min(offset, #list - ROWS))
  local state = Sell.State()
  for i = 1, ROWS do
    local row, a = panel.rows[i], list[offset + i]
    local id = a and a.id
    if row.cancel.shownID ~= id then
      row.cancel.shownID, row.cancel.since = id, GetTime()
    end
    row.cancel.auction = a
    row.name:SetText(a and ((a.name or Auctionwell.Book.Name(a.itemID)) .. " x" .. a.qty) or "")
    row.price:SetText(a and Format(a.price) or "")
    row.verdict:SetText(a and Verdict(a) or "")
    if a and not a.sold then
      row.cancel:SetText(T("Cancel"))
      row.cancel:Show()
      if state == "IDLE" and Search.IsOpen() then
        row.cancel:Enable()
      else
        row.cancel:Disable()
      end
    else
      row.cancel:Hide()
    end
  end
  panel.check:SetText(T("Check prices"))
  panel.note:SetText(note ~= "" and note or (#list == 0 and T("no auctions seen") or ""))
end

--- Search the items one after another (queries only).
local function Check()
  local wanted, have = {}, {}
  for _, a in ipairs((Auctionwell.Owned.List())) do
    local key = a.key or a.itemID
    if not a.sold and not have[key] then
      have[key] = true
      wanted[#wanted + 1] = { key = key, itemID = a.itemID, ahKey = a.ahKey, single = a.single }
    end
  end
  local index = 0
  local function Next()
    index = index + 1
    local w = wanted[index]
    if not w then
      note = ""
      return Tab.Refresh()
    end
    note = string.format(T("checking %d / %d"), index, #wanted)
    Tab.Refresh()
    local function Answer(answer)
      if not answer then
        note = T("check stopped: no answer")
        return Tab.Refresh()
      end
      local low, known = answer.low, answer.full
      if w.single then
        low = nil
        local others, matched = 0, false
        for _, row in ipairs(answer.rows) do
          if not row.own then
            others = others + 1
          end
          matched = matched or row.key == w.key
          if row.buyout and not row.own and row.key == w.key then
            low = math.min(low or row.buyout, row.buyout)
          end
        end
        known = known and (matched or others == 0)
      end
      -- an incomplete answer or an unmatched variant is "unknown", never "cheapest"
      lows[w.key] = known and { low = low or false } or nil
      Next()
    end
    if w.single then
      Search.Item(w.ahKey or C_AuctionHouse.MakeItemKey(w.itemID), Answer)
    else
      Search.Commodity(w.itemID, Answer)
    end
  end
  Next()
end

local function CancelClick(self)
  if GetTime() - (self.since or 0) < ARM then
    note = T("the list just changed: click again")
    return Tab.Refresh()
  end
  local ok, why = Sell.Cancel(self.auction)
  if not ok and why then
    note = why
    Auctionwell.Owned.Refresh()
  end
  Tab.Refresh()
end

function Tab.Build(window, top, height)
  panel = CreateFrame("Frame", nil, window, "InsetFrameTemplate")
  panel:SetPoint("TOPLEFT", 10, top)
  panel:SetSize(780, height)
  panel:EnableMouseWheel(true)
  panel:SetScript("OnMouseWheel", function(_, delta)
    offset = offset - delta * 3
    Tab.Refresh()
  end)
  panel.check = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
  panel.check:SetSize(140, 22)
  panel.check:SetPoint("TOPLEFT", 10, -8)
  panel.check:SetScript("OnClick", Check)
  panel.note = Text(panel, "GameFontDisable", 164, -13, 600)
  panel.rows = {}
  for i = 1, ROWS do
    local y = -38 - (i - 1) * 22
    local row = {
      name = Text(panel, "GameFontHighlight", 12, y - 4, 250),
      price = Text(panel, "NumberFontNormal", 266, y - 4, 130, "RIGHT"),
      verdict = Text(panel, "GameFontHighlightSmall", 408, y - 4, 260),
    }
    row.cancel = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
    row.cancel:SetSize(90, 20)
    row.cancel:SetPoint("TOPLEFT", 678, y)
    row.cancel:SetScript("OnClick", CancelClick)
    panel.rows[i] = row
  end
  panel:SetScript("OnShow", function()
    note = ""
    Tab.Refresh()
  end)
  panel:Hide()
  return panel
end

Sell.OnChange(function(state, message)
  if message then
    note = message
  end
  if state == "IDLE" and message then
    Auctionwell.Owned.Refresh()
  end
  Tab.Refresh()
end)
