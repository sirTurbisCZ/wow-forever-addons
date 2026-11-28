--[[
  Wayfarer.ProcList — "Buffs I can see now" in Settings > Procs (#61).
  One row per buff on the player (icon, name, checkbox "Show as proc"). Ticking saves the spell id through
  ProcHUD.SetUserId, which feeds the container filters (deferred to the end of combat) and the proc entries.
  The list is read out of combat only (in combat the player's auras are secret); in combat it keeps the last list
  and says so. It refreshes when the section is shown and on UNIT_AURA while it is shown.
  Built-in ids (the triggers of the player's class and the ids learned automatically) are shown ticked and locked.
  Saved ticks whose buff is not on the player now are listed too, so they can be removed.
]]

Wayfarer = Wayfarer or {}

local List = {}
Wayfarer.ProcList = List

local T = Wayfarer.Lang.T
local ROW_H = 26
local REFRESH_DELAY = 0.4 -- UNIT_AURA bursts are merged into one refresh
local QUESTION = "Interface\\Icons\\INV_Misc_QuestionMark"

local function ProcHUD()
  return Wayfarer.Modules and Wayfarer.Modules.ProcHUD
end

--- Build the list under y (TOPLEFT offset in sec); returns the y below the fixed part. Rows are added as needed.
function List.Build(sec, H, y)
  local fs = sec:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
  fs:SetPoint("TOPLEFT", 16, y)
  H.Bind(function(s)
    fs:SetText(s)
  end, T("Buffs I can see now"))
  y = y - 28
  H.Note(sec, T("A proc icon is a small icon of a buff that shows while the buff is on you, also in combat. Tick a buff to get one."), y)
  y = y - 40
  local status = H.Note(sec, "", y)
  status:SetTextColor(0.85, 0.7, 0.3)
  y = y - 22
  local top = y
  local baseHeight = -y + 20

  local rows = {}
  local last = {} -- last buffs read out of combat: { id, name, icon }
  local inCombat, unavailable, msg = false, false, nil -- msg: "full" or nil
  local pendingRefresh = false

  local function Row(i)
    if rows[i] then
      return rows[i]
    end
    local r = {}
    r.icon = sec:CreateTexture(nil, "ARTWORK")
    r.icon:SetSize(20, 20)
    r.name = sec:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    r.name:SetWidth(190)
    r.name:SetJustifyH("LEFT")
    if r.name.SetWordWrap then
      r.name:SetWordWrap(false)
    end
    r.cb = CreateFrame("CheckButton", nil, sec, "UICheckButtonTemplate")
    r.cb:SetSize(24, 24)
    local text = H.Obj(r.cb.text) or H.Obj(r.cb.Text)
    if not text then
      text = r.cb:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
      text:SetPoint("LEFT", r.cb, "RIGHT", 2, 0)
    end
    H.Bind(function(s)
      text:SetText(s)
    end, T("Show as proc"))
    r.cb:SetScript("OnClick", function(self)
      local mod = ProcHUD()
      local raw = self:GetChecked()
      local on = raw == true or raw == 1
      local res = "invalid"
      if mod and self.spell and not self.locked then
        res = mod.SetUserId(self.spell, on, self.spellName)
      end
      msg = res == "full" and res or nil
      List.Refresh()
    end)
    rows[i] = r
    return r
  end

  local function Place(i, r)
    local ry = top - (i - 1) * ROW_H
    r.icon:ClearAllPoints()
    r.icon:SetPoint("TOPLEFT", sec, "TOPLEFT", 18, ry - 2)
    r.name:ClearAllPoints()
    r.name:SetPoint("TOPLEFT", sec, "TOPLEFT", 46, ry - 5)
    r.cb:ClearAllPoints()
    r.cb:SetPoint("TOPLEFT", sec, "TOPLEFT", 250, ry)
  end

  --- Merge the last buffs with the saved ticks into display rows.
  local function Collect(mod)
    local out, have = {}, {}
    for _, b in ipairs(last) do
      have[b.id] = true
      out[#out + 1] = { id = b.id, name = b.name, icon = b.icon, state = mod.IdState(b.id), active = true }
    end
    for _, u in ipairs(mod.UserList()) do
      if not have[u.id] then
        out[#out + 1] = { id = u.id, name = u.name or string.format(T("Spell %d"), u.id), icon = nil, state = "user", active = false }
      end
    end
    return out
  end

  function List.Refresh()
    local mod = ProcHUD()
    if not mod or not mod.ListBuffs then
      status:SetText(T("Not available."))
      return
    end
    local buffs, why = mod.ListBuffs()
    inCombat = false
    if buffs then
      last = buffs
    else
      inCombat = why == "combat"
      unavailable = why == "unavailable"
    end
    local data = Collect(mod)
    for i, d in ipairs(data) do
      local r = Row(i)
      Place(i, r)
      r.icon:SetTexture(d.icon or QUESTION)
      r.icon:SetDesaturated(not d.active)
      r.name:SetText(d.active and d.name or string.format(T("%s (not on you now)"), d.name))
      r.name:SetTextColor(d.active and 1 or 0.6, d.active and 1 or 0.6, d.active and 1 or 0.6)
      local locked = d.state == "builtin"
      r.cb.spell, r.cb.spellName, r.cb.locked = d.id, d.name, locked
      r.cb:SetChecked(d.state ~= nil)
      r.cb:SetEnabled(not locked)
      H.Tip(r.cb, locked and T("This buff is a built-in proc of your class (or was learned automatically), so it always shows.")
        or T("Show this buff as a proc icon while it is on you, also in combat."))
      r.icon:Show()
      r.name:Show()
      r.cb:Show()
    end
    for i = #data + 1, #rows do
      rows[i].icon:Hide()
      rows[i].name:Hide()
      rows[i].cb:Hide()
    end
    if msg then
      status:SetText(T("The list of saved buffs is full (40): untick one first."))
    elseif unavailable then
      status:SetText(T("Not available on this client."))
    elseif inCombat then
      status:SetText(T("Not available in combat: the list shows the buffs you had before the fight."))
    elseif #data == 0 then
      status:SetText(T("You have no buffs right now."))
    else
      status:SetText("")
    end
    H.Resize(sec, baseHeight + #data * ROW_H)
  end

  -- refresh only while the section is on screen
  H.Register(function()
    if sec:IsVisible() then
      List.Refresh()
    end
  end)

  local ev = CreateFrame("Frame")
  local function Later()
    if pendingRefresh then
      return
    end
    if C_Timer and C_Timer.After then
      pendingRefresh = true
      C_Timer.After(REFRESH_DELAY, function()
        pendingRefresh = false
        if sec:IsVisible() then
          List.Refresh()
        end
      end)
    else
      List.Refresh()
    end
  end
  ev:SetScript("OnEvent", function(_, event, unit)
    if event == "UNIT_AURA" then
      if unit == "player" then
        Later()
      end
    else
      msg = nil
      List.Refresh() -- combat started or ended
    end
  end)
  sec:SetScript("OnShow", function()
    if ev.RegisterUnitEvent then
      ev:RegisterUnitEvent("UNIT_AURA", "player")
    else
      ev:RegisterEvent("UNIT_AURA")
    end
    ev:RegisterEvent("PLAYER_REGEN_DISABLED")
    ev:RegisterEvent("PLAYER_REGEN_ENABLED")
    msg = nil
    List.Refresh()
  end)
  sec:SetScript("OnHide", function()
    ev:UnregisterAllEvents()
  end)
  List.frame = ev
  return y
end
