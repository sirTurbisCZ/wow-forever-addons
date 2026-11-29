--[[
  Plateband.Settings — the one settings window (/pb, minimap button) and the minimap button.
  Built lazily on first open; plain frames, no libraries. The only OnUpdate is the one set while the minimap
  button is being dragged (removed on drop). The window also holds a static preview strip (plain textures, no
  engine AuraContainer), option tooltips, a footer (version, two-step reset, problem report).
]]

Plateband = Plateband or {}
Plateband.Modules = Plateband.Modules or {}

local Mod = {}
Plateband.Modules.Settings = Mod
Plateband.Settings = Mod

local frame, button, dragging
local widgets = {} -- refreshers
local baseline -- values the containers were built with (captured at ADDON_LOADED)
local PANEL_W, PANEL_H = 360, 466
local RESET_CONFIRM_SECS = 3
-- Preview strip: kinds are the ones ApplyGapBorder (PlatesPolicy.lua) knows; BORDER is the fallback if that is missing.
local PREVIEW = {
  { kind = "debuff", icon = "Interface\\Icons\\Spell_Shadow_ShadowWordPain", legend = "LEGEND_DEBUFF" },
  { kind = "helpful", icon = "Interface\\Icons\\Spell_Holy_Renew", legend = "LEGEND_HELPFUL" },
  { kind = "purge", icon = "Interface\\Icons\\Spell_Holy_PowerWordShield", legend = "LEGEND_PURGE" },
}
local BORDER = { debuff = { 0.85, 0.15, 0.15 }, helpful = { 0.20, 0.80, 0.25 }, purge = { 0.95, 0.75, 0.10 } }
local resetBtn, report, reportEdit
local labels = {} -- relabelers: re-run on a language change (Mod.Relabel)

local RELOAD_KEYS = { "enemyBuffs", "myDebuffsFirst", "maxIcons" }

local function Profile()
  return Plateband.Config.GetProfile()
end

local function L()
  return Plateband.L or {}
end

local function T(text)
  return Plateband.Lang.T(text)
end

--- Text of a widget that is built once: src is an English text or a function returning the translated text;
--- shown now and again after a language change.
local function SetLabel(fs, src)
  local function text()
    if type(src) == "function" then
      return src()
    end
    return T(src)
  end
  fs:SetText(text())
  labels[#labels + 1] = function()
    fs:SetText(text())
  end
end

local function Print(...)
  if Plateband.Print then
    Plateband.Print(...)
  end
end

local function Obj(v)
  local t = type(v)
  return (t == "table" or t == "userdata") and v or nil
end

local function Refresh()
  if Plateband.Modules.Plates and Plateband.Modules.Plates.Refresh then
    pcall(Plateband.Modules.Plates.Refresh)
  end
end

local function NeedsReload()
  if not baseline then
    return false
  end
  local p = Profile()
  for i = 1, #RELOAD_KEYS do
    if p[RELOAD_KEYS[i]] ~= baseline[RELOAD_KEYS[i]] then
      return true
    end
  end
  return false
end
Mod.NeedsReload = NeedsReload

--- After a setting that only a rebuild of the containers can apply: update the note, say it once in chat.
local function ReloadCheck()
  local need = NeedsReload()
  if frame and frame.reloadNote then
    frame.reloadNote:SetShown(need)
  end
  if need and not Mod._told then
    Mod._told = true
    Print(T(L().RELOAD_NEEDED or "/reload needed: this setting applies to plates created after /reload"))
  elseif not need then
    Mod._told = nil
  end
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
  w.tipSrc = type(text) == "string" and Plateband.Lang.EN(text) or nil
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
      t = Plateband.Lang.T(self.tipSrc)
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
  SetLabel(text, label)
  cb:SetScript("OnClick", function(self)
    local raw = self:GetChecked()
    set(raw == true or raw == 1)
  end)
  widgets[#widgets + 1] = function()
    cb:SetChecked(get() and true or false)
  end
  Tip(cb, tip)
  return cb
end

local function Slider(parent, label, y, min, max, get, set, tip)
  local s = CreateFrame("Slider", nil, parent, "OptionsSliderTemplate")
  s:SetPoint("TOPLEFT", 48, y)
  s:SetWidth(200)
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
  s:SetScript("OnValueChanged", function(_, value)
    value = math.floor((value or min) + 0.5)
    if tx then
      tx:SetText(label() .. ": " .. value)
    end
    if get() ~= value then
      set(value)
    end
  end)
  widgets[#widgets + 1] = function()
    s:SetValue(get())
    if tx then
      tx:SetText(label() .. ": " .. get())
    end
  end
  Tip(s, tip)
  return s
end

--- Values the containers of this session are built with: captured at ADDON_LOADED (Core.lua), before any
--- plate row exists, so the "/reload needed" note is right even when the window is first opened later.
function Mod.CaptureBaseline()
  if baseline then
    return
  end
  local p = Profile()
  baseline = {}
  for i = 1, #RELOAD_KEYS do
    baseline[RELOAD_KEYS[i]] = p[RELOAD_KEYS[i]]
  end
end

--- A movable titled panel (BasicFrameTemplateWithInset, or a plain backdrop frame when the template is missing).
local function Panel(name, w, h, title)
  local ok, f = pcall(CreateFrame, "Frame", name, UIParent, "BasicFrameTemplateWithInset")
  if not ok or not f then
    f = CreateFrame("Frame", name, UIParent, "BackdropTemplate")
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
  f:SetSize(w, h)
  f:SetPoint("CENTER", UIParent, "CENTER", 0, 40)
  f:SetFrameStrata("DIALOG")
  f:SetMovable(true)
  f:EnableMouse(true)
  f:SetClampedToScreen(true)
  f:RegisterForDrag("LeftButton")
  f:SetScript("OnDragStart", f.StartMoving)
  f:SetScript("OnDragStop", f.StopMovingOrSizing)
  local titleFs
  if not f.SetTitle and not Obj(f.TitleText) then
    titleFs = f:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    titleFs:SetPoint("TOP", 0, -14)
  end
  local function setTitle()
    local text = title()
    if f.SetTitle then
      pcall(f.SetTitle, f, text)
    elseif Obj(f.TitleText) then
      f.TitleText:SetText(text)
    else
      titleFs:SetText(text)
    end
  end
  setTitle()
  labels[#labels + 1] = setTitle
  if UISpecialFrames then
    table.insert(UISpecialFrames, name)
  end
  return f
end

--- Static preview of the real icons: plain textures with the border colours of PlatesPolicy.ApplyGapBorder.
local function PreviewBorder(box, kind)
  local D = Plateband.PlatesPaintDeps
  if D and D.ApplyGapBorder
    and pcall(D.ApplyGapBorder, box, { isHelpful = kind == "helpful", _pbKind = kind == "purge" and "purge" or nil }) then
    return
  end
  local c = BORDER[kind] or BORDER.debuff
  local edges = {}
  for i = 1, 4 do
    edges[i] = box:CreateTexture(nil, "OVERLAY")
    edges[i]:SetColorTexture(c[1], c[2], c[3], 1)
  end
  edges[1]:SetPoint("TOPLEFT")
  edges[1]:SetPoint("TOPRIGHT")
  edges[1]:SetHeight(1)
  edges[2]:SetPoint("BOTTOMLEFT")
  edges[2]:SetPoint("BOTTOMRIGHT")
  edges[2]:SetHeight(1)
  edges[3]:SetPoint("TOPLEFT")
  edges[3]:SetPoint("BOTTOMLEFT")
  edges[3]:SetWidth(1)
  edges[4]:SetPoint("TOPRIGHT")
  edges[4]:SetPoint("BOTTOMRIGHT")
  edges[4]:SetWidth(1)
  box._pbEdges = edges
end

local function BuildPreview(f, y)
  local head = f:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
  head:SetPoint("TOPLEFT", 18, y)
  SetLabel(head, function()
    return T(L().PREVIEW_HEAD or "What the icon borders mean")
  end)
  f.preview = {}
  for i = 1, #PREVIEW do
    local spec = PREVIEW[i]
    local rowY = y - 4 - i * 22
    local box = CreateFrame("Frame", nil, f)
    box:SetSize(20, 20)
    box:SetPoint("TOPLEFT", 20, rowY)
    local tex = box:CreateTexture(nil, "ARTWORK")
    tex:SetAllPoints(box)
    tex:SetTexture(spec.icon)
    PreviewBorder(box, spec.kind)
    local label = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    label:SetPoint("LEFT", box, "RIGHT", 8, 0)
    label:SetWidth(PANEL_W - 76)
    label:SetJustifyH("LEFT")
    SetLabel(label, function()
      return T(L()[spec.legend] or spec.kind)
    end)
    f.preview[i] = { kind = spec.kind, box = box, icon = tex, legend = label }
  end
end

-- ---- Footer: two-step reset ---------------------------------------------------------------------------

local resetStep = TwoStep(RESET_CONFIRM_SECS, function()
  if resetBtn then
    resetBtn:SetText(T(L().RESET_CONFIRM or "Really reset?"))
  end
end, function()
  if resetBtn then
    resetBtn:SetText(T(L().RESET_LABEL or "Reset to defaults"))
  end
end)

--- First click arms the button ("Really reset?" for 3 s), the second click inside that time resets.
function Mod.ResetClicked()
  if resetStep.Click() and Plateband.ResetToDefaults then
    Plateband.ResetToDefaults() -- the /pb reset logic; it also refreshes this window and the minimap button
  end
end

-- ---- Footer: problem report -----------------------------------------------------------------------------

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

function Mod.ReportText()
  local lines = ReportKit.Header("Plateband v" .. tostring(Plateband.Config.VERSION))
  lines[#lines + 1] = "Language: " .. Plateband.Lang.Mode() .. " (shown: " .. Plateband.Lang.Active() .. ")"
  lines[#lines + 1] = "Addons: " .. table.concat(ReportKit.AddonLines("Plateband", Plateband.Config.VERSION), ", ")
  lines[#lines + 1] = "Settings:"
  ReportKit.Flatten(lines, "", Plateband.Config.ProfileDefaults(), Profile())
  return table.concat(lines, "\n")
end

local function BuildReport()
  local r = Panel("PlatebandReport", 420, 300, function()
    return T(L().REPORT_TITLE or "Plateband \226\128\148 Report a problem")
  end)
  r:SetFrameStrata("FULLSCREEN_DIALOG")
  local hint = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  hint:SetPoint("TOPLEFT", 18, -34)
  hint:SetWidth(384)
  hint:SetJustifyH("LEFT")
  SetLabel(hint, function()
    return T(L().REPORT_HINT or "Press Ctrl+C to copy, then paste it into a new issue. Esc closes.")
  end)
  local scroll = CreateFrame("ScrollFrame", nil, r, "UIPanelScrollFrameTemplate")
  scroll:SetPoint("TOPLEFT", 18, -62)
  scroll:SetPoint("BOTTOMRIGHT", -36, 18)
  local edit = CreateFrame("EditBox", nil, scroll)
  edit:SetMultiLine(true)
  edit:SetAutoFocus(false)
  edit:SetFontObject(ChatFontNormal or GameFontHighlightSmall)
  edit:SetWidth(360)
  edit:SetMaxLetters(8000)
  edit.fullText = ""
  edit:SetScript("OnEditFocusGained", function(self)
    if self.HighlightText then
      self:HighlightText()
    end
  end)
  edit:SetScript("OnTextChanged", function(self, userInput)
    if userInput and self:GetText() ~= (self.fullText or "") then
      self:SetText(self.fullText or "")
    end
  end)
  edit:SetScript("OnEscapePressed", function()
    r:Hide()
  end)
  scroll:SetScrollChild(edit)
  r:Hide()
  report, reportEdit = r, edit
  return r
end

function Mod.ShowReport()
  if not report then
    BuildReport()
  end
  local text = Mod.ReportText()
  reportEdit.fullText = text
  reportEdit:SetText(text)
  report:Show()
  if reportEdit.SetFocus then
    reportEdit:SetFocus() -- focus gained selects everything
  end
  return report
end

local function Build()
  Mod.CaptureBaseline()

  local f = Panel("PlatebandSettings", PANEL_W, PANEL_H, function()
    return T("Plateband \226\128\148 Settings")
  end)
  local tips = L().TIPS or {}

  local y = -36
  Check(f, function()
    return T("Enable Plateband")
  end, y, function()
    return Profile().enabled ~= false
  end, function(on)
    local pr = Profile()
    pr.enabled = on
    if on then
      pr.safeMode = false
    end
    if Plateband.ApplyModuleState then
      Plateband.ApplyModuleState()
    end
  end, tips.enabled)
  y = y - 28
  Check(f, function()
    return T("Friendly plates")
  end, y, function()
    return Profile().mergeFriendPlates ~= false
  end, function(on)
    Profile().mergeFriendPlates = on
    Refresh()
  end, tips.friendly)
  y = y - 28
  Check(f, function()
    return T("Enemy buffs row (dispellable / stealable)")
  end, y, function()
    return Profile().enemyBuffs ~= false
  end, function(on)
    Profile().enemyBuffs = on
    ReloadCheck()
  end, tips.enemyBuffs)
  y = y - 28
  Check(f, function()
    return T("My debuffs first")
  end, y, function()
    return Profile().myDebuffsFirst == true
  end, function(on)
    Profile().myDebuffsFirst = on
    Refresh()
    ReloadCheck()
  end, tips.myDebuffs)
  y = y - 28
  Check(f, function()
    return T("Hover tooltips")
  end, y, function()
    return Profile().gapTooltip ~= false
  end, function(on)
    Profile().gapTooltip = on
    local pd = Plateband.PlatesPaintDeps
    if pd and pd.AcApplyTooltips then
      pcall(pd.AcApplyTooltips)
    end
  end, tips.tooltips)
  y = y - 28
  y = y - 24
  Slider(f, function()
    return T("Most icons per row")
  end, y, 1, 16, function()
    return math.max(1, math.min(16, tonumber(Profile().maxIcons) or 12))
  end, function(v)
    Profile().maxIcons = v
    ReloadCheck()
  end, tips.maxIcons)

  BuildPreview(f, y - 26)

  local note = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  note:SetPoint("BOTTOMLEFT", 18, 76)
  note:SetWidth(PANEL_W - 36)
  note:SetJustifyH("LEFT")
  note:SetTextColor(1, 0.6, 0.2)
  SetLabel(note, function()
    return T(L().RELOAD_NOTE or "/reload needed: enemy buffs, My debuffs first and icon count apply to plates created after /reload.")
  end)
  note:Hide()
  f.reloadNote = note

  local hint = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  hint:SetPoint("BOTTOMLEFT", 18, 56)
  hint:SetWidth(PANEL_W - 36)
  hint:SetJustifyH("LEFT")
  hint:SetTextColor(0.65, 0.65, 0.65)
  SetLabel(hint, function()
    return T("Chat commands: /pb help. Minimap button: /pb minimap.")
  end)

  local ver = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  ver:SetPoint("BOTTOMLEFT", 18, 42)
  ver:SetTextColor(0.65, 0.65, 0.65)
  ver:SetText("Plateband v" .. tostring(Plateband.Config.VERSION))
  f.versionText = ver

  resetBtn = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
  resetBtn:SetSize(140, 22)
  resetBtn:SetPoint("BOTTOMLEFT", 16, 14)
  resetBtn:SetText(T(L().RESET_LABEL or "Reset to defaults"))
  labels[#labels + 1] = function()
    resetBtn:SetText(T(resetStep.IsArmed() and (L().RESET_CONFIRM or "Really reset?") or (L().RESET_LABEL or "Reset to defaults")))
  end
  resetBtn:SetScript("OnClick", Mod.ResetClicked)
  f.resetButton = resetBtn
  local rep = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
  rep:SetSize(140, 22)
  rep:SetPoint("BOTTOMRIGHT", -16, 14)
  SetLabel(rep, function()
    return T(L().REPORT_LABEL or "Report a problem")
  end)
  rep:SetScript("OnClick", Mod.ShowReport)
  f.reportButton = rep

  local lang = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
  lang:SetSize(220, 22)
  lang:SetPoint("TOPLEFT", 16, -326)
  local function langText()
    lang:SetText(string.format(T("Language: %s"), Plateband.Lang.ModeLabel(Plateband.Lang.Mode())))
  end
  langText()
  labels[#labels + 1] = langText
  lang:SetScript("OnClick", Mod.CycleLanguage)
  f.languageButton = lang

  f:SetScript("OnHide", resetStep.Disarm)
  frame = f
  f:Hide()
  return f
end

--- Re-apply every cached text in the current language (language switch).
function Mod.Relabel()
  for i = 1, #labels do
    pcall(labels[i])
  end
  Mod.Refresh()
end

--- Language button: Auto -> English -> Czech -> Auto.
function Mod.CycleLanguage()
  local Lang = Plateband.Lang
  Lang.Cycle()
  Mod.Relabel()
end

function Mod.Refresh()
  for i = 1, #widgets do
    pcall(widgets[i])
  end
  if frame and frame.reloadNote then
    frame.reloadNote:SetShown(NeedsReload())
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
  Mod.Refresh()
  frame:Show()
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

-- ---------------------------------------------------------------------------------------------------------
-- Minimap button (parent UIParent, anchored to the Minimap; left click toggles the window, drag moves it)
-- ---------------------------------------------------------------------------------------------------------

local atan2 = math.atan2 or function(y, x)
  return math.atan(y, x)
end

local function Cfg()
  local p = Profile()
  if type(p.minimap) ~= "table" then
    p.minimap = { show = true, angle = 230 }
  end
  return p.minimap
end

local function Place()
  if not button or not Minimap then
    return
  end
  local angle = tonumber(Cfg().angle) or 230
  local radius = ((Minimap:GetWidth() or 140) / 2) + 4
  local rad = math.rad(angle)
  button:ClearAllPoints()
  button:SetPoint("CENTER", Minimap, "CENTER", math.cos(rad) * radius, math.sin(rad) * radius)
end

local function UpdateAngleFromCursor()
  if not Minimap or not Minimap.GetCenter then
    return
  end
  local mx, my = Minimap:GetCenter()
  local cx, cy = GetCursorPosition()
  local scale = Minimap:GetEffectiveScale()
  if not mx or not cx or not scale or scale == 0 then
    return
  end
  cx, cy = cx / scale, cy / scale
  Cfg().angle = math.deg(atan2(cy - my, cx - mx)) % 360
  Place()
end

function Mod.ApplyMinimap()
  if not button then
    return
  end
  if Cfg().show == false then
    button:Hide()
  else
    Place()
    button:Show()
  end
end

function Mod.CreateMinimap()
  if button or not Minimap then
    return button
  end
  button = CreateFrame("Button", "PlatebandMinimapButton", UIParent)
  button:SetSize(32, 32)
  button:SetFrameStrata("HIGH")
  button:SetFrameLevel(8)
  button:RegisterForClicks("LeftButtonUp")
  button:RegisterForDrag("LeftButton")

  local bg = button:CreateTexture(nil, "BACKGROUND")
  bg:SetSize(20, 20)
  bg:SetTexture(136467)
  bg:SetPoint("CENTER", 0, 1)
  local icon = button:CreateTexture(nil, "ARTWORK")
  icon:SetSize(18, 18)
  icon:SetTexture("Interface\\Icons\\Spell_Shadow_ShadowWordPain")
  icon:SetPoint("CENTER", 0, 1)
  local border = button:CreateTexture(nil, "OVERLAY")
  border:SetSize(54, 54)
  border:SetTexture(136430)
  border:SetPoint("TOPLEFT")
  button:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")

  button:SetScript("OnClick", function()
    Mod.Toggle()
  end)
  button:SetScript("OnDragStart", function(self)
    dragging = true
    if GameTooltip then
      GameTooltip:Hide()
    end
    self:SetScript("OnUpdate", UpdateAngleFromCursor) -- only while dragging
  end)
  button:SetScript("OnDragStop", function(self)
    dragging = false
    self:SetScript("OnUpdate", nil)
  end)
  button:SetScript("OnEnter", function(self)
    if dragging or not GameTooltip then
      return
    end
    GameTooltip:SetOwner(self, "ANCHOR_LEFT")
    GameTooltip:SetText("Plateband", 1, 1, 1)
    GameTooltip:AddLine(T("Left-click: settings window"), 0.8, 0.8, 0.8)
    GameTooltip:AddLine(T("Drag: move"), 0.8, 0.8, 0.8)
    GameTooltip:Show()
  end)
  button:SetScript("OnLeave", function()
    if GameTooltip then
      GameTooltip:Hide()
    end
  end)

  Mod.ApplyMinimap()
  return button
end

function Mod.SetMinimapShown(on)
  Cfg().show = on and true or false
  if on and not button then
    Mod.CreateMinimap()
  end
  Mod.ApplyMinimap()
end

function Mod.MinimapShown()
  return Cfg().show ~= false
end
