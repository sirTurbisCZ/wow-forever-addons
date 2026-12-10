--[[ Auctionwell.SelfTest — /aw selftest: read-only PASS / FAIL lines. Its output stays English. ]]

Auctionwell = Auctionwell or {}
Auctionwell.Modules = Auctionwell.Modules or {}

local Mod = {}
Auctionwell.Modules.SelfTest = Mod

function Mod.Run()
  local out = {}
  local function Add(ok, name, detail)
    out[#out + 1] = { ok and "PASS" or "FAIL", name, detail or "" }
  end
  local db = AuctionwellDB
  Add(type(db) == "table" and db.schemaVersion == Auctionwell.Config.CURRENT_SCHEMA, "saved data", "schema " .. tostring(db and db.schemaVersion))
  Add(type(C_AuctionHouse) == "table", "C_AuctionHouse")
  local missing = Auctionwell.Probe.Missing()
  Add(#missing == 0, "auction functions", #missing == 0 and "all expected names exist" or "missing: " .. table.concat(missing, ", "))
  local n = db and db.diag and db.diag.probe and #db.diag.probe or 0
  Add(n <= Auctionwell.Config.PROBE_LOG_MAX, "probe log size", n .. " entries")
  local market = Auctionwell.Market.Snapshot({ { price = 1, qty = 1 }, { price = 100, qty = 20 } })
  Add(market == 100, "market price math", "bait listing ignored: " .. tostring(market))
  local tip = Auctionwell.Tooltip
  Add(tip.mode ~= nil, "tooltip hook", tostring(tip.mode) .. ", price lines added " .. tip.shown .. " times since login")
  local advice = Auctionwell.Config.GetProfile().tooltip.advice ~= false
  Add(true, "disenchant advice", (advice and "on" or "off") .. ", this character can disenchant: "
    .. (Auctionwell.Advice.CanDisenchant() and "yes" or "no"))
  local sc = Auctionwell.Scope.Letter()
  Add(true, "auction house", string.format("%s, cut %.1f %%", Auctionwell.Scope.Name(), Auctionwell.Scope.Cut(sc) * 100))
  local pending = Auctionwell.Ledger.DB().pendingBid or Auctionwell.Ledger.DB().pendingBuy
  Add(not pending, "no purchase left unanswered")
  local blocked = Auctionwell.Probe.Blocked()
  Add(blocked == 0, "blocked actions", blocked .. " since login")
  return out
end

function Mod.Print()
  Auctionwell.Print("selftest v" .. Auctionwell.Config.VERSION .. ":")
  for _, r in ipairs(Mod.Run()) do
    Auctionwell.Print("  " .. r[1] .. " " .. r[2] .. " \226\128\148 " .. r[3])
  end
end
