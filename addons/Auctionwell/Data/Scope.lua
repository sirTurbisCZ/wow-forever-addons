--[[
  Auctionwell.Scope — which auction house is open (faction or neutral) and the cut it takes.
  Neutral is told by the zone's map id, which does not depend on the client language (ids assumed from Classic).
]]

Auctionwell = Auctionwell or {}

local Scope = {}
Auctionwell.Scope = Scope

local NEUTRAL_MAPS = { [1446] = true, [1434] = true, [1452] = true } -- Tanaris, Stranglethorn Vale, Winterspring
local DEFAULT_CUT = { A = 0.05, H = 0.05, N = 0.15 }

local current -- the letter while an auction house is open

local function Faction()
  local f = UnitFactionGroup and UnitFactionGroup("player")
  return f == "Alliance" and "A" or f == "Horde" and "H" or "N"
end

local function Neutral()
  local map = C_Map and C_Map.GetBestMapForUnit and C_Map.GetBestMapForUnit("player")
  for _ = 1, 5 do
    if not map then
      return false
    end
    if NEUTRAL_MAPS[map] then
      return true
    end
    local info = C_Map.GetMapInfo and C_Map.GetMapInfo(map)
    map = info and info.parentMapID
  end
  return false
end

function Scope.Letter()
  return current or Faction()
end

function Scope.Name(letter)
  return (GetRealmName and GetRealmName() or "?") .. "|" .. (letter or Scope.Letter())
end

local function Data(letter)
  local db = Auctionwell.Config.EnsureDB()
  local name = Scope.Name(letter)
  db.cuts = db.cuts or {}
  db.cuts[name] = db.cuts[name] or { n = 0 }
  return db.cuts[name]
end

--- The cut of a sale: learned from two matching invoices, else the usual one.
function Scope.Cut(letter)
  letter = letter or Scope.Letter()
  local d = Data(letter)
  if d.rate and d.n >= 2 then
    return d.rate
  end
  return DEFAULT_CUT[letter]
end

--- A sale invoice of a known auction house: `bid` copper paid, `consignment` taken. Small sales round too much.
function Scope.LearnCut(letter, bid, consignment)
  if not bid or bid < 10000 or not consignment then
    return
  end
  local rate = math.floor(consignment / bid * 200 + 0.5) / 200
  local d = Data(letter)
  if d.rate == rate then
    d.n = d.n + 1
  else
    d.rate, d.n = rate, 1
  end
end

local function Apply()
  if Auctionwell.Ledger then
    Auctionwell.Ledger.CUT = Scope.Cut()
  end
end

local events = CreateFrame("Frame")
pcall(events.RegisterEvent, events, "AUCTION_HOUSE_SHOW")
pcall(events.RegisterEvent, events, "AUCTION_HOUSE_CLOSED")
events:SetScript("OnEvent", function(_, event)
  local ok, err = pcall(function()
    current = event == "AUCTION_HOUSE_SHOW" and (Neutral() and "N" or Faction()) or nil
    Apply()
  end)
  if not ok then
    Auctionwell.RecordError("scope", err)
  end
end)
