--[[
  Auctionwell.Compartment (#77) — the addon compartment entry (the list behind the minimap's addon button) and a stub
  category in Options > AddOns holding one "Open settings" button. Both only open Auctionwell's own settings window.
  Settings.OpenToCategory is never called: it taints the Options panel.
  The .toc names the three global functions below; the category is registered at login when the Settings API exists.
]]

Auctionwell = Auctionwell or {}
Auctionwell.Modules = Auctionwell.Modules or {}

local Mod = {}
Auctionwell.Modules.Compartment = Mod

local L = Auctionwell.L or {}
local T = Auctionwell.Lang.T
local registered = false
local openButton

local function Fail(context, err)
  if Auctionwell.RecordError then
    Auctionwell.RecordError("compartment:" .. context, err)
  end
end

--- Toggle the settings window (a click on the compartment entry, or on the button in Options > AddOns).
function Mod.Open()
  local S = Auctionwell.Settings
  if S and S.Toggle then
    local ok, err = pcall(S.Toggle)
    if not ok then
      Fail("open", err)
    end
  end
end

--- The tooltip of the compartment entry (the owner frame is the last table among the arguments).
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
    GameTooltip:SetText(T(L.TIP_TITLE or "Auctionwell"), 1, 1, 1)
    GameTooltip:AddLine(T(L.TIP_LEFT or "Left-click: settings"), 0.8, 0.8, 0.8)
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

--- Register the stub category. False when the Settings API is missing or the registration failed (nothing is left half done
--- that matters: the compartment entry works without it).
function Mod.Register()
  if registered then
    return true
  end
  local S = rawget(_G, "Settings")
  if type(S) ~= "table" or type(S.RegisterCanvasLayoutCategory) ~= "function" or type(S.RegisterAddOnCategory) ~= "function" then
    return false
  end
  local ok, err = pcall(function()
    local frame = CreateFrame("Frame")
    frame.name = "Auctionwell"
    local btn = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
    btn:SetSize(160, 24)
    btn:SetPoint("TOPLEFT", frame, "TOPLEFT", 16, -16)
    btn:SetText(T("Open settings"))
    btn:SetScript("OnClick", Mod.Open)
    openButton = btn
    local category = S.RegisterCanvasLayoutCategory(frame, "Auctionwell")
    S.RegisterAddOnCategory(category)
  end)
  if not ok then
    Fail("register", err)
    return false
  end
  registered = true
  return true
end

Auctionwell.Lang.OnChange(function()
  if openButton then
    openButton:SetText(T("Open settings"))
  end
end)

-- Called by the client through the .toc fields AddonCompartmentFunc / ...OnEnter / ...OnLeave; never throw into the game.
_G.Auctionwell_OnCompartmentClick = function()
  Mod.Open()
end
_G.Auctionwell_OnCompartmentEnter = function(...)
  Mod.Enter(...)
end
_G.Auctionwell_OnCompartmentLeave = function()
  Mod.Leave()
end
