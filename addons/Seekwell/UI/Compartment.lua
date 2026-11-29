--[[
  Seekwell.Compartment — the AddOns compartment entry (the minimap "AddOns" menu) and a small settings stub in Options > AddOns
  (issue #77). The .toc names the global functions Seekwell_OnCompartmentClick / OnEnter / OnLeave: left-click opens the
  browser, right-click the settings (as the minimap button). The stub is a canvas category with one button, "Open settings", that
  opens Seekwell's own settings window. It is registered only when the Settings API has RegisterCanvasLayoutCategory and
  RegisterAddOnCategory, inside a pcall. Settings.OpenToCategory is never called (it taints the Settings panel).
]]

-- luacheck: globals Seekwell_OnCompartmentClick Seekwell_OnCompartmentEnter Seekwell_OnCompartmentLeave

Seekwell = Seekwell or {}
local C = {}
Seekwell.Compartment = C

local T = Seekwell.Lang.T

--- Open Seekwell's settings window (the same as /sw settings).
function C.OpenSettings()
  local Win = Seekwell.Window
  if Win and Win.ShowSettings then
    Win.ShowSettings()
  end
end

--- Click on the compartment entry: left = browser (toggles), right = settings.
function C.Click(_, button)
  local Win = Seekwell.Window
  if not Win then
    return
  end
  if button == "RightButton" then
    C.OpenSettings()
  elseif Win.Toggle then
    Win.Toggle()
  end
end

function C.Enter(_, anchor)
  local tt = rawget(_G, "GameTooltip")
  if not tt or not anchor then
    return
  end
  local L = Seekwell.L or {}
  tt:SetOwner(anchor, "ANCHOR_LEFT")
  tt:AddLine("Seekwell " .. tostring(Seekwell.Config.VERSION), 1, 1, 1)
  tt:AddLine(T(L.TIP_LEFT or "Left-click: browser"), 0.8, 0.8, 0.8)
  tt:AddLine(T(L.TIP_RIGHT or "Right-click: settings"), 0.8, 0.8, 0.8)
  tt:Show()
end

function C.Leave()
  local tt = rawget(_G, "GameTooltip")
  if tt then
    tt:Hide()
  end
end

-- the globals the .toc names (guarded: an error here must never reach the client's menu code)
function Seekwell_OnCompartmentClick(addonName, buttonName)
  pcall(C.Click, addonName, buttonName)
end

function Seekwell_OnCompartmentEnter(addonName, menuButtonFrame)
  pcall(C.Enter, addonName, menuButtonFrame)
end

function Seekwell_OnCompartmentLeave()
  pcall(C.Leave)
end

-- Options > AddOns stub -------------------------------------------------------------------------------

local panel, texts

local function Retext()
  if texts then
    texts.title:SetText("Seekwell")
    texts.note:SetText(T("Seekwell has its own settings window."))
    texts.button:SetText(T("Open settings"))
  end
end

local function BuildPanel()
  panel = CreateFrame("Frame")
  panel.name = "Seekwell"
  local title = panel:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
  title:SetPoint("TOPLEFT", 16, -16)
  local note = panel:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
  note:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -10)
  note:SetJustifyH("LEFT")
  local button = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
  button:SetSize(160, 24)
  button:SetPoint("TOPLEFT", note, "BOTTOMLEFT", 0, -14)
  button:SetScript("OnClick", Seekwell.Safe("compartment.open", C.OpenSettings))
  texts = { title = title, note = note, button = button }
  Retext()
  panel:SetScript("OnShow", Retext)
  return panel
end

--- Register the stub category; true when it was registered. Safe without the Settings API.
function C.RegisterCategory()
  if C.category then
    return true
  end
  local S = rawget(_G, "Settings")
  if type(S) ~= "table" or type(S.RegisterCanvasLayoutCategory) ~= "function" or type(S.RegisterAddOnCategory) ~= "function" then
    return false
  end
  local ok, err = pcall(function()
    local cat = S.RegisterCanvasLayoutCategory(BuildPanel(), "Seekwell")
    S.RegisterAddOnCategory(cat)
    C.category = cat
  end)
  if not ok and Seekwell.RecordError then
    Seekwell.RecordError("compartment.category", err)
  end
  return ok and true or false
end

Seekwell.Lang.OnChange(Retext)
Seekwell.RegisterStart("compartment", C.RegisterCategory)
