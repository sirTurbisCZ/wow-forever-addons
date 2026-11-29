--[[
  Seekwell.Reminder — wishlist reminder on dungeon entry (issue #82). On PLAYER_ENTERING_WORLD inside an instance Seekwell
  prints ONE chat line with the wishlist items that drop in it, once per entry (leaving the instance re-arms it). The mapping
  instance -> items comes from the Dungeon Journal data (Seekwell.DJ.FindByInstance / ItemSources); without a match, or without
  ForeverDungeonJournal, it stays silent. Setting: alerts.dungeonReminder (default on, Settings > Basic).
  The items are chat links of an own type, |Haddon:Seekwell:item:ID|h[name]|h; a click opens the item (UI/ItemView.lua). The
  click is read from EventRegistry "SetItemRef"; without EventRegistry the line is printed with plain names.
  Chat escape trap: no |r |t |n |k |a |h inside the texts below except the link and colour codes built here.
]]

Seekwell = Seekwell or {}
local R = {}
Seekwell.Reminder = R

local T = Seekwell.Lang.T
local MAX_LINKS = 6
local PREFIX = "addon:Seekwell:item:"
local announced -- instance name of the entry already announced (nil outside instances)
local clickHooked = false

local function G(name)
  return rawget(_G, name)
end

local function Sec()
  return Seekwell.Secret
end

function R.Enabled()
  return Seekwell.Config.Block("alerts").dungeonReminder ~= false
end

--- Wishlist items (still wanted) that the Dungeon Journal lists for the instance `name`: { {id} }, dungeon name; nil = no mapping.
function R.Items(name)
  local DJ = Seekwell.DJ
  if type(name) ~= "string" or not (DJ and DJ.FindByInstance and DJ.ItemSources) then
    return nil
  end
  local ok, e = pcall(DJ.FindByInstance, name)
  if not ok or type(e) ~= "table" or not e.name then
    return nil
  end
  local out = {}
  for _, w in ipairs(Seekwell.Wish.Active()) do
    local okS, srcs = pcall(DJ.ItemSources, w.id)
    for _, s in ipairs(okS and type(srcs) == "table" and srcs or {}) do
      if s.dungeon == e.name then
        out[#out + 1] = { id = w.id }
        break
      end
    end
  end
  return out, e.name
end

local function ItemName(id)
  local IV = Seekwell.ItemView
  local name = IV and IV.ItemName and IV.ItemName(id)
  if type(name) ~= "string" then
    local c = G("C_Item")
    if c and c.RequestLoadItemDataByID then
      pcall(c.RequestLoadItemDataByID, id)
    end
    name = string.format(T("item %s"), tostring(id))
  end
  return (name:gsub("|", "||"))
end

--- "[Name]" as a clickable chat link (or plain brackets when clicks are not hooked).
function R.Link(id)
  local text = "[" .. ItemName(id) .. "]"
  if not clickHooked then
    return text
  end
  return "|cffffd100|Haddon:Seekwell:item:" .. tostring(id) .. "|h" .. text .. "|h|r"
end

--- The chat line for a list of items (at most MAX_LINKS links, then "+N").
function R.Line(items, dungeon)
  local parts = {}
  for i = 1, math.min(MAX_LINKS, #items) do
    parts[i] = R.Link(items[i].id)
  end
  local text = table.concat(parts, " ")
  if #items > MAX_LINKS then
    text = text .. " " .. string.format(T("+%d more"), #items - MAX_LINKS)
  end
  return string.format(T("Wishlist items that drop in %s: %s"), tostring(dungeon), text)
end

--- Entering the world: announce once per entry. Returns the printed text or nil.
function R.OnEnter()
  local S = Sec()
  local inside = S.Get(G("IsInInstance"))
  if not inside then
    announced = nil
    return nil
  end
  local ok, name = pcall(G("GetInstanceInfo"))
  name = ok and S.Str(name) or nil
  if not name or announced == name then
    return nil
  end
  announced = name
  if not R.Enabled() or Seekwell.Wish.Count() == 0 then
    return nil
  end
  local items, dungeon = R.Items(name)
  if not items or #items == 0 then
    return nil
  end
  local line = R.Line(items, dungeon)
  Seekwell.Print(line)
  return line
end

--- A hyperlink click: "addon:Seekwell:item:ID" opens the item. Returns true when it was ours.
function R.Handle(link)
  if type(link) ~= "string" or link:sub(1, #PREFIX) ~= PREFIX then
    return false
  end
  local id = tonumber(link:sub(#PREFIX + 1):match("^(%d+)"))
  if id and Seekwell.ItemView and Seekwell.ItemView.Show then
    Seekwell.ItemView.Show(id)
  end
  return true
end

--- Listen for clicks on our links; false (and plain names in the chat line) without EventRegistry.
function R.HookClicks()
  if clickHooked then
    return true
  end
  local ER = G("EventRegistry")
  if type(ER) ~= "table" or type(ER.RegisterCallback) ~= "function" then
    return false
  end
  local owner = {}
  local ok = pcall(ER.RegisterCallback, ER, "SetItemRef", function(...)
    for i = 1, select("#", ...) do
      local v = select(i, ...)
      if type(v) == "string" and v:sub(1, #PREFIX) == PREFIX then
        local okH, err = pcall(R.Handle, v)
        if not okH and Seekwell.RecordError then
          Seekwell.RecordError("reminder.click", err)
        end
        return
      end
    end
  end, owner)
  clickHooked = ok and true or false
  return clickHooked
end

function R.ClicksHooked()
  return clickHooked
end

local frame
function R.Start()
  R.HookClicks()
  if frame then
    return
  end
  frame = CreateFrame("Frame")
  frame:RegisterEvent("PLAYER_ENTERING_WORLD")
  frame:SetScript("OnEvent", Seekwell.Safe("reminder", function()
    R.OnEnter()
  end))
end

Seekwell.RegisterStart("dungeon reminder", R.Start)
