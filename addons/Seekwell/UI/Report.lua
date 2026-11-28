--[[
  Seekwell.Report — "Report a problem": a small frame with ONE selectable edit box holding the text to paste into a
  GitHub issue: where to report, the addon versions, the client build and locale, the data source states and the settings
  as key=value lines. No wishlist, no learned data, no character or account names. Esc closes the frame.
]]

Seekwell = Seekwell or {}
local R = {}
Seekwell.Report = R

R.URL = "https://github.com/sirTurbisCZ/wow-forever-addons/issues"
R.ADDONS = { "BetterBackpack", "Plateband", "Wayfarer", "Seekwell", "ForeverErrorLog" }
local SKIP = { pos = true, panel = true } -- window / panel positions: noise, not settings

local function G(n)
  return rawget(_G, n)
end

local function Meta(name, field)
  local api = G("C_AddOns")
  local f = (api and api.GetAddOnMetadata) or G("GetAddOnMetadata")
  if not f then
    return nil
  end
  local ok, v = pcall(f, name, field)
  if ok and type(v) == "string" and v ~= "" then
    return v
  end
  return nil
end

--- "Name version" lines of the monorepo addons ("not installed" / "installed" when no version is known).
function R.AddonLines()
  local out = {}
  for _, name in ipairs(R.ADDONS) do
    local v = name == "Seekwell" and Seekwell.Config and Seekwell.Config.VERSION or Meta(name, "Version")
    if not v then
      local inst = Seekwell.DataSources and Seekwell.DataSources.Installed and Seekwell.DataSources.Installed(name)
      v = inst and "installed (no version)" or "not installed"
    end
    out[#out + 1] = name .. " " .. tostring(v)
  end
  return out
end

local function Plain(v)
  local t = type(v)
  if t == "boolean" or t == "number" then
    return tostring(v)
  end
  if t == "string" and #v <= 32 and v:match("^[%w_%-%.]*$") then
    return v
  end
  return nil
end

local function Flatten(prefix, tpl, cur, out)
  local keys = {}
  for k in pairs(tpl) do
    if type(k) == "string" and not SKIP[k] then
      keys[#keys + 1] = k
    end
  end
  table.sort(keys)
  for _, k in ipairs(keys) do
    local d, v = tpl[k], cur and cur[k]
    if type(d) == "table" then
      Flatten(prefix .. k .. ".", d, type(v) == "table" and v or nil, out)
    else
      local s = Plain(v)
      out[#out + 1] = prefix .. k .. "=" .. (s or (v == nil and "default" or "?"))
    end
  end
end

--- "key=value" lines of the settings. Only keys of the defaults are listed (so nothing else ever leaks in).
function R.SettingsLines()
  local out = {}
  local C = Seekwell.Config
  local okC, cur = pcall(C.Get)
  local okD, tpl = pcall(C.SettingsDefaults)
  if okD and type(tpl) == "table" then
    Flatten("", tpl, okC and cur or nil, out)
  end
  return out
end

function R.Text()
  local lines = {}
  local function Add(s)
    lines[#lines + 1] = s
  end
  Add("Report issues: " .. R.URL)
  Add("Seekwell " .. tostring(Seekwell.Config and Seekwell.Config.VERSION or "?"))
  local okB, ver, build, date, toc = pcall(G("GetBuildInfo") or function() end)
  if okB and ver then
    Add(string.format("Client: %s (build %s, %s, interface %s)", tostring(ver), tostring(build), tostring(date), tostring(toc)))
  else
    Add("Client: unknown")
  end
  local okL, loc = pcall(G("GetLocale") or function() end)
  Add("Locale: " .. tostring(okL and loc or "unknown"))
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
