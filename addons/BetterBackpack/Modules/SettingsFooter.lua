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
-- Profile entries that hold text typed by the player or ids of their lanes: never part of a report.
local REPORT_SKIP = { searchQuery = true, filterCategory = true }

local panelRef, resetBtn, reportFrame, reportBox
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

local resetStep = TwoStep(CONFIRM_SECONDS, function()
  resetBtn:SetText(L.RESET_CONFIRM)
end, function()
  if resetBtn then
    resetBtn:SetText(L.RESET_BUTTON)
  end
end)

local function Mod(name)
  return BetterBackpack.Modules and BetterBackpack.Modules[name]
end

-- ---------------------------------------------------------------- report text

-- BEGIN SHARED:Report v1
-- The parts of the "Report a problem" text that are the same in all five addons (issue #88); tools/shared_check.lua compares the
-- copies. Each addon still decides which sections its report has and how it lays the addon list out.
local ReportKit = {}
ReportKit.URL = "https://github.com/sirTurbisCZ/wow-forever-addons/issues"
ReportKit.ADDONS = { "BetterBackpack", "Plateband", "Wayfarer", "Seekwell", "ForeverErrorLog", "Seekwell_Locations" }

--- The Version metadata of an addon as a non-empty string, else nil (never errors).
function ReportKit.Meta(name, field)
  local fn = (type(C_AddOns) == "table" and C_AddOns.GetAddOnMetadata) or GetAddOnMetadata
  if type(fn) ~= "function" then
    return nil
  end
  local ok, v = pcall(fn, name, field)
  if ok and type(v) == "string" and v ~= "" then
    return v
  end
  return nil
end

--- true / false, or nil when the client has no way to tell.
function ReportKit.Loaded(name)
  local fn = (type(C_AddOns) == "table" and C_AddOns.IsAddOnLoaded) or IsAddOnLoaded
  if type(fn) ~= "function" then
    return nil
  end
  local ok, v = pcall(fn, name)
  if not ok then
    return nil
  end
  return v and true or false
end

--- "1.2.3", "1.2.3 (not loaded)", "?" (loaded, no version) or "not installed". The addon that builds the report passes its own
--- name and version (they win over the metadata).
function ReportKit.AddonVersion(name, ownName, ownVersion)
  if name == ownName then
    return tostring(ownVersion or ReportKit.Meta(name, "Version") or "?")
  end
  local v = ReportKit.Meta(name, "Version")
  local loaded = ReportKit.Loaded(name)
  if not v then
    return loaded and "?" or "not installed"
  end
  return loaded == false and (v .. " (not loaded)") or v
end

--- { "BetterBackpack 1.7.1", "Wayfarer 2.0.0 (not loaded)", "Seekwell not installed", ... }; the optional data addon only when installed.
function ReportKit.AddonLines(ownName, ownVersion)
  local out = {}
  for _, name in ipairs(ReportKit.ADDONS) do
    local v = ReportKit.AddonVersion(name, ownName, ownVersion)
    if v ~= "not installed" or name ~= "Seekwell_Locations" then
      out[#out + 1] = name .. " " .. v
    end
  end
  return out
end

--- The first lines of every report: issues link, `second` (addon name and version), client, locale.
function ReportKit.Header(second)
  local ver, build, toc = "?", "?", "?"
  if type(GetBuildInfo) == "function" then
    local ok, v, b, _, t = pcall(GetBuildInfo)
    if ok then
      ver, build, toc = tostring(v or "?"), tostring(b or "?"), tostring(t or "?")
    end
  end
  local locale = "?"
  if type(GetLocale) == "function" then
    local ok, l = pcall(GetLocale)
    if ok and l then
      locale = tostring(l)
    end
  end
  return {
    "Report issues: " .. ReportKit.URL,
    second,
    string.format("Client: %s (build %s, interface %s)", ver, build, toc),
    "Locale: " .. locale,
  }
end

--- A value that is safe to paste into a public issue: a boolean, a number or a short word (never free text), else nil.
function ReportKit.Plain(v)
  local t = type(v)
  if t == "boolean" or t == "number" then
    return tostring(v)
  end
  if t == "string" and #v <= 32 and v:match("^[%w_%-%.]*$") then
    return v
  end
  return nil
end

--- The numeric ids of an id list (values) or id set (keys), sorted, at most 100: "11,22" or "(empty)".
local function IdList(cur)
  local ids, seen = {}, {}
  if type(cur) == "table" then
    for k, v in pairs(cur) do
      local id = type(v) == "number" and v or k
      if type(id) == "number" and id == id and id > -1e9 and id < 1e9 and not seen[id] and #ids < 100 then
        seen[id] = true
        ids[#ids + 1] = id
      end
    end
  end
  table.sort(ids)
  return #ids > 0 and table.concat(ids, ",") or "(empty)"
end

--- Appends "prefix.key=value" lines to `out`. The defaults template `tpl` is the ONLY source of key names (so nothing the player
--- typed ever leaks in) and values go through Plain. opts.skip = { name = true } leaves keys out at every level; opts.idLists
--- = true prints an empty template table as the numeric ids of the saved table (Wayfarer procHUD.learnedIds / userIds).
function ReportKit.Flatten(out, prefix, tpl, cur, opts)
  local skip = opts and opts.skip
  local keys = {}
  for k in pairs(tpl) do
    if type(k) == "string" and not (skip and skip[k]) then
      keys[#keys + 1] = k
    end
  end
  table.sort(keys)
  for _, k in ipairs(keys) do
    local d, v = tpl[k], nil
    if type(cur) == "table" then
      v = cur[k] -- (not `cur and cur[k] or nil`: that turns false into nil, i.e. "default")
    end
    if type(d) ~= "table" then
      out[#out + 1] = prefix .. k .. "=" .. (ReportKit.Plain(v) or (v == nil and "default" or "?"))
    elseif opts and opts.idLists and next(d) == nil then
      out[#out + 1] = prefix .. k .. "=" .. IdList(v)
    else
      ReportKit.Flatten(out, prefix .. k .. ".", d, v, opts)
    end
  end
end
-- END SHARED:Report

local function SettingLines()
  local lines = {}
  local ok, p = pcall(Config.GetProfile)
  if ok and type(p) == "table" then
    ReportKit.Flatten(lines, "", Config.ProfileDefaults(), p, { skip = REPORT_SKIP })
  end
  return lines
end

--- The text of the "Report a problem" frame. No item names, no character data.
function Footer.ReportText()
  local out = ReportKit.Header("BetterBackpack v" .. tostring(Config.VERSION))
  out[#out + 1] = ""
  out[#out + 1] = "Addons:"
  for _, line in ipairs(ReportKit.AddonLines("BetterBackpack", Config.VERSION)) do
    out[#out + 1] = line
  end
  local NS = Mod("NativeSlots")
  if NS and NS.Describe then
    out[#out + 1] = NS.Describe()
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
  if not resetStep.IsArmed() and InCombat() then
    if BetterBackpack.Print then
      BetterBackpack.Print(L.RESET_COMBAT)
    end
    return false
  end
  if resetStep.Click() then
    Footer.DoReset()
    return true
  end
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

-- BEGIN SHARED:Tip v1
-- Shared by BetterBackpack (footer), Plateband and Wayfarer (issue #88); tools/shared_check.lua compares the copies.
--- One-sentence tooltip on a widget. `text` is a string (English or already translated: it is translated again when the tooltip
--- is shown, so it follows a language change) or a function returning the text. `anchor` defaults to "ANCHOR_RIGHT".
--- The OnEnter / OnLeave scripts are set once per widget; a second call only replaces the text (kept in widget.tip).
local function Tip(w, text, anchor)
  if text == nil or text == "" then
    return
  end
  w.tip = text
  w.tipSrc = type(text) == "string" and BetterBackpack.Lang.EN(text) or nil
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
      t = BetterBackpack.Lang.T(self.tipSrc)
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
  end, "ANCHOR_TOP")
  f.report = report
  resetBtn = Button(f, L.RESET_BUTTON, 118)
  resetBtn:SetPoint("RIGHT", report, "LEFT", -6, 0)
  resetBtn:SetScript("OnClick", Footer.ResetClick)
  Tip(resetBtn, function()
    return L.RESET_TIP
  end, "ANCHOR_TOP")
  f.reset = resetBtn
  panel._bbFooter = f
  return f
end

--- The language changed (#64): the buttons and the report window title cache their texts.
function Footer.Relabel()
  local f = panelRef and panelRef._bbFooter
  if f then
    f.report:SetText(L.REPORT_BUTTON)
    resetBtn:SetText(resetStep.IsArmed() and L.RESET_CONFIRM or L.RESET_BUTTON)
  end
  if reportFrame then
    if reportFrame.SetTitle then
      pcall(reportFrame.SetTitle, reportFrame, L.REPORT_TITLE)
    elseif reportFrame.TitleText then
      reportFrame.TitleText:SetText(L.REPORT_TITLE)
    end
  end
end
