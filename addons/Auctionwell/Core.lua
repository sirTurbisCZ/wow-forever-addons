--[[
  Auctionwell — auction house trading. /auctionwell or /aw: help|show|forget|probe|selftest|minimap|lang|reset
]]

local addonName = ...

Auctionwell = Auctionwell or {}
Auctionwell.Modules = Auctionwell.Modules or {}

local L = Auctionwell.L or {}
local Config = Auctionwell.Config
local T = Auctionwell.Lang.T

local function Print(...)
  local parts = {}
  for i = 1, select("#", ...) do
    parts[i] = tostring(select(i, ...))
  end
  print((L.PREFIX or "[Auctionwell]") .. " " .. table.concat(parts, " "))
end
Auctionwell.Print = Print

--- Error boundary: report to ForeverErrorLog when it is installed, never throw into the game.
function Auctionwell.RecordError(context, err)
  if ForeverErrorLog and ForeverErrorLog.Record then
    pcall(ForeverErrorLog.Record, "Auctionwell:" .. tostring(context) .. " " .. tostring(err), "")
  end
end

local function SafeCall(context, fn, ...)
  local ok, err = pcall(fn, ...)
  if not ok then
    Auctionwell.RecordError(context, err)
    Print("error in " .. context .. ": " .. tostring(err))
  end
  return ok
end

local booted = false
local function Boot()
  if booted then
    return
  end
  booted = true
  Config.EnsureDB()
  local M = Auctionwell.Modules
  SafeCall("minimap", M.Minimap.Create)
  SafeCall("compartment", M.Compartment.Register)
  SafeCall("tooltip", Auctionwell.Tooltip.Register)
  Print(string.format(T(L.LOADED), Config.VERSION))
  if Config.TakeWelcome(Config.EnsureDB()) then
    Print(T(L.WELCOME))
  end
end

local bootFrame = CreateFrame("Frame")
bootFrame:RegisterEvent("ADDON_LOADED")
bootFrame:RegisterEvent("PLAYER_LOGIN")
bootFrame:SetScript("OnEvent", function(_, event, name)
  if event == "ADDON_LOADED" and name == addonName then
    Config.EnsureDB()
  elseif event == "PLAYER_LOGIN" then
    SafeCall("boot", Boot)
  end
end)

SLASH_AUCTIONWELL1 = "/auctionwell"
SLASH_AUCTIONWELL2 = "/aw"
SlashCmdList.AUCTIONWELL = function(msg)
  msg = (msg or ""):match("^%s*(.-)%s*$") or ""
  local cmd, rest = msg:match("^(%S+)%s*(.*)$")
  cmd = (cmd or ""):lower()
  rest = rest or "" -- case kept: item links
  local M = Auctionwell.Modules

  if cmd == "" or cmd == "settings" then
    SafeCall("settings", Auctionwell.Settings.Toggle)
  elseif cmd == "help" or cmd == "?" then
    for _, line in ipairs(L.HELP_LINES) do
      Print(T(line))
    end
  elseif cmd == "show" then
    SafeCall("window", Auctionwell.Window.Toggle)
  elseif cmd == "forget" then
    local id = tonumber(rest:match("item:(%d+)") or rest:match("^(%d+)$"))
    if id then
      -- every pool of this item: a commodity, or any variant of a piece of gear
      local keys, freed = {}, 0
      for key in pairs(Auctionwell.Ledger.DB().pools) do
        if Auctionwell.ItemKey.ItemID(key) == id then
          keys[#keys + 1] = key
        end
      end
      for _, key in ipairs(keys) do
        freed = freed + Auctionwell.Ledger.Forget(key)
      end
      Print(string.format(T("no longer counted, released %s"), Auctionwell.Money.Format(freed)))
    else
      Print(T("usage: /aw forget <item link>"))
    end
  elseif cmd == "probe" then
    SafeCall("probe", Auctionwell.Probe.Slash, rest)
  elseif cmd == "selftest" then
    SafeCall("selftest", M.SelfTest.Print)
  elseif cmd == "minimap" then
    rest = rest:lower()
    if rest == "reset" then
      M.Minimap.Reset()
      Print(T(L.MINIMAP_RESET))
    elseif rest == "on" or rest == "off" then
      M.Minimap.SetShown(rest == "on")
      Print(T(rest == "on" and L.MINIMAP_SHOWN or L.MINIMAP_HIDDEN))
    else
      Print(T("usage: /aw minimap on/off/reset"))
    end
  elseif cmd == "lang" then
    local mode = Auctionwell.Lang.Set(rest)
    if mode then
      Print(string.format(T("language: %s"), Auctionwell.Lang.ModeLabel(mode)))
    else
      Print(T("usage: /aw lang auto/en/cs"))
    end
  elseif cmd == "reset" then
    Config.Reset()
    M.Minimap.Apply()
    Auctionwell.Settings.Refresh()
    Auctionwell.Key.Apply()
    Print(T(L.CONFIG_RESET))
  else
    Print(T(L.UNKNOWN_CMD))
  end
end
