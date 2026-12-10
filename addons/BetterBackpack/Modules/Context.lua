--[[
  BetterBackpack.Context — which window (vendor / mail / auction / bank) gives the right-click its meaning. The click
  itself is the game's (NativeSlots); this only names the window for tooltips and merged stacks.
  Mail detect = MailFrame:IsVisible(). Auction = classic AuctionFrame, only when ClickAuctionSellItemButton exists (#71).
]]

BetterBackpack = BetterBackpack or {}
BetterBackpack.Modules = BetterBackpack.Modules or {}

local Context = {}
BetterBackpack.Modules.Context = Context

local function FrameShown(f)
  if not f then
    return false
  end
  if f.IsShown then
    local ok, v = pcall(f.IsShown, f)
    if ok and v then
      return true
    end
  end
  if f.IsVisible then
    local ok, v = pcall(f.IsVisible, f)
    if ok and v then
      return true
    end
  end
  return false
end

local function MerchantIsOpen()
  return FrameShown(MerchantFrame)
end

local function MailSendIsOpen()
  if not (MailFrame and MailFrame.IsVisible) then
    return false
  end
  local okMail, mailVis = pcall(MailFrame.IsVisible, MailFrame)
  if not (okMail and mailVis) then
    return false
  end
  if SendMailFrame and SendMailFrame.IsVisible then
    local ok, vis = pcall(SendMailFrame.IsVisible, SendMailFrame)
    if ok and vis then
      return true
    end
  end
  local tab = MailFrame.selectedTab
  if type(tab) == "number" and tab == 2 then
    return true
  end
  return false
end

local function BankIsOpen()
  -- Forever / retail: BankFrame, BankPanel, or nested BankFrame.BankPanel.
  if FrameShown(BankFrame) then
    return true
  end
  if FrameShown(BankPanel) then
    return true
  end
  if BankFrame and FrameShown(BankFrame.BankPanel) then
    return true
  end
  return false
end

--- Selling at the auction house is not supported (#71): Forever only has C_AuctionHouse (Blizzard_AuctionHouseUI) and
--- the classic ClickAuctionSellItemButton is nil. The "auction" context therefore exists only when that classic call
--- and the classic window are really there; otherwise the right-click keeps its normal secure use and nothing is
--- picked up or put on the cursor.
function Context.AuctionSupported()
  return type(ClickAuctionSellItemButton) == "function"
end

local function AuctionIsOpen()
  if not Context.AuctionSupported() then
    return false
  end
  return FrameShown(AuctionFrame) and true or false
end

--- Blizzard_AuctionHouseUI (loaded on demand). Selling there is not automated (#71); the right-click must only never
--- equip (#101). The frame is only read, never called into or written.
local function ModernAuctionIsOpen()
  return FrameShown(AuctionHouseFrame) and true or false
end

function Context.SpecialRmbContext()
  if MerchantIsOpen() then
    return "merchant"
  end
  if MailSendIsOpen() then
    return "mail"
  end
  if AuctionIsOpen() then
    return "auction"
  end
  if ModernAuctionIsOpen() then
    return "ahmodern"
  end
  if BankIsOpen() then
    return "bank"
  end
  return nil
end
