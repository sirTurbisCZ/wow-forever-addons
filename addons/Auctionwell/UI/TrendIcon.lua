--[[ Auctionwell.TrendIcon — green arrow up, red arrow down, a quiet grey dash for a standing price. ]]

Auctionwell = Auctionwell or {}

local TrendIcon = {}
Auctionwell.TrendIcon = TrendIcon

local ARROW = "Interface\\Buttons\\UI-SortArrow"

--- A small widget on `parent`; call :Set("up" | "down" | "flat" | nil).
function TrendIcon.New(parent, x, y)
  local f = CreateFrame("Frame", nil, parent)
  f:SetPoint("TOPLEFT", x, y)
  f:SetSize(12, 12)
  local arrow = f:CreateTexture(nil, "OVERLAY")
  arrow:SetPoint("CENTER")
  arrow:SetSize(11, 11)
  arrow:SetTexture(ARROW)
  arrow:SetDesaturated(true)
  local dash = f:CreateTexture(nil, "OVERLAY")
  dash:SetSize(8, 2)
  dash:SetPoint("CENTER")
  dash:SetColorTexture(0.6, 0.6, 0.6, 0.8)
  function f:Set(trend)
    if trend == "up" or trend == "down" then
      if trend == "up" then
        arrow:SetTexCoord(0, 0.5625, 1, 0) -- the texture points down: flipped
        arrow:SetVertexColor(0.2, 1, 0.2)
      else
        arrow:SetTexCoord(0, 0.5625, 0, 1)
        arrow:SetVertexColor(1, 0.25, 0.25)
      end
      arrow:Show()
    else
      arrow:Hide()
    end
    if trend == "flat" then
      dash:Show()
    else
      dash:Hide()
    end
  end
  f:Set(nil)
  return f
end
