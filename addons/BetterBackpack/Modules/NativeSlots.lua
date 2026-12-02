--[[
  BetterBackpack.NativeSlots (#107: profile.nativeButtons, default on) — the slots are the game's own,
  UNPROTECTED item buttons (ContainerFrameItemButtonTemplate), so the bag can be shown, hidden and laid out in combat.

  One plain holder frame per bag (SetID(bag)); every button is a child of its bag's holder (SetID(slot)), the template
  reads both. The click, drag and tooltip handlers are the template's: HookScript only, never SetScript, never
  RegisterForClicks, and no field the template reads is written here (ours start with _bb). The one exception is the
  state the template's own setters keep (SetHasItem, SetItemButtonCount): the native split reads that count.

  The mode is latched at ADDON_LOADED: /bb native on|off takes effect after /reload.
]]

BetterBackpack = BetterBackpack or {}
BetterBackpack.Modules = BetterBackpack.Modules or {}

local Native = {}
BetterBackpack.Modules.NativeSlots = Native

local Config = BetterBackpack.Config
local Slots = BetterBackpack.Modules.Slots
local T = BetterBackpack.Lang.T

local SLOT = 37
local TEMPLATE = "ContainerFrameItemButtonTemplate"
-- template decorations only Blizzard's own container update would switch on
local DECOR = { "NewItemTexture", "BattlepayItemTexture", "JunkIcon", "UpgradeIcon", "flash" }

local active -- nil until Init, then fixed for the session
local holders = {} -- bag id -> holder frame
local made = {} -- every native button

local function Mod(name)
  return BetterBackpack.Modules and BetterBackpack.Modules[name]
end

local function InCombat()
  return InCombatLockdown and InCombatLockdown() and true or false
end

--- id of the item on the cursor (true when unreadable), nil when it carries no item
local function CursorID()
  if not GetCursorInfo then
    return nil
  end
  local ok, kind, id = pcall(GetCursorInfo)
  if ok and kind == "item" then
    return Slots.SafeNum(id) or true
  end
  return nil
end

local function Modified()
  return (IsShiftKeyDown and IsShiftKeyDown()) or (IsControlKeyDown and IsControlKeyDown())
    or (IsAltKeyDown and IsAltKeyDown()) or false
end

function Native.Active()
  return active == true
end

--- A split made by the game's own split window: remember the item, so its new stack keeps its own icon (see the drop).
local function OnSplit(bag, slot)
  if active then
    Slots._bbSplitItem = Slots.ItemIDForBagSlot(bag, slot)
    Slots.ClearDragSource()
    local SM = Mod("StackMerge")
    if SM and SM.Trace then
      SM.Trace("split from slot " .. tostring(bag) .. ":" .. tostring(slot) .. " item " .. tostring(Slots._bbSplitItem))
    end
  end
end

function Native.Init()
  if active ~= nil then
    return
  end
  local p = Config.GetProfile()
  active = p and p.nativeButtons == true or false
  if active and hooksecurefunc and C_Container and C_Container.SplitContainerItem then
    pcall(hooksecurefunc, C_Container, "SplitContainerItem", OnSplit)
  end
end

-- ---------------------------------------------------------------- right-click: the extra stacks of a merged icon

--[[
  The right-click itself is the game's (sells, deposits, attaches, posts, uses): it moves ONE stack. A merged icon
  stands for several, so at a vendor, mailbox or bank the other stacks follow after the native click, out of combat.
  The list is taken before the click (the clicked slot may be empty after it) and never contains the clicked slot.
]]
local function PlanExtras(btn)
  if InCombat() or Modified() or CursorID() then
    return nil
  end
  if type(btn._bbMergedStacks) ~= "number" or btn._bbMergedStacks < 2 then
    return nil
  end
  if SpellIsTargeting and SpellIsTargeting() then
    return nil
  end
  local Context, SM = Mod("Context"), Mod("StackMerge")
  local ctx = Context and Context.SpecialRmbContext()
  if not SM or (ctx ~= "merchant" and ctx ~= "mail" and ctx ~= "bank") then
    return nil
  end
  if ctx == "merchant" and MerchantFrame and MerchantFrame.selectedTab == 2 then
    return nil -- buyback tab: the game's click sells nothing there
  end
  local bag, slot = btn._bbBag, btn._bbSlot
  local info = Slots.Info(bag, slot)
  if not info or info.isLocked then
    return nil -- the game's click will not move it: leave the rest alone too
  end
  local rest = {}
  for _, e in ipairs(SM.CollectMergeGroup(bag, slot, btn._bbMergedFrom) or {}) do
    if not (e.bag == bag and e.slot == slot) then
      rest[#rest + 1] = { bag = e.bag, slot = e.slot }
    end
  end
  return #rest > 0 and { ctx = ctx, rest = rest } or nil
end

local function RunExtras(plan)
  local Context, BT = Mod("Context"), Mod("BulkTransfer")
  if plan and BT and Context and Context.SpecialRmbContext() == plan.ctx then
    BT.TransferSlotList(plan.rest, "merged stack")
  end
end

-- ---------------------------------------------------------------- hooks (all of them run after the template's own)

--- After a pick-up / drop made by the template: the drag source for the lane headers, and a split stack put into an
--- empty slot stays its own icon.
local function AfterMove(btn)
  local held = CursorID()
  local bag, slot = btn._bbBag, btn._bbSlot
  -- the slot may not report the new item yet (server round trip): an empty cell that took the cursor is enough
  local there = btn._bbPaintedEmpty and Slots.ItemIDForBagSlot(bag, slot) or nil
  if not held and Slots._bbSplitItem and btn._bbPaintedEmpty and (there == nil or there == Slots._bbSplitItem) then
    local SM = Mod("StackMerge")
    if SM then
      SM.MarkSeparate(bag, slot, Slots._bbSplitItem)
    end
    Slots._bbSplitItem = nil
  end
  local itemID = btn._bbIdBefore or Slots.ItemIDForBagSlot(bag, slot)
  if not itemID and held and held ~= true then
    itemID = held
  end
  if held then
    Slots.SetDragSource({ bag = bag, slot = slot, lane = btn._bbLane, itemID = itemID })
  else
    Slots.ClearDragSource()
  end
  local Layout = Mod("Layout")
  if Layout and Layout.SetDropHints then
    pcall(Layout.SetDropHints, held ~= nil)
  end
end

local function AfterClickChrome(btn)
  if C_Timer and C_Timer.After then
    C_Timer.After(0, function()
      Slots.SyncBevelAfterClick(btn)
    end)
  else
    Slots.SyncBevelAfterClick(btn)
  end
end

--- Our lines under the game's item tooltip. The game rebuilds the tooltip every few moments (UpdateTooltip), so the
--- line count tells whether ours are still there.
local function AddTooltipLines(btn)
  local tip = GameTooltip
  if not tip or (tip.GetOwner and tip:GetOwner() ~= btn) then
    return
  end
  if btn._bbTipLines and tip.NumLines and tip:NumLines() == btn._bbTipLines then
    return
  end
  if not Slots.SlotOccupied(btn._bbBag, btn._bbSlot) then
    return
  end
  local Context = Mod("Context")
  local ctx = Context and Context.SpecialRmbContext()
  local many = (btn._bbMergedStacks or 0) > 1 and not InCombat()
  tip:AddLine(" ", 1, 1, 1, 0)
  if ctx == "merchant" then
    tip:AddLine(T(many and "RMB = sell all merged stacks" or "RMB = sell to vendor"), 0.2, 1, 0.4, true)
  elseif ctx == "mail" then
    tip:AddLine(T(many and "RMB = attach all merged stacks" or "RMB = attach to mail"), 0.2, 1, 0.4, true)
  elseif ctx == "auction" or ctx == "ahmodern" then
    tip:AddLine(T("RMB = put in auction"), 0.2, 1, 0.4, true)
  elseif ctx == "bank" then
    tip:AddLine(T(many and "RMB = deposit all merged stacks" or "RMB = deposit to bank"), 0.2, 1, 0.4, true)
  else
    tip:AddLine(T("RMB = use / learn"), 0.6, 0.8, 1, true)
  end
  tip:Show()
  btn._bbTipLines = tip.NumLines and tip:NumLines() or nil
end

local function Wire(btn)
  btn:HookScript("OnMouseDown", function(self, button)
    -- waiting Trash stacks are destroyed inside the player's click (not while picking up: it would fight the cursor)
    if button == "LeftButton" and not CursorID() and not InCombat() then
      local Trash = Mod("Trash")
      if Trash and Trash.FlushOnClick then
        Trash.FlushOnClick()
      end
    end
    self._bbTipLines = nil
  end)
  btn:HookScript("PreClick", function(self, button)
    self._bbIdBefore = Slots.ItemIDForBagSlot(self._bbBag, self._bbSlot)
    self._bbExtra = button == "RightButton" and PlanExtras(self) or nil
  end)
  btn:HookScript("OnClick", function(self, button)
    local plan = self._bbExtra
    self._bbExtra = nil
    if button == "RightButton" then
      RunExtras(plan)
    elseif not Modified() then
      AfterMove(self)
    end
    AfterClickChrome(self)
  end)
  btn:HookScript("OnDragStart", function(self)
    self._bbIdBefore = nil
    AfterMove(self)
  end)
  btn:HookScript("OnReceiveDrag", function(self)
    self._bbIdBefore = nil
    AfterMove(self)
  end)
  btn:HookScript("OnEnter", function(self)
    if self.BagIndicator and self.BagIndicator.Hide then
      self.BagIndicator:Hide()
    end
    AddTooltipLines(self) -- a no-op when the template's OnEnter already ran the hooked UpdateTooltip
  end)
  btn:HookScript("OnLeave", function(self)
    self._bbTipLines = nil
    local L = Mod("Layout")
    if L and L.IsShown() and L.GetBagFocus() ~= nil then
      pcall(L.SetBagFocus, L.GetBagFocus())
    end
  end)
  if hooksecurefunc and type(btn.UpdateTooltip) == "function" then
    pcall(hooksecurefunc, btn, "UpdateTooltip", AddTooltipLines)
  end
end

-- ---------------------------------------------------------------- creation, painting, placing

--- The holder frame of a bag; the template reads the bag id from it (button:GetParent():GetID()).
local function Holder(bag, parent)
  local h = holders[bag]
  if not h then
    h = CreateFrame("Frame", nil, parent or _G.BetterBackpackFrame or UIParent)
    h:SetID(bag)
    h:SetAllPoints(h:GetParent())
    holders[bag] = h
  elseif parent and h:GetParent() ~= parent then
    h:SetParent(parent)
    h:SetAllPoints(parent)
  end
  return h
end

--- A new, hidden button for the slot (also in combat). Slots.Acquire keeps it.
function Native.Create(bag, slot, key)
  local b, s = Slots.AttrBagSlot(bag, slot)
  if not b or not s then
    return nil
  end
  local name = "BetterBackpackItem_" .. (tostring(key):gsub("[^%w]", "_"))
  local ok, btn = pcall(CreateFrame, "ItemButton", name, Holder(b), TEMPLATE)
  if not ok or not btn then
    if BetterBackpack.RecordError then
      BetterBackpack.RecordError("native:create", btn)
    end
    return nil
  end
  btn._bbNative = true
  btn._bbNativeBag = b
  btn._bbSecure = false
  btn._bbBag, btn._bbSlot = bag, slot
  btn:Hide()
  btn:SetID(s)
  btn:SetSize(SLOT, SLOT)
  for i = 1, #DECOR do
    local r = btn[DECOR[i]]
    if r and r.Hide then
      r:Hide()
    end
  end
  Wire(btn)
  made[#made + 1] = btn
  return btn
end

--- Called by Slots.SyncVisual before it draws: the template's own state for this slot. The count is the real count of
--- the slot (the native split reads it); a merged icon only changes the text afterwards.
function Native.Prepare(btn, bag, slot)
  local info = Slots.Info(bag, slot)
  btn._bbPaintedEmpty = info == nil
  if btn.SetHasItem then
    pcall(btn.SetHasItem, btn, info and info.iconFileID)
  end
  if SetItemButtonCount then
    pcall(SetItemButtonCount, btn, info and Slots.SafeNum(info.stackCount) or 0)
  end
end

--- x, y: offset from the TOPLEFT of `parent` (the bag frame); the button stays a child of its bag's holder.
function Native.Place(btn, parent, x, y, shown)
  local ok, err = pcall(function()
    Holder(btn._bbNativeBag, parent)
    local py = -y
    if btn._bbPlParent ~= parent or btn._bbPlX ~= x or btn._bbPlY ~= py then
      btn:ClearAllPoints()
      btn:SetPoint("TOPLEFT", parent, "TOPLEFT", x, py)
      btn._bbPlParent, btn._bbPlX, btn._bbPlY = parent, x, py
    end
    btn:SetFrameLevel((parent:GetFrameLevel() or 1) + 80)
    btn._bbPlaced = shown ~= false
    if not btn._bbPlaced then
      btn:Hide()
      return
    end
    btn:SetAlpha(1)
    btn:Show()
    Slots.SyncVisual(btn, btn._bbBag, btn._bbSlot, true)
    Slots.Normalize(btn)
    Slots.SyncQuestBang(btn, btn._bbBag, btn._bbSlot)
  end)
  if not ok and BetterBackpack.RecordError then
    BetterBackpack.RecordError("native:place", err)
  end
end

--- Buttons the layout did not use are really hidden (alpha 0 too: the refresh loops skip those).
function Native.ParkUnused(buttons, used)
  for _, btn in pairs(buttons) do
    if not used[btn] then
      btn._bbPlaced = false
      btn._bbMergedStacks, btn._bbMergedFrom = nil, nil
      btn:SetAlpha(0)
      btn:Hide()
    end
  end
end

-- ---------------------------------------------------------------- command, diagnostics

function Native.Count()
  local protected = 0
  for i = 1, #made do
    local b = made[i]
    if b.IsProtected and b:IsProtected() then
      protected = protected + 1
    end
  end
  return #made, protected
end

--- One English line for the report and /bb dump-like diagnostics.
function Native.Describe()
  local n, protected = Native.Count()
  return string.format("Native item buttons (#107): active=%s saved=%s buttons=%d protected=%d",
    Native.Active() and "on" or "off", Config.GetProfile().nativeButtons and "on" or "off", n, protected)
end

--- /bb native [on|off]
function Native.Command(rest)
  local P = BetterBackpack.Print
  local arg = ((rest or ""):match("^(%S+)") or ""):lower()
  local p = Config.GetProfile()
  if arg == "on" or arg == "off" then
    p.nativeButtons = arg == "on"
    if p.nativeButtons then
      P(T("Native item buttons: on. Type /reload to apply; /bb native off switches back."))
    else
      P(T("Native item buttons: off. Type /reload to apply; /bb native on switches back."))
    end
    return
  end
  P(string.format(T("Native item buttons: %s now, %s after /reload. Usage: /bb native on or /bb native off"),
    T(Native.Active() and "enabled" or "disabled"), T(p.nativeButtons and "enabled" or "disabled")))
end
