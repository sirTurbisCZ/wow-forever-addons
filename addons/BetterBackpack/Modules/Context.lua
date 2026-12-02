--[[
  BetterBackpack.Context — vendor / mail / auction / bank RMB meaning.
  Never UseContainerItem from insecure OnClick.
  No window and bank: the secure "/use <bag> <slot>" macro (the game's own UseContainerItem; type="item" would equip
  a wearable instead of selling or depositing it, #101, and errors on an empty slot, #99).
  Merchant/mail/auction/modern auction house: clear type2 + Pickup + Sell / ClickSendMail / ClickAuctionSellItemButton /
  keep on the cursor (OOC only).
  Mail detect = MailFrame:IsVisible(). Auction = classic AuctionFrame, only when ClickAuctionSellItemButton exists (#71).
]]

BetterBackpack = BetterBackpack or {}
BetterBackpack.Modules = BetterBackpack.Modules or {}

local Context = {}
BetterBackpack.Modules.Context = Context

local Slots = BetterBackpack.Modules.Slots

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

--[[
  Merchant/mail/auction need insecure Pickup RMB. Bank must NOT — the secure "/use <bag> <slot>"
  deposits (native CombinedBags behavior).
]]
function Context.NeedsInsecureSpecialRmb()
  local ctx = Context.SpecialRmbContext()
  return ctx == "merchant" or ctx == "mail" or ctx == "auction" or ctx == "ahmodern"
end

--- At the bank one right-click on a merged icon deposits every stack behind it (#102): the secure "/use" would move
--- only one, so it is taken away for that button and the group goes through the bulk transfer (out of combat).
function Context.NeedsGroupDeposit(btn)
  return btn ~= nil and type(btn._bbMergedStacks) == "number" and btn._bbMergedStacks > 1
    and not (InCombatLockdown and InCombatLockdown()) and Context.SpecialRmbContext() == "bank"
end

local function PickupSlotToCursor(b, s)
  if ClearCursor then
    pcall(ClearCursor)
  end
  local picked = false
  if C_Container and C_Container.PickupContainerItem then
    picked = select(1, pcall(C_Container.PickupContainerItem, b, s))
  elseif PickupContainerItem then
    picked = select(1, pcall(PickupContainerItem, b, s))
  end
  if not picked then
    return false
  end
  if CursorHasItem then
    local ok, v = pcall(CursorHasItem)
    return ok and v and true or false
  end
  return true
end

function Context.TrySpecialRmb(self)
  if not self or (InCombatLockdown and InCombatLockdown()) then
    return false
  end
  if Slots and Slots.Native and Slots.Native() then
    return false -- #107: the right-click is the game's own; a second move here would sell / deposit twice
  end
  -- Bank: a merged icon deposits its whole group; a single stack goes through the secure /use — never
  -- Pickup/PutItemInBag here.
  if Context.NeedsGroupDeposit(self) then
    local BT = BetterBackpack.Modules and BetterBackpack.Modules.BulkTransfer
    if BT and BT.TransferMergeGroup and self._bbBag and self._bbSlot then
      return BT.TransferMergeGroup(self._bbBag, self._bbSlot, self._bbMergedFrom) and true or false
    end
    return false
  end
  if not Context.NeedsInsecureSpecialRmb() then
    return false
  end
  local ctx = Context.SpecialRmbContext()
  local b, s = self._bbBag, self._bbSlot
  if not b or not s then
    return false
  end
  local shift = (IsShiftKeyDown and IsShiftKeyDown()) or self._bbShiftDown == true
  local merged = type(self._bbMergedStacks) == "number" and self._bbMergedStacks > 1
  -- Auction sell slot holds one item — never dump a merge group into it.
  if (shift or merged) and ctx ~= "auction" and ctx ~= "ahmodern" then
    local BT = BetterBackpack.Modules and BetterBackpack.Modules.BulkTransfer
    if BT and BT.TransferMergeGroup then
      local hint = merged and self._bbMergedFrom
      return BT.TransferMergeGroup(b, s, hint) and true or false
    end
  end
  if not PickupSlotToCursor(b, s) then
    return false
  end
  if ctx == "ahmodern" then
    return true -- stays on the cursor: the player drops it into the sell slot
  end
  if ctx == "merchant" and SellCursorItem then
    pcall(SellCursorItem)
    return true
  end
  if ctx == "mail" and ClickSendMailItemButton then
    pcall(ClickSendMailItemButton)
    local BT = BetterBackpack.Modules and BetterBackpack.Modules.BulkTransfer
    if BT and BT.MaybeFillMailSubject then
      BT.MaybeFillMailSubject(b, s)
    end
    if ClearCursor then
      pcall(ClearCursor)
    end
    return true
  end
  if ctx == "auction" and ClickAuctionSellItemButton then
    pcall(ClickAuctionSellItemButton)
    if ClearCursor then
      pcall(ClearCursor)
    end
    return true
  end
  if ClearCursor then
    pcall(ClearCursor)
  end
  return false
end

function Context.SyncSpecialMode()
  if Slots and Slots.SyncAllAttrs then
    Slots.SyncAllAttrs()
  end
end

function Context.ForceRestoreItemUse()
  if Slots and Slots.ForceRestoreItemUse then
    Slots.ForceRestoreItemUse()
  end
end

function Context.ForceRestoreDeferred()
  Context.ForceRestoreItemUse()
  if C_Timer and C_Timer.After then
    C_Timer.After(0, function()
      Context.ForceRestoreItemUse()
    end)
    C_Timer.After(0.15, function()
      Context.ForceRestoreItemUse()
    end)
  end
end
