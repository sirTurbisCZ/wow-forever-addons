--[[
  Forever Error Log — addon compartment entry and a stub category in Options > AddOns (#77).
  Both only toggle ForeverErrorLog's own error window (Window.Toggle). Settings.OpenToCategory is never called:
  it taints the Options panel. The .toc names the three global functions below; the category is registered at
  PLAYER_LOGIN, only when the Settings API exists, inside pcall. Nothing here touches the error capture path.
]]

ForeverErrorLog = ForeverErrorLog or {}
local FE = ForeverErrorLog
local T = FE.Lang.T -- UI text only

local Mod = {}
FE.Compartment = Mod

local registered = false

local function Fail(context, err)
  if FE.Record then
    pcall(FE.Record, "ForeverErrorLog:compartment:" .. tostring(context) .. " " .. tostring(err), "")
  end
end

--- Toggle the error window.
function Mod.Open()
  local W = FE.Window
  if W and W.Toggle then
    local ok, err = pcall(W.Toggle)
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
    GameTooltip:SetText("Forever Error Log", 1, 1, 1)
    GameTooltip:AddLine(T("Left-click: error window"), 0.8, 0.8, 0.8)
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
    panel.name = "Forever Error Log"
    local btn = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
    btn:SetSize(160, 24)
    btn:SetPoint("TOPLEFT", panel, "TOPLEFT", 16, -16)
    btn:SetText(T("Open settings"))
    btn:SetScript("OnClick", Mod.Open)
    panel:SetScript("OnShow", function()
      btn:SetText(T("Open settings")) -- the language may have changed since the panel was built
    end)
    local category = S.RegisterCanvasLayoutCategory(panel, "Forever Error Log")
    S.RegisterAddOnCategory(category)
  end)
  if not ok then
    Fail("register", err)
    return false
  end
  registered = true
  return true
end

local boot = CreateFrame("Frame")
boot:RegisterEvent("PLAYER_LOGIN")
boot:SetScript("OnEvent", function(self)
  self:UnregisterAllEvents()
  pcall(Mod.Register)
end)

-- Called by the client through the .toc fields AddonCompartmentFunc / ...OnEnter / ...OnLeave; never throw into the game.
_G.ForeverErrorLog_OnCompartmentClick = function()
  Mod.Open()
end
_G.ForeverErrorLog_OnCompartmentEnter = function(...)
  Mod.Enter(...)
end
_G.ForeverErrorLog_OnCompartmentLeave = function()
  Mod.Leave()
end
