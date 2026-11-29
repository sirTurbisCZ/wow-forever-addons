-- SettingsFooter — strip at the bottom of the settings window (#60): version, "Reset to defaults" (two clicks)
-- and "Report a problem" (a small frame with one selectable text to copy into a bug report).
-- Nothing runs unless the settings window is built / a button is clicked.

BetterBackpack = BetterBackpack or {}
BetterBackpack.Modules = BetterBackpack.Modules or {}

local Footer = {}
BetterBackpack.Modules.SettingsFooter = Footer

local L = BetterBackpack.L
local Config = BetterBackpack.Config

local CONFIRM_SECONDS = 3
local MONOREPO_ADDONS = { "BetterBackpack", "Plateband", "Wayfarer", "Seekwell", "ForeverErrorLog" }
-- Profile entries that hold text typed by the player or ids of their lanes: never part of a report.
local REPORT_SKIP = { searchQuery = true, filterCategory = true }

local panelRef, resetBtn, reportFrame, reportBox
local armed, armToken = false, 0

local function Mod(name)
  return BetterBackpack.Modules and BetterBackpack.Modules[name]
end

-- ---------------------------------------------------------------- report text

local function AddonVersion(name)
  local fn = (C_AddOns and C_AddOns.GetAddOnMetadata) or GetAddOnMetadata
  local ok, v = false, nil
  if fn then
    ok, v = pcall(fn, name, "Version")
  end
  if not ok or type(v) ~= "string" or v == "" then
    v = nil
  end
  if name == "BetterBackpack" then
    return v or Config.VERSION
  end
  if not v then
    return "not installed"
  end
  local isLoaded = C_AddOns and C_AddOns.IsAddOnLoaded
  if isLoaded then
    local ok2, loaded = pcall(isLoaded, name)
    if ok2 and not loaded then
      return v .. " (not loaded)"
    end
  end
  return v
end

local function SettingLines()
  local lines = {}
  local ok, p = pcall(Config.GetProfile)
  if not ok or type(p) ~= "table" then
    return lines
  end
  for k, v in pairs(p) do
    if not REPORT_SKIP[k] then
      local t = type(v)
      if t == "boolean" or t == "number" or t == "string" then
        lines[#lines + 1] = tostring(k) .. "=" .. tostring(v)
      elseif k == "categories" or k == "collapsed" then
        -- built-in lane switches only; entries of custom lanes carry names chosen by the player
        for kk, vv in pairs(v) do
          if type(vv) == "boolean" and not tostring(kk):find("^custom_") then
            lines[#lines + 1] = tostring(k) .. "." .. tostring(kk) .. "=" .. tostring(vv)
          end
        end
      end
    end
  end
  table.sort(lines)
  return lines
end

--- The text of the "Report a problem" frame. No item names, no character data.
function Footer.ReportText()
  local version, build, toc = "?", "?", "?"
  if GetBuildInfo then
    local v, bld, _, interface = GetBuildInfo()
    version, build, toc = v or "?", bld or "?", interface or "?"
  end
  local out = {
    "Report issues: " .. L.REPORT_URL,
    "BetterBackpack v" .. tostring(Config.VERSION),
    string.format("Client: %s (build %s, interface %s)", tostring(version), tostring(build), tostring(toc)),
    "Locale: " .. tostring(GetLocale and GetLocale() or "?"),
    "",
    "Addons:",
  }
  for i = 1, #MONOREPO_ADDONS do
    out[#out + 1] = MONOREPO_ADDONS[i] .. " " .. AddonVersion(MONOREPO_ADDONS[i])
  end
  out[#out + 1] = ""
  -- #70: the combat timeline (events, bag / slot state, blocked actions); no item, lane or character names
  local CL = Mod("CombatLog")
  if CL and CL.Text then
    local okT, text = pcall(CL.Text)
    if okT and type(text) == "string" then
      out[#out + 1] = text
      out[#out + 1] = ""
    end
  end
  out[#out + 1] = ""
  out[#out + 1] = "Settings:"
  local lines = SettingLines()
  for i = 1, #lines do
    out[#out + 1] = lines[i]
  end
  return table.concat(out, "\n")
end

-- ---------------------------------------------------------------- report frame

local function EnsureReport()
  if reportFrame then
    return reportFrame
  end
  local Layout = Mod("Layout")
  local f
  if Layout and Layout.CreateChromedPanel then
    f = Layout.CreateChromedPanel("BetterBackpackReport")
  else
    f = CreateFrame("Frame", "BetterBackpackReport", UIParent)
  end
  f:SetSize(460, 300)
  f:SetFrameLevel(540)
  f:EnableMouse(true)
  f:SetClampedToScreen(true)
  if f.SetTitle then
    pcall(f.SetTitle, f, L.REPORT_TITLE)
  elseif f.TitleText then
    f.TitleText:SetText(L.REPORT_TITLE)
  end
  if f.CloseButton then
    f.CloseButton:SetScript("OnClick", function()
      f:Hide()
    end)
  end
  local ok, scroll = pcall(CreateFrame, "ScrollFrame", nil, f, "UIPanelScrollFrameTemplate")
  if not ok or not scroll then
    scroll = CreateFrame("ScrollFrame", nil, f)
  end
  scroll:SetPoint("TOPLEFT", f, "TOPLEFT", 14, -38)
  scroll:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -34, 14)
  local box = CreateFrame("EditBox", nil, scroll)
  box:SetMultiLine(true)
  box:SetAutoFocus(false)
  box:SetFontObject(ChatFontNormal)
  box:SetWidth(410)
  scroll:SetScrollChild(box)
  box:SetScript("OnEditFocusGained", function(self)
    self:HighlightText()
  end)
  box:SetScript("OnEscapePressed", function()
    f:Hide()
  end)
  -- read-only in practice: an edit puts the report text back
  box:SetScript("OnTextChanged", function(self, userInput)
    if userInput and self._bbText and self:GetText() ~= self._bbText then
      self:SetText(self._bbText)
      self:HighlightText()
    end
  end)
  f:SetScript("OnShow", function()
    box:SetFocus()
    box:HighlightText()
  end)
  if UISpecialFrames then
    table.insert(UISpecialFrames, "BetterBackpackReport")
  end
  f:Hide()
  reportFrame, reportBox = f, box
  return f
end

function Footer.ShowReport(override)
  local f = EnsureReport()
  -- a text given by the caller (/bb combat copy); the button passes its own frame, which is not a text
  local text = type(override) == "string" and override or Footer.ReportText()
  reportBox._bbText = text
  reportBox:SetText(text)
  local _, lines = text:gsub("\n", "\n")
  reportBox:SetHeight(math.max(240, (lines + 2) * 14))
  f:ClearAllPoints()
  f:SetPoint("CENTER", UIParent, "CENTER", 0, 40)
  if panelRef and panelRef.GetFrameLevel then
    f:SetFrameLevel(panelRef:GetFrameLevel() + 40)
  end
  f:Show()
  return f
end

function Footer.ReportFrame()
  return reportFrame
end

-- ---------------------------------------------------------------- reset (two clicks)

local function InCombat()
  return InCombatLockdown and InCombatLockdown() and true or false
end

local function Disarm()
  armed = false
  armToken = armToken + 1
  if resetBtn then
    resetBtn:SetText(L.RESET_BUTTON)
  end
end

--- Same reset as "/bb reset": account settings and this character; then repaint the bag and the window.
function Footer.DoReset()
  Config.Reset()
  local Layout = Mod("Layout")
  if Layout and Layout.WipeClassCache then
    Layout.WipeClassCache()
  end
  local Trash = Mod("Trash")
  if Trash and Trash.RulesChanged then
    Trash.RulesChanged()
  end
  if Layout and Layout.Relayout then
    Layout.Relayout()
  end
  local Settings = Mod("Settings")
  if Settings and Settings.Refresh then
    Settings.Refresh()
  end
  if BetterBackpack.Print then
    BetterBackpack.Print(L.CONFIG_RESET)
  end
end

function Footer.ResetClick()
  if armed then
    Disarm()
    Footer.DoReset()
    return true
  end
  if InCombat() then
    if BetterBackpack.Print then
      BetterBackpack.Print(L.RESET_COMBAT)
    end
    return false
  end
  armed = true
  armToken = armToken + 1
  local mine = armToken
  resetBtn:SetText(L.RESET_CONFIRM)
  C_Timer.After(CONFIRM_SECONDS, function()
    if armed and armToken == mine then
      Disarm()
    end
  end)
  return false
end

-- ---------------------------------------------------------------- the strip itself

local function Button(parent, text, w)
  local ok, b = pcall(CreateFrame, "Button", nil, parent, "UIPanelButtonTemplate")
  if not ok or not b then
    b = CreateFrame("Button", nil, parent)
  end
  b:SetSize(w, 22)
  b:SetText(text)
  pcall(b.SetNormalFontObject, b, GameFontNormalSmall)
  pcall(b.SetHighlightFontObject, b, GameFontHighlightSmall)
  return b
end

local function Tip(frame, text)
  -- text is a function so the tooltip follows the language (#64)
  frame:SetScript("OnEnter", function(self)
    if GameTooltip then
      GameTooltip:SetOwner(self, "ANCHOR_TOP")
      GameTooltip:SetText(text(), 1, 1, 1, 1, true)
      GameTooltip:Show()
    end
  end)
  frame:SetScript("OnLeave", function()
    if GameTooltip then
      GameTooltip:Hide()
    end
  end)
end

function Footer.Build(panel)
  if not panel or panel._bbFooter then
    return panel and panel._bbFooter
  end
  panelRef = panel
  local f = CreateFrame("Frame", nil, panel)
  f:SetPoint("BOTTOMLEFT", panel, "BOTTOMLEFT", 14, 10)
  f:SetPoint("BOTTOMRIGHT", panel, "BOTTOMRIGHT", -14, 10)
  f:SetHeight(24)
  f:SetFrameLevel(panel:GetFrameLevel() + 30)
  local ver = f:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
  ver:SetPoint("LEFT", f, "LEFT", 0, 0)
  ver:SetText("BetterBackpack v" .. tostring(Config.VERSION))
  f.version = ver
  local report = Button(f, L.REPORT_BUTTON, 118)
  report:SetPoint("RIGHT", f, "RIGHT", 0, 0)
  report:SetScript("OnClick", Footer.ShowReport)
  Tip(report, function()
    return L.REPORT_TIP
  end)
  f.report = report
  resetBtn = Button(f, L.RESET_BUTTON, 118)
  resetBtn:SetPoint("RIGHT", report, "LEFT", -6, 0)
  resetBtn:SetScript("OnClick", Footer.ResetClick)
  Tip(resetBtn, function()
    return L.RESET_TIP
  end)
  f.reset = resetBtn
  panel._bbFooter = f
  return f
end

--- The language changed (#64): the buttons and the report window title cache their texts.
function Footer.Relabel()
  local f = panelRef and panelRef._bbFooter
  if f then
    f.report:SetText(L.REPORT_BUTTON)
    resetBtn:SetText(armed and L.RESET_CONFIRM or L.RESET_BUTTON)
  end
  if reportFrame then
    if reportFrame.SetTitle then
      pcall(reportFrame.SetTitle, reportFrame, L.REPORT_TITLE)
    elseif reportFrame.TitleText then
      reportFrame.TitleText:SetText(L.REPORT_TITLE)
    end
  end
end
