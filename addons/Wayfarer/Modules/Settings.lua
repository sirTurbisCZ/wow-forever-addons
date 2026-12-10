--[[
  Wayfarer.Settings — the one settings window (/wf, minimap button left-click).
  Sections: General, Party marks; later Procs and Fishing. Plain widgets only, everything pcall-guarded.
]]

Wayfarer = Wayfarer or {}
Wayfarer.Modules = Wayfarer.Modules or {}

local Mod = {}
Wayfarer.Modules.Settings = Mod
Wayfarer.Settings = Mod

local frame
local widgets = {} -- refreshers
local PANEL_W, PANEL_H = 580, 460 -- same layout as the BetterBackpack settings
local NAV_W, PAD, TOP, FOOT = 132, 10, 36, 46
local WIDTH = PANEL_W - NAV_W - PAD * 3 - 26
local sections, navBtns, current = {}, {}, "general"
local reportFrame
local SECTIONS = {
  { id = "general" },
  { id = "marks" },
  { id = "procs" },
  { id = "fishing" },
}
local Lang = Wayfarer.Lang
local T = Lang.T
local relabels = {} -- one function per translated widget text: runs again after a language change

local function SectionLabel(id)
  if id == "general" then
    return T("General")
  elseif id == "marks" then
    return T("Party marks")
  elseif id == "procs" then
    return T("Procs")
  end
  return T("Fishing")
end

--- Show text through setter(text) now and again, translated, after the language changes. text is already T(...)-translated.
local function Bind(setter, text)
  local src = Lang.EN(text)
  relabels[#relabels + 1] = function()
    setter(T(src))
  end
  setter(text)
end

local function Profile()
  return Wayfarer.Config.GetProfile()
end

--- A template child is only used when it really is a widget object (not nil, not a method).
local function Obj(v)
  local t = type(v)
  return (t == "table" or t == "userdata") and v or nil
end

local function ApplyMarks()
  if Wayfarer.Modules.PartyMarks then
    Wayfarer.Modules.PartyMarks.Apply()
  end
end

local function Heading(parent, text, y)
  local fs = parent:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
  fs:SetPoint("TOPLEFT", 16, y)
  Bind(function(s)
    fs:SetText(s)
  end, text)
  return fs
end

local function Note(parent, text, y)
  local fs = parent:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  fs:SetPoint("TOPLEFT", 18, y)
  fs:SetWidth(WIDTH - 40)
  fs:SetJustifyH("LEFT")
  fs:SetTextColor(0.65, 0.65, 0.65)
  fs:SetText(text)
  if text ~= "" then -- an empty note is filled in later by its owner
    Bind(function(s)
      fs:SetText(s)
    end, text)
  end
  return fs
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
  w.tipSrc = type(text) == "string" and Wayfarer.Lang.EN(text) or nil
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
      t = Wayfarer.Lang.T(self.tipSrc)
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

local function Check(parent, label, y, get, set, tip)
  local cb = CreateFrame("CheckButton", nil, parent, "UICheckButtonTemplate")
  cb:SetPoint("TOPLEFT", 14, y)
  cb:SetSize(24, 24)
  local text = Obj(cb.text) or Obj(cb.Text)
  if not text then
    text = cb:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    text:SetPoint("LEFT", cb, "RIGHT", 2, 0)
  end
  if tip then
    Tip(cb, tip)
  end
  Bind(function(s)
    text:SetText(s)
    if tip then
      local okW, w = pcall(text.GetStringWidth, text)
      if okW and type(w) == "number" and w > 0 then
        cb:SetHitRectInsets(0, -(w + 6), 0, 0) -- the label shows the tooltip too
      end
    end
  end, label)
  cb:SetScript("OnClick", function(self)
    local raw = self:GetChecked()
    set(raw == true or raw == 1)
  end)
  widgets[#widgets + 1] = function()
    cb:SetChecked(get() and true or false)
  end
  return cb
end

local function PickColor(c, onChange)
  local function apply()
    local r, g, b = ColorPickerFrame:GetColorRGB()
    onChange(r, g, b)
  end
  local prev = { r = c.r, g = c.g, b = c.b }
  if ColorPickerFrame.SetupColorPickerAndShow then
    ColorPickerFrame:SetupColorPickerAndShow({
      r = c.r, g = c.g, b = c.b, hasOpacity = false,
      swatchFunc = apply,
      cancelFunc = function()
        onChange(prev.r, prev.g, prev.b)
      end,
    })
  else
    ColorPickerFrame.func = apply
    ColorPickerFrame.cancelFunc = function()
      onChange(prev.r, prev.g, prev.b)
    end
    ColorPickerFrame.hasOpacity = false
    ColorPickerFrame:SetColorRGB(c.r, c.g, c.b)
    ColorPickerFrame:Show()
  end
end

local function Swatch(parent, label, y, getColor, setColor, isEnabled, tip)
  local btn = CreateFrame("Button", nil, parent)
  btn:SetSize(22, 22)
  btn:SetPoint("TOPLEFT", 42, y)
  local border = btn:CreateTexture(nil, "BACKGROUND")
  border:SetAllPoints()
  border:SetColorTexture(1, 1, 1, 1)
  local fill = btn:CreateTexture(nil, "ARTWORK")
  fill:SetPoint("TOPLEFT", 2, -2)
  fill:SetPoint("BOTTOMRIGHT", -2, 2)
  local text = parent:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
  text:SetPoint("LEFT", btn, "RIGHT", 8, 0)
  Bind(function(s)
    text:SetText(s)
  end, label)
  if tip then
    Tip(btn, tip)
  end
  btn:SetScript("OnClick", function()
    if isEnabled and not isEnabled() then
      return
    end
    PickColor(getColor(), function(r, g, b)
      setColor(r, g, b)
      fill:SetColorTexture(r, g, b, 1)
    end)
  end)
  widgets[#widgets + 1] = function()
    local c = getColor()
    local on = not isEnabled or isEnabled()
    fill:SetColorTexture(c.r, c.g, c.b, 1)
    btn:SetEnabled(on)
    btn:SetAlpha(on and 1 or 0.35)
    text:SetAlpha(on and 1 or 0.45)
    if not on and ColorPickerFrame and ColorPickerFrame:IsShown() then
      ColorPickerFrame:Hide()
    end
  end
  return btn
end

local function Slider(parent, label, y, min, max, get, set, tip)
  local s = CreateFrame("Slider", nil, parent, "OptionsSliderTemplate")
  s:SetPoint("TOPLEFT", 48, y)
  s:SetWidth(170)
  if tip then
    Tip(s, tip)
  end
  s:SetMinMaxValues(min, max)
  s:SetValueStep(1)
  if s.SetObeyStepOnDrag then
    s:SetObeyStepOnDrag(true)
  end
  local name = s.GetName and s:GetName()
  if type(name) ~= "string" then
    name = nil
  end
  local lo = Obj(s.Low) or (name and Obj(_G[name .. "Low"]))
  local hi = Obj(s.High) or (name and Obj(_G[name .. "High"]))
  local tx = Obj(s.Text) or (name and Obj(_G[name .. "Text"]))
  if lo then
    lo:SetText(tostring(min))
  end
  if hi then
    hi:SetText(tostring(max))
  end
  local ready = false
  Bind(function(s2)
    label = s2
    if ready and tx then
      tx:SetText(label .. ": " .. get())
    end
  end, label)
  ready = true
  s:SetScript("OnValueChanged", function(self, value)
    value = math.floor((value or min) + 0.5)
    if tx then
      tx:SetText(label .. ": " .. value)
    end
    if get() ~= value then
      set(value)
    end
  end)
  widgets[#widgets + 1] = function()
    s:SetValue(get())
    if tx then
      tx:SetText(label .. ": " .. get())
    end
  end
  return s
end

--- Size the scroll content to the height of the current section.
function Mod.Fit()
  if frame and frame.scroll then
    local sec = sections[current]
    frame.content:SetHeight(math.max(120, (sec and sec.height or 120) + 8))
    local sb = Obj(frame.scroll.ScrollBar)
    if sb then
      sb:SetShown(frame.content:GetHeight() - (frame.scroll:GetHeight() or 0) > 1)
    end
  end
end

local function ShowSection(id)
  current = id
  for i = 1, #SECTIONS do
    local sid = SECTIONS[i].id
    local on = sid == id
    if sections[sid] then
      sections[sid]:SetShown(on)
    end
    local b = navBtns[i]
    if b then
      b.sel:SetShown(on)
      b.text:SetTextColor(on and 1 or 0.75, on and 0.82 or 0.75, on and 0 or 0.75)
    end
  end
  if frame and frame.scroll then
    frame.scroll:SetVerticalScroll(0)
    Mod.Fit()
  end
end

local function NavButton(f, i)
  local btn = CreateFrame("Button", nil, f.nav)
  btn:SetSize(NAV_W - 8, 24)
  btn:SetPoint("TOPLEFT", f.nav, "TOPLEFT", 4, -(4 + (i - 1) * 26))
  local hl = btn:CreateTexture(nil, "BACKGROUND")
  hl:SetAllPoints()
  hl:SetColorTexture(1, 0.82, 0, 0.15)
  hl:Hide()
  local sel = btn:CreateTexture(nil, "BACKGROUND", nil, 1)
  sel:SetAllPoints()
  sel:SetColorTexture(1, 0.82, 0, 0.28)
  sel:Hide()
  btn.sel = sel
  btn.text = btn:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
  btn.text:SetPoint("LEFT", 10, 0)
  Bind(function(s)
    btn.text:SetText(s)
  end, SectionLabel(SECTIONS[i].id))
  btn:SetScript("OnClick", function()
    ShowSection(SECTIONS[i].id)
  end)
  btn:SetScript("OnEnter", function()
    if current ~= SECTIONS[i].id then
      hl:Show()
    end
  end)
  btn:SetScript("OnLeave", function()
    hl:Hide()
  end)
  navBtns[i] = btn
end

-- ---------------------------------------------------------------------------
-- Report a problem: one selectable text with everything an issue needs (no personal data)
-- ---------------------------------------------------------------------------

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

--- { "BetterBackpack 1.7.0", "Wayfarer 2.0.0 (not loaded)", "Seekwell not installed", ... }; the optional data addon only when installed.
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

--- The text of the report frame: issues link, addon, client, locale, class, monorepo addons, profile as key=value.
--- Flatten walks the defaults template (the only source of key names, #73); empty template tables are id lists
--- (procHUD.learnedIds / userIds): only their numeric ids are printed.
function Mod.ReportText()
  local lines = ReportKit.Header("Wayfarer v" .. tostring(Wayfarer.Config.VERSION))
  local okC, _, classFile = pcall(UnitClass, "player")
  lines[#lines + 1] = "Class: " .. (okC and classFile and tostring(classFile) or "?")
  lines[#lines + 1] = "Addons: " .. table.concat(ReportKit.AddonLines("Wayfarer", Wayfarer.Config.VERSION), ", ")
  lines[#lines + 1] = "Settings:"
  ReportKit.Flatten(lines, "", Wayfarer.Config.ProfileDefaults(), Profile(), { idLists = true })
  return table.concat(lines, "\n")
end

local function ShowReport()
  if not reportFrame then
    local f = CreateFrame("Frame", "WayfarerReportFrame", UIParent, "BackdropTemplate")
    if f.SetBackdrop then
      f:SetBackdrop({
        bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background",
        edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border",
        tile = true, tileSize = 32, edgeSize = 32,
        insets = { left = 8, right = 8, top = 8, bottom = 8 },
      })
    end
    f:SetSize(480, 340)
    f:SetPoint("CENTER", UIParent, "CENTER", 0, 20)
    f:SetFrameStrata("FULLSCREEN_DIALOG")
    f:SetMovable(true)
    f:EnableMouse(true)
    f:SetClampedToScreen(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", f.StartMoving)
    f:SetScript("OnDragStop", f.StopMovingOrSizing)
    local title = f:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    title:SetPoint("TOPLEFT", 20, -16)
    Bind(function(s)
      title:SetText(s)
    end, T("Report a problem"))
    local hint = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    hint:SetPoint("TOPLEFT", 20, -36)
    Bind(function(s)
      hint:SetText(s)
    end, T("Press Ctrl+C to copy this text and paste it into a new issue. Esc closes."))
    local close = CreateFrame("Button", nil, f, "UIPanelCloseButton")
    close:SetPoint("TOPRIGHT", -6, -6)
    local okS, scroll = pcall(CreateFrame, "ScrollFrame", nil, f, "UIPanelScrollFrameTemplate")
    if not okS or not scroll then
      scroll = CreateFrame("ScrollFrame", nil, f)
    end
    scroll:SetPoint("TOPLEFT", 20, -56)
    scroll:SetPoint("BOTTOMRIGHT", -36, 20)
    local edit = CreateFrame("EditBox", nil, scroll)
    edit:SetMultiLine(true)
    edit:SetAutoFocus(false)
    if ChatFontNormal then
      edit:SetFontObject(ChatFontNormal)
    end
    edit:SetWidth(410)
    edit:SetScript("OnEscapePressed", function()
      f:Hide()
    end)
    edit:SetScript("OnEditFocusGained", function(self)
      self:HighlightText()
    end)
    edit:SetScript("OnTextChanged", function(self)
      if self.report and self:GetText() ~= self.report then
        self:SetText(self.report) -- read-only: any edit is undone
        self:HighlightText()
      end
    end)
    scroll:SetScrollChild(edit)
    f.edit = edit
    f:SetScript("OnShow", function()
      edit.report = Mod.ReportText()
      edit:SetText(edit.report)
      edit:SetFocus()
      edit:HighlightText()
    end)
    f:Hide()
    if UISpecialFrames then
      table.insert(UISpecialFrames, "WayfarerReportFrame")
    end
    reportFrame = f
  end
  if reportFrame:IsShown() then
    reportFrame:Hide()
  end
  reportFrame:Show()
end

--- Footer: version, "Report a problem", "Reset to defaults" (two clicks).
local function BuildFooter(f)
  local ver = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  ver:SetPoint("BOTTOMLEFT", PAD + 6, 34)
  ver:SetTextColor(0.65, 0.65, 0.65)
  ver:SetText("Wayfarer v" .. tostring(Wayfarer.Config.VERSION))
  f.version = ver

  local reset = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
  reset:SetSize(130, 22)
  reset:SetPoint("BOTTOMRIGHT", -PAD - 6, 28)
  reset:SetText(T("Reset to defaults"))
  Tip(reset, T("Put every Wayfarer setting back to its default; click twice to confirm."))
  local step = TwoStep(3, function()
    reset:SetText(T("Really reset?"))
  end, function()
    reset:SetText(T("Reset to defaults"))
  end)
  relabels[#relabels + 1] = function()
    reset:SetText(step.IsArmed() and T("Really reset?") or T("Reset to defaults"))
  end
  reset:SetScript("OnClick", function()
    if step.Click() then
      local ok, err = pcall(Wayfarer.ResetAll)
      if not ok and Wayfarer.RecordError then
        Wayfarer.RecordError("Settings.reset", err)
      end
      Mod.Refresh()
    end
  end)
  reset:SetScript("OnHide", step.Disarm)
  f.reset = reset

  local report = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
  report:SetSize(130, 22)
  report:SetPoint("RIGHT", reset, "LEFT", -8, 0)
  Bind(function(s)
    report:SetText(s)
  end, T("Report a problem"))
  Tip(report, T("Open a text with your versions and settings that you can copy into a GitHub issue."))
  report:SetScript("OnClick", function()
    local ok, err = pcall(ShowReport)
    if not ok and Wayfarer.RecordError then
      Wayfarer.RecordError("Settings.report", err)
    end
  end)
  f.report = report
end

local function Build()
  local ok, f = pcall(CreateFrame, "Frame", "WayfarerSettings", UIParent, "BasicFrameTemplateWithInset")
  if not ok or not f then
    f = CreateFrame("Frame", "WayfarerSettings", UIParent, "BackdropTemplate")
    if f.SetBackdrop then
      f:SetBackdrop({
        bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background",
        edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border",
        tile = true, tileSize = 32, edgeSize = 32,
        insets = { left = 8, right = 8, top = 8, bottom = 8 },
      })
    end
    local close = CreateFrame("Button", nil, f, "UIPanelCloseButton")
    close:SetPoint("TOPRIGHT", -4, -4)
  end
  f:SetSize(PANEL_W, PANEL_H)
  f:SetPoint("CENTER", UIParent, "CENTER", 0, 40)
  f:SetFrameStrata("DIALOG")
  f:SetMovable(true)
  f:EnableMouse(true)
  f:SetClampedToScreen(true)
  f:RegisterForDrag("LeftButton")
  f:SetScript("OnDragStart", f.StartMoving)
  f:SetScript("OnDragStop", f.StopMovingOrSizing)
  local setTitle
  if f.SetTitle then
    setTitle = function(s)
      pcall(f.SetTitle, f, s)
    end
  elseif Obj(f.TitleText) then
    setTitle = function(s)
      f.TitleText:SetText(s)
    end
  else
    local t = f:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    t:SetPoint("TOP", 0, -14)
    setTitle = function(s)
      t:SetText(s)
    end
  end
  Bind(setTitle, T("Wayfarer \226\128\148 Settings"))

  f.nav = CreateFrame("Frame", nil, f)
  f.nav:SetPoint("TOPLEFT", PAD, -TOP)
  f.nav:SetSize(NAV_W, PANEL_H - TOP - PAD - FOOT)
  local div = f:CreateTexture(nil, "ARTWORK")
  div:SetColorTexture(1, 1, 1, 0.12)
  div:SetWidth(1)
  div:SetPoint("TOP", f.nav, "TOPRIGHT", 4, 0)
  div:SetPoint("BOTTOM", f.nav, "BOTTOMRIGHT", 4, 0)

  local okS, scroll = pcall(CreateFrame, "ScrollFrame", nil, f, "UIPanelScrollFrameTemplate")
  if not okS or not scroll then
    scroll = CreateFrame("ScrollFrame", nil, f)
    scroll:EnableMouseWheel(true)
    scroll:SetScript("OnMouseWheel", function(self, delta)
      local max = self:GetVerticalScrollRange() or 0
      self:SetVerticalScroll(math.max(0, math.min(max, (self:GetVerticalScroll() or 0) - delta * 48)))
    end)
  end
  scroll:SetPoint("TOPLEFT", div, "TOPRIGHT", PAD, 0)
  scroll:SetSize(WIDTH, PANEL_H - TOP - PAD - FOOT)
  local sb = Obj(scroll.ScrollBar)
  if sb then
    sb:ClearAllPoints()
    sb:SetPoint("TOPLEFT", scroll, "TOPRIGHT", 4, -16)
    sb:SetPoint("BOTTOMLEFT", scroll, "BOTTOMRIGHT", 4, 16)
    sb:Hide()
    scroll:HookScript("OnScrollRangeChanged", function(_, _, yRange)
      sb:SetShown((yRange or 0) > 1)
    end)
  end
  f.scroll = scroll
  f.content = CreateFrame("Frame", nil, scroll)
  f.content:SetSize(WIDTH, PANEL_H - TOP - PAD - FOOT)
  scroll:SetScrollChild(f.content)

  for i = 1, #SECTIONS do
    NavButton(f, i)
    local sec = CreateFrame("Frame", nil, f.content)
    sec:SetPoint("TOPLEFT")
    sec:SetSize(WIDTH, 600)
    sec:Hide()
    sections[SECTIONS[i].id] = sec
  end

  -- General
  local g = sections.general
  local y = 0
  Heading(g, T("General"), y)
  y = y - 30
  Check(g, T("Show the minimap button"), y, function()
    return Profile().minimap.show ~= false
  end, function(on)
    if Wayfarer.Modules.Minimap then
      Wayfarer.Modules.Minimap.SetShown(on)
    end
  end, T("Show or hide the round Wayfarer button at the minimap."))
  y = y - 34
  local langBtn = CreateFrame("Button", nil, g, "UIPanelButtonTemplate")
  langBtn:SetSize(220, 22)
  langBtn:SetPoint("TOPLEFT", 18, y)
  Tip(langBtn, T("Interface language: Auto (Czech with a Czech game client or the CzechForever addon), English or Čeština. Click to switch."))
  langBtn:SetScript("OnClick", function()
    Lang.Cycle()
  end)
  widgets[#widgets + 1] = function()
    langBtn:SetText(string.format(T("Language: %s"), Lang.ModeLabel(Lang.Mode())))
  end
  y = y - 34
  Check(g, T("Highlight quest items and gathering nodes"), y, function()
    return Profile().highlight.enabled
  end, function(on)
    if Wayfarer.Modules.Highlight then
      Wayfarer.Modules.Highlight.SetEnabled(on)
    end
  end, T("Quest items sparkle and a herb or ore node you can gather gets gold sparkles; changes game settings, which are put back when you switch it off."))
  y = y - 34
  Note(g, T("Left-click the minimap button for this window, right-click to switch the marks on or off, drag it to move it. Chat commands: /wf help."), y)
  g.height = -y + 40

  -- Party marks
  local m = sections.marks
  y = 0
  Heading(m, T("Party and raid marks"), y)
  y = y - 30
  Check(m, T("Mark party and raid members on nameplates"), y, function()
    return Profile().partyMarks.enabled
  end, function(on)
    Profile().partyMarks.enabled = on
    ApplyMarks()
  end, T("Mark party and raid members on their nameplates so you can tell them from everyone else."))
  y = y - 28
  Check(m, T("Coloured outline around the health bar"), y, function()
    return Profile().partyMarks.outline
  end, function(on)
    Profile().partyMarks.outline = on
    ApplyMarks()
  end, T("Draw a coloured outline around the health bar of party and raid members."))
  y = y - 28
  Check(m, T("Small tag (P / R) left of the bar"), y, function()
    return Profile().partyMarks.badge
  end, function(on)
    Profile().partyMarks.badge = on
    ApplyMarks()
  end, T("Show a small P (party) or R (raid) tag left of the health bar."))
  y = y - 34
  Check(m, T("Use the class colour"), y, function()
    return Profile().partyMarks.colorMode == "class"
  end, function(on)
    Profile().partyMarks.colorMode = on and "class" or "custom"
    ApplyMarks()
    Mod.Refresh()
  end, T("Colour the marks by class; turn it off to use the two colours below."))
  y = y - 30
  local notClass = function()
    return Profile().partyMarks.colorMode ~= "class"
  end
  Swatch(m, T("Party colour (when not using class colour)"), y, function()
    return Profile().partyMarks.partyColor
  end, function(r, g2, b)
    Profile().partyMarks.partyColor = { r = r, g = g2, b = b }
    ApplyMarks()
  end, notClass, T("Click to pick the colour of party members (used when the class colour is off)."))
  y = y - 30
  Swatch(m, T("Raid colour (when not using class colour)"), y, function()
    return Profile().partyMarks.raidColor
  end, function(r, g2, b)
    Profile().partyMarks.raidColor = { r = r, g = g2, b = b }
    ApplyMarks()
  end, notClass, T("Click to pick the colour of raid members (used when the class colour is off)."))
  y = y - 46
  Slider(m, T("Outline thickness"), y, 1, 4, function()
    return Profile().partyMarks.thickness
  end, function(v)
    Profile().partyMarks.thickness = v
    ApplyMarks()
  end, T("How thick the coloured outline is, from 1 to 4."))
  y = y - 44
  Note(m, T("Friendly player nameplates must be enabled in the game options for marks to show on players in cities. Marks are created out of combat; a nameplate seen for the first time in combat gets its mark afterwards."), y)
  y = y - 54
  m.friendsNote = Note(m, T("Party marks need friendly nameplates: enable them in Options > Nameplates"), y)
  m.friendsNote:SetTextColor(1, 0.55, 0.2)
  m.height = -y + 70
  widgets[#widgets + 1] = function()
    local on = GetCVar and GetCVar("nameplateShowFriends") == "0"
    m.friendsNote:SetShown(on and true or false)
  end

  -- Module sections: a module exports BuildSettings(sec, H) and returns the content height.
  -- H = { Heading, Note, Check(.., tip), Swatch(.., tip), Slider(.., tip), Tip, Resize, Obj, Profile, width }; widgets register refreshers via H.Register(fn).
  local H = {
    Heading = Heading, Note = Note, Check = Check, Swatch = Swatch, Slider = Slider, Obj = Obj, Tip = Tip,
    Profile = Profile, width = WIDTH, Bind = Bind,
    --- a section whose content grows or shrinks sets its new height here
    Resize = function(sec, h)
      sec.height = h
      if sections[current] == sec then
        Mod.Fit()
      end
    end,
    Register = function(fn)
      widgets[#widgets + 1] = fn
    end,
  }
  local function ModuleSection(id, modName, title, soon)
    local sec = sections[id]
    local mod = Wayfarer.Modules[modName]
    if mod and mod.BuildSettings then
      local ok2, h = pcall(mod.BuildSettings, sec, H)
      if ok2 and type(h) == "number" then
        sec.height = h
        return
      end
      if not ok2 and Wayfarer.RecordError then
        Wayfarer.RecordError("Settings." .. modName, h)
      end
    end
    Heading(sec, title, 0)
    Note(sec, soon, -30)
    sec.height = 80
  end
  ModuleSection("procs", "ProcHUD", T("Procs and timers"), T("Not available."))
  ModuleSection("fishing", "EasyFish", T("Fishing"), T("Not available."))

  BuildFooter(f)
  Lang.OnChange(function()
    for i = 1, #relabels do
      pcall(relabels[i])
    end
    Mod.Refresh()
  end)
  if UISpecialFrames then
    table.insert(UISpecialFrames, "WayfarerSettings")
  end
  frame = f
  f:Hide()
  ShowSection(current)
  return f
end

function Mod.Refresh()
  for i = 1, #widgets do
    pcall(widgets[i])
  end
end

function Mod.Ensure()
  if not frame then
    frame = Build()
  end
  return frame
end

function Mod.Show()
  Mod.Ensure()
  frame:Show()
  Mod.Refresh() -- after Show: a section that lists live data (Procs) only reads while it is visible
end

function Mod.Hide()
  if frame then
    frame:Hide()
  end
end

function Mod.Toggle()
  Mod.Ensure()
  if frame:IsShown() then
    frame:Hide()
  else
    Mod.Show()
  end
end
