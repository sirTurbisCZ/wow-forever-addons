--[[ Auctionwell.Settings — the one settings window. M1: the action key, the minimap button and the language. ]]

Auctionwell = Auctionwell or {}

local Mod = {}
Auctionwell.Settings = Mod

local Lang = Auctionwell.Lang
local T = Lang.T
local frame

-- BEGIN SHARED:Tip v1
-- Shared by BetterBackpack (footer), Plateband and Auctionwell (issue #88); tools/shared_check.lua compares the copies.
--- One-sentence tooltip on a widget. `text` is a string (English or already translated: it is translated again when the tooltip
--- is shown, so it follows a language change) or a function returning the text. `anchor` defaults to "ANCHOR_RIGHT".
--- The OnEnter / OnLeave scripts are set once per widget; a second call only replaces the text (kept in widget.tip).
local function Tip(w, text, anchor)
  if text == nil or text == "" then
    return
  end
  w.tip = text
  w.tipSrc = type(text) == "string" and Auctionwell.Lang.EN(text) or nil
  w.tipAnchor = anchor or "ANCHOR_RIGHT"
  if w.tipHooked then
    return
  end
  w.tipHooked = true
  w:SetScript("OnEnter", function(self)
    if not (GameTooltip and GameTooltip.SetOwner) then
      return
    end
    local t = self.tip
    if type(t) == "function" then
      t = t()
    else
      t = Auctionwell.Lang.T(self.tipSrc)
    end
    if type(t) == "string" and t ~= "" then
      GameTooltip:SetOwner(self, self.tipAnchor)
      GameTooltip:SetText(t, 1, 1, 1, 1, true)
      GameTooltip:Show()
    end
  end)
  w:SetScript("OnLeave", function()
    if GameTooltip then
      GameTooltip:Hide()
    end
  end)
end
-- END SHARED:Tip

local MODIFIERS = { LSHIFT = true, RSHIFT = true, LCTRL = true, RCTRL = true, LALT = true, RALT = true, UNKNOWN = true }

--- "SHIFT-F", "MOUSEWHEELDOWN", ... with the held modifiers in the order the client expects.
function Mod.KeyName(base)
  local prefix = ""
  if IsAltKeyDown and IsAltKeyDown() then
    prefix = prefix .. "ALT-"
  end
  if IsControlKeyDown and IsControlKeyDown() then
    prefix = prefix .. "CTRL-"
  end
  if IsShiftKeyDown and IsShiftKeyDown() then
    prefix = prefix .. "SHIFT-"
  end
  return prefix .. base
end

local function Cfg()
  return Auctionwell.Config.GetProfile()
end

local function Build()
  local f = CreateFrame("Frame", "AuctionwellSettings", UIParent, "BasicFrameTemplateWithInset")
  f:SetSize(380, 345)
  f:SetPoint("CENTER", UIParent, "CENTER", 0, 40)
  f:SetFrameStrata("DIALOG")
  f:SetMovable(true)
  f:EnableMouse(true)
  f:SetClampedToScreen(true)
  f:RegisterForDrag("LeftButton")
  f:SetScript("OnDragStart", f.StartMoving)
  f:SetScript("OnDragStop", f.StopMovingOrSizing)
  tinsert(UISpecialFrames, "AuctionwellSettings")

  local title = f:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  title:SetPoint("TOP", 0, -6)

  local function Button(y, onClick)
    local b = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
    b:SetSize(320, 24)
    b:SetPoint("TOP", 0, y)
    b:SetScript("OnClick", onClick)
    return b
  end

  local capturing = false
  local keyButton, clearButton, minimapButton, langButton, tooltipButton, adviceCheck, adviceLabel

  local function StopCapture()
    capturing = false
    keyButton:EnableKeyboard(false)
    keyButton:EnableMouseWheel(false)
    Mod.Refresh()
  end

  local function Take(base)
    if not capturing or MODIFIERS[base] then
      return
    end
    if base ~= "ESCAPE" then
      Cfg().key.next = Mod.KeyName(base)
    end
    StopCapture()
  end

  keyButton = Button(-40, function(_, mouse)
    if capturing then
      if mouse == "MiddleButton" then
        Take("BUTTON3")
      elseif mouse == "Button4" then
        Take("BUTTON4")
      elseif mouse == "Button5" then
        Take("BUTTON5")
      end
      return
    end
    capturing = true
    keyButton:EnableKeyboard(true)
    keyButton:EnableMouseWheel(true)
    keyButton:SetText(T("Press a key or roll the wheel (Esc cancels)"))
  end)
  keyButton:RegisterForClicks("AnyUp")
  keyButton:SetScript("OnKeyDown", function(_, key)
    Take(key)
  end)
  keyButton:SetScript("OnMouseWheel", function(_, delta)
    Take(delta > 0 and "MOUSEWHEELUP" or "MOUSEWHEELDOWN")
  end)
  keyButton:EnableKeyboard(false)
  keyButton:EnableMouseWheel(false)
  keyButton:SetScript("OnHide", function()
    if capturing then
      StopCapture()
    end
  end)
  Tip(keyButton, T("The key for the next action. It is taken only while the auction house is open."))

  clearButton = Button(-70, function()
    Cfg().key.next = nil
    Mod.Refresh()
  end)
  minimapButton = Button(-110, function()
    Auctionwell.Modules.Minimap.SetShown(Cfg().minimap.show == false)
    Mod.Refresh()
  end)
  langButton = Button(-140, function()
    Lang.Cycle()
  end)

  tooltipButton = Button(-170, function()
    Cfg().tooltip.enabled = Cfg().tooltip.enabled == false
    Mod.Refresh()
  end)

  adviceCheck = CreateFrame("CheckButton", nil, f, "UICheckButtonTemplate")
  adviceCheck:SetSize(24, 24)
  adviceCheck:SetPoint("TOPLEFT", 28, -198)
  adviceCheck:SetScript("OnClick", function(self)
    Cfg().tooltip.advice = self:GetChecked() and true or false
  end)
  Tip(adviceCheck, T("Tooltip of green to epic gear: vendor, auction or disenchant. Hold Shift for the materials."))
  adviceLabel = f:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
  adviceLabel:SetPoint("LEFT", adviceCheck, "RIGHT", 4, 0)

  local limitLabel = f:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
  limitLabel:SetPoint("TOPLEFT", 30, -236)
  local limit = CreateFrame("EditBox", nil, f, "InputBoxTemplate")
  limit:SetSize(90, 20)
  limit:SetPoint("TOPRIGHT", -34, -230)
  limit:SetAutoFocus(false)
  limit:SetNumeric(true)
  limit:SetMaxLetters(7)
  local function SaveLimit(self)
    local gold = tonumber(self:GetText()) or 0
    Auctionwell.Ledger.DB().tradeLimit = gold * 10000
  end
  limit:SetScript("OnTextChanged", function(self, byUser)
    if byUser then
      SaveLimit(self)
    end
  end)
  limit:SetScript("OnEnterPressed", limit.ClearFocus)
  limit:SetScript("OnEscapePressed", limit.ClearFocus)
  Tip(limit, T("The most this character may have invested in goods bought here. 0 means no limit."))

  local pctLabel = f:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
  pctLabel:SetPoint("TOPLEFT", 30, -262)
  local pct = CreateFrame("EditBox", nil, f, "InputBoxTemplate")
  pct:SetSize(40, 20)
  pct:SetPoint("TOPRIGHT", -34, -256)
  pct:SetAutoFocus(false)
  pct:SetNumeric(true)
  pct:SetMaxLetters(2)
  pct:SetScript("OnTextChanged", function(self, byUser)
    local v = tonumber(self:GetText() or "")
    if byUser and v and v >= 10 then
      Cfg().buy.pct = v / 100
    end
  end)
  pct:SetScript("OnEnterPressed", pct.ClearFocus)
  pct:SetScript("OnEscapePressed", pct.ClearFocus)
  Tip(pct, T("A good is bought only at or below this share of its average price (10-99). 80 means about 19 % profit."))

  local daysLabel = f:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
  daysLabel:SetPoint("TOPLEFT", 30, -288)
  local days = CreateFrame("EditBox", nil, f, "InputBoxTemplate")
  days:SetSize(40, 20)
  days:SetPoint("TOPRIGHT", -34, -282)
  days:SetAutoFocus(false)
  days:SetNumeric(true)
  days:SetMaxLetters(2)
  days:SetScript("OnTextChanged", function(self, byUser)
    if byUser then
      Cfg().buy.sellDays = tonumber(self:GetText() or "") or 0
    end
  end)
  days:SetScript("OnEnterPressed", days.ClearFocus)
  days:SetScript("OnEscapePressed", days.ClearFocus)
  Tip(days, T("0: buy every cheap unit the money allows. Else only what is expected to sell within this many days."))

  f.Update = function()
    daysLabel:SetText(T("Cap: units that sell in days (0 = none)"))
    days:SetText(tostring(Cfg().buy.sellDays or 0))
    pctLabel:SetText(T("Buy at most this % of the average price"))
    pct:SetText(tostring(math.floor(Cfg().buy.pct * 100 + 0.5)))
    limitLabel:SetText(T("Trading limit in gold (0 = none)"))
    limit:SetText(tostring(math.floor(Auctionwell.Ledger.DB().tradeLimit / 10000)))
    tooltipButton:SetText(T(Cfg().tooltip.enabled == false and "Tooltip prices: off" or "Tooltip prices: on"))
    adviceCheck:SetChecked(Cfg().tooltip.advice ~= false)
    adviceLabel:SetText(T("Sell or disenchant advice"))
    title:SetText(T("Auctionwell \226\128\148 Settings"))
    if not capturing then
      keyButton:SetText(string.format(T("Action key: %s"), Cfg().key.next or T("not set")))
    end
    clearButton:SetText(T("Clear the action key"))
    minimapButton:SetText(T(Cfg().minimap.show == false and "Show the minimap button" or "Hide the minimap button"))
    langButton:SetText(string.format(T("language: %s"), Lang.ModeLabel(Lang.Mode())))
  end
  f:Hide()
  return f
end

function Mod.Refresh()
  if frame then
    frame.Update()
    if Auctionwell.Key then
      Auctionwell.Key.Apply()
    end
  end
end

function Mod.Toggle()
  frame = frame or Build()
  if frame:IsShown() then
    frame:Hide()
  else
    frame:Show()
    Mod.Refresh()
  end
end

Lang.OnChange(function()
  Mod.Refresh()
end)
