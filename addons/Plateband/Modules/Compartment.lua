--[[
  Plateband.Compartment — the AddOns compartment entry (the minimap "AddOns" menu) and a small settings stub in
  Options > AddOns (issue #77). The .toc names the global functions Plateband_OnCompartmentClick / OnEnter / OnLeave:
  a click opens the settings window. The stub is a canvas category with one button, "Open settings", that opens the
  same window. It is registered only when the Settings API has RegisterCanvasLayoutCategory and RegisterAddOnCategory,
  inside a pcall. Settings.OpenToCategory is never called (it taints the Settings panel).
]]

-- luacheck: globals Plateband_OnCompartmentClick Plateband_OnCompartmentEnter Plateband_OnCompartmentLeave

Plateband = Plateband or {}
Plateband.Modules = Plateband.Modules or {}

local ns = Plateband
local Mod = {}
ns.Modules.Compartment = Mod

local function T(text)
  return ns.Lang and ns.Lang.T and ns.Lang.T(text) or text
end

--- Open (or close) Plateband's own settings window, the same as /pb. Without the settings module it does nothing.
function Mod.OpenSettings()
  local S = ns.Modules.Settings
  if S and S.Toggle then
    S.Toggle()
    return true
  end
  return false
end

function Mod.Click()
  Mod.OpenSettings()
end

function Mod.Enter(_, anchor)
  if not GameTooltip or not anchor then
    return
  end
  GameTooltip:SetOwner(anchor, "ANCHOR_LEFT")
  GameTooltip:AddLine("Plateband " .. tostring(ns.Config and ns.Config.VERSION or ""), 1, 1, 1)
  GameTooltip:AddLine(T("Left-click: settings window"), 0.8, 0.8, 0.8)
  GameTooltip:Show()
end

function Mod.Leave()
  if GameTooltip then
    GameTooltip:Hide()
  end
end

-- the globals the .toc names (guarded: an error here must never reach the client's menu code)
function Plateband_OnCompartmentClick(addonName, buttonName)
  pcall(Mod.Click, addonName, buttonName)
end

function Plateband_OnCompartmentEnter(addonName, menuButtonFrame)
  pcall(Mod.Enter, addonName, menuButtonFrame)
end

function Plateband_OnCompartmentLeave()
  pcall(Mod.Leave)
end

-- Options > AddOns stub -------------------------------------------------------------------------------------

local panel, texts

local function Retext()
  if texts then
    texts.title:SetText("Plateband")
    texts.note:SetText(T("Plateband has its own settings window."))
    texts.button:SetText(T("Open settings"))
  end
end

local function BuildPanel()
  panel = CreateFrame("Frame")
  panel.name = "Plateband"
  local title = panel:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
  title:SetPoint("TOPLEFT", 16, -16)
  local note = panel:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
  note:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -10)
  note:SetJustifyH("LEFT")
  local button = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
  button:SetSize(160, 24)
  button:SetPoint("TOPLEFT", note, "BOTTOMLEFT", 0, -14)
  button:SetScript("OnClick", function()
    local ok, err = pcall(Mod.OpenSettings)
    if not ok and ns.RecordError then
      ns.RecordError("compartment.open", err)
    end
  end)
  texts = { title = title, note = note, button = button }
  Retext()
  panel:SetScript("OnShow", Retext)
  return panel
end

--- Register the stub category; true when it was registered. Safe without the Settings API.
function Mod.RegisterCategory()
  if Mod.category then
    return true
  end
  local S = rawget(_G, "Settings")
  if type(S) ~= "table" or type(S.RegisterCanvasLayoutCategory) ~= "function" or type(S.RegisterAddOnCategory) ~= "function" then
    return false
  end
  local ok, err = pcall(function()
    local cat = S.RegisterCanvasLayoutCategory(BuildPanel(), "Plateband")
    S.RegisterAddOnCategory(cat)
    Mod.category = cat
  end)
  if not ok and ns.RecordError then
    ns.RecordError("compartment.category", err)
  end
  return ok and true or false
end
