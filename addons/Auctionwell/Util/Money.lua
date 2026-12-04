--[[ Auctionwell.Money — formatting and secret-safe numbers. ]]

Auctionwell = Auctionwell or {}

local Money = {}
Auctionwell.Money = Money

local function Coin(name)
  return "|TInterface\\MoneyFrame\\UI-" .. name .. "Icon:0:0:2:0|t"
end
Money.GOLD, Money.SILVER, Money.COPPER = Coin("Gold"), Coin("Silver"), Coin("Copper")

--- { gold, silver, copper } texts for aligned columns, as the game's auction list shows them; empty when not used.
function Money.Columns(copper)
  if not copper then
    return "", "", "-"
  end
  copper = math.floor(copper)
  local gold, silver = math.floor(copper / 10000), math.floor(copper / 100) % 100
  return gold > 0 and (gold .. Money.GOLD) or "",
    (silver > 0 or gold > 0) and (silver .. Money.SILVER) or "",
    (copper % 100) .. Money.COPPER
end

--- v when it is a readable number, else nil.
function Money.Number(v)
  if issecretvalue and issecretvalue(v) then
    return nil
  end
  if type(v) == "number" then
    return v
  end
end

function Money.Format(copper)
  if not copper then
    return "-"
  end
  -- own coin icons: this client has no global GetCoinTextureString
  copper = math.floor(copper)
  local gold, silver = math.floor(copper / 10000), math.floor(copper / 100) % 100
  local out = {}
  if gold > 0 then
    out[#out + 1] = gold .. Money.GOLD
  end
  if silver > 0 or gold > 0 then
    out[#out + 1] = silver .. Money.SILVER
  end
  out[#out + 1] = (copper % 100) .. Money.COPPER
  return table.concat(out, " ")
end
