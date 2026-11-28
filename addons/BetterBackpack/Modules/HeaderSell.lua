-- HeaderSell — small "Sell" button on the Junk lane header (#60).
-- Visible only out of combat and while a vendor window is open. A click runs the same action as Ctrl+Shift+right-click
-- on the lane header (Layout.LaneBulk -> BulkTransfer.TransferLane, which keeps all its own guards).
-- Not protected, no per-frame work: four events, each only shows or hides the button.

BetterBackpack = BetterBackpack or {}
BetterBackpack.Modules = BetterBackpack.Modules or {}

local HeaderSell = {}
BetterBackpack.Modules.HeaderSell = HeaderSell

local L = BetterBackpack.L
local LANE = "junk"
local button

local function Mod(name)
  return BetterBackpack.Modules and BetterBackpack.Modules[name]
end

local function InCombat()
  return InCombatLockdown and InCombatLockdown() and true or false
end

local function AtMerchant()
  local Context = Mod("Context")
  return Context and Context.SpecialRmbContext and Context.SpecialRmbContext() == "merchant" or false
end

local function CursorHasItem_()
  return CursorHasItem and CursorHasItem() and true or false
end

--- The visibility rule: vendor open and not in combat.
function HeaderSell.ShouldShow()
  return AtMerchant() and not InCombat()
end

function HeaderSell.Update()
  if button then
    button:SetShown(HeaderSell.ShouldShow())
  end
end

--- Header tooltip line that names the button (nil while the button is not visible).
function HeaderSell.HeaderLine(laneKey)
  if laneKey == LANE and button and button:IsShown() then
    return L.SELL_HEADER_LINE
  end
  return nil
end

function HeaderSell.Click()
  if InCombat() then
    return false
  end
  local Layout = Mod("Layout")
  if CursorHasItem_() then
    -- an item on the cursor is a lane drop (teach), exactly like on the rest of the header
    return Layout and Layout.DropOnLane and Layout.DropOnLane(LANE) or false
  end
  if not HeaderSell.ShouldShow() then
    return false
  end
  return Layout and Layout.LaneBulk and Layout.LaneBulk(button:GetParent(), LANE) or false
end

local function ShowTooltip(self)
  local Layout = Mod("Layout")
  if not GameTooltip or InCombat() or (Layout and Layout.IsBagFrameVisible and not Layout.IsBagFrameVisible()) then
    return
  end
  GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
  GameTooltip:ClearLines()
  GameTooltip:SetText(L.SELL_TIP_TITLE, 1, 1, 1)
  GameTooltip:AddLine(L.SELL_TIP_BODY, 0.2, 1, 0.4, true)
  local SV = Mod("SellValue")
  local list = Layout and Layout.ListLaneSlots and Layout.ListLaneSlots(LANE, true) or {}
  local valueLine = SV and SV.LaneTooltipLine and SV.LaneTooltipLine(LANE, list)
  GameTooltip:AddLine(valueLine or L.SELL_TIP_EMPTY, 1, 0.82, 0, true)
  GameTooltip:Show()
end

--- A longer Czech label needs a wider button.
function HeaderSell.FitButton(b)
  b:SetWidth(BetterBackpack.Lang.Active() == "cs" and 54 or 40)
end

--- The language changed (#64).
function HeaderSell.Relabel()
  if button then
    button:SetText(L.SELL_BUTTON)
    HeaderSell.FitButton(button)
  end
end

--- Called by Layout once for the Junk header: creates the button (or moves it to a rebuilt header).
function HeaderSell.Attach(header)
  if not header then
    return nil
  end
  if not button then
    local ok, b = pcall(CreateFrame, "Button", nil, header, "UIPanelButtonTemplate")
    if not ok or not b then
      b = CreateFrame("Button", nil, header)
    end
    b:SetSize(40, 16)
    b:SetText(L.SELL_BUTTON)
    HeaderSell.FitButton(b)
    pcall(b.SetNormalFontObject, b, GameFontNormalSmall)
    pcall(b.SetHighlightFontObject, b, GameFontHighlightSmall)
    b:RegisterForClicks("LeftButtonUp")
    b:RegisterForDrag("LeftButton")
    b:SetScript("OnClick", HeaderSell.Click)
    b:SetScript("OnReceiveDrag", function()
      local Layout = Mod("Layout")
      if Layout and Layout.DropOnLane then
        Layout.DropOnLane(LANE)
      end
    end)
    b:SetScript("OnEnter", ShowTooltip)
    b:SetScript("OnLeave", function()
      if GameTooltip then
        GameTooltip:Hide()
      end
    end)
    button = b
  elseif button:GetParent() ~= header then
    button:SetParent(header)
  end
  button:SetFrameLevel((header:GetFrameLevel() or 1) + 3)
  button:ClearAllPoints()
  button:SetPoint("RIGHT", header, "RIGHT", 0, 0)
  HeaderSell.Update()
  return button
end

function HeaderSell.Button()
  return button
end

local events = CreateFrame("Frame")
events:RegisterEvent("MERCHANT_SHOW")
events:RegisterEvent("MERCHANT_CLOSED")
events:RegisterEvent("PLAYER_REGEN_DISABLED")
events:RegisterEvent("PLAYER_REGEN_ENABLED")
events:SetScript("OnEvent", function(_, event)
  HeaderSell.Update()
  if (event == "MERCHANT_SHOW" or event == "MERCHANT_CLOSED") and C_Timer and C_Timer.After then
    -- the vendor window may change its shown state after this event; look again
    C_Timer.After(0, HeaderSell.Update)
  end
end)
