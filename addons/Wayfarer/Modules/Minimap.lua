--[[
  Wayfarer.Minimap — the minimap button.
  Parent is UIParent, anchored to the Minimap (the client clips children of the Minimap with its round mask).
  Left-click: settings. Right-click: party marks on/off. Drag: angle around the minimap (saved).
]]

Wayfarer = Wayfarer or {}
Wayfarer.Modules = Wayfarer.Modules or {}

local Mod = {}
Wayfarer.Modules.Minimap = Mod

local L = Wayfarer.L or {}
local T = Wayfarer.Lang.T
local button
local dragging = false

local atan2 = math.atan2 or function(y, x)
  return math.atan(y, x)
end

local function Cfg()
  return Wayfarer.Config.GetProfile().minimap
end

local function Place()
  if not button or not Minimap then
    return
  end
  local angle = tonumber(Cfg().angle) or 215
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
  local angle = math.deg(atan2(cy - my, cx - mx)) % 360
  Cfg().angle = angle
  Place()
end

local function ShowTooltip(self)
  if not GameTooltip then
    return
  end
  GameTooltip:SetOwner(self, "ANCHOR_LEFT")
  GameTooltip:SetText(T(L.TIP_TITLE or "Wayfarer"), 1, 1, 1)
  GameTooltip:AddLine(T(L.TIP_LEFT or ""), 0.8, 0.8, 0.8)
  GameTooltip:AddLine(T(L.TIP_RIGHT or ""), 0.8, 0.8, 0.8)
  GameTooltip:AddLine(T(L.TIP_DRAG or ""), 0.8, 0.8, 0.8)
  GameTooltip:Show()
end

function Mod.Create()
  if button or not Minimap then
    return button
  end
  button = CreateFrame("Button", "WayfarerMinimapButton", UIParent)
  button:SetSize(32, 32)
  button:SetFrameStrata("HIGH")
  button:SetFrameLevel(8)
  button:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  button:RegisterForDrag("LeftButton")

  local bg = button:CreateTexture(nil, "BACKGROUND")
  bg:SetSize(20, 20)
  bg:SetTexture(136467) -- LibDBIcon background
  bg:SetPoint("CENTER", 0, 1)
  local icon = button:CreateTexture(nil, "ARTWORK")
  icon:SetSize(18, 18)
  icon:SetTexture("Interface\\Icons\\INV_Misc_Map_01")
  icon:SetPoint("CENTER", 0, 1)
  local border = button:CreateTexture(nil, "OVERLAY")
  border:SetSize(54, 54)
  border:SetTexture(136430) -- LibDBIcon border
  border:SetPoint("TOPLEFT")
  button:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")

  button:SetScript("OnClick", function(_, mouse)
    if mouse == "RightButton" then
      local p = Wayfarer.Config.GetProfile().partyMarks
      p.enabled = not p.enabled
      if Wayfarer.Modules.PartyMarks then
        Wayfarer.Modules.PartyMarks.Apply()
      end
      if Wayfarer.Print then
        Wayfarer.Print(T(p.enabled and L.MARKS_ON or L.MARKS_OFF))
      end
      if Wayfarer.Settings and Wayfarer.Settings.Refresh then
        Wayfarer.Settings.Refresh()
      end
    elseif Wayfarer.Settings and Wayfarer.Settings.Toggle then
      Wayfarer.Settings.Toggle()
    end
  end)
  button:SetScript("OnDragStart", function(self)
    dragging = true
    if GameTooltip then
      GameTooltip:Hide()
    end
    self:SetScript("OnUpdate", UpdateAngleFromCursor)
  end)
  button:SetScript("OnDragStop", function(self)
    dragging = false
    self:SetScript("OnUpdate", nil)
  end)
  button:SetScript("OnEnter", function(self)
    if not dragging then
      ShowTooltip(self)
    end
  end)
  button:SetScript("OnLeave", function()
    if GameTooltip then
      GameTooltip:Hide()
    end
  end)

  Place()
  Mod.Apply()
  return button
end

--- Show / hide from the profile.
function Mod.Apply()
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

function Mod.SetShown(on)
  Cfg().show = on and true or false
  Mod.Apply()
end

function Mod.Reset()
  Cfg().show = true
  Cfg().angle = 215
  if not button then
    Mod.Create()
  end
  Mod.Apply()
end

function Mod.Button()
  return button
end
