--[[
  Auctionwell.Queue — pure: what the next press of the action key does. The key only helps the sniper buy:
  confirm a quoted price, else buy the best deal (a deal seen too long ago is checked again first).
]]

Auctionwell = Auctionwell or {}

local Queue = {}
Auctionwell.Queue = Queue

Queue.BUY_FRESH = 20 -- seconds a deal may be bought without looking again

--- input = { now, quoted, deals = { { itemID, qty, result } } best first, skipped = { [key] = true } }
--- Returns { kind = "confirmbuy" | "buy" | "check", key, deal } or nil.
function Queue.Next(input)
  if input.quoted then
    return { kind = "confirmbuy", key = "confirmbuy" }
  end
  for _, deal in ipairs(input.deals) do
    local key = "buy:" .. deal.itemID
    if not input.skipped[key] then
      local fresh = input.now - deal.result.at <= Queue.BUY_FRESH
      return { kind = fresh and "buy" or "check", key = key, deal = deal }
    end
  end
end
