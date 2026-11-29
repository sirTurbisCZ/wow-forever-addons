--[[
  Seekwell.SettingsPanel — the Settings page of the window: Basic options on top, an Advanced group (collapsed by default,
  remembered in settings.ui.advanced), and a footer (version, "Reset to defaults" with a two-step confirm, "Report a problem").
  Also the "Set key" helper of the Target page. Every option that existed before is still reachable (the per-feature pages
  Alerts / Sharing / Forever / Map / Learned keep their own options).
]]

Seekwell = Seekwell or {}
local P = {}
Seekwell.SettingsPanel = P
local T = Seekwell.Lang.T

local RESET_LABEL, CONFIRM_LABEL, CONFIRM_SECONDS = "Reset to defaults", "Really reset?", 3
P.RESET_LABEL, P.CONFIRM_LABEL, P.CONFIRM_SECONDS = RESET_LABEL, CONFIRM_LABEL, CONFIRM_SECONDS
-- BEGIN SHARED:TwoStep v1
-- Shared by all five addons (issue #88); tools/shared_check.lua compares the copies.
--- Two-step confirmation of a destructive button. Click() arms it on the first click (calls onArm) and returns true on a second
--- click within `seconds` (it disarms first); every other click returns false. Disarm() puts the idle state back (calls onDisarm):
--- the 3 s timer, OnHide and a refresh use it. A generation counter makes an older timer harmless; GetTime only bounds the
--- confirming click, so a stub whose clock does not move still works.
local function TwoStep(seconds, onArm, onDisarm)
  local armed, gen, untilTime = false, 0, 0
  local step = {}
  function step.IsArmed()
    return armed
  end
  function step.Disarm()
    armed, gen = false, gen + 1
    if onDisarm then
      onDisarm()
    end
  end
  function step.Click()
    local now = GetTime and GetTime() or 0
    if armed and now <= untilTime then
      step.Disarm()
      return true
    end
    armed, gen, untilTime = true, gen + 1, now + seconds
    local mine = gen
    if onArm then
      onArm()
    end
    if C_Timer and C_Timer.After then
      C_Timer.After(seconds, function()
        if armed and gen == mine then
          step.Disarm()
        end
      end)
    end
    return false
  end
  return step
end
-- END SHARED:TwoStep

local TEX_OPEN, TEX_CLOSED = "Interface\\Buttons\\UI-MinusButton-Up", "Interface\\Buttons\\UI-PlusButton-Up"

local function Settings()
  return Seekwell.Config.Get()
end

local function Block(name)
  return Seekwell.Config.Block(name)
end

local function Print(...)
  if Seekwell.Print then
    Seekwell.Print(...)
  end
end

-- Set key ---------------------------------------------------------------------------------------

local function InCombat()
  return InCombatLockdown and InCombatLockdown() and true or false
end

--- Open the game's Key Bindings (Settings API first, the old KeyBindingFrame second); pcall-guarded, never in combat.
--- Always prints where the Seekwell entry is. Returns true when a bindings window was opened.
function P.OpenBindings()
  local hint = T((Seekwell.L and Seekwell.L.KEYS_HINT) or "Options > Key Bindings > AddOns > Seekwell")
  local opened = false
  if not InCombat() then
    local S = rawget(_G, "Settings")
    if type(S) == "table" and S.OpenToCategory and S.KEYBINDINGS_CATEGORY_ID ~= nil then
      opened = pcall(S.OpenToCategory, S.KEYBINDINGS_CATEGORY_ID) and true or false
    end
    if not opened then
      local load = rawget(_G, "KeyBindingFrame_LoadUI")
      if load then
        pcall(load)
      end
      local kb = rawget(_G, "KeyBindingFrame")
      if type(kb) == "table" or type(kb) == "userdata" then
        local show = rawget(_G, "ShowUIPanel")
        if show then
          opened = pcall(show, kb) and true or false
        elseif kb.Show then
          opened = pcall(kb.Show, kb) and true or false
        end
      end
    end
  end
  Print(hint)
  return opened
end

-- reset ------------------------------------------------------------------------------------------

--- Same as /sw reset: settings only, learned data and the wishlist stay.
function P.ResetNow()
  if Seekwell.ResetSettings then
    Seekwell.ResetSettings()
  else
    Seekwell.Config.Reset()
    if Seekwell.Registry and Seekwell.Registry.ClearCache then
      Seekwell.Registry.ClearCache()
    end
    if Seekwell.Window and Seekwell.Window.Refresh then
      Seekwell.Window.Refresh()
    end
  end
end

-- build ------------------------------------------------------------------------------------------

local function ApplyTooltipChange()
  Seekwell.Registry.ClearCache()
  if Seekwell.TargetPanel then
    Seekwell.TargetPanel.Refresh(true)
  end
end

local function BuildBasic(sec, H, y)
  H.SubHeading(sec, T("Basic"), y)
  y = y - 24
  H.Check(sec, T("Show the minimap button"), y, function()
    return Settings().minimap.show ~= false
  end, function(on)
    if Seekwell.Modules.Minimap then
      Seekwell.Modules.Minimap.SetShown(on)
    end
  end)
  y = y - 28
  H.Check(sec, T("\"Drops from\" lines on item tooltips"), y, function()
    return Settings().tooltip.enabled
  end, function(on)
    Settings().tooltip.enabled = on
  end)
  y = y - 46
  H.Slider(sec, T("Tooltip sources"), y, 1, 5, function()
    return tonumber(Settings().tooltip.max) or 3
  end, function(v)
    Settings().tooltip.max = v
  end)
  y = y - 40
  H.Check(sec, T("Show \"Seekwell: wishlist 3/20\" on tooltips of wishlist items"), y, function()
    return Settings().tooltip.wish ~= false
  end, function(on)
    Settings().tooltip.wish = on
  end)
  y = y - 28
  H.Check(sec, T("Wishlist: leave items I already own out of alerts and hunts"), y, function()
    return Settings().wishIgnoreOwned ~= false
  end, function(on)
    Settings().wishIgnoreOwned = on
    Seekwell.Wish.RefreshOwned()
    Seekwell.Wish.generation = Seekwell.Wish.generation + 1
  end)
  y = y - 28
  H.Check(sec, T("Alerts on"), y, function()
    return Block("alerts").enabled
  end, function(on)
    Block("alerts").enabled = on
    if Seekwell.Alerts and Seekwell.Alerts.Apply then
      Seekwell.Alerts.Apply()
    end
  end)
  y = y - 28
  H.Check(sec, T("Remind me of wishlist items when I enter a dungeon"), y, function()
    return Block("alerts").dungeonReminder ~= false
  end, function(on)
    Block("alerts").dungeonReminder = on
  end)
  y = y - 32
  local Lg = Seekwell.Lang
  local function LangText()
    return string.format(T("Language: %s"), Lg.ModeLabel(Lg.Mode()))
  end
  local langBtn = H.Button(sec, LangText(), 16, y, 200, function()
    Lg.Cycle()
  end, T("Language of the windows and messages: Auto (Czech with a Czech client or the CzechForever addon), English or Czech. Same as /sw lang auto/en/cs."))
  Lg.OnChange(function()
    langBtn:SetText(LangText())
    langBtn.swTipTitle = LangText()
  end)
  y = y - 30
  H.Note(sec, T("Key for the target panel: Target page > Set key. Chat commands: /sw help."), y)
  return y - 30
end

--- The Advanced options, built into the container frame adv (y from 0); returns the height used.
local function BuildAdvanced(adv, H)
  local y = 0
  H.SubHeading(adv, T("Tooltips and lists"), y)
  y = y - 24
  H.Check(adv, T("Skip ours when the tooltip already has a \"Drops from\" list"), y, function()
    return Settings().tooltip.skipIfDropsShown ~= false
  end, function(on)
    Settings().tooltip.skipIfDropsShown = on
  end)
  y = y - 28
  H.Check(adv, T("Include Classic estimates (Tinny's Classic data)"), y, function()
    return Settings().classic
  end, function(on)
    Settings().classic = on
    ApplyTooltipChange()
  end)
  y = y - 28
  H.Check(adv, T("Hide quest items in drop lists"), y, function()
    return Settings().hideQuest
  end, function(on)
    Settings().hideQuest = on
    ApplyTooltipChange()
  end)
  y = y - 34
  H.SubHeading(adv, T("Learning and sharing"), y)
  y = y - 24
  H.Check(adv, T("Learn drops from my loot windows"), y, function()
    return Settings().learn
  end, function(on)
    Settings().learn = on
  end)
  y = y - 28
  H.Check(adv, T("Share learned data with group / guild"), y, function()
    return Settings().share
  end, function(on)
    if Seekwell.Share and Seekwell.Share.Apply then
      Seekwell.Share.Apply(on)
    else
      Settings().share = on
    end
  end)
  y = y - 26
  H.Note(adv, T("Sharing is off by default. Details, channels and counters: the Sharing page."), y)
  y = y - 34
  H.SubHeading(adv, T("Alerts, data and map"), y)
  y = y - 24
  H.Check(adv, T("Also nameplates (more events)"), y, function()
    return Block("alerts").nameplates
  end, function(on)
    Block("alerts").nameplates = on
    if Seekwell.Alerts and Seekwell.Alerts.Apply then
      Seekwell.Alerts.Apply()
    end
  end)
  y = y - 28
  H.Check(adv, T("Use the ForeverDB data addon (about 60-100 MB of memory once loaded)"), y, function()
    return Settings().forever.fdbData ~= false
  end, function(on)
    if Seekwell.FDB and Seekwell.FDB.Slash then
      Seekwell.FDB.Slash(on and "on" or "off")
    else
      Settings().forever.fdbData = on and true or false
    end
  end)
  y = y - 46
  H.Slider(adv, T("Map spot grouping (yards)"), y, 10, 100, function()
    return tonumber(Block("map").cellYards) or 40
  end, function(v)
    Block("map").cellYards = v
    if Seekwell.Map and Seekwell.Map.Refresh then
      Seekwell.Map.Refresh()
    end
  end)
  y = y - 40
  H.SubHeading(adv, T("Diagnostics"), y)
  y = y - 24
  H.Check(adv, T("Debug output in chat"), y, function()
    return Settings().dev
  end, function(on)
    Settings().dev = on and true or false
  end)
  y = y - 30
  H.Button(adv, T("Print status"), 16, y, 130, function()
    if SlashCmdList and SlashCmdList.SEEKWELL then
      SlashCmdList.SEEKWELL("status")
    end
  end, T("Prints version, data sources, learned data and wishlist size in chat (/sw status)."))
  H.Button(adv, T("Probe client APIs"), 154, y, 150, function()
    if SlashCmdList and SlashCmdList.SEEKWELL then
      SlashCmdList.SEEKWELL("probe")
    end
  end, T("Prints which game APIs this client has and whether your target's id is hidden (/sw probe)."))
  y = y - 30
  return -y
end

--- Build the Settings page into sec; returns the content height.
function P.Build(sec, H)
  local y = 0
  H.Heading(sec, T("Settings"), y)
  y = y - 30
  y = BuildBasic(sec, H, y)

  -- Advanced: a clickable heading and a container that is shown only when open
  local toggle = CreateFrame("Button", nil, sec)
  toggle:SetSize(H.width - 20, 24)
  toggle:SetPoint("TOPLEFT", 12, y)
  local icon = toggle:CreateTexture(nil, "ARTWORK")
  icon:SetSize(16, 16)
  icon:SetPoint("LEFT", 4, 0)
  local label = toggle:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
  label:SetPoint("LEFT", 26, 0)
  label:SetText(T("Advanced"))
  local sub = toggle:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  sub:SetPoint("LEFT", label, "RIGHT", 10, 0)
  sub:SetTextColor(0.65, 0.65, 0.65)
  sub:SetText(T("sharing, learning, memory, map, diagnostics"))
  local hl = toggle:CreateTexture(nil, "BACKGROUND")
  hl:SetAllPoints()
  hl:SetColorTexture(1, 0.82, 0, 0.12)
  hl:Hide()
  toggle:SetScript("OnEnter", function()
    hl:Show()
  end)
  toggle:SetScript("OnLeave", function()
    hl:Hide()
  end)
  H.AttachTip(toggle, T("Advanced"), T("Less common options. Opening or closing this group is remembered."))
  local advTop = y - 30
  local adv = CreateFrame("Frame", nil, sec)
  adv:SetPoint("TOPLEFT", sec, "TOPLEFT", 0, advTop)
  adv:SetSize(H.width, 10)
  local advH = BuildAdvanced(adv, H)
  adv:SetHeight(advH)
  adv:Hide()

  -- footer
  local foot = CreateFrame("Frame", nil, sec)
  foot:SetSize(H.width, 60)
  local ver = foot:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  ver:SetPoint("TOPLEFT", 18, 0)
  ver:SetTextColor(0.65, 0.65, 0.65)
  ver:SetText("Seekwell v" .. tostring(Seekwell.Config.VERSION))
  local resetBtn = H.Button(foot, T("Reset to defaults"), 16, -22, 150, function() end,
    T("Puts every setting back to its default. Your wishlist and learned data stay. Click twice within 3 seconds."))
  local reportBtn = H.Button(foot, T("Report a problem"), 174, -22, 150, function()
    if Seekwell.Report and Seekwell.Report.Show then
      Seekwell.Report.Show()
    end
  end, T("Opens a text with the versions, data sources and settings to paste into a GitHub issue. No personal data."))

  local function IsOpen()
    return Block("ui").advanced == true
  end
  local function Layout()
    local open = IsOpen()
    icon:SetTexture(open and TEX_OPEN or TEX_CLOSED)
    adv:SetShown(open)
    local fy = advTop - (open and advH or 0)
    foot:ClearAllPoints()
    foot:SetPoint("TOPLEFT", sec, "TOPLEFT", 0, fy - 10)
    sec.height = -fy + 10 + 60
  end
  toggle:SetScript("OnClick", Seekwell.Safe("settings.advanced", function()
    Block("ui").advanced = not IsOpen()
    Layout()
    if Seekwell.Window and Seekwell.Window.Refresh then
      Seekwell.Window.Refresh()
    end
  end))

  -- two-step reset: the first click arms the button for CONFIRM_SECONDS, the second performs the reset
  local step = TwoStep(CONFIRM_SECONDS, function()
    resetBtn:SetText(T("Really reset?"))
  end, function()
    resetBtn:SetText(T("Reset to defaults"))
  end)
  resetBtn:SetScript("OnClick", Seekwell.Safe("settings.reset", function()
    if not step.Click() then
      return
    end
    P.ResetNow()
    Layout()
    if Seekwell.Window and Seekwell.Window.Refresh then
      Seekwell.Window.Refresh()
    end
  end))

  P.ui = { toggle = toggle, adv = adv, foot = foot, resetBtn = resetBtn, reportBtn = reportBtn, ver = ver,
    layout = Layout, isOpen = IsOpen }
  Layout()
  return sec.height or 600
end
