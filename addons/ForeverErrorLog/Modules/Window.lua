--[[
  Forever Error Log — copyable error window + minimap button (0.4.0).
  Built lazily on first open. Plain frames, no libraries, no OnUpdate except while dragging the button.
  The minimap button blinks (glow texture + AnimationGroup, about 2 s) when a new error arrives while the window is closed.
]]

ForeverErrorLog = ForeverErrorLog or {}
local FE = ForeverErrorLog
local Config = FE.Config
local Lang = FE.Lang
local T = Lang.T -- UI text only; the error capture path (Core) never calls it

local W = {}
FE.Window = W

local PAGE_SIZE = 20
local MAX_TEXT = 60000

local CLEAR_CONFIRM_SECS = 3

local frame, edit, scroll, pageLabel, titleLabel, clearBtn, filterBtn
local view, page = "session", 1
local filter -- addon name the list is limited to; nil = all addons
local spans = {} -- character ranges of the entries on the current page: { from, to, e, i }
local minimapBtn, glow, glowAnim
local issueFrame, issueEdit, issueHint
local bSession, bPrev, bClose, footer, langBtn

local function DB()
  return Config.EnsureDB()
end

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

local function Header()
  local lines = ReportKit.Header("Forever Error Log v" .. tostring(Config.VERSION or "?") .. " - error report")
  lines[#lines + 1] = "Addons: " .. table.concat(ReportKit.AddonLines("ForeverErrorLog", Config.VERSION), ", ")
  return table.concat(lines, "\n")
end

local HINT_EN = "Press Ctrl+C to copy, then paste it into a new issue. Esc closes. Check for character, guild and realm names before posting publicly."
local PRIVACY_EN = "Check for character, guild and realm names before posting publicly"

--- Blizzard combat restriction (secret values, taint, blocked actions): returns the addon name, or nil for other errors.
function W.RestrictionAddon(e)
  if type(e) ~= "table" then
    return nil
  end
  local m = tostring(e.msg or ""):lower()
  local hit = m:find("secret value", 1, true) or m:find("tainted", 1, true) or m:find("addon_action_blocked", 1, true)
    or m:find("addon_action_forbidden", 1, true) or m:find("^%[blocked%]") or m:find("^%[forbidden%]")
    or (m:find("secret", 1, true) and (m:find("restrict", 1, true) or m:find("secure", 1, true)))
  if hit then
    return tostring(e.addon or "?")
  end
end

--- One plain note line for a restriction error; `loc` localises it (window), otherwise English (issue text).
function W.RestrictionNote(e, loc)
  local who = W.RestrictionAddon(e)
  if not who then
    return nil
  end
  local f = loc and T("Blizzard combat restriction in %s; report it to that addon's author")
    or "Blizzard combat restriction in %s; report it to that addon's author"
  return string.format(f, who)
end

--- Returns the list shown for the current view and a label.
local function CurrentList()
  local db = DB()
  if view == "previous" then
    local arch = db.errorArchive and db.errorArchive.sessions or {}
    local s = arch[#arch]
    local label = (s and s.at) and string.format(T("previous session (saved %s)"), tostring(s.at)) or T("previous session")
    return (s and s.errors) or {}, label
  end
  return db.errors or {}, T("this session")
end

--- Distinct addon names of a list, sorted.
local function AddonNames(list)
  local seen, names = {}, {}
  for i = 1, #list do
    local a = tostring(list[i].addon or "?")
    if not seen[a] then
      seen[a] = true
      names[#names + 1] = a
    end
  end
  table.sort(names)
  return names
end

--- The entries of the current view that pass the addon filter, each with its number in the stored list.
local function Filtered(list)
  local items = {}
  for i = 1, #list do
    local e = list[i]
    if not filter or tostring(e.addon or "?") == filter then
      items[#items + 1] = { e = e, i = i }
    end
  end
  return items
end

--- Number of characters (UTF-8 aware) of a string.
local function CharLen(str)
  local _, cont = str:gsub("[\128-\191]", "")
  return #str - cont
end

--- Escape '|' for display, then cut to `max` bytes on a UTF-8 character boundary without splitting a '||' pair.
local function FitText(text, max)
  text = text:gsub("|", "||")
  if #text <= max then
    return text, false
  end
  local cut = max
  -- never end before a continuation byte (0x80-0xBF): that would cut a multi-byte character
  while cut > 0 do
    local b = text:byte(cut + 1)
    if b and b >= 0x80 and b < 0xC0 then
      cut = cut - 1
    else
      break
    end
  end
  local head = text:sub(1, cut)
  local bars = #head:match("|*$")
  if bars % 2 == 1 then
    head = head:sub(1, -2)
  end
  return head, true
end
W.FitText = FitText

local function PageCount(n)
  return math.max(1, math.ceil(n / PAGE_SIZE))
end

--- Builds the report text for the current view/page (newest entries first), limited to the filtered addon.
function W.BuildText()
  local list, label = CurrentList()
  if filter then
    local found = false
    for i = 1, #list do
      if tostring(list[i].addon or "?") == filter then
        found = true
        break
      end
    end
    if not found then
      filter = nil -- that addon has no entries in this view
    end
  end
  local items = Filtered(list)
  local n = #items
  local pages = PageCount(n)
  if page > pages then
    page = pages
  end
  if page < 1 then
    page = 1
  end
  local view_line
  if filter then
    view_line = string.format(T("View: %s - addon %s - %d error(s) - page %d/%d"), label, filter, n, page, pages)
  else
    view_line = string.format(T("View: %s - %d error(s) - page %d/%d"), label, n, page, pages)
  end
  local out = {
    Header(),
    view_line,
    "",
  }
  local pos = 0
  local function Advance(str)
    pos = pos + CharLen((str:gsub("|", "||"))) + 1 -- shown text doubles '|'; +1 for the newline
  end
  for i = 1, #out do
    Advance(out[i])
  end
  spans = {}
  if n == 0 then
    out[#out + 1] = T("No errors stored.")
  end
  local first = n - (page - 1) * PAGE_SIZE
  local last = math.max(1, first - PAGE_SIZE + 1)
  local fmt = FE.FormatEntry
  for k = first, last, -1 do
    local it = items[k]
    if it then
      local e = it.e
      local from = pos
      local parts = { fmt and fmt(e, it.i) or tostring(e.msg) }
      local note = W.RestrictionNote(e, true)
      if note then
        parts[#parts + 1] = note
      end
      if e.stack and e.stack ~= "" then
        parts[#parts + 1] = e.stack
      end
      parts[#parts + 1] = ""
      for j = 1, #parts do
        out[#out + 1] = parts[j]
        Advance(parts[j])
      end
      spans[#spans + 1] = { from = from, to = pos, e = e, i = it.i }
    end
  end
  local text, cut = FitText(table.concat(out, "\n"), MAX_TEXT)
  if cut then
    text = text .. "\n" .. T("... (page truncated, use Next)")
  end
  return text, page, pages
end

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

local clearStep = TwoStep(CLEAR_CONFIRM_SECS, function()
  if clearBtn then
    clearBtn:SetText(T("Really clear?"))
  end
end, function()
  if clearBtn then
    clearBtn:SetText(T("Clear"))
  end
end)

function W.Refresh()
  if not frame then
    return
  end
  clearStep.Disarm()
  local text, p, pages = W.BuildText()
  edit.fullText = text
  edit:SetText(text)
  if edit.SetCursorPosition then
    edit:SetCursorPosition(0)
  end
  if scroll.SetVerticalScroll then
    scroll:SetVerticalScroll(0)
  end
  pageLabel:SetText(string.format("%d / %d", p, pages))
  if filterBtn then
    filterBtn:SetText(string.format(T("Filter: %s"), filter and filter:sub(1, 18) or T("All addons")))
  end
  titleLabel:SetText("Forever Error Log - " .. (view == "previous" and T("Previous") or T("This session")))
end

--- Next entry of "All addons" + the addon names found in the current view.
function W.CycleFilter()
  local list = CurrentList()
  local names = AddonNames(list)
  local nextName
  if not filter then
    nextName = names[1]
  else
    for i = 1, #names do
      if names[i] == filter then
        nextName = names[i + 1]
        break
      end
    end
  end
  filter = nextName
  page = 1
  W.Refresh()
end

function W.GetFilter()
  return filter
end

--- The entry under the cursor of the list box (click into an error first), else the first entry of the page.
function W.SelectedEntry()
  local c = 0
  if edit and edit.GetCursorPosition then
    c = tonumber(edit:GetCursorPosition()) or 0
  end
  if c > 0 then
    for i = 1, #spans do
      if c >= spans[i].from and c < spans[i].to then
        return spans[i].e, spans[i].i
      end
    end
  end
  if spans[1] then
    return spans[1].e, spans[1].i
  end
end

--- Cut a string to `max` bytes without splitting a UTF-8 character.
local function CutBytes(str, max)
  if #str <= max then
    return str
  end
  local cut = max
  while cut > 0 do
    local b = str:byte(cut + 1)
    if b and b >= 0x80 and b < 0xC0 then
      cut = cut - 1
    else
      break
    end
  end
  return str:sub(1, cut)
end

--- "Title: <addon>: <first line, 80 chars>", the report header (it starts with the issues link) and the selected error.
function W.IssueText(e, i)
  if not e then
    e, i = W.SelectedEntry()
  end
  local out = {}
  if e then
    local first = tostring(e.msg or "?"):match("[^\r\n]+") or "?"
    first = CutBytes(first:match("^%s*(.-)%s*$"), 80)
    out[#out + 1] = "Title: " .. tostring(e.addon or "?") .. ": " .. first
  else
    out[#out + 1] = "Title: (no error selected)"
  end
  out[#out + 1] = ""
  out[#out + 1] = Header()
  out[#out + 1] = PRIVACY_EN
  out[#out + 1] = ""
  if e then
    local fmt = FE.FormatEntry
    out[#out + 1] = fmt and fmt(e, i or 1) or tostring(e.msg)
    local note = W.RestrictionNote(e)
    if note then
      out[#out + 1] = note
    end
    if e.stack and e.stack ~= "" then
      out[#out + 1] = e.stack
    end
  else
    out[#out + 1] = "No errors stored."
  end
  local text = FitText(table.concat(out, "\n"), MAX_TEXT)
  return text
end

local function BuildIssue()
  local f = CreateFrame("Frame", "ForeverErrorLogIssue", UIParent, "BackdropTemplate")
  f:SetSize(600, 320)
  f:SetPoint("CENTER", 0, 20)
  f:SetFrameStrata("FULLSCREEN_DIALOG")
  f:SetClampedToScreen(true)
  f:SetMovable(true)
  f:EnableMouse(true)
  f:RegisterForDrag("LeftButton")
  if f.SetBackdrop then
    f:SetBackdrop({
      bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background",
      edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border",
      tile = true, tileSize = 32, edgeSize = 32,
      insets = { left = 8, right = 8, top = 8, bottom = 8 },
    })
  end
  f:SetScript("OnDragStart", function(self)
    self:StartMoving()
  end)
  f:SetScript("OnDragStop", function(self)
    self:StopMovingOrSizing()
  end)
  local title = f:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  title:SetPoint("TOP", 0, -16)
  title:SetText("Copy for GitHub issue")
  local hint = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  hint:SetPoint("TOPLEFT", 22, -36)
  hint:SetText(T(HINT_EN))
  issueHint = hint
  local sc = CreateFrame("ScrollFrame", "ForeverErrorLogIssueScroll", f, "UIPanelScrollFrameTemplate")
  sc:SetPoint("TOPLEFT", 20, -56)
  sc:SetPoint("BOTTOMRIGHT", -40, 20)
  local box = CreateFrame("EditBox", nil, sc)
  box:SetMultiLine(true)
  box:SetAutoFocus(false)
  box:SetFontObject(ChatFontNormal or GameFontHighlightSmall)
  box:SetWidth(520)
  box:SetMaxLetters(MAX_TEXT + 100)
  box.fullText = ""
  box:SetScript("OnEditFocusGained", function(self)
    self:HighlightText()
  end)
  box:SetScript("OnTextChanged", function(self, userInput)
    if userInput and self:GetText() ~= (self.fullText or "") then
      self:SetText(self.fullText or "")
    end
  end)
  box:SetScript("OnEscapePressed", function()
    f:Hide()
  end)
  sc:SetScrollChild(box)
  if UISpecialFrames then
    table.insert(UISpecialFrames, "ForeverErrorLogIssue")
  end
  f:Hide()
  issueFrame, issueEdit = f, box
end

--- Open the small copy frame with the issue text of the selected error (see SelectedEntry).
function W.ShowIssue()
  local text = W.IssueText()
  if not issueFrame then
    BuildIssue()
  end
  issueEdit.fullText = text
  issueEdit:SetText(text)
  if issueEdit.SetCursorPosition then
    issueEdit:SetCursorPosition(0)
  end
  issueFrame:Show()
  issueEdit:SetFocus() -- focus gained selects everything
  return issueFrame
end

local function SavePosition()
  local point, _, relPoint, x, y = frame:GetPoint()
  local w = DB().window
  w.point, w.relPoint, w.x, w.y = point, relPoint, x, y
end

local function Button(parent, text, width, onClick)
  local b = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
  b:SetSize(width, 22)
  b:SetText(text)
  b:SetScript("OnClick", onClick)
  return b
end

--- Place the window from the saved position (centered when none is saved). No-op before it is built.
function W.ApplyPosition()
  if not frame then
    return
  end
  local w = DB().window
  frame:ClearAllPoints()
  if w.point then
    frame:SetPoint(w.point, UIParent, w.relPoint or w.point, w.x or 0, w.y or 0)
  else
    frame:SetPoint("CENTER")
  end
end

--- Static texts of the window for the active language (the list itself is set by Refresh).
local function ApplyTexts()
  bSession:SetText(T("This session"))
  bPrev:SetText(T("Previous"))
  bClose:SetText(T("Close"))
  local mode = Lang.Mode()
  langBtn:SetText(string.format(T("Language: %s"), mode == "en" and "English" or (mode == "cs" and "Čeština" or T("Auto"))))
  footer:SetText(string.format(T("Forever Error Log v%s - Report issues: %s"), tostring(Config.VERSION or "?"), ReportKit.URL))
  filterBtn:SetText(string.format(T("Filter: %s"), filter and filter:sub(1, 18) or T("All addons")))
  clearStep.Disarm()
end

--- The language setting changed: re-set the texts of the built widgets and refresh an open window.
function W.ApplyLanguage()
  if issueHint then
    issueHint:SetText(T(HINT_EN))
  end
  if not frame then
    return
  end
  ApplyTexts()
  if frame:IsShown() then
    W.Refresh()
  end
end

local function Build()
  frame = CreateFrame("Frame", "ForeverErrorLogWindow", UIParent, "BackdropTemplate")
  frame:SetSize(640, 480)
  frame:SetFrameStrata("DIALOG")
  frame:SetClampedToScreen(true)
  frame:SetMovable(true)
  frame:EnableMouse(true)
  frame:RegisterForDrag("LeftButton")
  if frame.SetBackdrop then
    frame:SetBackdrop({
      bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background",
      edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border",
      tile = true, tileSize = 32, edgeSize = 32,
      insets = { left = 8, right = 8, top = 8, bottom = 8 },
    })
  end
  W.ApplyPosition()
  frame:SetScript("OnDragStart", function(self)
    self:StartMoving()
  end)
  frame:SetScript("OnDragStop", function(self)
    self:StopMovingOrSizing()
    SavePosition()
  end)

  titleLabel = frame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  titleLabel:SetPoint("TOP", 0, -16)

  scroll = CreateFrame("ScrollFrame", "ForeverErrorLogScroll", frame, "UIPanelScrollFrameTemplate")
  scroll:SetPoint("TOPLEFT", 20, -40)
  scroll:SetPoint("BOTTOMRIGHT", -40, 96)

  edit = CreateFrame("EditBox", nil, scroll)
  edit:SetMultiLine(true)
  edit:SetAutoFocus(false)
  edit:SetFontObject(ChatFontNormal or GameFontHighlightSmall)
  edit:SetWidth(560)
  edit:SetMaxLetters(MAX_TEXT + 100)
  edit.fullText = ""
  -- Read-only feeling: selection and copy work, typing is undone.
  edit:SetScript("OnTextChanged", function(self, userInput)
    if userInput and self:GetText() ~= (self.fullText or "") then
      self:SetText(self.fullText or "")
    end
  end)
  edit:SetScript("OnEscapePressed", function(self)
    self:ClearFocus()
  end)
  scroll:SetScrollChild(edit)

  bSession = Button(frame, "", 90, function()
    view, page = "session", 1
    W.Refresh()
  end)
  bSession:SetPoint("BOTTOMLEFT", 20, 16)
  bPrev = Button(frame, "", 80, function()
    view, page = "previous", 1
    W.Refresh()
  end)
  bPrev:SetPoint("LEFT", bSession, "RIGHT", 4, 0)

  local bPgPrev = Button(frame, "<", 28, function()
    page = page - 1
    W.Refresh()
  end)
  bPgPrev:SetPoint("LEFT", bPrev, "RIGHT", 16, 0)
  pageLabel = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
  pageLabel:SetPoint("LEFT", bPgPrev, "RIGHT", 6, 0)
  pageLabel:SetWidth(50)
  local bPgNext = Button(frame, ">", 28, function()
    page = page + 1
    W.Refresh()
  end)
  bPgNext:SetPoint("LEFT", pageLabel, "RIGHT", 2, 0)

  bClose = Button(frame, "", 70, function()
    frame:Hide()
  end)
  bClose:SetPoint("BOTTOMRIGHT", -20, 16)
  clearBtn = Button(frame, "", 70, function()
    W.ClearClicked()
  end)
  clearBtn:SetPoint("RIGHT", bClose, "LEFT", -4, 0)

  filterBtn = Button(frame, "", 170, function()
    W.CycleFilter()
  end)
  filterBtn:SetPoint("BOTTOMLEFT", 20, 44)
  local bIssue = Button(frame, "Copy for GitHub issue", 160, function()
    W.ShowIssue()
  end)
  bIssue:SetPoint("LEFT", filterBtn, "RIGHT", 4, 0)
  frame.issueButton = bIssue

  langBtn = Button(frame, "", 150, function()
    Lang.Cycle()
    W.ApplyLanguage()
  end)
  langBtn:SetPoint("LEFT", bIssue, "RIGHT", 4, 0)

  footer = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  footer:SetPoint("BOTTOMLEFT", 22, 74)
  footer:SetTextColor(0.65, 0.65, 0.65)
  frame.footerText = footer
  ApplyTexts()

  if UISpecialFrames then
    table.insert(UISpecialFrames, "ForeverErrorLogWindow")
  end
  frame:SetScript("OnShow", function()
    W.StopBlink()
    W.Refresh()
  end)
  frame:Hide()
end

--- Button handler: this session clears at once (it is archived); previous needs a second click within 3 s.
function W.ClearClicked()
  if view ~= "previous" then
    return W.Clear()
  end
  if clearStep.Click() then
    return W.Clear()
  end
end

--- Clear the viewed list: this session -> archived then wiped; previous -> archive dropped.
function W.Clear()
  if view == "previous" then
    local arch = DB().errorArchive
    if arch and arch.sessions then
      wipe(arch.sessions)
    end
  else
    FE.ClearErrors()
  end
  page = 1
  W.Refresh()
end

function W.Open()
  if not frame then
    Build()
  end
  frame:Show()
end

function W.Toggle()
  if frame and frame:IsShown() then
    frame:Hide()
  else
    W.Open()
  end
end

function W.IsBuilt()
  return frame ~= nil
end

-- ---------------------------------------------------------------- minimap button

local function PlaceButton()
  if not minimapBtn or not Minimap then
    return
  end
  local a = math.rad(tonumber(DB().minimap.angle) or 245)
  local radius = ((Minimap:GetWidth() or 140) / 2) + 4 -- the Forever minimap is larger than the classic 140 px
  minimapBtn:ClearAllPoints()
  minimapBtn:SetPoint("CENTER", Minimap, "CENTER", math.cos(a) * radius, math.sin(a) * radius)
end

--- Glow pulse on the minimap button: three fade-in/fade-out pairs of 1/3 s (about 2 s), then the glow hides again.
local function BuildGlow()
  if glow or not minimapBtn then
    return
  end
  glow = minimapBtn:CreateTexture(nil, "OVERLAY")
  glow:SetTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")
  glow:SetBlendMode("ADD")
  glow:SetSize(44, 44)
  glow:SetPoint("CENTER", minimapBtn, "CENTER", 0, 0)
  glow:Hide()
  glowAnim = glow:CreateAnimationGroup()
  for i = 1, 6 do
    local a = glowAnim:CreateAnimation("Alpha")
    a:SetOrder(i)
    a:SetDuration(1 / 3)
    if i % 2 == 1 then
      a:SetFromAlpha(0)
      a:SetToAlpha(1)
    else
      a:SetFromAlpha(1)
      a:SetToAlpha(0)
    end
  end
  glowAnim:SetScript("OnFinished", function()
    glow:Hide()
  end)
end

function W.StopBlink()
  if glowAnim then
    glowAnim:Stop()
  end
  if glow then
    glow:Hide()
  end
end

function W.Blink()
  BuildGlow()
  if not glow or not minimapBtn or not minimapBtn:IsShown() then
    return
  end
  if glowAnim:IsPlaying() then
    return
  end
  glow:Show()
  glowAnim:Play()
end

--- Called by Core for every NEW error (not for repeats): blink when the window is closed and the setting is on.
function W.NotifyNewError()
  if DB().blink == false then
    return
  end
  if frame and frame:IsShown() then
    return
  end
  W.Blink()
end

local function ShowTooltip(self)
  GameTooltip:SetOwner(self, "ANCHOR_LEFT")
  GameTooltip:AddLine("ForeverErrorLog")
  local list = DB().errors or {}
  GameTooltip:AddLine(string.format(T("%d error(s) this session"), #list), 1, 1, 1)
  for i = #list, math.max(1, #list - 4), -1 do
    local e = list[i]
    local m = tostring(e.msg or "?"):gsub("%s+", " ")
    GameTooltip:AddLine(string.format("[%s] %s", tostring(e.addon or "?"), m:sub(1, 70)), 1, 0.4, 0.4)
  end
  GameTooltip:AddLine(T("Left-click: error window"), 0.7, 0.7, 0.7)
  GameTooltip:AddLine(T("Right-click: settings hint /felog help"), 0.7, 0.7, 0.7)
  GameTooltip:AddLine(T("Drag: move"), 0.7, 0.7, 0.7)
  GameTooltip:Show()
end

local function BuildButton()
  if minimapBtn or not Minimap then
    return
  end
  local b = CreateFrame("Button", "ForeverErrorLogMinimapButton", Minimap)
  minimapBtn = b
  b:SetSize(31, 31)
  b:SetFrameStrata("MEDIUM")
  b:SetFrameLevel(8)
  b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  b:RegisterForDrag("LeftButton")
  local icon = b:CreateTexture(nil, "BACKGROUND")
  icon:SetTexture("Interface\\Icons\\INV_Misc_Note_01")
  icon:SetSize(20, 20)
  icon:SetPoint("TOPLEFT", 7, -5)
  local border = b:CreateTexture(nil, "OVERLAY")
  border:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
  border:SetSize(53, 53)
  border:SetPoint("TOPLEFT")
  b:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")
  b:SetScript("OnClick", function(self, btn)
    if btn == "RightButton" then
      print((FE.L and FE.L.PREFIX or "[ForeverErrorLog]") .. " /felog help")
    else
      W.Toggle()
    end
  end)
  b:SetScript("OnEnter", function(self)
    ShowTooltip(self)
  end)
  b:SetScript("OnLeave", function()
    GameTooltip:Hide()
  end)
  b:SetScript("OnDragStart", function(self)
    GameTooltip:Hide()
    -- OnUpdate exists only while the button is being dragged.
    self:SetScript("OnUpdate", function()
      local mx, my = Minimap:GetCenter()
      local cx, cy = GetCursorPosition()
      local s = Minimap:GetEffectiveScale()
      DB().minimap.angle = math.deg(math.atan2(cy / s - my, cx / s - mx)) % 360
      PlaceButton()
    end)
  end)
  b:SetScript("OnDragStop", function(self)
    self:SetScript("OnUpdate", nil)
  end)
  PlaceButton()
  -- The minimap size can change after login (Forever minimap resize): keep the button on the ring.
  if Minimap.HookScript then
    pcall(Minimap.HookScript, Minimap, "OnSizeChanged", PlaceButton)
  end
end

function W.UpdateMinimap()
  if DB().minimapHide then
    if minimapBtn then
      minimapBtn:Hide()
    end
    return
  end
  BuildButton()
  if minimapBtn then
    minimapBtn:Show()
    PlaceButton()
  end
end

function W.ToggleMinimap()
  local db = DB()
  db.minimapHide = not db.minimapHide
  W.UpdateMinimap()
  print((FE.L and FE.L.PREFIX or "[ForeverErrorLog]") .. " " .. (db.minimapHide and T("minimap button hidden") or T("minimap button shown")))
end

local ev = CreateFrame("Frame")
ev:RegisterEvent("PLAYER_LOGIN")
ev:RegisterEvent("PLAYER_ENTERING_WORLD")
ev:SetScript("OnEvent", function(self, event)
  if event == "PLAYER_LOGIN" then
    self:UnregisterEvent("PLAYER_LOGIN")
    pcall(W.UpdateMinimap)
  else
    pcall(PlaceButton)
  end
end)
