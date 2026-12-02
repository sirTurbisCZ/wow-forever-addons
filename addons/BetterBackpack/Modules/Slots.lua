--[[
  BetterBackpack.Slots — 1:1 bag:slot SecureActionButtons (path B CS-RMB).
  Never shared pool. Create/SetAttribute OOC only. Never harvest CombinedBags.Items.
  All visible slots forced to SLOT×SLOT (37) — one grid for every category.
]]

BetterBackpack = BetterBackpack or {}
BetterBackpack.Modules = BetterBackpack.Modules or {}

local Slots = {}
BetterBackpack.Modules.Slots = Slots

local SLOT = 37
local T = BetterBackpack.Lang.T
local buttons = {} -- BagSlotKey → button
local preCreated = false
local host -- invisible parent for parking unused / pre-create

local function IsSecret(v)
  return type(issecretvalue) == "function" and issecretvalue(v)
end

Slots.IsSecret = IsSecret

--- #107: true when the slots are the game's own unprotected item buttons (profile.nativeButtons, latched at load).
--- Every difference of that mode is gated by this one predicate.
function Slots.Native()
  local N = BetterBackpack.Modules.NativeSlots
  return N ~= nil and N.Active()
end

-- Constant key lists hoisted out of per-slot functions (no per-call table).
Slots.K = {
  count = { "stackCount", "Count", "quantity", "stack", "num" },
  overlay = { "IconOverlay", "IconOverlay2" },
  clear = { "IconOverlay", "IconOverlay2", "IconQuestTexture", "flash" },
}

local function SafeNum(v, fallback)
  if type(v) ~= "number" then
    return fallback
  end
  if IsSecret(v) then
    return fallback
  end
  return v
end

Slots.SafeNum = SafeNum

function Slots.ReagentBagIndex()
  if Enum and Enum.BagIndex and Enum.BagIndex.ReagentBag ~= nil then
    return Enum.BagIndex.ReagentBag
  end
  return 5
end

function Slots.KeyringBagIndex()
  if Enum and Enum.BagIndex and Enum.BagIndex.Keyring ~= nil then
    return Enum.BagIndex.Keyring
  end
  if KEYRING_CONTAINER ~= nil then
    return KEYRING_CONTAINER
  end
  return -2
end

function Slots.IsKeyringBag(bag)
  if bag == nil then
    return false
  end
  local key = Slots.KeyringBagIndex()
  if type(bag) == "number" and not IsSecret(bag) and type(key) == "number" and not IsSecret(key) then
    return bag == key
  end
  local match = false
  pcall(function()
    if bag == key then
      match = true
    end
  end)
  if match then
    return true
  end
  local plain = SafeNum(key, nil)
  if plain ~= nil then
    return SafeNum(bag, nil) == plain
  end
  return SafeNum(bag, nil) == -2
end

function Slots.IsReagentBag(bag)
  if bag == nil then
    return false
  end
  local reb = Slots.ReagentBagIndex()
  if type(bag) == "number" and not IsSecret(bag) and type(reb) == "number" and not IsSecret(reb) then
    return bag == reb
  end
  local match = false
  pcall(function()
    if bag == reb then
      match = true
    end
  end)
  if match then
    return true
  end
  if Enum and Enum.BagIndex and Enum.BagIndex.ReagentBag ~= nil then
    local plain = SafeNum(Enum.BagIndex.ReagentBag, nil)
    if plain ~= nil then
      return SafeNum(bag, nil) == plain
    end
    return false
  end
  return SafeNum(bag, nil) == 5
end

function Slots.BagSlotKey(bag, slot)
  local b
  if Slots.IsKeyringBag(bag) then
    b = "K"
  elseif Slots.IsReagentBag(bag) then
    b = "R"
  else
    b = SafeNum(bag, nil)
    if b == nil then
      b = "?"
    end
  end
  local s = SafeNum(slot, nil)
  if s == nil and slot ~= nil then
    for i = 1, 36 do
      local match = false
      pcall(function()
        if slot == i then
          match = true
        end
      end)
      if match then
        s = i
        break
      end
    end
  end
  if s == nil then
    s = "?"
  end
  return tostring(b) .. ":" .. tostring(s)
end

function Slots.AttrBagSlot(bag, slot)
  local s = SafeNum(slot, nil)
  if s == nil then
    return nil, nil
  end
  if Slots.IsKeyringBag(bag) then
    local b = SafeNum(Slots.KeyringBagIndex(), nil) or SafeNum(bag, nil) or -2
    return b, s
  end
  if Slots.IsReagentBag(bag) then
    local b = SafeNum(Slots.ReagentBagIndex(), nil) or SafeNum(bag, nil) or 5
    return b, s
  end
  return SafeNum(bag, nil), s
end

-- Bag/slot tokens for C_Container.* (keep secret Enum bag indices).
function Slots.ContainerAPI(bag, slot)
  local s = SafeNum(slot, nil)
  if s == nil and slot ~= nil then
    s = slot
  end
  if s == nil then
    return nil, nil
  end
  if Slots.IsKeyringBag(bag) then
    return Slots.KeyringBagIndex() or bag, s
  end
  if Slots.IsReagentBag(bag) then
    return Slots.ReagentBagIndex() or bag, s
  end
  local plain = SafeNum(bag, nil)
  if plain ~= nil then
    return plain, s
  end
  return bag, s
end

function Slots.NumSlotsForBag(bag)
  if C_Container and C_Container.GetContainerNumSlots then
    local ok, res = pcall(C_Container.GetContainerNumSlots, bag)
    if ok and type(res) == "number" and not IsSecret(res) and res > 0 and res <= 96 then
      return res
    end
  end
  -- Reagent bag on Forever may secret GetContainerNumSlots — recover via free+occupied.
  if Slots.IsReagentBag(bag) then
    local free
    if C_Container and C_Container.GetContainerNumFreeSlots then
      local ok, f = pcall(C_Container.GetContainerNumFreeSlots, bag)
      if ok and type(f) == "number" and not IsSecret(f) and f >= 0 then
        free = f
      end
    end
    local occ = 0
    local maxOcc = 0
    for slot = 1, 36 do
      if Slots.SlotOccupied(bag, slot) then
        occ = occ + 1
        maxOcc = slot
      end
    end
    if free ~= nil then
      local total = occ + free
      if total > 0 and total <= 98 then
        return total
      end
    end
    if maxOcc > 0 then
      return maxOcc
    end
  end
  return 0
end

-- Backpack + worn bags: 0 .. NUM_BAG_SLOTS. No bank/keyring.
function Slots.PlayerBagLastIndex()
  local last = NUM_BAG_SLOTS
  if type(last) ~= "number" or last < 0 or last > 12 then
    last = 4
  end
  return last
end

function Slots.IsPlayerBagIndex(bag)
  local b = SafeNum(bag, nil)
  if b == nil then
    return false
  end
  if Slots.IsKeyringBag(b) then
    return false
  end
  return b >= 0 and b <= Slots.PlayerBagLastIndex()
end

function Slots.PlayerBagRanges()
  local ranges = {}
  local last = Slots.PlayerBagLastIndex()
  for bag = 0, last do
    local n = Slots.NumSlotsForBag(bag)
    if n > 0 then
      ranges[#ranges + 1] = {
        bag = bag,
        slots = n,
        reagent = false,
        keyring = false,
      }
    end
  end
  return ranges
end

-- Footer + Materials: player bags 0..NUM_BAG_SLOTS + reagent. Never keyring invent.
function Slots.InventoryBagRanges()
  local ranges = Slots.PlayerBagRanges()
  local seen = {}
  for i = 1, #ranges do
    seen[ranges[i].bag] = true
  end
  local reb = Slots.ReagentBagIndex()
  local already = false
  for i = 1, #ranges do
    if ranges[i].reagent or (reb ~= nil and ranges[i].bag == reb) or Slots.IsReagentBag(ranges[i].bag) then
      already = true
      break
    end
  end
  if not already and reb ~= nil then
    local n = Slots.NumSlotsForBag(reb)
    if n > 0 then
      ranges[#ranges + 1] = {
        bag = reb,
        slots = n,
        reagent = true,
        keyring = false,
      }
    end
  end
  return ranges
end

-- Footer used/total (player + reagent). Chat parts include R=n.
function Slots.CountPlayerSlots()
  local parts = {}
  local total, free = 0, 0
  local ranges = Slots.InventoryBagRanges()
  for i = 1, #ranges do
    local bag, n = ranges[i].bag, ranges[i].slots
    if ranges[i].reagent then
      parts[#parts + 1] = string.format("R=%d", n)
    else
      parts[#parts + 1] = string.format("%d=%d", bag, n)
    end
    total = total + n
    for slot = 1, n do
      if not Slots.SlotOccupied(bag, slot) then
        free = free + 1
      end
    end
  end
  local used = total - free
  if used < 0 then
    used = 0
  end
  return used, total, free, table.concat(parts, " ")
end

-- Layout lanes: inventory (player+reagent) + keyring when real API reports slots.
function Slots.BagRanges()
  local ranges = Slots.InventoryBagRanges()
  local seen = {}
  for i = 1, #ranges do
    seen[ranges[i].bag] = true
  end
  local key = Slots.KeyringBagIndex()
  if key ~= nil and not seen[key] then
    -- only add keyring if GetContainerNumSlots returns real (no probe invent)
    local n = 0
    if C_Container and C_Container.GetContainerNumSlots then
      local ok, res = pcall(C_Container.GetContainerNumSlots, key)
      if ok and type(res) == "number" and not IsSecret(res) and res > 0 and res <= 96 then
        n = res
      end
    end
    if n > 0 then
      ranges[#ranges + 1] = {
        bag = key,
        slots = n,
        reagent = false,
        keyring = true,
      }
    end
  end
  return ranges
end

--- Item id for a bag slot (non-secret paths: container API, item link).
function Slots.ItemIDForBagSlot(bag, slot)
  if bag == nil or slot == nil then
    return nil
  end
  if C_Container and C_Container.GetContainerItemID then
    local ok, res = pcall(C_Container.GetContainerItemID, bag, slot)
    if ok then
      local id = SafeNum(res)
      if id then
        return id
      end
    end
  end
  if C_Container and C_Container.GetContainerItemInfo then
    local ok, info = pcall(C_Container.GetContainerItemInfo, bag, slot)
    if ok and type(info) == "table" then
      local id = SafeNum(info.itemID)
      if id then
        return id
      end
    end
  end
  local link = Slots.ItemLink(bag, slot)
  if type(link) == "string" then
    local fromLink = link:match("item:(%d+)")
    if fromLink then
      return tonumber(fromLink)
    end
  end
  return nil
end

--[[
  Per-pass memo for container reads (#56). One bag refresh / layout reads the same slot many times (occupied check,
  classification, stack merge, paint). Inside Slots.BeginPass() .. Slots.EndPass() Slots.Info(bag, slot) asks the client
  once per slot. Never kept across frames or events: EndPass empties it (Slots.Pass runs the body under pcall so it
  always runs), and it is off while in combat (the item may change between two reads there).
]]
Slots.P = { depth = 0, on = false, info = {}, occ = {} }

function Slots.BeginPass()
  local P = Slots.P
  if P.depth == 0 then
    P.on = not (InCombatLockdown and InCombatLockdown())
  end
  P.depth = P.depth + 1
end

function Slots.EndPass()
  local P = Slots.P
  if P.depth > 0 then
    P.depth = P.depth - 1
  end
  if P.depth == 0 then
    P.on = false
    for k in pairs(P.info) do
      P.info[k] = nil
    end
    for k in pairs(P.occ) do
      P.occ[k] = nil
    end
  end
end

--- Run fn(...) as one pass; the memo is emptied afterwards even when fn errors (the error is raised again).
function Slots.Pass(fn, ...)
  Slots.BeginPass()
  local ok, a = pcall(fn, ...)
  Slots.EndPass()
  if not ok then
    error(a, 0)
  end
  return a
end

--- Memo key of a slot, nil when the memo is off or bag / slot are not plain numbers (secret values are no table keys).
local function PassKey(bag, slot)
  if not Slots.P.on or type(bag) ~= "number" or type(slot) ~= "number" or IsSecret(bag) or IsSecret(slot) then
    return nil
  end
  return bag * 1000 + slot
end

--- C_Container.GetContainerItemInfo as a table or nil (a failing or non-table result is nil), memoized inside a pass.
function Slots.Info(bag, slot)
  if not (C_Container and C_Container.GetContainerItemInfo) then
    return nil
  end
  local key = PassKey(bag, slot)
  if key then
    local m = Slots.P.info[key]
    if m ~= nil then
      return m or nil
    end
  end
  local ok, info = pcall(C_Container.GetContainerItemInfo, bag, slot)
  if not ok or type(info) ~= "table" then
    info = nil
  end
  if key then
    Slots.P.info[key] = info or false
  end
  return info
end

function Slots.SlotOccupied(bag, slot)
  local key = PassKey(bag, slot)
  if key then
    local m = Slots.P.occ[key]
    if m ~= nil then
      return m
    end
    local res = false
    local info = Slots.Info(bag, slot)
    if info and (info.itemID ~= nil or info.iconFileID ~= nil or info.hyperlink ~= nil) then
      res = true
    elseif C_Container and C_Container.GetContainerItemID then
      local ok, id = pcall(C_Container.GetContainerItemID, bag, slot)
      res = ok and id ~= nil
    end
    Slots.P.occ[key] = res
    return res
  end
  if C_Container and C_Container.GetContainerItemID then
    local ok, res = pcall(C_Container.GetContainerItemID, bag, slot)
    if ok and res ~= nil then
      return true
    end
  end
  if C_Container and C_Container.GetContainerItemInfo then
    local ok, info = pcall(C_Container.GetContainerItemInfo, bag, slot)
    if ok and type(info) == "table" then
      if info.itemID ~= nil or info.iconFileID ~= nil or info.hyperlink ~= nil then
        return true
      end
    end
  end
  return false
end

local function EnsureHost()
  if host then
    -- Never keep park host Hidden — SecureActionButtons created under a
    -- Hidden parent can refuse to paint after SetParent to a shown frame.
    host:Show()
    host:SetAlpha(0)
    host:EnableMouse(false)
    return host
  end
  host = CreateFrame("Frame", "BetterBackpackSlotHost", UIParent)
  host:SetSize(SLOT, SLOT)
  host:SetPoint("TOPLEFT", UIParent, "TOPLEFT", -9000, 0)
  host:SetAlpha(0)
  host:EnableMouse(false)
  host:Show()
  return host
end

--[[
  Secure arming handler (#39, #53). Protected slot buttons cannot be shown, hidden or have their mouse switched in
  combat from addon Lua, so a bag that is parked (closed) out of combat must be armed by secure code at combat
  start. The parked bag hides its slot buttons (mouse stays ON, a hidden button takes no clicks and swallows nothing);
  a SecureHandlerStateTemplate frame (created out of combat) holds a frame ref to every secure slot button and its
  state driver "[combat] 1; 0" runs the restricted snippet at combat start: it only calls :Show() (the one call
  every restricted environment allows; EnableMouse is not relied on, an unsupported call would abort the whole loop).
  Opening the bag with the bag key in combat then only needs SetAlpha / EnableMouse on the unprotected bag frame.
  Out of combat Lua syncs as usual (Layout.SyncSlotMouse -> Slots.SetAllMouse). A closed bag takes clicks while
  combat lasts (it is not possible to hide it again in combat); the regen sync parks it.
]]
Slots.MH = { n = 0 }
Slots.MH.SNIPPET = [[
  if newstate ~= "1" then return end
  local n = self:GetAttribute("bbn") or 0
  for i = 1, n do
    local b = self:GetFrameRef("s" .. i)
    if b then b:Show() end
  end
]]

function Slots.MH.Ensure()
  local mh = Slots.MH
  if mh.frame then
    return mh.frame
  end
  if InCombatLockdown and InCombatLockdown() then
    return nil
  end
  if type(RegisterStateDriver) ~= "function" or type(SecureHandlerSetFrameRef) ~= "function" then
    return nil
  end
  local ok, h = pcall(CreateFrame, "Frame", "BetterBackpackMouseHandler", UIParent, "SecureHandlerStateTemplate")
  if not ok or not h then
    return nil
  end
  local ok2 = pcall(function()
    h:SetAttribute("bbn", 0)
    h:SetAttribute("_onstate-bbcombat", mh.SNIPPET)
    RegisterStateDriver(h, "bbcombat", "[combat] 1; 0")
  end)
  if not ok2 then
    return nil
  end
  mh.frame = h
  return h
end

function Slots.MH.Add(btn)
  local mh = Slots.MH
  if not btn or btn._bbMHRef or (InCombatLockdown and InCombatLockdown()) then
    return false
  end
  local h = mh.Ensure()
  if not h then
    return false
  end
  local n = mh.n + 1
  local ok = pcall(function()
    SecureHandlerSetFrameRef(h, "s" .. n, btn)
    h:SetAttribute("bbn", n)
  end)
  if ok then
    mh.n = n
    btn._bbMHRef = true
  end
  return ok and true or false
end

local function EnsureCooldown(btn)
  if not btn then
    return nil
  end
  local cd = btn.cooldown or btn.Cooldown
  if cd then
    if not btn._bbNative then
      btn.cooldown = cd
    end
    return cd
  end
  pcall(function()
    cd = CreateFrame("Cooldown", nil, btn, "CooldownFrameTemplate")
    cd:SetAllPoints(btn)
    cd:SetDrawEdge(false)
    if cd.SetHideCountdownNumbers then
      cd:SetHideCountdownNumbers(false)
    end
    btn.cooldown = cd
    btn.Cooldown = cd
  end)
  return btn.cooldown
end

--- Counters for /bb combat (cooldown swipes drawn from secret values, and refusals).
Slots.Stats = { cdSecretSet = 0, cdSecretFail = 0 }

function Slots.SyncCooldown(btn, bag, slot)
  local cd = EnsureCooldown(btn)
  if not cd then
    return
  end
  local start, duration, enable
  if C_Container and C_Container.GetContainerItemCooldown then
    local ok, s, d, e = pcall(C_Container.GetContainerItemCooldown, bag, slot)
    if ok then
      start, duration, enable = s, d, e
    end
  elseif GetContainerItemCooldown then
    local ok, s, d, e = pcall(GetContainerItemCooldown, bag, slot)
    if ok then
      start, duration, enable = s, d, e
    end
  end
  if IsSecret(start) or IsSecret(duration) or IsSecret(enable) then
    -- In combat the client may hand out secret values (#70). Cooldown:SetCooldown accepts them, so draw the swipe with
    -- them as they are; when the call is refused leave the swipe as it was (never clear it, never compare a secret).
    if IsSecret(start) or IsSecret(duration) then
      local okSet = pcall(cd.SetCooldown, cd, start, duration)
      local st = Slots.Stats
      if okSet then
        st.cdSecretSet = st.cdSecretSet + 1
      else
        st.cdSecretFail = st.cdSecretFail + 1
      end
      return
    end
    enable = 1 -- only the enable flag is unreadable: the readable start and duration decide
  end
  if type(start) == "number" and type(duration) == "number" and duration > 0 and enable ~= 0 then
    cd:SetCooldown(start, duration)
  else
    cd:Clear()
  end
end

local function EnsureCountFs(btn)
  if not btn then
    return nil
  end
  local fs = btn.Count
  if not fs then
    pcall(function()
      fs = btn:CreateFontString(nil, "OVERLAY", "NumberFontNormalSmall")
    end)
    if not fs then
      fs = btn:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    end
    btn.Count = fs
  end
  pcall(function()
    -- Compact count: NumberFontNormalSmall white, RIGHT, BOTTOMRIGHT -3,2 (font shadow).
    if NumberFontNormalSmall then
      fs:SetFontObject(NumberFontNormalSmall)
    elseif GameFontHighlightSmall then
      fs:SetFontObject(GameFontHighlightSmall)
    end
    fs:ClearAllPoints()
    fs:SetPoint("BOTTOMRIGHT", btn, "BOTTOMRIGHT", -3, 2)
    fs:SetJustifyH("RIGHT")
    fs:SetTextColor(1, 1, 1, 1)
    if fs.SetDrawLayer then
      fs:SetDrawLayer("OVERLAY", 7)
    end
  end)
  return fs
end

--[[
  Corner texts: item level (top-left) and gold "BoE" (top-right). Everything lives in the Corner table
  (one top-level local). Session cache keyed by item link, bounded; the tooltip scan runs at most once
  per link and never in combat (in combat only the cache is read).
]]
local Corner = { cache = {}, n = 0, MAX = 500 }
Slots.Corner = Corner

local function CornerFs(btn, key, point, x, color)
  local fs = btn[key]
  if fs then
    return fs
  end
  pcall(function()
    fs = btn:CreateFontString(nil, "OVERLAY", "NumberFontNormalSmall")
    if not fs then
      return
    end
    local path, size = fs:GetFont()
    if path and size then
      fs:SetFont(path, size, "OUTLINE")
    end
    fs:ClearAllPoints()
    fs:SetPoint(point, btn, point, x, -3)
    fs:SetJustifyH(point == "TOPLEFT" and "LEFT" or "RIGHT")
    fs:SetTextColor(color[1], color[2], color[3], 1)
    if fs.SetDrawLayer then
      fs:SetDrawLayer("OVERLAY", 7)
    end
    btn[key] = fs
  end)
  return btn[key]
end

function Corner.Ensure(btn)
  return CornerFs(btn, "_bbIlvlFs", "TOPLEFT", 3, { 1, 1, 1 }), CornerFs(btn, "_bbBoeFs", "TOPRIGHT", -3, { 1, 0.82, 0 })
end

function Corner.Hide(btn)
  local a, b = btn._bbIlvlFs, btn._bbBoeFs
  if a then
    a:SetText("")
    a:Hide()
  end
  if b then
    b:SetText("")
    b:Hide()
  end
end

function Corner.Enabled(key, p)
  if p == nil then
    local ok, v = pcall(BetterBackpack.Config.GetProfile)
    p = ok and v or nil
  end
  return not (type(p) == "table" and p[key] == false)
end

--- Cached static data for a link. Returns nil in combat when nothing is cached yet.
function Corner.Entry(link)
  local c = Corner.cache
  local e = c[link]
  if e then
    return e
  end
  if InCombatLockdown and InCombatLockdown() then
    return nil
  end
  if Corner.n >= Corner.MAX then
    wipe(c)
    Corner.n = 0
  end
  e = { gear = false }
  local ok, _, _, _, loc, _, classID = pcall(C_Item.GetItemInfoInstant, link)
  if ok and not IsSecret(classID) and not IsSecret(loc) and (classID == 2 or classID == 4) then
    if type(loc) == "string" and loc ~= "" and loc ~= "INVTYPE_NON_EQUIP_IGNORE" and loc ~= "INVTYPE_BAG" then
      e.gear = true
    end
  end
  c[link] = e
  Corner.n = Corner.n + 1
  return e
end

--- true / false only when the tooltip was really available and readable; nil = try again later (never cache a guess).
local function ScanBoE(bag, slot)
  local want = (type(ITEM_BIND_ON_EQUIP) == "string" and ITEM_BIND_ON_EQUIP) or "Binds when equipped"
  if not (C_TooltipInfo and C_TooltipInfo.GetBagItem) then
    return nil
  end
  local ok, data = pcall(C_TooltipInfo.GetBagItem, bag, slot)
  if not ok or type(data) ~= "table" or type(data.lines) ~= "table" or #data.lines < 2 then
    return nil -- no data yet (a loaded item tooltip has a name line plus more)
  end
  local sawSecret = false
  for i = 1, #data.lines do
    local row = data.lines[i]
    local t = type(row) == "table" and row.leftText or nil
    if IsSecret(t) then
      sawSecret = true
    elseif type(t) == "string" and t == want then
      return true
    end
  end
  if sawSecret then
    return nil
  end
  return false
end

--- Item level sits top-left; on junk (grey) items that corner holds the vendor coin, so it moves to the bottom-left.
function Corner.Anchor(fs, btn, junk)
  local want = junk and "BOTTOMLEFT" or "TOPLEFT"
  if fs._bbPoint == want then
    return
  end
  fs._bbPoint = want
  fs:ClearAllPoints()
  fs:SetPoint(want, btn, want, 3, junk and 3 or -3)
end

--- Paint item level / BoE for the slot (info = GetContainerItemInfo result or nil).
function Corner.Update(btn, info, bag, slot)
  local link = info and info.hyperlink
  local okp, prof = pcall(BetterBackpack.Config.GetProfile)
  if not okp then
    prof = nil
  end
  local wantLvl, wantBoe = Corner.Enabled("showItemLevel", prof), Corner.Enabled("showBoE", prof)
  if type(link) ~= "string" or IsSecret(link) or not (wantLvl or wantBoe) then
    Corner.Hide(btn)
    return
  end
  local e = Corner.Entry(link)
  if not e or not e.gear then
    Corner.Hide(btn)
    return
  end
  local lvlFs, boeFs = Corner.Ensure(btn)
  local combat = InCombatLockdown and InCombatLockdown()
  if wantLvl and e.level == nil and not combat then
    local ok, lvl = pcall(C_Item.GetDetailedItemLevelInfo, link)
    lvl = ok and SafeNum(lvl, nil) or nil
    if lvl and lvl > 0 then
      e.level = lvl
    end
  end
  local quality = SafeNum(info.quality, 0)
  if lvlFs then
    if wantLvl and e.level then
      Corner.Anchor(lvlFs, btn, quality == 0)
      lvlFs:SetText(tostring(e.level))
      lvlFs:Show()
    else
      lvlFs:SetText("")
      lvlFs:Hide()
    end
  end
  local bound = info.isBound
  local unbound = not IsSecret(bound) and bound == false
  if wantBoe and e.boe == nil and not combat and quality >= 2 and unbound then
    local r = ScanBoE(bag, slot)
    if r ~= nil then
      e.boe = r
    end
  end
  if boeFs then
    if wantBoe and e.boe and quality >= 2 and unbound then
      boeFs:SetText("BoE")
      boeFs:Show()
    else
      boeFs:SetText("")
      boeFs:Hide()
    end
  end
end

--[[
  ContainerFrameItemButton look = ItemButtonTemplate state art + bags-item-slot64 well.
  Art is read once from a hidden ItemButtonTemplate (never guessed); fallbacks are the
  classic ItemButtonTemplate files. Applied at creation only (OOC for secure buttons).
]]
local itemArt
local ITEM_ART_FALLBACK = {
  normal = { file = "Interface\\Buttons\\UI-Quickslot2", w = 64, h = 64, p = "CENTER", rp = "CENTER", x = 0, y = -1 },
  pushed = { file = "Interface\\Buttons\\UI-Quickslot-Depress" },
  highlight = { file = "Interface\\Buttons\\ButtonHilight-Square", blend = "ADD" },
  border = { file = "Interface\\Common\\WhiteIconFrame", w = SLOT, h = SLOT, p = "CENTER", rp = "CENTER", x = 0, y = 0 },
}

local function GrabTex(tex, parent)
  if not tex then
    return nil
  end
  local d = {}
  pcall(function()
    local atlas = tex.GetAtlas and tex:GetAtlas()
    if type(atlas) == "string" and atlas ~= "" and not IsSecret(atlas) then
      d.atlas = atlas
    end
    local file = tex:GetTexture()
    if file ~= nil and not IsSecret(file) then
      d.file = file
    end
    local c = { tex:GetTexCoord() }
    if #c == 8 and not IsSecret(c[1]) then
      d.coords = c
    end
    if tex.GetBlendMode then
      local b = tex:GetBlendMode()
      if type(b) == "string" and not IsSecret(b) then
        d.blend = b
      end
    end
    local p, rel, rp, x, y = tex:GetPoint(1)
    local w, h = tex:GetSize()
    -- Only keep explicit geometry when the art is not simply stretched over the button.
    if p and rel == parent and type(w) == "number" and w > 0 and math.abs(w - (parent:GetWidth() or w)) > 0.5 then
      d.p, d.rp, d.x, d.y, d.w, d.h = p, rp, x or 0, y or 0, w, h
    end
  end)
  if not d.atlas and not d.file then
    return nil
  end
  return d
end

local function ReadItemArt()
  if itemArt then
    return itemArt
  end
  itemArt = {}
  local ref
  pcall(function()
    ref = CreateFrame("ItemButton", nil, EnsureHost(), "ItemButtonTemplate")
  end)
  if not ref then
    pcall(function()
      ref = CreateFrame("Button", nil, EnsureHost(), "ItemButtonTemplate")
    end)
  end
  if ref then
    pcall(function()
      ref:SetSize(SLOT, SLOT)
      ref:Hide()
      itemArt.normal = GrabTex(ref.GetNormalTexture and ref:GetNormalTexture(), ref)
      itemArt.pushed = GrabTex(ref.GetPushedTexture and ref:GetPushedTexture(), ref)
      itemArt.highlight = GrabTex(ref.GetHighlightTexture and ref:GetHighlightTexture(), ref)
      itemArt.border = GrabTex(ref.IconBorder, ref)
    end)
  end
  for k, v in pairs(ITEM_ART_FALLBACK) do
    if not itemArt[k] then
      itemArt[k] = v
    end
  end
  return itemArt
end

local function PlaceArt(tex, btn, d)
  if not tex or not d then
    return
  end
  pcall(function()
    tex:ClearAllPoints()
    if d.w then
      tex:SetSize(d.w, d.h)
      tex:SetPoint(d.p or "CENTER", btn, d.rp or d.p or "CENTER", d.x or 0, d.y or 0)
    else
      tex:SetAllPoints(btn)
    end
  end)
end

local function PaintArt(tex, d)
  if not tex or not d then
    return
  end
  pcall(function()
    if d.atlas then
      tex:SetAtlas(d.atlas)
    else
      tex:SetTexture(d.file)
      if d.coords then
        tex:SetTexCoord(unpack(d.coords))
      end
    end
    if d.blend and tex.SetBlendMode then
      tex:SetBlendMode(d.blend)
    end
  end)
end

local function ApplyItemButtonArt(btn)
  if not btn or btn._bbArt then
    return
  end
  btn._bbArt = true
  local art = ReadItemArt()
  pcall(function()
    btn:SetNormalTexture(art.normal.file or "Interface\\Buttons\\UI-Quickslot2")
    PaintArt(btn:GetNormalTexture(), art.normal)
    btn:SetPushedTexture(art.pushed.file or "Interface\\Buttons\\UI-Quickslot-Depress")
    PaintArt(btn:GetPushedTexture(), art.pushed)
    btn:SetHighlightTexture(art.highlight.file or "Interface\\Buttons\\ButtonHilight-Square", art.highlight.blend or "ADD")
    PaintArt(btn:GetHighlightTexture(), art.highlight)
  end)
  pcall(function()
    local border = btn.IconBorder
    if not border then
      border = btn:CreateTexture(nil, "OVERLAY")
      btn.IconBorder = border
      border:Hide()
    end
    PaintArt(border, art.border)
  end)
end

local function PlaceItemButtonArt(btn)
  local art = ReadItemArt()
  pcall(function()
    PlaceArt(btn.GetNormalTexture and btn:GetNormalTexture(), btn, art.normal)
    PlaceArt(btn.GetPushedTexture and btn:GetPushedTexture(), btn, art.pushed)
    PlaceArt(btn.GetHighlightTexture and btn:GetHighlightTexture(), btn, art.highlight)
    -- Forever ItemButtonTemplate IconBorder GrabTex is often 64× offset — never PlaceArt it.
    if btn.IconBorder then
      btn.IconBorder:ClearAllPoints()
      btn.IconBorder:SetAllPoints(btn)
      btn.IconBorder:SetSize(SLOT, SLOT)
    end
  end)
end

--- UI-Quickslot2 NormalTexture sits on top after click/use — hide bevel when slot has an item.
local function SyncBevelChrome(btn, occupied)
  if not btn then
    return
  end
  pcall(function()
    if btn.SetButtonState then
      btn:SetButtonState("NORMAL", false)
    end
    if btn.UnlockHighlight then
      btn:UnlockHighlight()
    end
    if btn.StopAnimating then
      btn:StopAnimating()
    end
    local flash = btn.flash or btn.Flash
    if flash and flash.Hide then
      flash:Hide()
      flash:SetAlpha(0)
    end
    local nt = btn.GetNormalTexture and btn:GetNormalTexture()
    if nt then
      if occupied then
        nt:SetAlpha(0)
      else
        nt:SetAlpha(1)
        nt:Show()
      end
    end
    local pt = btn.GetPushedTexture and btn:GetPushedTexture()
    if pt then
      if occupied then
        pt:SetAlpha(0)
      else
        pt:SetAlpha(1)
      end
    end
  end)
end

local function ResolveStackCount(info, bag, slot)
  if type(info) == "table" then
    for _, key in ipairs(Slots.K.count) do
      local c = SafeNum(info[key], nil)
      if c and c >= 1 then
        return c
      end
    end
  end
  -- Legacy GetContainerItemInfo(bag,slot) → texture, count, ...
  if GetContainerItemInfo then
    local ok, a, b, c = pcall(GetContainerItemInfo, bag, slot)
    if ok then
      -- Retail-style table return
      if type(a) == "table" then
        local n = SafeNum(a.stackCount or a.Count, nil)
        if n and n >= 1 then
          return n
        end
      end
      -- Classic unpack: texture, itemCount, locked, quality, ...
      local n = SafeNum(b, nil) or SafeNum(c, nil)
      if n and n >= 1 then
        return n
      end
    end
  end
  -- A given info table was already searched above (same data as a second read): only read again when there was none.
  if type(info) ~= "table" then
    local info2 = Slots.Info(bag, slot)
    if info2 then
      local n = SafeNum(info2.stackCount or info2.Count, nil)
      if n and n >= 1 then
        return n
      end
    end
  end
  return 1
end

local function ResolveIconTexture(info, bag, slot)
  if type(info) == "table" then
    local file = info.iconFileID
    if file ~= nil and not IsSecret(file) then
      return file
    end
    local id = info.itemID
    if type(id) == "number" and not IsSecret(id) then
      if C_Item and C_Item.GetItemIconByID then
        local ok, tex = pcall(C_Item.GetItemIconByID, id)
        if ok and tex ~= nil and not IsSecret(tex) then
          return tex
        end
      end
      if GetItemIcon then
        local ok, tex = pcall(GetItemIcon, id)
        if ok and tex ~= nil and not IsSecret(tex) then
          return tex
        end
      end
    end
  end
  -- Legacy GetContainerItemInfo texture (non-secret string/number).
  if GetContainerItemInfo then
    local ok, a = pcall(GetContainerItemInfo, bag, slot)
    if ok then
      if type(a) == "string" and a ~= "" and not IsSecret(a) then
        return a
      end
      if type(a) == "number" and not IsSecret(a) then
        return a
      end
      if type(a) == "table" and a.iconFileID ~= nil and not IsSecret(a.iconFileID) then
        return a.iconFileID
      end
    end
  end
  return nil
end

-- Baganator Blizzard skin: empty SlotBackground under icon (CombinedBags-like).
-- Must stay above SyncVisual / Acquire / MakeVisualOnly (Lua 5.1 local scope).
local function EnsureSlotBackground(btn)
  if not btn or btn.SlotBackground then
    return btn and btn.SlotBackground
  end
  local sb
  pcall(function()
    sb = btn:CreateTexture(nil, "BACKGROUND", nil, -1)
    sb:SetAllPoints(btn)
    local ok = pcall(sb.SetAtlas, sb, "bags-item-slot64")
    if not ok then
      sb:SetTexture("Interface\\Buttons\\UI-EmptySlot-Disabled")
      sb:SetTexCoord(0.15, 0.85, 0.15, 0.85)
    end
    sb:SetAlpha(0.9)
    btn.SlotBackground = sb
  end)
  return btn.SlotBackground
end

local function QuestBangTexturePath()
  local g = _G.TEXTURE_ITEM_QUEST_BANG
  if type(g) == "string" and g ~= "" then
    return g
  end
  return "Interface\\ContainerFrame\\UI-Icon-QuestBang"
end

--- Blizzard ContainerFrame: quest starter not yet in log (not objective isQuestItem alone).
local function SlotShowsQuestBang(bag, slot)
  if bag == nil or slot == nil then
    return false
  end
  local fn = (C_Container and C_Container.GetContainerItemQuestInfo) or GetContainerItemQuestInfo
  if not fn then
    return false
  end
  local ok, a, b, c = pcall(fn, bag, slot)
  if not ok then
    return false
  end
  local questID
  local isActive = false
  if type(a) == "table" then
    questID = SafeNum(a.questID, nil)
    local raw = a.isActive
    if raw == true or raw == 1 then
      isActive = true
    elseif raw == false or raw == 0 or raw == nil then
      isActive = false
    elseif IsSecret(raw) then
      return false
    end
  else
    questID = SafeNum(b, nil)
    if c == true or c == 1 then
      isActive = true
    elseif c == false or c == 0 or c == nil then
      isActive = false
    elseif type(c) == "number" and IsSecret(c) then
      return false
    end
  end
  if not questID or questID <= 0 then
    return false
  end
  return not isActive
end

Slots.SlotShowsQuestBang = SlotShowsQuestBang

local function EnsureQuestBang(btn)
  if not btn then
    return nil
  end
  if btn._bbQuestBang then
    return btn._bbQuestBang
  end
  if not btn._bbNative and InCombatLockdown and InCombatLockdown() then
    return nil
  end
  local tex
  pcall(function()
    tex = btn:CreateTexture(nil, "OVERLAY", nil, 2)
    btn._bbQuestBang = tex
  end)
  return btn._bbQuestBang
end

local function SyncQuestBang(btn, bag, slot)
  if not btn then
    return
  end
  local show = SlotShowsQuestBang(bag, slot)
  if btn.IconQuestTexture then
    pcall(function()
      btn.IconQuestTexture:Hide()
    end)
  end
  local tex = btn._bbQuestBang
  if show and not tex then
    tex = EnsureQuestBang(btn)
  end
  if not tex then
    return
  end
  if not show then
    pcall(function()
      tex:Hide()
    end)
    return
  end
  pcall(function()
    -- The texture file the game's own bags use. Not SetAtlas: it does not raise for a missing atlas and then draws
    -- nothing (#104).
    tex:SetTexture(QuestBangTexturePath())
    -- Sized like the game's IconQuestTexture (37x38 on a 37 slot, anchored TOP): the file is a whole-slot overlay
    -- with the "!" in its corner; shrunk into a small square it shows as a tiny box.
    local w = btn.GetWidth and tonumber((btn:GetWidth())) or 0
    if w <= 0 then
      w = SLOT
    end
    if tex.ClearAllPoints then
      tex:ClearAllPoints()
      tex:SetPoint("TOP", btn, "TOP", 0, 0)
    end
    if tex.SetSize then
      tex:SetSize(w, w * 38 / 37)
    end
    tex:Show()
  end)
end

Slots.SyncQuestBang = SyncQuestBang

--- noNormalize: the caller (Slots.Place, Layout.RefreshLight) normalizes once after the last visual change.
function Slots.SyncVisual(btn, bag, slot, noNormalize)
  if not btn then
    return
  end
  if btn._bbNative then
    BetterBackpack.Modules.NativeSlots.Prepare(btn, bag, slot)
  end
  pcall(function()
    local info = Slots.Info(bag, slot)
    local icon = btn.icon or btn.Icon
    local tex = ResolveIconTexture(info, bag, slot)
    EnsureSlotBackground(btn)
    local slotKey = tostring(bag) .. ":" .. tostring(slot)
    local itemKey = info and (info.itemID or info.hyperlink) or nil
    if itemKey ~= nil and IsSecret(itemKey) then
      itemKey = "sec:" .. slotKey
    elseif itemKey ~= nil then
      itemKey = tostring(itemKey)
    else
      itemKey = slotKey
    end
    if not info and not tex then
      btn._bbIconKey = nil
      if icon then
        icon:SetTexture(nil)
        icon:SetTexCoord(0, 1, 0, 1)
        icon:Hide()
      end
      if btn.SlotBackground then
        btn.SlotBackground:Show()
      end
      if btn.IconBorder then
        btn.IconBorder:Hide()
      end
      local fs = EnsureCountFs(btn)
      if fs then
        fs:SetText("")
        fs:Hide()
      end
      Corner.Hide(btn)
      for _, key in ipairs(Slots.K.overlay) do
        local r = btn[key]
        if r and r.Hide then
          r:Hide()
        end
      end
      SyncBevelChrome(btn, false)
      Slots.SyncCooldown(btn, bag, slot)
      if Slots.Normalize and not noNormalize then
        Slots.Normalize(btn)
      end
      SyncQuestBang(btn, bag, slot)
      return
    end
    if icon then
      -- Stale recycle: clear when bag:slot / item identity changes before paint.
      if btn._bbIconKey and btn._bbIconKey ~= itemKey then
        icon:SetTexture(nil)
      end
      local painted = false
      if tex ~= nil then
        icon:SetTexture(tex)
        painted = true
      elseif info and info.iconFileID ~= nil then
        -- Forever secret FileID — SetTexture without reading the value.
        local ok = pcall(function()
          icon:SetTexture(info.iconFileID)
        end)
        painted = ok
      end
      if painted then
        icon:SetTexCoord(0, 1, 0, 1)
        icon:SetAlpha(1)
        icon:Show()
        btn._bbIconKey = itemKey
      else
        icon:SetTexture(nil)
        icon:Hide()
        btn._bbIconKey = nil
      end
    end
    if btn.SlotBackground then
      btn.SlotBackground:Show()
    end
    local count = ResolveStackCount(info, bag, slot)
    local fs = EnsureCountFs(btn)
    -- count==1 (quest uniques etc.) → blank; count>1 → always white number.
    if fs then
      fs:SetTextColor(1, 1, 1, 1)
      if type(count) == "number" and count > 1 then
        fs:SetText(tostring(count))
        fs:Show()
      else
        fs:SetText("")
        fs:Hide()
      end
    end
    if info and SetItemButtonQuality and type(info.quality) == "number" and not IsSecret(info.quality) then
      SetItemButtonQuality(btn, info.quality, info.itemID)
    end
    -- Quality border must fill SLOT (SetItemButtonQuality drifts Forever chrome).
    if btn.IconBorder then
      pcall(function()
        btn.IconBorder:ClearAllPoints()
        btn.IconBorder:SetAllPoints(btn)
        btn.IconBorder:SetSize(SLOT, SLOT)
      end)
    end
    -- Re-force white after quality (some builds tint Count).
    if fs and type(count) == "number" and count > 1 then
      fs:SetTextColor(1, 1, 1, 1)
      fs:Show()
    end
    for _, key in ipairs(Slots.K.overlay) do
      local r = btn[key]
      if r then
        pcall(function()
          local hasArt = false
          local t = r.GetTexture and r:GetTexture()
          if t ~= nil and not IsSecret(t) and t ~= "" and t ~= 0 then
            hasArt = true
          end
          if not hasArt and r.GetAtlas then
            local a = r:GetAtlas()
            if type(a) == "string" and a ~= "" and not IsSecret(a) then
              hasArt = true
            end
          end
          r:ClearAllPoints()
          r:SetAllPoints(btn)
          if r.SetSize then
            r:SetSize(SLOT, SLOT)
          end
          if not hasArt then
            r:Hide()
          end
        end)
      end
    end
    pcall(Corner.Update, btn, info, bag, slot)
    SyncBevelChrome(btn, true)
    Slots.SyncCooldown(btn, bag, slot)
    if Slots.Normalize and not noNormalize then
      Slots.Normalize(btn)
    end
    SyncBevelChrome(btn, true)
    SyncQuestBang(btn, bag, slot)
  end)
end

function Slots.SyncBevelAfterClick(btn)
  if not btn then
    return
  end
  local occupied = btn._bbBag ~= nil and btn._bbSlot ~= nil and Slots.SlotOccupied(btn._bbBag, btn._bbSlot)
  SyncBevelChrome(btn, occupied and true or false)
end

function Slots.SyncAttrs(btn, bag, slot)
  if not btn or not btn._bbSecure then
    return
  end
  if InCombatLockdown and InCombatLockdown() then
    return
  end
  local Context = BetterBackpack.Modules.Context
  local b, s = Slots.AttrBagSlot(bag, slot)
  if not b or not s then
    return
  end
  local itemStr = b .. " " .. s
  local useMacro = "/use " .. itemStr
  local special = Context and Context.SpecialRmbContext and Context.SpecialRmbContext()
  -- Attribute signature (#56): the same item string and special mode as the last apply = nothing to write. Every other
  -- writer of these attributes (ClearRmbUse, Arm/ClearLmbUse) drops it, and so do parking and a forced re-sync.
  local sig = itemStr .. "|" .. tostring(special)
  if btn._bbAttrSig == sig then
    pcall(btn.RegisterForClicks, btn, "AnyUp", "AnyDown")
    return
  end
  btn._bbAttrSig = nil
  pcall(function()
    btn:RegisterForClicks("AnyUp", "AnyDown")
    btn:SetAttribute("useOnKeyDown", false)
    btn:SetAttribute("bag2", b)
    btn:SetAttribute("slot2", s)
    btn:SetAttribute("bag", b)
    btn:SetAttribute("slot", s)
    btn:SetAttribute("item", itemStr)
    btn:SetAttribute("item2", nil)
    btn:SetAttribute("type1", nil)
    btn:SetAttribute("macrotext1", nil)
    btn:SetAttribute("*type1", nil)
    btn:SetAttribute("*macrotext1", nil)
    -- Merchant/mail/auction windows: clear type2 (insecure Pickup RMB). Bank + normal: "/use <bag> <slot>", which is
    -- the game's own bag click. Never type="item": it equips a wearable even at a bank or vendor (#101) and raises on
    -- an empty slot (#99, e.g. the last clam of a stack).
    local insecure = special == "merchant" or special == "mail" or special == "auction" or special == "ahmodern"
    if insecure then
      btn:SetAttribute("type2", nil)
      btn:SetAttribute("*type2", nil)
      btn:SetAttribute("macrotext2", nil)
      btn:SetAttribute("*macrotext2", nil)
    else
      btn:SetAttribute("type2", "macro")
      btn:SetAttribute("*type2", "macro")
      btn:SetAttribute("macrotext2", useMacro)
      btn:SetAttribute("*macrotext2", useMacro)
    end
    btn._bbAttrSig = sig
  end)
end

function Slots.ClearRmbUse(btn)
  if not btn or not btn.SetAttribute or (InCombatLockdown and InCombatLockdown()) then
    return
  end
  btn._bbAttrSig = nil
  pcall(function()
    btn:SetAttribute("type2", nil)
    btn:SetAttribute("*type2", nil)
    btn:SetAttribute("macrotext2", nil)
    btn:SetAttribute("*macrotext2", nil)
    btn:SetAttribute("item2", nil)
  end)
end

--- true when the button's right-click is armed with the secure bag use
local function HasSecureUse(btn)
  local t2 = btn.GetAttribute and btn:GetAttribute("type2")
  local m2 = btn.GetAttribute and btn:GetAttribute("macrotext2")
  return t2 == "macro" and type(m2) == "string" and m2:find("^/use %-?%d") ~= nil
end
Slots.HasSecureUse = HasSecureUse

function Slots.SyncAllAttrs()
  if InCombatLockdown and InCombatLockdown() then
    return
  end
  for _, btn in pairs(buttons) do
    if btn and btn._bbSecure and btn._bbBag ~= nil and btn._bbSlot ~= nil then
      btn._bbAttrSig = nil -- a forced re-sync really writes (bag open, after combat, special mode changed)
      Slots.SyncAttrs(btn, btn._bbBag, btn._bbSlot)
    end
  end
end

function Slots.ForceRestoreItemUse()
  if InCombatLockdown and InCombatLockdown() then
    return
  end
  for _, btn in pairs(buttons) do
    if btn and btn._bbSecure and btn._bbBag ~= nil and btn._bbSlot ~= nil then
      btn._bbSpecialRmb = nil
      btn._bbAttrSig = nil
      Slots.SyncAttrs(btn, btn._bbBag, btn._bbSlot)
    end
  end
end

local function IsSpellTargetingItem()
  if SpellIsTargeting then
    local ok, v = pcall(SpellIsTargeting)
    if ok and v then
      return true
    end
  end
  if SpellCanTargetItem then
    local ok, v = pcall(SpellCanTargetItem)
    if ok and v then
      return true
    end
  end
  if GetCursorInfo then
    local ok, kind = pcall(GetCursorInfo)
    if ok and kind == "spell" then
      return true
    end
  end
  return false
end

local function ArmLmbUse(self)
  if not self or (InCombatLockdown and InCombatLockdown()) then
    return
  end
  local b, s = Slots.AttrBagSlot(self._bbBag, self._bbSlot)
  if not b or not s then
    return
  end
  local useMacro = string.format("/use %d %d", b, s)
  self._bbAttrSig = nil
  pcall(function()
    self:SetAttribute("type1", "macro")
    self:SetAttribute("macrotext1", useMacro)
    self:SetAttribute("*type1", "macro")
    self:SetAttribute("*macrotext1", useMacro)
  end)
end

local function ClearLmbUse(self)
  if not self or (InCombatLockdown and InCombatLockdown()) then
    return
  end
  self._bbAttrSig = nil
  pcall(function()
    self:SetAttribute("type1", nil)
    self:SetAttribute("macrotext1", nil)
    self:SetAttribute("*type1", nil)
    self:SetAttribute("*macrotext1", nil)
  end)
end

-- Drag-teach: which bag slot / lane the item on the cursor was picked up from.
local dragSrc

local function CursorItemID()
  if not GetCursorInfo then
    return nil
  end
  local ok, kind, id = pcall(GetCursorInfo)
  if ok and kind == "item" then
    return Slots.SafeNum(id) or true
  end
  return nil
end

function Slots.GetDragSource()
  return dragSrc
end

function Slots.ClearDragSource()
  dragSrc = nil
end

function Slots.SetDragSource(src)
  dragSrc = src
end

function Slots.ItemLink(bag, slot)
  local link
  if C_Container and C_Container.GetContainerItemLink then
    local ok, res = pcall(C_Container.GetContainerItemLink, bag, slot)
    if ok then
      link = res
    end
  elseif GetContainerItemLink then
    local ok, res = pcall(GetContainerItemLink, bag, slot)
    if ok then
      link = res
    end
  end
  if type(link) ~= "string" or IsSecret(link) then
    return nil
  end
  return link
end

local function ChatEditActive()
  if ChatEdit_GetActiveWindow then
    local ok, eb = pcall(ChatEdit_GetActiveWindow)
    if ok and eb then
      return true
    end
  end
  if ChatFrameUtil and ChatFrameUtil.GetActiveWindow then
    local ok, eb = pcall(ChatFrameUtil.GetActiveWindow)
    if ok and eb then
      return true
    end
  end
  return false
end

--- Shift / Ctrl link + dress-up, same path as ContainerFrameItemButton (chat box open or not).
function Slots.InsertChatLink(link)
  if type(link) ~= "string" then
    return false
  end
  local fns = {
    ChatEdit_InsertLink,
    ChatFrameUtil and ChatFrameUtil.InsertLink,
  }
  for i = 1, #fns do
    if type(fns[i]) == "function" then
      local ok, res = pcall(fns[i], link)
      if ok and res then
        return true
      end
    end
  end
  return false
end

local function Modified(kind, fallback)
  if IsModifiedClick then
    local ok, res = pcall(IsModifiedClick, kind)
    if ok then
      return res and true or false
    end
  end
  return fallback and fallback() or false
end

--- unlocked stack count of a slot, or nil
local function SplittableCount(b, s)
  local info
  if C_Container and C_Container.GetContainerItemInfo then
    local ok, res = pcall(C_Container.GetContainerItemInfo, b, s)
    info = ok and type(res) == "table" and res or nil
  end
  if not info or info.isLocked then
    return nil
  end
  return SafeNum(info.stackCount)
end

local function SplitStack(self, b, s)
  local count = SplittableCount(b, s)
  -- A merged icon stands for several stacks: split the largest one, not only the one behind the icon (#103).
  local SM = BetterBackpack.Modules.StackMerge
  if type(self._bbMergedStacks) == "number" and self._bbMergedStacks > 1 and SM and SM.CollectMergeGroup then
    for _, e in ipairs(SM.CollectMergeGroup(b, s, self._bbMergedFrom) or {}) do
      local c = SplittableCount(e.bag, e.slot)
      if c and c > (count or 0) then
        b, s, count = e.bag, e.slot, c
      end
    end
  end
  if not count or count < 2 then
    return false
  end
  self.SplitStack = function(_, split)
    Slots._bbSplitItem = Slots.ItemIDForBagSlot and Slots.ItemIDForBagSlot(b, s) or nil
    if C_Container and C_Container.SplitContainerItem then
      pcall(C_Container.SplitContainerItem, b, s, split)
    elseif SplitContainerItem then
      pcall(SplitContainerItem, b, s, split)
    end
    dragSrc = nil
  end
  if StackSplitFrame and StackSplitFrame.OpenStackSplitFrame then
    return pcall(StackSplitFrame.OpenStackSplitFrame, StackSplitFrame, count, self, "BOTTOMRIGHT", "TOPRIGHT")
  end
  if OpenStackSplitFrame then
    return pcall(OpenStackSplitFrame, count, self, "BOTTOMRIGHT", "TOPRIGHT")
  end
  return false
end

--- Modified LMB on a bag item. True = handled natively, do not pick the item up.
local function HandleModifiedLmb(self)
  local shift = IsShiftKeyDown and IsShiftKeyDown()
  local ctrl = IsControlKeyDown and IsControlKeyDown()
  local alt = IsAltKeyDown and IsAltKeyDown()
  if not (shift or ctrl or alt) then
    return false
  end
  local b, s = self._bbBag, self._bbSlot
  if b == nil or s == nil then
    return false
  end
  local link = Slots.ItemLink(b, s)
  if link then
    if Modified("CHATLINK", function() return shift end) and ChatEditActive() and Slots.InsertChatLink(link) then
      return true
    end
    if HandleModifiedItemClick then
      local ok, res = pcall(HandleModifiedItemClick, link)
      if ok and res then
        return true
      end
    end
  end
  if Modified("SPLITSTACK", function() return shift end) and not CursorItemID() then
    if SplitStack(self, b, s) then
      return true
    end
  end
  return false
end

local function WireScripts(btn)
  if btn._bbWired then
    if not (InCombatLockdown and InCombatLockdown()) then
      btn:RegisterForClicks("AnyUp", "AnyDown")
    end
    return
  end
  btn._bbWired = true
  -- Moving items is allowed in combat (C_Container.PickupContainerItem is not protected); only the lane-teach
  -- branch (saved settings + relayout) waits for the end of combat.
  local function pickup(self)
    local inCombat = InCombatLockdown and InCombatLockdown()
    if IsSpellTargetingItem() then
      return
    end
    -- A bag closed in combat is only transparent (its protected buttons cannot be hidden): never pick up or drop
    -- through it (#106).
    local shell = BetterBackpack.Modules.Layout
    if shell and shell.IsBagFrameVisible and not shell.IsBagFrameVisible() then
      return
    end
    local b, s = self._bbBag, self._bbSlot
    if not b or not s then
      return
    end
    local Layout = BetterBackpack.Modules.Layout
    local held = CursorItemID()
    -- Our item dropped on an item in another lane = teach that lane, no swap.
    if not inCombat and held and dragSrc and self._bbLane and dragSrc.lane ~= self._bbLane
        and (held == true or held == dragSrc.itemID)
        and Layout and Layout.DropOnLane and Layout.DropOnLane(self._bbLane)
    then
      return
    end
    local idBefore = Slots.ItemIDForBagSlot(b, s)
    if C_Container and C_Container.PickupContainerItem then
      pcall(C_Container.PickupContainerItem, b, s)
    elseif PickupContainerItem then
      pcall(PickupContainerItem, b, s)
    end
    local now = CursorItemID()
    local itemID = idBefore
    if not itemID and now and now ~= true then
      itemID = now
    end
    if now or idBefore then
      dragSrc = { bag = b, slot = s, lane = self._bbLane, itemID = itemID }
    else
      dragSrc = nil
    end
    if Layout and Layout.SetDropHints then
      pcall(Layout.SetDropHints, dragSrc ~= nil)
    end
  end
  btn:RegisterForClicks("AnyUp", "AnyDown")
  btn:RegisterForDrag("LeftButton")
  btn:SetScript("OnDragStart", pickup)
  btn:SetScript("OnReceiveDrag", pickup)
  if btn.HookScript then
    btn:HookScript("OnMouseDown", function(self, button)
      if self.StopAnimating then
        pcall(self.StopAnimating, self)
      end
      -- Flush waiting Trash stacks on click, but not while picking up (would fight the cursor).
      if button == "LeftButton" and not CursorItemID() then
        local Trash = BetterBackpack.Modules.Trash
        if Trash and Trash.FlushOnClick and not (InCombatLockdown and InCombatLockdown()) then
          Trash.FlushOnClick()
        end
      end
      local Context = BetterBackpack.Modules.Context
      -- Merchant/mail/auction clear type2. Bank keeps the secure /use.
      if button == "RightButton" and Context and Context.NeedsInsecureSpecialRmb
          and (Context.NeedsInsecureSpecialRmb() or Context.NeedsGroupDeposit(self)) then
        Slots.ClearRmbUse(self)
        self._bbSpecialRmb = true
        self._bbShiftDown = (IsShiftKeyDown and IsShiftKeyDown()) or false
        return
      end
      if button ~= "LeftButton" then
        return
      end
      self._bbLmbDown = true
      if IsSpellTargetingItem() then
        self._bbSpellTarget = true
        ArmLmbUse(self)
      end
    end)
    -- PreClick always runs before the secure action: a window opened since the last sync never gets the secure use.
    btn:HookScript("PreClick", function(self, button)
      local Context = BetterBackpack.Modules.Context
      if button == "RightButton" and Context and Context.NeedsInsecureSpecialRmb
          and (Context.NeedsInsecureSpecialRmb() or Context.NeedsGroupDeposit(self)) then
        Slots.ClearRmbUse(self)
      end
    end)
    btn:HookScript("OnMouseUp", function(self, button)
      local Context = BetterBackpack.Modules.Context
      if button == "RightButton" then
        if self._bbSpecialRmb or (Context and Context.NeedsInsecureSpecialRmb
            and (Context.NeedsInsecureSpecialRmb() or Context.NeedsGroupDeposit(self))) then
          if Context and Context.TrySpecialRmb then
            Context.TrySpecialRmb(self)
          end
        end
        self._bbSpecialRmb = nil
        self._bbShiftDown = nil
        -- Use/learn leaves UI-Quickslot2 NormalTexture stuck on the icon.
        if C_Timer and C_Timer.After then
          C_Timer.After(0, function()
            Slots.SyncBevelAfterClick(self)
          end)
        else
          Slots.SyncBevelAfterClick(self)
        end
        return
      end
      local shell = BetterBackpack.Modules.Layout
      local closed = shell and shell.IsBagFrameVisible and not shell.IsBagFrameVisible()
      if button == "LeftButton" and self._bbLmbDown and not self._bbDragging and not closed then
        if self._bbSpellTarget then
          if C_Timer and C_Timer.After then
            C_Timer.After(0, function()
              ClearLmbUse(self)
              self._bbSpellTarget = nil
              Slots.SyncBevelAfterClick(self)
            end)
          else
            ClearLmbUse(self)
            self._bbSpellTarget = nil
            Slots.SyncBevelAfterClick(self)
          end
        elseif CursorItemID() or not HandleModifiedLmb(self) then
          pickup(self)
        end
      end
      self._bbLmbDown = nil
      self._bbDragging = nil
      if C_Timer and C_Timer.After then
        C_Timer.After(0, function()
          Slots.SyncBevelAfterClick(self)
        end)
      else
        Slots.SyncBevelAfterClick(self)
      end
    end)
    btn:HookScript("OnDragStart", function(self)
      self._bbDragging = true
    end)
  end
  btn:SetScript("OnEnter", function(self)
    if not self._bbBag or not self._bbSlot then
      return
    end
    -- Invisible shell of a closed bag: no tooltip.
    local LayoutMod = BetterBackpack.Modules.Layout
    if LayoutMod and LayoutMod.IsBagFrameVisible and not LayoutMod.IsBagFrameVisible() then
      return
    end
    if self._bbSecure and not (InCombatLockdown and InCombatLockdown()) then
      Slots.SyncAttrs(self, self._bbBag, self._bbSlot)
    end
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    pcall(GameTooltip.SetBagItem, GameTooltip, self._bbBag, self._bbSlot)
    if self.BagIndicator and self.BagIndicator.Hide then
      self.BagIndicator:Hide()
    end
    local Context = BetterBackpack.Modules.Context
    local ctx = Context and Context.SpecialRmbContext and Context.SpecialRmbContext()
    GameTooltip:AddLine(" ", 1, 1, 1, 0)
    if ctx == "merchant" then
      GameTooltip:AddLine(T("RMB = sell to vendor"), 0.2, 1, 0.4, true)
    elseif ctx == "mail" then
      GameTooltip:AddLine(T("RMB = attach to mail"), 0.2, 1, 0.4, true)
    elseif ctx == "auction" then
      GameTooltip:AddLine(T("RMB = put in auction"), 0.2, 1, 0.4, true)
    elseif ctx == "ahmodern" then
      GameTooltip:AddLine(T("RMB = pick up for the auction house"), 0.2, 1, 0.4, true)
    elseif ctx == "bank" then
      local many = self._bbMergedStacks and self._bbMergedStacks > 1
      GameTooltip:AddLine(T(many and "RMB = deposit all merged stacks" or "RMB = deposit to bank"), 0.2, 1, 0.4, true)
    else
      GameTooltip:AddLine(T("RMB = use / learn"), 0.6, 0.8, 1, true)
    end
    if self._bbMergedStacks and self._bbMergedStacks > 1 then
      if ctx == "merchant" then
        GameTooltip:AddLine(T("RMB = sell all merged stacks"), 0.2, 1, 0.4, true)
      elseif ctx == "mail" then
        GameTooltip:AddLine(T("RMB = attach all merged stacks"), 0.2, 1, 0.4, true)
      elseif ctx == "auction" then
        GameTooltip:AddLine(T("RMB = auction first stack (AH holds one)"), 0.2, 1, 0.4, true)
      end
    end
    GameTooltip:Show()
  end)
  btn:SetScript("OnLeave", function(self)
    GameTooltip:Hide()
    local L = BetterBackpack.Modules.Layout
    if L and L.GetBagFocus and L.SetBagFocus and L.IsShown and L.IsShown() then
      local focus = L.GetBagFocus()
      if focus ~= nil then
        pcall(L.SetBagFocus, focus)
      end
    end
  end)
end

local function MakeVisualOnly(name, parent)
  local btn
  pcall(function()
    btn = CreateFrame("ItemButton", name, parent, "ItemButtonTemplate")
  end)
  if btn then
    btn:SetSize(SLOT, SLOT)
    btn:SetScale(1)
    EnsureSlotBackground(btn)
  end
  if not btn then
    btn = CreateFrame("Button", name, parent)
    btn:SetSize(SLOT, SLOT)
    EnsureSlotBackground(btn)
    local icon = btn:CreateTexture(nil, "BORDER")
    icon:SetAllPoints()
    btn.icon = icon
    btn.Icon = icon
    local count
    pcall(function()
      count = btn:CreateFontString(nil, "OVERLAY", "NumberFontNormalSmall")
    end)
    if not count then
      count = btn:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    end
    count:SetPoint("BOTTOMRIGHT", -3, 2)
    btn.Count = count
    ApplyItemButtonArt(btn)
  end
  EnsureCooldown(btn)
  EnsureQuestBang(btn)
  btn._bbSecure = false
  return btn
end

function Slots.Acquire(bag, slot)
  local key = Slots.BagSlotKey(bag, slot)
  local btn = buttons[key]
  if Slots.Native() then
    btn = btn or BetterBackpack.Modules.NativeSlots.Create(bag, slot, key)
    if btn then
      btn._bbBag, btn._bbSlot = bag, slot
      buttons[key] = btn
    end
    return btn
  end
  local inCombat = InCombatLockdown and InCombatLockdown()
  if btn and not btn._bbSecure and not inCombat then
    pcall(function()
      btn:SetAlpha(0)
      btn:EnableMouse(false)
      btn:ClearAllPoints()
      btn:SetPoint("TOPLEFT", UIParent, "TOPLEFT", -5000, 0)
      btn:SetParent(EnsureHost())
    end)
    buttons[key] = nil
    btn._bbPlParent, btn._bbAttrSig = nil, nil
    btn = nil
  end
  if btn then
    if not btn._bbPlaced then
      btn._bbAttrSig = nil -- re-acquired from the parked state: write the use attributes again (#56)
    end
    if not inCombat and btn._bbSecure then
      Slots.SyncAttrs(btn, bag, slot)
    end
    btn._bbBag = bag
    btn._bbSlot = slot
    return btn
  end
  local parent = EnsureHost()
  local name = "BetterBackpackSlot_" .. tostring(key):gsub("[^%w]", "_")
  if inCombat then
    btn = MakeVisualOnly(name .. "V", parent)
    btn._bbProxy = true
    btn._bbBag = bag
    btn._bbSlot = slot
    WireScripts(btn)
    buttons[key] = btn
    return btn
  end
  local isSecure = false
  pcall(function()
    btn = CreateFrame("Button", name, parent, "SecureActionButtonTemplate")
    isSecure = btn ~= nil
  end)
  if not btn then
    btn = MakeVisualOnly(name, parent)
    isSecure = false
  else
    btn:SetSize(SLOT, SLOT)
    EnsureSlotBackground(btn)
    local icon = btn:CreateTexture(nil, "BORDER")
    icon:SetAllPoints()
    btn.icon = icon
    btn.Icon = icon
    local count
    pcall(function()
      count = btn:CreateFontString(nil, "OVERLAY", "NumberFontNormalSmall")
    end)
    if not count then
      count = btn:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    end
    count:SetPoint("BOTTOMRIGHT", -3, 2)
    btn.Count = count
    ApplyItemButtonArt(btn)
    EnsureCooldown(btn)
    EnsureQuestBang(btn)
  end
  btn._bbSecure = isSecure and true or false
  btn._bbProxy = true
  btn._bbBag = bag
  btn._bbSlot = slot
  btn._bbWired = nil
  WireScripts(btn)
  if isSecure then
    Slots.SyncAttrs(btn, bag, slot)
    pcall(Slots.MH.Add, btn)
  end
  buttons[key] = btn
  return btn
end

function Slots.Get(bag, slot)
  return buttons[Slots.BagSlotKey(bag, slot)]
end

--- Arm / park every slot button of the bag (name kept from 1.4.x). A closed bag is kept shown at alpha 0 (warm shell);
--- its slot buttons would swallow clicks (and use or pick up items) wherever the bag was last drawn.
--- Secure button registered with the secure handler (Slots.MH): mouse stays ON, parked = Hidden, armed = Shown (the
--- state driver shows them again at combat start, so a bag opened with the bag key in combat works without any
--- protected call from Lua). Other buttons (no handler, visual-only): mouse on / off as in 1.4.1.
--- Protected buttons: out of combat only (the regen sync calls it again). Returns false in combat.
function Slots.SetAllMouse(on)
  on = on and true or false
  if Slots.Native() then
    return true -- the bag and its buttons are really shown / hidden: nothing to arm
  end
  if InCombatLockdown and InCombatLockdown() then
    return false
  end
  Slots._bbMouseOn = on
  for _, btn in pairs(buttons) do
    if btn and btn.EnableMouse then
      if btn._bbSecure and btn._bbMHRef then
        if btn._bbPlaced then
          pcall(btn.EnableMouse, btn, true)
          if on then
            pcall(btn.Show, btn)
          else
            pcall(btn.Hide, btn)
          end
        else
          pcall(btn.EnableMouse, btn, false) -- unused button parked in the off-screen host
        end
      else
        pcall(btn.EnableMouse, btn, (on and btn._bbPlaced) and true or false)
        if btn.Show and not btn._bbSecure then
          pcall(btn.Show, btn)
        end
      end
    end
  end
  return true
end

--- Diagnostics (/bb slots): what every slot button looks like right now.
function Slots.Diag()
  local d = { total = 0, secure = 0, proxy = 0, native = 0, placed = 0, shown = 0, mouse = 0, usable = 0, driver = false, refs = 0 }
  d.driver = Slots.MH.frame ~= nil
  d.refs = Slots.MH.n or 0
  for _, btn in pairs(buttons) do
    if btn then
      d.total = d.total + 1
      if btn._bbNative then
        d.native = d.native + 1
      elseif btn._bbSecure then
        d.secure = d.secure + 1
      else
        d.proxy = d.proxy + 1
      end
      if btn._bbPlaced then
        d.placed = d.placed + 1
        local shown = btn.IsShown and btn:IsShown() and true or false
        local mouse = btn.IsMouseEnabled and btn:IsMouseEnabled() and true or false
        if shown then
          d.shown = d.shown + 1
        end
        if mouse then
          d.mouse = d.mouse + 1
        end
        if shown and mouse and btn._bbSecure and HasSecureUse(btn) then
          d.usable = d.usable + 1
        end
      end
    end
  end
  return d
end

--- Counters for the combat timeline (#70): placed buttons, how many of them are shown and mouse-enabled, how many
--- buttons are registered with the secure driver. No allocation; one pass over the buttons.
function Slots.CombatCounts()
  local placed, shown, mouse = 0, 0, 0
  for _, btn in pairs(buttons) do
    if btn and btn._bbPlaced then
      placed = placed + 1
      if btn.IsShown and btn:IsShown() then
        shown = shown + 1
      end
      if btn.IsMouseEnabled and btn:IsMouseEnabled() then
        mouse = mouse + 1
      end
    end
  end
  return placed, shown, mouse
end

--- What the secure state driver last reported: its "state-bbcombat" attribute ("1" in combat, "0" out of it), "-" when
--- no driver exists (created in combat / unsupported client).
function Slots.DriverState()
  local h = Slots.MH.frame
  if not h then
    return "-"
  end
  local ok, v = pcall(h.GetAttribute, h, "state-bbcombat")
  if ok and v ~= nil then
    return tostring(v)
  end
  return "?"
end

--- True when every placed button already matches the wanted state (cheap check for the regular refresh).
function Slots.ArmedMatches(on)
  on = on and true or false
  if Slots.Native() then
    return true
  end
  for _, btn in pairs(buttons) do
    if btn and btn._bbPlaced then
      local mouse = btn.IsMouseEnabled and btn:IsMouseEnabled() and true or false
      if btn._bbSecure and btn._bbMHRef then
        local shown = btn.IsShown and btn:IsShown() and true or false
        if shown ~= on or not mouse then
          return false
        end
      elseif mouse ~= on then
        return false
      end
    end
  end
  return true
end

--- Visual-only buttons (created in combat or without the secure template) cannot use items; a layout out of combat
--- replaces them with real secure buttons.
function Slots.HasProxies()
  if Slots.Native() then
    return false
  end
  for _, btn in pairs(buttons) do
    if btn and not btn._bbSecure then
      return true
    end
  end
  return false
end

function Slots.ForEach(fn)
  for key, btn in pairs(buttons) do
    fn(btn, key)
  end
end

function Slots.CountSecure()
  local n, attrs = 0, 0
  for _, btn in pairs(buttons) do
    if btn and btn._bbSecure then
      n = n + 1
      if HasSecureUse(btn) then
        attrs = attrs + 1
      end
    end
  end
  return n, attrs
end

function Slots.PreCreate()
  if preCreated then
    return true
  end
  if InCombatLockdown and InCombatLockdown() then
    return false
  end
  EnsureHost()
  local ranges = Slots.BagRanges()
  for i = 1, #ranges do
    local bag, n = ranges[i].bag, ranges[i].slots
    for slot = 1, n do
      local btn = Slots.Acquire(bag, slot)
      Slots.SyncAttrs(btn, bag, slot)
    end
  end
  preCreated = true
  return true
end

function Slots.IsPreCreated()
  return preCreated
end

-- One grid size for every category (ItemButtonTemplate / quality border drift).
local function NormalizeSlotVisual(btn)
  if not btn then
    return
  end
  EnsureSlotBackground(btn)
  -- Size/scale/hit-rect of a secure button are protected: never touch them in combat lockdown
  -- (cooldown refreshes call this on every SPELL_UPDATE_COOLDOWN). They are re-applied after combat.
  if btn._bbNative or not (InCombatLockdown and InCombatLockdown()) then
    pcall(function()
      btn:SetScale(1)
      if btn.SetIgnoreParentScale then
        btn:SetIgnoreParentScale(false)
      end
      btn:SetSize(SLOT, SLOT)
      btn:SetWidth(SLOT)
      btn:SetHeight(SLOT)
      if btn.SetHitRectInsets then
        btn:SetHitRectInsets(0, 0, 0, 0)
      end
    end)
  end
  if btn.SlotBackground then
    pcall(function()
      btn.SlotBackground:ClearAllPoints()
      btn.SlotBackground:SetAllPoints(btn)
      btn.SlotBackground:Show()
    end)
  end
  local occupied = btn._bbBag ~= nil and btn._bbSlot ~= nil and (Slots.SlotOccupied and Slots.SlotOccupied(btn._bbBag, btn._bbSlot))
  local ic = btn.icon or btn.Icon or btn.IconTexture
  if ic then
    pcall(function()
      ic:ClearAllPoints()
      ic:SetPoint("TOPLEFT", btn, "TOPLEFT", 0, 0)
      ic:SetPoint("BOTTOMRIGHT", btn, "BOTTOMRIGHT", 0, 0)
      ic:SetSize(SLOT, SLOT)
      -- ItemButtonTemplate icon: full texture in BORDER (bevel NormalTexture draws over it).
      ic:SetTexCoord(0, 1, 0, 1)
      if ic.SetDrawLayer then
        ic:SetDrawLayer("BORDER", 0)
      end
      ic:SetAlpha(1)
      -- Empty after sell: keep icon hidden (Show revived a lit empty cell until DoLayout).
      if occupied then
        ic:Show()
      else
        ic:Hide()
      end
    end)
  end
  -- State art keeps ItemButtonTemplate geometry (64×64 bevel centered), never squashed to SLOT.
  PlaceItemButtonArt(btn)
  -- Quality border + overlays must fill SLOT (no GrabTex inset black square).
  if btn.IconBorder then
    pcall(function()
      btn.IconBorder:ClearAllPoints()
      btn.IconBorder:SetAllPoints(btn)
      btn.IconBorder:SetSize(SLOT, SLOT)
      if not occupied then
        btn.IconBorder:Hide()
      end
    end)
  end
  for _, key in ipairs(Slots.K.clear) do
    local r = btn[key]
    if r and r.ClearAllPoints then
      pcall(function()
        r:ClearAllPoints()
        r:SetAllPoints(btn)
        if r.SetSize then
          r:SetSize(SLOT, SLOT)
        end
        if key == "IconOverlay" or key == "IconOverlay2" then
          local hasArt = false
          local t = r.GetTexture and r:GetTexture()
          if t ~= nil and not IsSecret(t) and t ~= "" and t ~= 0 then
            hasArt = true
          end
          if not hasArt and r.GetAtlas then
            local a = r:GetAtlas()
            if type(a) == "string" and a ~= "" and not IsSecret(a) then
              hasArt = true
            end
          end
          if not hasArt then
            r:Hide()
          end
        end
      end)
    end
  end
  if btn.Count then
    pcall(function()
      btn.Count:ClearAllPoints()
      btn.Count:SetPoint("BOTTOMRIGHT", btn, "BOTTOMRIGHT", -3, 2)
    end)
  end
  if btn.cooldown or btn.Cooldown then
    pcall(function()
      local cd = btn.cooldown or btn.Cooldown
      cd:ClearAllPoints()
      cd:SetAllPoints(btn)
    end)
  end
  pcall(function()
    if btn.StopAnimating then
      btn:StopAnimating()
    end
    local flash = btn.flash or btn.Flash
    if flash and flash.Hide then
      flash:Hide()
      flash:SetAlpha(0)
    end
  end)
  -- Occupied slots: hide Quickslot bevel (white square after click/use).
  SyncBevelChrome(btn, occupied and true or false)
end

function Slots.Normalize(btn)
  NormalizeSlotVisual(btn)
end

function Slots.Place(btn, parent, x, y, shown)
  if not btn then
    return
  end
  if Slots.Native() then
    BetterBackpack.Modules.NativeSlots.Place(btn, parent or EnsureHost(), x, y, shown)
    return
  end
  local inCombat = InCombatLockdown and InCombatLockdown()
  if shown == nil then
    shown = true
  end
  pcall(function()
    parent = parent or EnsureHost()
    parent:Show()
    btn:Show()
    -- Re-parent and re-anchor only when the place changed (#56); ParkUnused / Acquire keep these fields true.
    local py = -y
    if btn._bbPlParent ~= parent or btn._bbPlX ~= x or btn._bbPlY ~= py then
      btn._bbPlParent = nil
      btn:SetParent(parent)
      btn:ClearAllPoints()
      -- TOPLEFT + explicit 37×37 (dual-anchor stretched some ItemButtons unevenly).
      btn:SetPoint("TOPLEFT", parent, "TOPLEFT", x, py)
      btn._bbPlParent, btn._bbPlX, btn._bbPlY = parent, x, py
    end
    -- No SetFrameStrata on slot buttons (Forever BLOCKED noise).
    local base = (parent.GetFrameLevel and parent:GetFrameLevel()) or 1
    btn:SetFrameLevel(base + 80)
    local mouseOn = shown and (btn._bbSecure or not inCombat)
    btn:EnableMouse(mouseOn and true or false)
    btn._bbPlaced = shown and true or false
    if shown then
      btn:SetAlpha(1)
      btn:Show()
      -- One Normalize per Place, after the last visual change (SyncVisual, quality border, attributes): it fixes the
      -- Forever chrome drift SetItemButtonQuality leaves behind.
      Slots.SyncVisual(btn, btn._bbBag, btn._bbSlot, true)
      btn:SetAlpha(1)
      btn:Show()
      if btn._bbSecure and not inCombat then
        Slots.SyncAttrs(btn, btn._bbBag, btn._bbSlot)
      end
      NormalizeSlotVisual(btn)
      SyncQuestBang(btn, btn._bbBag, btn._bbSlot)
    else
      btn:SetAlpha(0)
      btn:EnableMouse(false)
      btn:Show()
      NormalizeSlotVisual(btn)
    end
  end)
end

function Slots.ParkUnused(used)
  if Slots.Native() then
    BetterBackpack.Modules.NativeSlots.ParkUnused(buttons, used)
    return
  end
  local inCombat = InCombatLockdown and InCombatLockdown()
  for _, btn in pairs(buttons) do
    if not used[btn] then
      if btn._bbPlaced then
        btn._bbAttrSig = nil -- parked: the next Acquire writes the use attributes again (#56)
      end
      btn._bbPlaced = false
      pcall(function()
        btn:SetAlpha(0)
        btn:EnableMouse(false)
        if not inCombat or not btn._bbSecure then
          local h = EnsureHost()
          -- Already parked there (the last Place / ParkUnused left it at the host's corner): nothing to move.
          if btn._bbPlParent ~= h or btn._bbPlX ~= 0 or btn._bbPlY ~= 0 then
            btn._bbPlParent = nil
            btn:ClearAllPoints()
            btn:SetPoint("TOPLEFT", h, "TOPLEFT", 0, 0)
            btn:SetParent(h)
            btn._bbPlParent, btn._bbPlX, btn._bbPlY = h, 0, 0
          end
        end
      end)
    end
  end
end

Slots.SLOT = SLOT
