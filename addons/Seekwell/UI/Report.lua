--[[
  Seekwell.Report — "Report a problem": a small frame with ONE selectable edit box holding the text to paste into a
  GitHub issue: where to report, the addon versions, the client build and locale, the data source states and the settings
  as key=value lines. No wishlist, no learned data, no character or account names. Esc closes the frame.
]]

Seekwell = Seekwell or {}
local R = {}
Seekwell.Report = R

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

local SKIP = { pos = true, panel = true } -- window / panel positions: noise, not settings

--- "Name version" lines of the monorepo addons ("not installed" when there is no version metadata).
function R.AddonLines()
  local out = ReportKit.AddonLines("Seekwell", Seekwell.Config and Seekwell.Config.VERSION)
  local DS = Seekwell.DataSources
  for i = 1, #out do
    local name = out[i]:match("^(%S+) not installed$")
    if name and DS and DS.Installed and DS.Installed(name) then
      out[i] = name .. " installed (no version)" -- there, but without Version metadata
    end
  end
  return out
end

--- "key=value" lines of the settings. Only keys of the defaults are listed (so nothing else ever leaks in).
function R.SettingsLines()
  local out = {}
  local C = Seekwell.Config
  local okC, cur = pcall(C.Get)
  local okD, tpl = pcall(C.SettingsDefaults)
  if okD and type(tpl) == "table" then
    ReportKit.Flatten(out, "", tpl, okC and cur or nil, { skip = SKIP })
  end
  return out
end

function R.Text()
  local lines = ReportKit.Header("Seekwell v" .. tostring(Seekwell.Config and Seekwell.Config.VERSION or "?"))
  local function Add(s)
    lines[#lines + 1] = s
  end
  Add("")
  Add("Addons:")
  for _, l in ipairs(R.AddonLines()) do
    Add("  " .. l)
  end
  Add("")
  Add("Data sources:")
  local okS, src = pcall(Seekwell.DataSources and Seekwell.DataSources.Lines or function() return {} end)
  for _, l in ipairs(okS and src or {}) do
    Add("  " .. l)
  end
  Add("")
  Add("Settings:")
  for _, l in ipairs(R.SettingsLines()) do
    Add("  " .. l)
  end
  return table.concat(lines, "\n")
end

local frame
local T = Seekwell.Lang.T

local function Build()
  local ok, f = pcall(CreateFrame, "Frame", "SeekwellReportFrame", UIParent, "BasicFrameTemplateWithInset")
  if not ok or not f then
    f = CreateFrame("Frame", "SeekwellReportFrame", UIParent, "BackdropTemplate")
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
  f:SetSize(520, 340)
  f:SetPoint("CENTER", UIParent, "CENTER", 0, 20)
  f:SetFrameStrata("FULLSCREEN_DIALOG")
  f:SetMovable(true)
  f:EnableMouse(true)
  f:SetClampedToScreen(true)
  f:RegisterForDrag("LeftButton")
  f:SetScript("OnDragStart", f.StartMoving)
  f:SetScript("OnDragStop", f.StopMovingOrSizing)
  if f.SetTitle then
    pcall(f.SetTitle, f, T("Seekwell - Report a problem"))
  elseif f.TitleText and f.TitleText.SetText then
    f.TitleText:SetText(T("Seekwell - Report a problem"))
  else
    local t = f:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    t:SetPoint("TOP", 0, -14)
    t:SetText(T("Seekwell - Report a problem"))
    f.titleFS = t
  end
  local hint = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  hint:SetPoint("TOPLEFT", 16, -32)
  hint:SetWidth(480)
  hint:SetJustifyH("LEFT")
  hint:SetText(T("Press Ctrl+C to copy this text, then paste it into your GitHub issue. Esc closes."))
  f.hint = hint

  local okS, scroll = pcall(CreateFrame, "ScrollFrame", nil, f, "UIPanelScrollFrameTemplate")
  if not okS or not scroll then
    scroll = CreateFrame("ScrollFrame", nil, f)
  end
  scroll:SetPoint("TOPLEFT", 16, -56)
  scroll:SetPoint("BOTTOMRIGHT", -36, 16)
  local eb = CreateFrame("EditBox", nil, scroll)
  eb:SetMultiLine(true)
  eb:SetAutoFocus(false)
  eb:SetFontObject(ChatFontNormal or GameFontHighlight)
  eb:SetWidth(460)
  eb:SetHeight(280)
  eb:SetTextInsets(4, 4, 4, 4)
  eb:SetMaxLetters(0)
  scroll:SetScrollChild(eb)
  eb:SetScript("OnEditFocusGained", function(self)
    self:HighlightText()
  end)
  eb:SetScript("OnEscapePressed", function(self)
    self:ClearFocus()
    f:Hide()
  end)
  eb:SetScript("OnTextChanged", function(self, user)
    if user and f.text and self:GetText() ~= f.text then
      self:SetText(f.text) -- selectable, not editable
      self:HighlightText()
    end
  end)
  f.edit = eb
  if UISpecialFrames then
    table.insert(UISpecialFrames, "SeekwellReportFrame")
  end
  f:Hide()
  return f
end

--- Open the frame with a fresh text; the whole text is selected, ready for Ctrl+C.
function R.Show()
  if not frame then
    frame = Build()
  end
  local title = T("Seekwell - Report a problem")
  if frame.SetTitle then
    pcall(frame.SetTitle, frame, title)
  elseif frame.TitleText and frame.TitleText.SetText then
    frame.TitleText:SetText(title)
  elseif frame.titleFS then
    frame.titleFS:SetText(title)
  end
  frame.hint:SetText(T("Press Ctrl+C to copy this text, then paste it into your GitHub issue. Esc closes."))
  local text = R.Text()
  frame.text = text
  frame.edit:SetText(text)
  local n = 1
  for _ in text:gmatch("\n") do
    n = n + 1
  end
  frame.edit:SetHeight(math.max(280, n * 14 + 16))
  frame:Show()
  frame.edit:SetFocus()
  frame.edit:HighlightText()
  return frame
end

function R.Frame()
  return frame
end
