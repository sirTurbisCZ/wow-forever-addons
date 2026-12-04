--[[
  Auctionwell.Probe — diagnostics. /aw probe api records which auction functions the client has (no auction
  actions). The short log of purchase and sell steps is kept in AuctionwellDB.diag for bug reports.
  Diagnostic output stays English.
]]

Auctionwell = Auctionwell or {}

local Probe = {}
Auctionwell.Probe = Probe

local T = Auctionwell.Lang.T

local EXPECTED = {
  "SendBrowseQuery", "SendSearchQuery", "MakeItemKey", "GetItemCommodityStatus", "IsThrottledMessageSystemReady",
  "GetNumCommoditySearchResults", "GetCommoditySearchResultInfo", "HasFullCommoditySearchResults",
  "RequestMoreCommoditySearchResults", "StartCommoditiesPurchase", "ConfirmCommoditiesPurchase",
  "CancelCommoditiesPurchase", "CalculateCommodityDeposit", "PostCommodity", "ConfirmPostCommodity",
  "QueryOwnedAuctions", "GetNumOwnedAuctions", "GetOwnedAuctionInfo", "CanCancelAuction", "GetCancelCost",
  "CancelAuction", "SupportsCopperValues",
  "PlaceBid", "PostItem", "ConfirmPostItem", "CalculateItemDeposit", "GetItemKeyFromItem", "GetNumItemSearchResults",
  "GetItemSearchResultInfo", "HasFullItemSearchResults", "RequestMoreItemSearchResults", "IsSellItemValid",
}

local blocked = 0

local function Secret(v)
  return issecretvalue and issecretvalue(v) and true or false
end

local function Str(v)
  if Secret(v) then
    return "<secret>"
  end
  return tostring(v)
end

local function Log(what, ...)
  local parts = { what }
  for i = 1, select("#", ...) do
    parts[#parts + 1] = Str((select(i, ...)))
  end
  local ring = Auctionwell.Config.EnsureDB().diag.probe
  ring[#ring + 1] = (date and date("%H:%M:%S ") or "") .. table.concat(parts, " | ")
  while #ring > Auctionwell.Config.PROBE_LOG_MAX do
    table.remove(ring, 1)
  end
end

Probe.Log = Log

function Probe.Missing()
  local out = {}
  for _, name in ipairs(EXPECTED) do
    if type(C_AuctionHouse) ~= "table" or type(C_AuctionHouse[name]) ~= "function" then
      out[#out + 1] = name
    end
  end
  return out
end

function Probe.Blocked()
  return blocked
end

local function RecordApi()
  local names = {}
  for k, v in pairs(C_AuctionHouse or {}) do
    if type(v) == "function" then
      names[#names + 1] = k
    end
  end
  table.sort(names)
  local copper
  if C_AuctionHouse and C_AuctionHouse.SupportsCopperValues then
    copper = C_AuctionHouse.SupportsCopperValues()
  end
  local build = GetBuildInfo and { GetBuildInfo() } or {}
  Auctionwell.Config.EnsureDB().diag.api = {
    functions = names,
    missing = Probe.Missing(),
    copper = copper,
    build = table.concat({ Str(build[1]), Str(build[2]), Str(build[4]) }, " "),
    zone = GetRealZoneText and GetRealZoneText() or nil,
    faction = UnitFactionGroup and (UnitFactionGroup("player")) or nil,
  }
  Auctionwell.Print(string.format("%d C_AuctionHouse functions, %d expected missing, copper prices: %s",
    #names, #Probe.Missing(), tostring(copper)))
  Auctionwell.Print(T("API list saved. /reload writes it to disk."))
end

function Probe.Slash(rest)
  if rest:match("^%S*") == "api" then
    RecordApi()
  else
    Auctionwell.Print(T("usage: /aw probe api"))
  end
end

local events = CreateFrame("Frame")
pcall(events.RegisterEvent, events, "ADDON_ACTION_BLOCKED")
pcall(events.RegisterEvent, events, "ADDON_ACTION_FORBIDDEN")
events:SetScript("OnEvent", function(_, event, a, b)
  local ok, err = pcall(function()
    if not Secret(a) and a == "Auctionwell" then
      blocked = blocked + 1
      Log(event, b)
      Auctionwell.Print(event .. ": " .. Str(b))
    end
  end)
  if not ok then
    Auctionwell.RecordError("probe", err)
  end
end)
