--[[
  Seekwell.QuestNeeds — the "Quest items" page of the browser and /sw needs (issue #81): the items your active quests
  still ask for (item objectives that are not finished), with the top drop sources from Seekwell's data. Click a row to open
  the item (the Search page, which pins it when "Pin the selection" is on); the Pin button puts the hunt on the map.
  The quest log is read with C_QuestLog (GetNumQuestLogEntries / GetInfo / GetQuestObjectives) and, without it, the classic
  calls (GetQuestLogTitle / GetQuestLogLeaderBoard). An objective names its item only as text, in either of the client's
  two shapes ("Linen Cloth: 3/8" or, as WoW Forever prints it, "3/8 Linen Cloth"), so the id is found by name: the client's
  GetItemInfoInstant(name), then an exact name match (case, apostrophes, plural "s") in Tinny's Classic items, the ForeverDB
  items and the rest of the search names; an item that does not resolve is still listed (no click, no source claim).
  No polling: the page reads the log when it opens and after QUEST_LOG_UPDATE / PLAYER_REGEN_ENABLED (debounced, only while the page is shown).
]]

Seekwell = Seekwell or {}
local Q = {}
Seekwell.QuestNeeds = Q

local T = Seekwell.Lang.T
local MAX_LOG, MAX_ROWS, SOURCES, DEBOUNCE, MISS_SECONDS = 40, 15, 3, 1, 20
local ROW_H = 46
local sec, header, note, empty, more
local rows = {} -- pooled row buttons
local view -- last computed model
local ev, queued
local nameCache = {} -- lower-case name -> { id, how }, or { t = time } for a recent miss

local function G(name)
  return rawget(_G, name)
end

local function Sec()
  return Seekwell.Secret
end

local function Now()
  return tonumber(Sec().Get(G("GetTime"))) or 0
end

-- reading the quest log ------------------------------------------------------------------------------

--- Quests of the log: { {id, index, title} } (headers and hidden quests left out).
function Q.Entries()
  local out = {}
  local S = Sec()
  local ql = G("C_QuestLog")
  if type(ql) == "table" and ql.GetNumQuestLogEntries and ql.GetInfo then
    local n = tonumber(S.Get(ql.GetNumQuestLogEntries)) or 0
    for i = 1, math.min(n, MAX_LOG) do
      local ok, info = pcall(ql.GetInfo, i)
      local id = ok and type(info) == "table" and tonumber(S.Plain(info.questID)) or nil
      if id and id > 0 and not S.Plain(info.isHeader) and not S.Plain(info.isHidden) then
        out[#out + 1] = { id = id, index = i, title = S.Str(info.title) }
      end
    end
    return out
  end
  local num, get = G("GetNumQuestLogEntries"), G("GetQuestLogTitle")
  if num and get then
    local n = tonumber(S.Get(num)) or 0
    for i = 1, math.min(n, MAX_LOG) do
      local ok, title, _, _, isHeader, _, _, _, id = pcall(get, i)
      id = ok and tonumber(S.Plain(id)) or nil
      if id and id > 0 and not S.Plain(isHeader) then
        out[#out + 1] = { id = id, index = i, title = S.Str(title) }
      end
    end
  end
  return out
end

--- Objective text -> name, have, need. Two shapes: "Linen Cloth: 3/8" (Classic) and "3/8 Linen Cloth" (WoW Forever / retail
--- style); a bare name has no counts; "3/8" alone (the item is not in the client cache yet) has no name.
function Q.Parse(text)
  text = Sec().Str(text)
  if not text then
    return nil
  end
  text = text:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|T.-|t", "")
  text = text:match("^%s*(.-)%s*$"):gsub("%s+", " ")
  local have, need, name = text:match("^(%d+)%s*/%s*(%d+)%s+(.+)$")
  if name then
    return name, tonumber(have), tonumber(need)
  end
  have, need = text:match("^(%d+)%s*/%s*(%d+)$")
  if have then
    return nil, tonumber(have), tonumber(need)
  end
  name, have, need = text:match("^(.-)%s*:%s*(%d+)%s*/%s*(%d+)")
  if name and name ~= "" then
    return name, tonumber(have), tonumber(need)
  end
  return text ~= "" and text or nil
end

--- The unfinished item objectives of a quest entry: { {text, have, need} }.
function Q.Objectives(e)
  local out = {}
  local S = Sec()
  local ql = G("C_QuestLog")
  if type(ql) == "table" and ql.GetQuestObjectives then
    local ok, objs = pcall(ql.GetQuestObjectives, e.id)
    if ok and type(objs) == "table" then
      for _, o in ipairs(objs) do
        if type(o) == "table" and S.Plain(o.type) == "item" and S.Plain(o.finished) ~= true then
          out[#out + 1] = { text = S.Str(o.text), have = tonumber(S.Plain(o.numFulfilled)), need = tonumber(S.Plain(o.numRequired)) }
        end
      end
    end
    return out
  end
  local count, board = G("GetNumQuestLeaderBoards"), G("GetQuestLogLeaderBoard")
  if count and board then
    local n = tonumber(S.Get(count, e.index)) or 0
    for j = 1, math.min(n, 12) do
      local ok, text, kind, done = pcall(board, j, e.index)
      if ok and S.Plain(kind) == "item" and not S.Plain(done) then
        out[#out + 1] = { text = S.Str(text) }
      end
    end
  end
  return out
end

--- Spellings to try for an objective's item name: as written, the other apostrophe, and the singular of a plural.
local function Variants(name)
  local out, seen = {}, {}
  local function Add(v)
    if v and #v >= 2 and not seen[v] then
      seen[v] = true
      out[#out + 1] = v
    end
  end
  Add(name)
  local curly = "\226\128\153"
  Add((name:gsub(curly, "'")))
  Add((name:gsub("'", curly)))
  local base = #out
  for i = 1, base do
    local v = out[i]
    if v:find("[sS]$") then
      Add(v:gsub("[iI][eE][sS]$", function(e)
        return e:sub(1, 1) == "I" and "Y" or "y"
      end))
      Add(v:gsub("[eE][sS]$", ""))
      Add(v:gsub("[sS]$", ""))
    end
  end
  return out
end
Q.Variants = Variants

--- The client's own answer: GetItemInfoInstant(name) knows the names of items it has seen (not secret, not guessed).
local function ClientId(variants)
  local inst = (G("C_Item") and G("C_Item").GetItemInfoInstant) or G("GetItemInfoInstant")
  if not inst then
    return nil
  end
  for _, v in ipairs(variants) do
    local ok, id = pcall(inst, v)
    id = ok and tonumber(Sec().Plain(id)) or nil
    if id and id > 0 then
      return id
    end
  end
  return nil
end

--- An item you carry: bag slots are read for the names asked (id and name straight from the client, no server cache needed).
local function BagId(variants)
  local C = G("C_Container")
  if type(C) ~= "table" or not (C.GetContainerNumSlots and C.GetContainerItemInfo) then
    return nil
  end
  local want = {}
  for _, v in ipairs(variants) do
    want[v:lower()] = true
  end
  for bag = 0, 5 do
    local okN, n = pcall(C.GetContainerNumSlots, bag)
    for slot = 1, (okN and tonumber(Sec().Plain(n))) or 0 do
      local ok, info = pcall(C.GetContainerItemInfo, bag, slot)
      if ok and type(info) == "table" then
        local id = tonumber(Sec().Plain(info.itemID))
        local name = Sec().Str(info.itemName)
        if id and not name then
          local f = (G("C_Item") and G("C_Item").GetItemNameByID) or nil
          name = f and Sec().Str(Sec().Get(f, id)) or nil
        end
        if id and name and want[name:lower()] then
          return id
        end
      end
    end
  end
  return nil
end

--- Item id of an objective's item name: nil when unknown. Second value: how it was found ("client", "tinny", "fdb", "bags", "search").
--- Only whole names count (case, apostrophe style and a plural "s" are forgiven; "Linen" is not "Linen Cloth").
--- A miss is remembered for MISS_SECONDS (and forgotten when the ForeverDB data loads or reloads).
function Q.Resolve(name)
  if type(name) ~= "string" or #name < 2 then
    return nil
  end
  local key = name:lower()
  local c = nameCache[key]
  if type(c) == "table" and c.id then
    return c.id, c.how
  end
  local now = Now()
  local F0 = Seekwell.FDB
  local fgen = F0 and F0.Generation and F0.Generation() or 0
  if type(c) == "table" and c.g == fgen and now - c.t < MISS_SECONDS then
    return nil -- a recent miss (a ForeverDB load / reload since then makes it stale)
  end
  local vars = Variants(name)
  local id, how = ClientId(vars), "client"
  if not id then
    local Ti = Seekwell.Tinny
    if Ti and Ti.ItemByName then
      local ok, v = pcall(Ti.ItemByName, vars)
      id, how = ok and v or nil, "tinny"
    end
  end
  if not id then
    local F = Seekwell.FDB
    if F and F.ItemByName and F.Data and F.Data() then
      id, how = F.ItemByName(vars), "fdb"
    end
  end
  if not id then
    id, how = BagId(vars), "bags"
  end
  if not id and not (Seekwell.FDB and Seekwell.FDB.Data and Seekwell.FDB.Data()) then
    -- last resort without the ForeverDB data: the search names (journal, learned loot, wishlist, client cache)
    local W = Seekwell.Wish
    for i = 1, math.min(3, #vars) do
      local ok, hits = pcall(W and W.Find or function() end, vars[i], 20)
      local want = vars[i]:lower()
      for _, h in ipairs(ok and type(hits) == "table" and hits or {}) do
        if type(h.name) == "string" and h.name:lower() == want then
          id, how = h.id, "search"
          break
        end
      end
      if id then
        break
      end
    end
  end
  if id then
    nameCache[key] = { id = id, how = how }
    return id, how
  end
  nameCache[key] = { t = now, g = fgen }
  return nil
end

--- View model: { quests = n, rows = { {id, name, have, need, quests = {titles}} } }, items still missing, by name.
function Q.Compute()
  local out = { quests = 0, rows = {} }
  local byKey = {}
  local touched
  for _, e in ipairs(Q.Entries()) do
    out.quests = out.quests + 1
    for _, o in ipairs(Q.Objectives(e)) do
      if not touched then
        touched = true -- the ForeverDB data answers names and sources: loaded on the first item objective (never at login)
        local F = Seekwell.FDB
        if F and F.Touch then
          pcall(F.Touch)
        end
      end
      local name, h, n = Q.Parse(o.text)
      h, n = o.have or h or 0, o.need or n or 1
      if name and h < n then
        local id = Q.Resolve(name)
        local key = id and ("i" .. id) or ("n" .. name:lower())
        local r = byKey[key]
        if not r then
          r = { id = id, name = name, have = 0, need = 0, quests = {} }
          byKey[key] = r
          out.rows[#out.rows + 1] = r
        end
        r.have, r.need = r.have + h, r.need + n
        r.quests[#r.quests + 1] = e.title or string.format(T("quest %s"), tostring(e.id))
      end
    end
  end
  table.sort(out.rows, function(a, b)
    local la, lb = a.name:lower(), b.name:lower()
    if la ~= lb then
      return la < lb
    end
    return (a.id or 0) < (b.id or 0)
  end)
  return out
end

--- "Defias Thug 12.5 %, Kobold Vermin 8 %" (the top sources of an item) or nil.
function Q.SourceText(id)
  local R = Seekwell.Registry
  local ok, srcs = pcall(R.ItemSources, id, SOURCES)
  local parts = {}
  for _, s in ipairs(ok and type(srcs) == "table" and srcs or {}) do
    local name = R.NpcName(s.npc) or ("npc " .. tostring(s.npc))
    parts[#parts + 1] = tonumber(s.p) and (name .. " " .. R.FormatPct(s.p)) or name -- no chance known: just the name, not "Name —"
  end
  return #parts > 0 and table.concat(parts, ", ") or nil
end

-- window section ------------------------------------------------------------------------------------

--- name, quality, icon of an item id. The icon never waits for the server cache: C_Item.GetItemIconByID / GetItemInfoInstant (in
--- ItemView.ItemName), then the icon id of the ForeverDB item record; nil only when none of them knows the item.
local function ItemInfo(id)
  local IV = Seekwell.ItemView
  local name, quality, icon
  if IV and IV.ItemName then
    name, quality, icon = IV.ItemName(id) -- (`IV and IV.ItemName and IV.ItemName(id)` would keep only the first value: the name)
  end
  local F = Seekwell.FDB
  if not icon and F and F.ItemIcon then
    icon = F.ItemIcon(id)
  end
  if not name and F and F.ItemName then
    name = F.ItemName(id)
  end
  return name, quality, icon
end
Q.ItemInfo = ItemInfo

local function Row(i)
  local b = rows[i]
  if b then
    return b
  end
  b = CreateFrame("Button", nil, sec)
  b.icon = b:CreateTexture(nil, "ARTWORK")
  b.icon:SetSize(30, 30)
  b.icon:SetPoint("TOPLEFT", 0, -2)
  b.title = b:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
  b.title:SetPoint("TOPLEFT", 36, 0)
  b.title:SetJustifyH("LEFT")
  b.info = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  b.info:SetPoint("TOPLEFT", 36, -17)
  b.info:SetJustifyH("LEFT")
  b.pin = CreateFrame("Button", nil, sec, "UIPanelButtonTemplate")
  b.pin:SetSize(56, 20)
  b.pin:SetPoint("TOPRIGHT", b, "TOPRIGHT", 0, -2)
  b.pin:SetScript("OnClick", Seekwell.Safe("needs.pin", function()
    local M = Seekwell.Map
    if b.itemID and M and M.Set then
      M.Set("item", b.itemID)
    end
  end))
  b:SetScript("OnClick", Seekwell.Safe("needs.click", function(self)
    if self.itemID and Seekwell.ItemView and Seekwell.ItemView.Show then
      Seekwell.ItemView.Show(self.itemID)
    end
  end))
  b:SetScript("OnEnter", Seekwell.Safe("needs.enter", function(self)
    if self.itemID and GameTooltip then
      GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
      if not pcall(GameTooltip.SetItemByID, GameTooltip, self.itemID) then
        pcall(GameTooltip.SetHyperlink, GameTooltip, "item:" .. self.itemID)
      end
      GameTooltip:Show()
    end
  end))
  b:SetScript("OnLeave", function()
    if GameTooltip then
      GameTooltip:Hide()
    end
  end)
  rows[i] = b
  return b
end

--- Draw the model (recomputed first when `fresh`).
function Q.Render(fresh)
  if not sec then
    return nil
  end
  if fresh or not view then
    view = Q.Compute()
  end
  local Win = Seekwell.Window
  local cw = (Win and Win.ContentWidth and Win.ContentWidth("browser")) or 400
  header:SetText(T("Quest items"))
  note:SetWidth(cw - 40)
  empty:SetWidth(cw - 40)
  if #view.rows == 0 then
    empty:SetText(view.quests == 0 and T("No quest in your log.") or T("Your active quests need no more items."))
    empty:Show()
  else
    empty:SetText(string.format(T("%d item(s) still needed for your quests."), #view.rows))
    empty:Show()
  end
  local y = -96
  local shown = math.min(MAX_ROWS, #view.rows)
  for i = 1, math.max(shown, #rows) do
    local b = rows[i]
    if i > shown then
      if b then
        b:Hide()
        b.pin:Hide()
        b.itemID = nil
      end
    else
      local r = view.rows[i]
      b = Row(i)
      b.itemID = r.id
      b:SetSize(cw - 40, ROW_H - 4)
      b.title:SetWidth(cw - 40 - 100)
      b.info:SetWidth(cw - 40 - 100)
      b:ClearAllPoints()
      b:SetPoint("TOPLEFT", 16, y)
      local name, quality, icon
      if r.id then
        name, quality, icon = ItemInfo(r.id)
      end
      b.title:SetText((name or r.name) .. string.format("  |cffffffff%d/%d|r", r.have, r.need))
      local cr, cg, cb = 1, 1, 1
      if r.id and Seekwell.ItemView then
        cr, cg, cb = Seekwell.ItemView.QualityRGB(quality)
      end
      b.title:SetTextColor(cr, cg, cb)
      b.icon:SetTexture(icon or "Interface\\Icons\\INV_Misc_QuestionMark")
      local src = r.id and Q.SourceText(r.id)
      local quests = table.concat(r.quests, ", ", 1, math.min(2, #r.quests)) .. (#r.quests > 2 and " ..." or "")
      local second = src or (r.id and T("no known source")) or T("item not recognised")
      b.info:SetText(quests .. "\n" .. second)
      b.info:SetTextColor(0.65, 0.65, 0.65)
      b:Show()
      if r.id then
        b.pin:SetText(T("Pin"))
        local tw = b.pin.GetFontString and b.pin:GetFontString() and tonumber(b.pin:GetFontString():GetStringWidth())
        b.pin:SetWidth(math.max(56, math.min(96, math.ceil(tw or 0) + 24))) -- the label never leaves its button
        b.pin:Show()
      else
        b.pin:Hide()
      end
      y = y - ROW_H
    end
  end
  more:ClearAllPoints()
  more:SetPoint("TOPLEFT", 18, y)
  more:SetWidth(cw - 40)
  local tail = #view.rows > MAX_ROWS and string.format(T("+%d more (/sw needs)"), #view.rows - MAX_ROWS) or ""
  local unknown = 0
  for _, r in ipairs(view.rows) do
    if not r.id then
      unknown = unknown + 1
    end
  end
  local F = Seekwell.FDB
  if unknown > 0 and F and F.Enabled and not F.Enabled() then
    tail = (tail ~= "" and (tail .. "\n") or "") .. T("Some items are not recognised because the ForeverDB data is off (type /sw fdb on).")
  end
  more:SetText(tail)
  sec.height = -y + 40
  return view
end

local function Queue()
  if queued then
    return
  end
  if not (C_Timer and C_Timer.After) then
    pcall(Q.Render, true)
    return
  end
  queued = true
  C_Timer.After(DEBOUNCE, Seekwell.Safe("needs.refresh", function()
    queued = false
    if sec and sec:IsShown() then
      Q.Render(true)
      if Seekwell.Window and Seekwell.Window.Refresh then
        Seekwell.Window.Refresh()
      end
    end
  end))
end
Q.Queue = Queue

local function Build(s, H)
  sec = s
  header = H.Heading(s, T("Quest items"), 0)
  note = H.Note(s, T("Items your active quests still need, with where they drop. Click one to open it; Pin shows it on the map."), -30)
  empty = H.Note(s, "", -70)
  empty:SetTextColor(1, 1, 1)
  more = H.Note(s, "", -96)
  ev = CreateFrame("Frame")
  ev:SetScript("OnEvent", Seekwell.Safe("needs.event", Queue))
  s:SetScript("OnShow", Seekwell.Safe("needs.show", function()
    ev:RegisterEvent("QUEST_LOG_UPDATE")
    ev:RegisterEvent("PLAYER_REGEN_ENABLED") -- the ForeverDB data waits for the end of a fight: look the names up again then
    Q.Render(true)
  end))
  s:SetScript("OnHide", function()
    ev:UnregisterAllEvents()
  end)
  return 200
end

if Seekwell.Window and Seekwell.Window.RegisterSection then
  Seekwell.Window.RegisterSection({ id = "needs", label = "Quest items", build = Build, mode = "browser", refresh = function()
    Q.Render(false)
  end })
end

local function Slash()
  local v = Q.Compute()
  view = v
  if #v.rows == 0 then
    Seekwell.Print(v.quests == 0 and T("No quest in your log.") or T("Your active quests need no more items."))
  else
    Seekwell.Print(string.format(T("%d item(s) still needed for your quests."), #v.rows))
    for i = 1, math.min(8, #v.rows) do
      local r = v.rows[i]
      local src = r.id and Q.SourceText(r.id)
      Seekwell.Print(string.format("  %s %d/%d \226\128\148 %s", r.name, r.have, r.need, src or (r.id and T("no known source")) or T("item not recognised")))
    end
  end
  if Seekwell.Window then
    Seekwell.Window.Show("needs")
  end
end
Q.Slash = Slash

Seekwell.RegisterSlash("needs", Slash)
if Seekwell.L and type(Seekwell.L.HELP_LINES) == "table" then
  table.insert(Seekwell.L.HELP_LINES, "/sw needs — the items your active quests still need, with where they drop")
end
