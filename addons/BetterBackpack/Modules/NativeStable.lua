--[[
  BetterBackpack.NativeStable (#107, native mode only) — the "stable" layout used while the bag stays open in combat:
  cells keep their place, a cell whose item is gone stays as an empty well, a new item goes to the end of its lane.
  Out of combat the layout is compact as always; it only records where everything is.

  A new item fills a well instead when it sits in that well's own bag slot, or when appending it would start a new row
  and the lane has a well. Only then, and for a lane that appears during the fight (added at the bottom), does the bag
  grow; a lane that needs a new row moves the lanes below it down.
]]

BetterBackpack = BetterBackpack or {}
BetterBackpack.Modules = BetterBackpack.Modules or {}

local Stable = {}
BetterBackpack.Modules.NativeStable = Stable

local Slots = BetterBackpack.Modules.Slots

local SLOT = 37

local snap -- { cols, order = { lane keys drawn }, cells = { [lane] = { cell, ... } } } of the open bag
local pin = false -- this layout keeps the top-left corner of the bag where it is
local blanks, nBlanks = {}, 0

local function InCombat()
  return InCombatLockdown and InCombatLockdown() and true or false
end

--- Forget the cells: the bag is being opened (or was sorted), start from a compact layout.
function Stable.Reset()
  snap = nil
end

local function SlotKey(e)
  return tostring(e.bag) .. ":" .. tostring(e.slot)
end

local function ItemID(e)
  return e.itemID or Slots.ItemIDForBagSlot(e.bag, e.slot)
end

--- The cells of one lane: `prev` (the previous layout) filled from `list` (what the lane holds now).
local function Lane(prev, list, cols)
  local out, taken = {}, {}
  -- first the very same slot (an unreadable item id counts as the same item), then the same item elsewhere (it moved,
  -- or another stack became the face of a merged icon); a split-off stack never moves to another cell
  for pass = 1, 2 do
    for i = 1, #prev do
      local cell = prev[i]
      if not out[i] then
        for j = 1, #list do
          local e = list[j]
          local id = not taken[j] and (e.separate or false) == cell.separate and ItemID(e)
          local match
          if id == false then
            match = false
          elseif pass == 1 then
            match = SlotKey(e) == SlotKey(cell) and (not id or id == cell.itemID)
          else
            match = not cell.separate and cell.itemID ~= nil and id == cell.itemID
          end
          if match then
            out[i], taken[j] = e, true
            break
          end
        end
      end
    end
  end
  for i = 1, #prev do
    if not out[i] then
      local c = prev[i]
      out[i] = { well = true, bag = c.bag, slot = c.slot, itemID = c.itemID, separate = c.separate }
    end
  end
  for j = 1, #list do
    if not taken[j] then
      local e = list[j]
      local at, firstWell
      for i = 1, #out do
        if out[i].well then
          firstWell = firstWell or i
          if SlotKey(out[i]) == SlotKey(e) then
            at = i
            break
          end
        end
      end
      if not at and firstWell and #out % cols == 0 then
        at = firstWell
      end
      out[at or (#out + 1)] = e
    end
  end
  return out
end

--- A well shows the (empty) button of its old slot, so an item can be dropped there. When that button is needed
--- elsewhere, or the slot is occupied again, the well is only a picture.
local function MarkBlanks(order, lists)
  local used = {}
  for _, key in ipairs(order) do
    for _, e in ipairs(lists[key] or {}) do
      if not e.well and e.bag ~= nil then
        used[SlotKey(e)] = true
      end
    end
  end
  for _, key in ipairs(order) do
    for _, e in ipairs(lists[key] or {}) do
      if e.well then
        e.blank = used[SlotKey(e)] or Slots.SlotOccupied(e.bag, e.slot) or false
        used[SlotKey(e)] = true
      end
    end
  end
end

--- Called by the layout with the lanes it is about to draw (no Trash ghosts yet). In combat, with the bag already laid
--- out: the stable lanes in the previous lane order, plus the previous column count. Otherwise order and lists come back
--- unchanged (and no column count, unless a search / filter is on during the fight).
function Stable.Apply(order, lists, filtering)
  pin = snap ~= nil and InCombat()
  if not pin or filtering then
    return order, lists, pin and snap.cols or nil
  end
  local newOrder, seen = {}, {}
  for _, key in ipairs(snap.order) do
    newOrder[#newOrder + 1] = key
    seen[key] = true
  end
  for _, key in ipairs(order) do
    if not seen[key] then
      newOrder[#newOrder + 1] = key
    end
  end
  local out = {}
  for _, key in ipairs(newOrder) do
    if lists[key] then -- a lane switched off in Settings has no list
      out[key] = Lane(snap.cells[key] or {}, lists[key], snap.cols)
    end
  end
  MarkBlanks(newOrder, out)
  return newOrder, out, snap.cols
end

--- Record the drawn lanes (Trash ghosts are not cells). Not while searching / filtering.
function Stable.Remember(order, lists, cols, isCustom, filtering)
  if filtering then
    return
  end
  local s = { cols = cols, order = {}, cells = {} }
  for _, key in ipairs(order) do
    local list = lists[key]
    if list and (#list > 0 or isCustom(key)) then
      s.order[#s.order + 1] = key
      local cells = {}
      for i = 1, #list do
        local e = list[i]
        if not e.ghost then
          cells[#cells + 1] = { bag = e.bag, slot = e.slot, itemID = ItemID(e), separate = e.separate or false }
        end
      end
      s.cells[key] = cells
    end
  end
  snap = s
end

--- Items in a lane, wells not counted (the lane header).
function Stable.CountItems(list)
  local n = 0
  for i = 1, #list do
    if not list[i].well then
      n = n + 1
    end
  end
  return n
end

--- A well without a button.
function Stable.PlaceBlank(parent, x, y)
  nBlanks = nBlanks + 1
  local f = blanks[nBlanks]
  if not f then
    f = CreateFrame("Frame", nil, parent)
    f:SetSize(SLOT, SLOT)
    local tex = f:CreateTexture(nil, "BACKGROUND")
    tex:SetAllPoints(f)
    if not pcall(tex.SetAtlas, tex, "bags-item-slot64") or not tex:GetAtlas() then
      tex:SetTexture("Interface\\Buttons\\UI-EmptySlot-Disabled")
      tex:SetTexCoord(0.15, 0.85, 0.15, 0.85)
    end
    blanks[nBlanks] = f
  end
  f:SetParent(parent)
  f:ClearAllPoints()
  f:SetPoint("TOPLEFT", parent, "TOPLEFT", x, -y)
  f:SetFrameLevel((parent:GetFrameLevel() or 1) + 80)
  f:Show()
end

--- End of a layout: hide the pictures it did not use.
function Stable.EndBlanks()
  for i = nBlanks + 1, #blanks do
    blanks[i]:Hide()
  end
  nBlanks = 0
end

--- Before the bag frame grows during a fight: anchor it by its top-left corner, so no cell moves on screen.
function Stable.Pin(main, height)
  if not pin or main:GetHeight() == height then
    return
  end
  local left, top = main:GetLeft(), main:GetTop()
  if left and top then
    main:ClearAllPoints()
    main:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", left, top)
  end
end
