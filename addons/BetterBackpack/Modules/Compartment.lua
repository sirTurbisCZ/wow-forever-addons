--[[
  BetterBackpack.Compartment (#77) — the addon compartment entry (the list behind the minimap's addon button) and a stub
  category in Options > AddOns holding one "Open settings" button. Both only toggle BetterBackpack's own settings panel.
  Settings.OpenToCategory is never called: it taints the Options panel. The .toc names the three global functions below;
  the category is registered at PLAYER_LOGIN, only when the Settings API exists, inside pcall.
]]

BetterBackpack = BetterBackpack or {}
BetterBackpack.Modules = BetterBackpack.Modules or {}

local Mod = {}
BetterBackpack.Modules.Compartment = Mod

local T = BetterBackpack.Lang.T
local registered = false
local openButton

local function Fail(context, err)
  if BetterBackpack.RecordError then
    pcall(BetterBackpack.RecordError, "compartment:" .. context, err)
  end
end

--- Toggle the settings panel (a click on the compartment entry, or on the button in Options > AddOns).
function Mod.Open()
  local S = BetterBackpack.Modules.Settings
  if S and S.Toggle then
    local ok, err = pcall(S.Toggle)
    if not ok then
      Fail("open", err)
    end
  end
end

--- Tooltip of the compartment entry (the owner frame is the last table among the arguments).
function Mod.Enter(...)
  local owner
  for i = 1, select("#", ...) do
    local v = select(i, ...)
    if type(v) == "table" then
      owner = v
    end
  end
  if not (owner and GameTooltip and GameTooltip.SetOwner) then
    return
  end
  local ok, err = pcall(function()
    GameTooltip:SetOwner(owner, "ANCHOR_LEFT")
    GameTooltip:SetText("BetterBackpack", 1, 1, 1)
    GameTooltip:AddLine(T("Settings"), 0.8, 0.8, 0.8)
    GameTooltip:Show()
  end)
  if not ok then
    Fail("enter", err)
  end
end

function Mod.Leave()
  if GameTooltip and GameTooltip.Hide then
    pcall(GameTooltip.Hide, GameTooltip)
  end
end

--- Register the stub category; false when the Settings API is missing or the registration failed.
function Mod.Register()
  if registered then
    return true
  end
  local S = rawget(_G, "Settings")
  if type(S) ~= "table" or type(S.RegisterCanvasLayoutCategory) ~= "function" or type(S.RegisterAddOnCategory) ~= "function" then
    return false
  end
  local ok, err = pcall(function()
    local panel = CreateFrame("Frame")
    panel.name = "BetterBackpack"
    local btn = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
    btn:SetSize(160, 24)
    btn:SetPoint("TOPLEFT", panel, "TOPLEFT", 16, -16)
    btn:SetText(T("Open settings"))
    btn:SetScript("OnClick", Mod.Open)
    openButton = btn
    local category = S.RegisterCanvasLayoutCategory(panel, "BetterBackpack")
    S.RegisterAddOnCategory(category)
  end)
  if not ok then
    Fail("register", err)
    return false
  end
  registered = true
  return true
end

BetterBackpack.Lang.OnChange(function()
  if openButton then
    openButton:SetText(T("Open settings"))
  end
end)

local boot = CreateFrame("Frame")
boot:RegisterEvent("PLAYER_LOGIN")
boot:SetScript("OnEvent", function(self)
  self:UnregisterAllEvents()
  pcall(Mod.Register)
end)

-- Called by the client through the .toc fields AddonCompartmentFunc / ...OnEnter / ...OnLeave; never throw into the game.
_G.BetterBackpack_OnCompartmentClick = function()
  Mod.Open()
end
_G.BetterBackpack_OnCompartmentEnter = function(...)
  Mod.Enter(...)
end
_G.BetterBackpack_OnCompartmentLeave = function()
  Mod.Leave()
end
