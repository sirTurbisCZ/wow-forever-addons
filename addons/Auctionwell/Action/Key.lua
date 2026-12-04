--[[
  Auctionwell.Key — one key (or the mouse wheel) to buy what the sniper found, and the bar that says what it will do.
  One press does exactly one step: ask the price, or confirm it. The bar is shown and the key is taken only while
  there is something to buy, the trading window is open at the auction house, and out of combat.
  Right-click on the bar skips the deal for this visit.
]]

Auctionwell = Auctionwell or {}

local Key = {}
Auctionwell.Key = Key

local T = Auctionwell.Lang.T
local Format = Auctionwell.Money.Format
local Search = Auctionwell.Search

local BUTTON = "AuctionwellNextButton"
local ARM = 0.35 -- the shown step must be this old before a press does it (fast wheel)

local window, bar, button, owner, text
local head, headSign, since = nil, nil, 0
local skipped = {}
local checking, paused, ticking = false, false, false
local bound -- the key currently taken

local function Compute()
  return Auctionwell.Queue.Next({
    now = GetTime(), quoted = Auctionwell.Buy.State() == "QUOTED", deals = Auctionwell.Sniper.Deals(), skipped = skipped,
  })
end

local function Describe(step)
  if step.kind == "confirmbuy" then
    local _, order = Auctionwell.Buy.State()
    return string.format(T("CONFIRM: buy %d x %s for %s"), order.qty, Auctionwell.Book.Name(order.itemID), Format(order.total))
  end
  local name = Auctionwell.Book.Name(step.deal.itemID)
  if step.kind == "check" then
    return string.format(T("CHECK the price of %s"), name)
  end
  local line = string.format(T("BUY %d x %s from %s"), step.deal.qty, name, Format(step.deal.price))
  if step.deal.profit then
    line = line .. " \194\183 " .. string.format(T("profit about %s (%d %%)"), Format(step.deal.profit), step.deal.percent)
  end
  return line
end

local function Busy()
  local buy = Auctionwell.Buy.State()
  return checking or buy == "QUOTING" or buy == "BUYING"
end

--- Take the key only while the bar offers something; never in combat.
local function Bind()
  if not owner or (InCombatLockdown and InCombatLockdown()) then
    return
  end
  local cfg = Auctionwell.Config.GetProfile().key
  local want = cfg.enabled ~= false and not paused and head and bar:IsShown() and cfg.next or nil
  if want ~= bound then
    ClearOverrideBindings(owner)
    if want then
      SetOverrideBindingClick(owner, true, want, BUTTON, "AwKey")
    end
    bound = want
  end
end

local function Open()
  return Search.IsOpen() and window and window:IsVisible()
end

--- Recompute the step; the arm delay starts again whenever what is shown changes.
function Key.Refresh()
  if not bar then
    return
  end
  local open = Open()
  head = open and Compute() or nil
  local busy = open and Busy()
  if not (head or busy) then
    headSign = nil
    bar:Hide()
    return Bind()
  end
  local label = busy and T("waiting for the server...") or Describe(head)
  local sign = label .. "|" .. (head and head.key or "")
  if sign ~= headSign then
    headSign, since = sign, GetTime()
  end
  bar.full = label
  local key = Auctionwell.Config.GetProfile().key.next
  local prefix = paused and T("(paused)") or ("[" .. (key or T("not set")) .. "]")
  text:SetText(prefix .. " " .. label)
  bar.pause:SetText(T(paused and "Resume" or "Pause"))
  bar:Show()
  Bind()
  if not ticking then
    ticking = true
    C_Timer.After(1, function()
      ticking = false
      Key.Refresh()
    end)
  end
end

--- The settings or the window changed.
function Key.Apply()
  if owner and not (InCombatLockdown and InCombatLockdown()) then
    ClearOverrideBindings(owner)
    bound = nil
  end
  Key.Refresh()
end

--- One press. Buy.Start / Buy.Confirm call the protected functions directly: no pcall and no redraw before them.
function Key.Press()
  if paused or not Open() or Busy() or not head or GetTime() - since < ARM then
    return false
  end
  local step, Buy = head, Auctionwell.Buy
  since = GetTime()
  local ok, why
  if step.kind == "check" then
    checking = true
    Search.Commodity(step.deal.itemID, function(result)
      checking = false
      if result and result.full then
        Auctionwell.Sniper.Look(result)
      else
        skipped[step.key] = true
      end
      Key.Refresh()
    end)
    ok = true
  elseif step.kind == "buy" then
    ok, why = Buy.Start(step.deal.result, step.deal.qty) -- asks the price; confirming is another press
    if not ok then
      -- a temporary refusal (old data, a price on its way) must not put the item aside for the visit
      if why == "stale" then
        Auctionwell.Sniper.Forget(step.deal.itemID)
      elseif why then
        Auctionwell.Print(why)
      end
    end
  else
    ok = Buy.Confirm() -- false while still arming: press again
  end
  Key.Refresh()
  return ok
end

function Key.Skip()
  local step = head -- cancelling a quote redraws the bar and replaces `head`
  if step then
    skipped[step.key] = true
    if step.kind == "confirmbuy" then
      -- a skipped confirmation must be gone: the quote is dropped and the deal left alone
      local _, order = Auctionwell.Buy.State()
      if order then
        skipped["buy:" .. order.itemID] = true
      end
      Auctionwell.Buy.Cancel()
    end
  end
  Key.Refresh()
end

--- The bar above the trading window.
function Key.Build(frame)
  window = frame
  bar = CreateFrame("Frame", nil, frame, "InsetFrameTemplate")
  bar:SetPoint("BOTTOMLEFT", frame, "TOPLEFT", 82, 4) -- clear of the portrait
  bar:SetSize(660, 28)
  button = CreateFrame("Button", BUTTON, bar)
  button:SetPoint("TOPLEFT", 6, -4)
  button:SetSize(560, 20)
  button:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight", "ADD")
  -- AnyDown for the bound key (it fires once); the mouse uses the up click
  button:RegisterForClicks("AnyDown", "RightButtonUp")
  button:SetScript("OnClick", function(_, mouse, down)
    if mouse == "RightButton" then
      if not down then
        Key.Skip()
      end
      return
    end
    Key.Press()
  end)
  button:SetScript("OnEnter", function(self)
    if GameTooltip and bar.full then
      GameTooltip:SetOwner(self, "ANCHOR_TOP")
      GameTooltip:SetText(bar.full, 1, 0.82, 0, 1, true)
      GameTooltip:Show()
    end
  end)
  button:SetScript("OnLeave", function()
    if GameTooltip then
      GameTooltip:Hide()
    end
  end)
  text = button:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  text:SetPoint("LEFT", 4, 0)
  text:SetWidth(550)
  text:SetJustifyH("LEFT")
  text:SetWordWrap(false)
  bar.pause = CreateFrame("Button", nil, bar, "UIPanelButtonTemplate")
  bar.pause:SetSize(84, 20)
  bar.pause:SetPoint("TOPRIGHT", -5, -4)
  bar.pause:SetScript("OnClick", function()
    paused = not paused
    Key.Apply()
  end)
  owner = CreateFrame("Frame")
  bar:Hide()
end

local function Safe(fn)
  return function(...)
    local ok, err = pcall(fn, ...)
    if not ok then
      Auctionwell.RecordError("key", err)
    end
  end
end

local Refresh = Safe(function()
  Key.Refresh()
end)
Auctionwell.Sniper.OnChange(Refresh)
Auctionwell.Buy.OnChange(Refresh)
Search.OnChange(Safe(function(what)
  if what == "AUCTION_HOUSE_SHOW" or what == "AUCTION_HOUSE_CLOSED" then
    skipped, checking = {}, false
    Key.Apply()
  end
end))

local events = CreateFrame("Frame")
pcall(events.RegisterEvent, events, "PLAYER_REGEN_DISABLED")
pcall(events.RegisterEvent, events, "PLAYER_REGEN_ENABLED")
events:SetScript("OnEvent", Safe(function(_, event)
  if event == "PLAYER_REGEN_DISABLED" then
    if owner then
      ClearOverrideBindings(owner) -- still allowed when this event arrives
      bound = nil
    end
  else
    Key.Apply()
  end
end))
