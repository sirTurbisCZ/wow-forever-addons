-- BetterBackpack.OpenClose - B + /bb.
-- #95: NO Blizzard global is written here. A replaced global (OpenAllBags, CloseBackpack ...) taints every Blizzard
-- function that reads it: BankFrame OnShow read OpenAllBags and the later PurchaseBankTab() was blocked.
-- B: an override binding clicks our own button (Blizzard never runs). Everything else (bag bar backpack button, vendor /
-- bank / mail auto open) is seen through hooksecurefunc post-hooks. The native combined bag is reparented once under
-- an unnamed hidden frame (Baganator pattern); the single-bag frames ContainerFrame1..13 are never touched.

BetterBackpack = BetterBackpack or {}
BetterBackpack.Modules = BetterBackpack.Modules or {}

local OpenClose = {}
BetterBackpack.Modules.OpenClose = OpenClose

local Config = BetterBackpack.Config
local Layout = BetterBackpack.Modules.Layout

local inBagKey = false
local inOpenIntent = false
local suppressUntil = 0
local bagsOpen = false
local toggleLockUntil = 0
local openBusy = false
local closeBusy = false
local TOGGLE_LOCK = 0.28
local BAG_KEY_DEBOUNCE = 0.14
local lastBagKeyHandledAt = 0
local lastIntentFrameTime = -1 -- GetTime() of the last open / close we made for a B key or an OpenAllBags (same-frame dedupe)
local shutdown = false -- ShutdownToBlizzard ran: hooks and bindings stay inert until the next Ensure / InstallHooks
local hooked = {} -- Blizzard function name -> true once hooksecurefunc was called (hooks cannot be removed: never stack)
local hiddenParent -- unnamed hidden frame the native combined bag lives under while we own the bag
local nativePending = false -- native hide / restore wanted but deferred (combat)
local nativeMode = "native" -- "native" (Blizzard's) | "hidden" (under hiddenParent) | "alpha" (SetParent refused / combat)
local bindingsPending = false
local keyButton -- insecure Button 'BetterBackpackBagKeyButton' the override bindings click
local boundKeys = 0

-- Blizzard globals a replacement of ours would taint; /bb bagkey and /bb selftest report issecurevariable() of each.
OpenClose.BAG_GLOBALS = {
  "OpenAllBags", "CloseBackpack", "ToggleBackpack", "ToggleAllBags", "ToggleBag", "OpenBag", "OpenBackpack",
  "ToggleKeyRing", "CloseSpecialWindows",
}

local function InCombat()
  return InCombatLockdown and InCombatLockdown() and true or false
end

local function Now()
  return (GetTime and GetTime()) or 0
end

local function Profile()
  return Config.GetProfile()
end

local function EnabledReplace()
  local p = Profile()
  return not shutdown and p.enabled and not p.safeMode and p.replaceBlizzard
end

local function OverlayAllowed()
  local p = Profile()
  return p.enabled and not p.safeMode
end

local function ClearFocusBag()
  if Layout and Layout.ClearBagFocus then
    pcall(Layout.ClearBagFocus)
  end
end

local function ClearCategoryFilter()
  local Filter = BetterBackpack.Modules.Filter
  if Filter and Filter.SetCategory then
    pcall(Filter.SetCategory, "all")
  end
end

function OpenClose.SuppressReplace(seconds)
  suppressUntil = (seconds and seconds > 0) and (Now() + seconds) or 0
end

function OpenClose.IsReplaceSuppressed()
  return Now() < suppressUntil
end

function OpenClose.ClearReplaceSuppress()
  suppressUntil = 0
end

local function OursVisible()
  if Layout and Layout.IsBagFrameVisible then
    return Layout.IsBagFrameVisible()
  end
  return Layout and Layout.IsShown and Layout.IsShown()
end

local function SessionOpen()
  -- Single source of truth: frame visible (bagsOpen alone caused stuck XOR after close).
  return OursVisible()
end

local BAG_KEY_TRACE_MAX = 16

local function SilentTraceOn()
  if BetterBackpack.SilentTraceEnabled then
    return BetterBackpack.SilentTraceEnabled()
  end
  local p = Profile()
  return p and p.silentTrace ~= false and p.actionTraceOn ~= false
end

local function BagKeyTrace(branch, detail)
  local p = Profile()
  local traceSV = SilentTraceOn() or (p and p.debug)
  if not traceSV then
    return
  end
  local extra = detail and (" · " .. tostring(detail)) or ""
  local plain = "onBagKey " .. tostring(branch) .. extra
  if BetterBackpack.TraceAction then
    BetterBackpack.TraceAction("BAGKEY " .. plain, nil)
  elseif BetterBackpack.Modules and BetterBackpack.Modules.SessionLog and BetterBackpack.Modules.SessionLog.RecordAction then
    pcall(BetterBackpack.Modules.SessionLog.RecordAction, "BAGKEY " .. plain)
  end
  local db = (Config and Config.EnsureDB and Config.EnsureDB()) or BetterBackpackDB
  if db then
    db.bagKeyTrace = db.bagKeyTrace or {}
    db.bagKeyTrace[#db.bagKeyTrace + 1] = {
      t = Now(),
      branch = tostring(branch),
      detail = detail and tostring(detail) or "",
    }
    while #db.bagKeyTrace > BAG_KEY_TRACE_MAX do
      table.remove(db.bagKeyTrace, 1)
    end
  end
end

local function BagCombatDiag(phase)
  local p = Profile()
  if not SilentTraceOn() and not (p and p.debug) then
    return
  end
  local f = _G.BetterBackpackFrame
  local a, sh, built, keep = "?", "?", "?", tostring(BetterBackpack._bbKeepShown)
  if f then
    pcall(function()
      a = string.format("%.2f", f:GetAlpha() or 0)
      sh = f:IsShown() and "1" or "0"
      built = tostring(f._bbBuilt)
    end)
  end
  local ic = InCombat() and "1" or "0"
  local vis = OursVisible() and "1" or "0"
  BagKeyTrace("combat-diag", string.format(
    "%s ic=%s vis=%s a=%s shown=%s built=%s keep=%s path=%s",
    tostring(phase or "?"),
    ic,
    vis,
    a,
    sh,
    built,
    keep,
    InCombat() and "alpha" or "show-hide"
  ))
end

local function ReleaseStaleBusy()
  if SessionOpen() then
    return
  end
  if openBusy or closeBusy or OpenClose._openBusy then
    openBusy = false
    closeBusy = false
    OpenClose._openBusy = false
  end
end

local function ResetOverlaySessionState()
  bagsOpen = false
  openBusy = false
  inBagKey = false
  inOpenIntent = false
  OpenClose._openBusy = false
  toggleLockUntil = 0
  pcall(function()
    if Layout and Layout.ForceHidden then
      Layout.ForceHidden()
    elseif Layout and Layout.Hide then
      Layout.Hide()
    end
    local g = _G.BetterBackpackFrame
    if g and g.IsShown and g:IsShown() and g.Hide and not (InCombatLockdown and InCombatLockdown()) then
      g:Hide()
    end
  end)
end
local combatTraceOnce = {}

local function CombatTraceOnce(tag, detail)
  if not InCombat() then
    return
  end
  local key = tostring(tag or "?") .. "|" .. tostring(detail or "")
  if combatTraceOnce[key] then
    return
  end
  combatTraceOnce[key] = true
  local line = "combat B · " .. tostring(tag or "?")
  if detail and detail ~= "" then
    line = line .. " — " .. tostring(detail)
  end
  local p = Profile()
  if SilentTraceOn() or (p and p.debug) then
    if BetterBackpack.TraceAction then
      BetterBackpack.TraceAction("BAGKEY " .. line, nil)
    end
    local db = (Config and Config.EnsureDB and Config.EnsureDB()) or BetterBackpackDB
    if db and (p and p.debug) then
      db.combatBagTrace = db.combatBagTrace or {}
      db.combatBagTrace[#db.combatBagTrace + 1] = {
        t = Now(),
        tag = tostring(tag or "?"),
        detail = detail and tostring(detail) or "",
      }
      while #db.combatBagTrace > 16 do
        table.remove(db.combatBagTrace, 1)
      end
    end
    BagCombatDiag(tag)
  end
end

function OpenClose.CombatTraceOnce(tag, detail)
  CombatTraceOnce(tag, detail)
end

function OpenClose.ResetCombatTrace()
  combatTraceOnce = {}
end

-- Native combined bag: hide it by reparenting once (out of combat) under an unnamed hidden frame. Combat (a /reload in
-- combat): alpha 0 until PLAYER_REGEN_ENABLED, then the reparent. If the client refuses SetParent (frame protected) it
-- stays at alpha 0; mouse is left alone (EnableMouse on a protected frame is refused in combat too). Never calls a
-- Blizzard bag function. ContainerFrame1..13 (single bags / bag bar) are not touched.
local function SetNativeHidden(hide)
  local f = ContainerFrameCombinedBags
  if not f then
    return
  end
  if InCombat() then
    pcall(function()
      f:SetAlpha(hide and 0 or 1)
    end)
    nativePending = true
    nativeMode = hide and "alpha" or "native"
    return
  end
  nativePending = false
  if hide and not hiddenParent then
    hiddenParent = CreateFrame("Frame")
    hiddenParent:Hide()
  end
  local want = hide and hiddenParent or UIParent
  pcall(function()
    f:SetParent(want)
  end)
  local parent
  pcall(function()
    parent = f:GetParent()
  end)
  local moved = parent == want
  pcall(function()
    f:SetAlpha((hide and not moved) and 0 or 1)
  end)
  if not hide then
    nativeMode = "native"
  else
    nativeMode = moved and "hidden" or "alpha"
  end
end

local function ApplyNative()
  SetNativeHidden(EnabledReplace() and true or false)
end

--- Combat open failed (no bag frame yet, for example after /reload in combat): give the Blizzard bag back instead of
--- leaving the player with no bag at all. Re-hidden after combat.
local function FallbackToBlizzardBag()
  OpenClose.SuppressReplace(2.0)
  local f = ContainerFrameCombinedBags
  if not f then
    return
  end
  pcall(function()
    f:SetParent(UIParent)
    f:SetAlpha(1)
  end)
  local parent
  pcall(function()
    parent = f:GetParent()
  end)
  if parent ~= UIParent then
    CombatTraceOnce("OpenOurs", "Blizzard bag could not be given back (SetParent refused in combat)")
    return
  end
  nativePending = true
  nativeMode = "native"
  pcall(function()
    if not f:IsShown() then
      f:Show()
    end
  end)
end
OpenClose._FallbackToBlizzardBag = FallbackToBlizzardBag

local function NativeVisible()
  local f = ContainerFrameCombinedBags
  if not f then
    return false
  end
  local ok, v = pcall(f.IsVisible, f)
  return ok and v and true or false
end

local function OpenOurs()
  if closeBusy then
    BagKeyTrace("open-skip", "closeBusy")
    return SessionOpen()
  end
  if openBusy then
    if not SessionOpen() then
      ReleaseStaleBusy()
    else
      BagKeyTrace("open-skip", "openBusy visible")
      return true
    end
  end
  if not OverlayAllowed() then
    if InCombat() then
      local p = Profile()
      CombatTraceOnce("OpenOurs", string.format(
        "off enabled=%s safe=%s",
        tostring(p.enabled),
        tostring(p.safeMode)
      ))
    end
    return false
  end
  -- Allow open after suppress (next B after close).
  if OpenClose.IsReplaceSuppressed() then
    OpenClose.ClearReplaceSuppress()
  end
  openBusy = true
  OpenClose._openBusy = true

  if InCombat() then
    BagCombatDiag("OpenOurs-combat")
    if Layout and Layout.CombatNote then
      Layout.CombatNote("open", "in combat")
    end
    local shown = false
    if Layout and Layout.CombatShow then
      shown = Layout.CombatShow() and true or false
    elseif Layout and Layout.ShowCombatMinimal then
      shown = Layout.ShowCombatMinimal() and true or false
    end
    openBusy = false
    OpenClose._openBusy = false
    local visible = OursVisible()
    if not shown and visible then
      shown = true
    end
    if shown or visible then
      bagsOpen = shown or visible
      toggleLockUntil = Now() + TOGGLE_LOCK
      if Layout and Layout.Raise then
        pcall(Layout.Raise)
      end
      return true
    end
    bagsOpen = false
    local global = _G.BetterBackpackFrame
    local built = global and tostring(global._bbBuilt) or "nil"
    local alpha = global and tostring(global:GetAlpha()) or "nil"
    CombatTraceOnce("OpenOurs", string.format("combat show failed shown=%s visible=%s built=%s alpha=%s", tostring(shown), tostring(visible), built, alpha))
    pcall(FallbackToBlizzardBag)
    return false
  end

  local function tryShow()
    local ok, shown = pcall(function()
      return Layout.Show and Layout.Show()
    end)
    if OursVisible() then
      return true, ok, shown
    end
    return (ok and shown) and true or false, ok, shown
  end

  local okShow, ok, shown = tryShow()
  if not okShow then
    pcall(function()
      if Layout and Layout.EnsureMain then
        Layout.EnsureMain()
      end
    end)
    okShow, ok, shown = tryShow()
  end

  if not okShow or not OursVisible() then
    bagsOpen = false
    openBusy = false
    OpenClose._openBusy = false
    pcall(function()
      if Layout and Layout.Hide then
        Layout.Hide()
      end
    end)
    if BetterBackpack.RecordError and (not OpenClose._lastOpenFailAt or (Now() - OpenClose._lastOpenFailAt) > 5) then
      OpenClose._lastOpenFailAt = Now()
      BetterBackpack.RecordError("OpenOurs", ok and tostring(shown) or tostring(shown))
    end
    return false
  end

  openBusy = false
  OpenClose._openBusy = false
  bagsOpen = OursVisible()
  toggleLockUntil = bagsOpen and (Now() + TOGGLE_LOCK) or toggleLockUntil
  if bagsOpen and Layout and Layout.Raise then
    pcall(Layout.Raise)
  end
  return bagsOpen == true
end

function OpenClose.CloseOurs(opts)
  opts = opts or {}
  if closeBusy then
    if not OursVisible() then
      ReleaseStaleBusy()
    else
      BagKeyTrace("close-skip", "closeBusy")
      return
    end
  end
  closeBusy = true
  bagsOpen = false
  openBusy = false
  OpenClose._openBusy = false
  if InCombat() and Layout and Layout.CombatNote then
    Layout.CombatNote("close", "in combat")
  end
  OpenClose.SuppressReplace(opts.suppress or 0.25)
  pcall(ClearFocusBag)

  local ok, err = pcall(function()
    BetterBackpack._bbClosing = true
    if Layout and Layout.Hide then
      pcall(Layout.Hide)
    else
      pcall(function()
        local f = _G.BetterBackpackFrame
        if f and f.Hide and not (InCombatLockdown and InCombatLockdown()) then
          f:Hide()
        end
      end)
    end
    BetterBackpack._bbClosing = false
    ResetOverlaySessionState()
    if not InCombat() and Layout and Layout.EnsureCombatShell then
      pcall(Layout.EnsureCombatShell)
    end
    BagCombatDiag("CloseOurs-done")
  end)
  closeBusy = false
  if not ok and BetterBackpack.RecordError then
    BetterBackpack.RecordError("CloseOurs", err)
  end
end

function OpenClose.ResetBagSession()
  ResetOverlaySessionState()
  toggleLockUntil = 0
  OpenClose.ClearReplaceSuppress()
end

function OpenClose.CloseFromEsc()
  BetterBackpack._bbClosing = true
  bagsOpen = false
  openBusy = false
  OpenClose._openBusy = false
  pcall(function()
    if Layout and Layout.CombatHide then
      Layout.CombatHide()
    elseif Layout and Layout.Hide then
      Layout.Hide()
    end
    if not InCombat() and Layout and Layout.EnsureCombatShell then
      Layout.EnsureCombatShell()
    end
    if Layout and Layout.SyncBagUISpecialFrame then
      Layout.SyncBagUISpecialFrame()
    end
  end)
  BetterBackpack._bbClosing = false
  return not OursVisible()
end

function OpenClose.NotifyHidden()
  if BetterBackpack._bbClosing or BetterBackpack._bbEscRearm then
    return
  end
  if BetterBackpack._bbEscPass then
    bagsOpen = false
    openBusy = false
    OpenClose._openBusy = false
    if Layout and Layout.SyncBagUISpecialFrame then
      pcall(Layout.SyncBagUISpecialFrame)
    end
    if not InCombat() and Layout and Layout.EnsureCombatShell then
      pcall(Layout.EnsureCombatShell)
    end
    return
  end
  if BetterBackpack._bbKeepShown and Layout and Layout.IsBagFrameVisible and not Layout.IsBagFrameVisible() then
    if Layout and Layout.SyncBagUISpecialFrame then
      pcall(Layout.SyncBagUISpecialFrame)
    end
    return
  end
  if OursVisible() then
    pcall(OpenClose.CloseOurs, { closeBlizzard = true, suppress = 0.25 })
    return
  end
  ResetOverlaySessionState()
end


function OpenClose.ShutdownToBlizzard()
  bagsOpen = false
  shutdown = true
  OpenClose.SuppressReplace(2.0)
  BetterBackpack._bbClosing = true
  if Layout and Layout.Hide then
    pcall(Layout.Hide)
  end
  BetterBackpack._bbClosing = false
  pcall(ApplyNative)
  pcall(OpenClose.ApplyBindings)
end

function OpenClose.BagsOpen()
  return bagsOpen
end

function OpenClose.SessionOpen()
  return SessionOpen()
end

function OpenClose.Toggle()
  if SessionOpen() then
    OpenClose.CloseOurs({ closeBlizzard = true, suppress = 0.25 })
  else
    OpenOurs()
  end
end

function OpenClose.OpenOurs()
  return OpenOurs()
end

-- B (OPENALLBAGS / TOGGLEBACKPACK) and the ToggleBackpack / ToggleAllBags hooks: our overlay XOR only.
-- Same-frame dedupe (Baganator pattern): post-hooks fire inner-first (ToggleAllBags -> OpenAllBags), so one shared
-- lastIntentFrameTime: an open / close made in this GetTime() frame ignores any further intent in the same frame.
local function onBagKey(src)
  src = src or "?"
  if inBagKey then
    BagKeyTrace("skip", src .. " inBagKey")
    return
  end
  local t = Now()
  if t == lastIntentFrameTime then
    BagKeyTrace("skip", src .. " same frame")
    return
  end
  if (t - lastBagKeyHandledAt) < BAG_KEY_DEBOUNCE then
    BagKeyTrace("skip", string.format("%s debounce %.0fms", src, (t - lastBagKeyHandledAt) * 1000))
    return
  end
  if not EnabledReplace() then
    BagKeyTrace("skip", src .. " replaceOff")
    return
  end
  inBagKey = true
  ReleaseStaleBusy()
  OpenClose.ClearReplaceSuppress()
  lastBagKeyHandledAt = t
  local visible = SessionOpen()
  BagCombatDiag("onBagKey:" .. tostring(src))
  BagKeyTrace("enter", string.format(
    "%s visible=%s busy=%s/%s lock=%.2f",
    src,
    tostring(visible),
    tostring(openBusy),
    tostring(closeBusy),
    math.max(0, toggleLockUntil - t)
  ))
  local ok, err = pcall(function()
    if visible then
      BagKeyTrace("close", src)
      OpenClose.CloseOurs({ suppress = 0.05 })
    else
      BagKeyTrace("open", src)
      local opened = OpenOurs()
      BagKeyTrace("after-open", string.format(
        "opened=%s visible=%s busy=%s/%s",
        tostring(opened),
        tostring(SessionOpen()),
        tostring(openBusy),
        tostring(closeBusy)
      ))
    end
    if SessionOpen() ~= visible then
      lastIntentFrameTime = t
    end
  end)
  if not ok then
    ReleaseStaleBusy()
    BagKeyTrace("error", tostring(err))
    if BetterBackpack.RecordError then
      BetterBackpack.RecordError("onBagKey", err)
    end
  end
  inBagKey = false
end

-- OpenAllBags (vendor / bank / mail windows, ToggleAllBags opening): open if closed; if open, raise + refresh.
local function onOpenIntent()
  if inOpenIntent or inBagKey or closeBusy or openBusy then
    return
  end
  if not EnabledReplace() then
    return
  end
  local t = Now()
  if t == lastIntentFrameTime then
    BagKeyTrace("skip", "OpenAllBags same frame")
    return
  end
  inOpenIntent = true
  ClearFocusBag()
  ClearCategoryFilter()
  if SessionOpen() then
    if Layout and Layout.Raise then
      pcall(Layout.Raise)
    end
    if Layout and Layout.Relayout then
      pcall(Layout.Relayout)
    end
    inOpenIntent = false
    return
  end
  if OpenClose.IsReplaceSuppressed() then
    OpenClose.ClearReplaceSuppress()
  end
  if t < toggleLockUntil then
    inOpenIntent = false
    return
  end
  toggleLockUntil = t + TOGGLE_LOCK
  pcall(OpenOurs)
  if SessionOpen() then
    lastIntentFrameTime = t
  end
  inOpenIntent = false
end

local function Guarded(label, fn)
  local ok, err = pcall(fn)
  if not ok then
    if BetterBackpack.RecordError then
      BetterBackpack.RecordError(label, err)
    elseif DEFAULT_CHAT_FRAME then
      DEFAULT_CHAT_FRAME:AddMessage("|cffff5050BetterBackpack|r " .. tostring(label) .. ": " .. tostring(err))
    end
  end
end

-- hooksecurefunc post-hooks: Blizzard's function stays the global (stays secure). Once per name, never removed.
local function HookOnce(name, handler)
  if hooked[name] or type(_G[name]) ~= "function" or not hooksecurefunc then
    return
  end
  hooked[name] = true
  pcall(hooksecurefunc, name, function()
    if EnabledReplace() then
      Guarded(name, handler)
    end
  end)
end

local function InstallBlizzardHooks()
  HookOnce("OpenAllBags", function()
    onOpenIntent()
  end)
  HookOnce("ToggleBackpack", function()
    onBagKey("ToggleBackpack")
  end)
  HookOnce("ToggleAllBags", function()
    onBagKey("ToggleAllBags")
  end)
end

-- B through override bindings: the key clicks our insecure button, Blizzard's ToggleAllBags never runs. Binding calls
-- are protected: in combat they wait for PLAYER_REGEN_ENABLED (until then the old bindings stay, the hooks cover B).
local BAG_KEY_BINDINGS = { "OPENALLBAGS", "TOGGLEBACKPACK" }

function OpenClose.ApplyBindings()
  if InCombat() then
    bindingsPending = true
    return
  end
  bindingsPending = false
  if not (SetOverrideBindingClick and ClearOverrideBindings and GetBindingKey and CreateFrame) then
    return
  end
  if not keyButton then
    keyButton = CreateFrame("Button", "BetterBackpackBagKeyButton", UIParent)
    keyButton:SetScript("OnClick", function()
      Guarded("BagKeyButton", function()
        onBagKey("key")
      end)
    end)
  end
  ClearOverrideBindings(keyButton)
  boundKeys = 0
  if not EnabledReplace() then
    return
  end
  for i = 1, #BAG_KEY_BINDINGS do
    local keys = { GetBindingKey(BAG_KEY_BINDINGS[i]) }
    for k = 1, #keys do
      SetOverrideBindingClick(keyButton, true, keys[k], "BetterBackpackBagKeyButton")
      boundKeys = boundKeys + 1
    end
  end
end

function OpenClose.OnRegenEnabled()
  if nativePending then
    pcall(ApplyNative)
  end
  if bindingsPending then
    pcall(OpenClose.ApplyBindings)
  end
end

function OpenClose.OnMerchantShow()
  if not EnabledReplace() then
    return
  end
  if not (SessionOpen() or OursVisible()) then
    return
  end
  local function tick()
    if not (SessionOpen() or OursVisible()) then
      return
    end
    if Layout and Layout.Raise then
      pcall(Layout.Raise)
    end
    if Layout and Layout.Relayout then
      pcall(Layout.Relayout)
    end
  end
  if C_Timer and C_Timer.After then
    C_Timer.After(0, tick)
  else
    tick()
  end
end

local function Apply()
  shutdown = false
  if BetterBackpackDB then
    BetterBackpackDB.bagKeyHook = nil -- state of the removed global replacement (< 1.7.2)
  end
  InstallBlizzardHooks()
  ApplyNative()
  OpenClose.ApplyBindings()
end

function OpenClose.EnsureBagKeyReplace()
  pcall(Apply)
end

local CONFLICT_BAG_ADDONS = {
  BagShelves = true,
  CombinedBags = true,
}

local function AddOnFolderExists(name)
  if not (C_AddOns and C_AddOns.GetAddOnInfo) then
    return false
  end
  local ok, _, _, loadable = pcall(C_AddOns.GetAddOnInfo, name)
  return ok and loadable ~= false
end

function OpenClose.WarnBagConflicts()
  if not EnabledReplace() then
    return
  end
  local Print = BetterBackpack.Print
  if not Print then
    return
  end
  local loaded = {}
  for name in pairs(CONFLICT_BAG_ADDONS) do
    if C_AddOns and C_AddOns.IsAddOnLoaded and C_AddOns.IsAddOnLoaded(name) then
      loaded[#loaded + 1] = name
    end
  end
  if #loaded > 0 then
    Print(
      string.format(
        BetterBackpack.Lang.T("|cffff5050BetterBackpack:|r Incompatible bag replacers loaded: %s — disable at character login (AddOns). B will not work reliably."),
        table.concat(loaded, ", ")
      )
    )
    pcall(OpenClose.EnsureBagKeyReplace)
    return
  end
  if _G.BagShelvesDB and _G.BagShelvesDB.enabled ~= false and AddOnFolderExists("BagShelves") then
    Print(
      BetterBackpack.Lang.T("|cffff8800BetterBackpack:|r BagShelves is enabled in settings — disable BagShelves at login if both replace bags.")
    )
  elseif _G.BagShelvesDB and _G.BagShelvesDB.enabled ~= false and not AddOnFolderExists("BagShelves") then
    Print(
      BetterBackpack.Lang.T("BetterBackpack: BagShelves saved vars only (addon not installed) — no BagShelves conflict.")
    )
  end
end

--- One row per Blizzard bag global: { name, secure, by }. issecurevariable is false (and names the addon) once an addon
--- has written the global, which taints every Blizzard function that reads it (#95).
function OpenClose.TaintReport()
  local rows = {}
  for i = 1, #OpenClose.BAG_GLOBALS do
    local name = OpenClose.BAG_GLOBALS[i]
    local secure, by = true, nil
    if issecurevariable then
      local ok, s, who = pcall(issecurevariable, name)
      if ok then
        secure, by = s and true or false, who
      end
    end
    rows[#rows + 1] = { name = name, secure = secure, by = by }
  end
  return rows
end

function OpenClose.DiagnoseBagKey()
  local lines = {}
  local p = Profile()
  lines[#lines + 1] = string.format(
    "ver=%s replace=%s enabled=%s safe=%s shutdown=%s",
    tostring(Config.VERSION),
    tostring(p.replaceBlizzard),
    tostring(p.enabled),
    tostring(p.safeMode),
    tostring(shutdown)
  )
  lines[#lines + 1] = string.format(
    "hooks: OpenAllBags=%s ToggleBackpack=%s ToggleAllBags=%s · override keys=%d · native combined bag=%s visible=%s",
    tostring(hooked.OpenAllBags == true),
    tostring(hooked.ToggleBackpack == true),
    tostring(hooked.ToggleAllBags == true),
    boundKeys,
    nativeMode,
    tostring(NativeVisible())
  )
  local rows = OpenClose.TaintReport()
  for i = 1, #rows do
    local r = rows[i]
    lines[#lines + 1] = string.format(
      "%s: %s",
      r.name,
      r.secure and "secure (PASS)" or ("TAINTED by " .. tostring(r.by or "?") .. " (FAIL)")
    )
  end
  if C_AddOns and C_AddOns.IsAddOnLoaded then
    lines[#lines + 1] = string.format(
      "BagShelves loaded=%s folder=%s",
      tostring(C_AddOns.IsAddOnLoaded("BagShelves")),
      tostring(AddOnFolderExists("BagShelves"))
    )
  end
  local db = (Config and Config.EnsureDB and Config.EnsureDB()) or BetterBackpackDB
  local esc = db and db.bagEsc
  if esc then
    lines[#lines + 1] = string.format(
      "bagEsc alpha=%.2f inUISF=%s wantEsc=%s combatHide=%s keepShown=%s",
      tonumber(esc.alpha) or -1,
      tostring(esc.inUISpecialFrames),
      tostring(esc.wantEscClose),
      tostring(esc.combatHide),
      tostring(esc.keepShown)
    )
  end
  local tr = db and db.bagKeyTrace
  if tr and #tr > 0 then
    local from = math.max(1, #tr - 7)
    for i = from, #tr do
      local e = tr[i]
      lines[#lines + 1] = string.format(
        "trace %s · %s · %s",
        tostring(e.t or "?"),
        tostring(e.branch or "?"),
        tostring(e.detail or "")
      )
    end
  else
    lines[#lines + 1] = "bagKeyTrace empty — press B once (trace → SV), or check actionTrace BAGKEY lines"
  end
  return lines
end

local hooksLogged = false

function OpenClose.InstallHooks()
  local ok, err = pcall(Apply)
  if not ok then
    if BetterBackpack and BetterBackpack.RecordError then
      BetterBackpack.RecordError("hooks", err)
    end
    return
  end
  if not hooksLogged then
    hooksLogged = true
    if BetterBackpack.TraceAction then
      BetterBackpack.TraceAction(string.format(
        "BAGKEY hooks ok · no Blizzard global replaced · hooks %s/%s/%s · override keys %d · native %s",
        tostring(hooked.OpenAllBags == true),
        tostring(hooked.ToggleBackpack == true),
        tostring(hooked.ToggleAllBags == true),
        boundKeys,
        nativeMode
      ))
    end
  end
end

function OpenClose.RunOpenCloseSelfTest()
  local pass, fail, notes = 0, 0, {}
  local function ok(cond, msg)
    if cond then
      pass = pass + 1
    else
      fail = fail + 1
      notes[#notes + 1] = msg
    end
  end
  if InCombatLockdown and InCombatLockdown() then
    ok(true, "combat skip")
    return fail == 0, pass, fail, notes
  end
  if SessionOpen() then
    OpenClose.CloseOurs({ closeBlizzard = true, suppress = 0.05 })
  end
  ok(OpenOurs() == true, "OpenOurs failed")
  ok(OursVisible(), "frame not shown")
  -- Simulate one close (no grace)
  OpenClose.CloseOurs({ closeBlizzard = true, suppress = 0.05 })
  ok(not SessionOpen(), "still open after one CloseOurs")
  ok(not OursVisible(), "frame still shown after close")
  OpenClose.ClearReplaceSuppress()
  return fail == 0, pass, fail, notes
end

function OpenClose.DumpOpenState()
  local lockRem = math.max(0, toggleLockUntil - Now())
  local supRem = math.max(0, suppressUntil - Now())
  return string.format(
    "open overlay=%s session=%s layout=%s · native=%s visible=%s · lock=%.2fs suppress=%.2fs · busy o/c=%s/%s · keys=%d",
    tostring(bagsOpen),
    tostring(SessionOpen()),
    tostring(OursVisible()),
    nativeMode,
    tostring(NativeVisible()),
    lockRem,
    supRem,
    tostring(openBusy),
    tostring(closeBusy),
    boundKeys
  )
end
