--[[
  Auctionwell.Requests — one throttled queue for auction queries. Only non-protected calls may go through it.
  One request in flight; it is sent when the client's throttle is ready; no OnUpdate.
]]

Auctionwell = Auctionwell or {}

local Requests = {}
Auctionwell.Requests = Requests

local TIMEOUT = 10
local POLL = 0.2
local MAX_TRIES = 3

local queue = {}
local current, polling
local generation = 0

local function Ready()
  if C_AuctionHouse.IsThrottledMessageSystemReady then
    return C_AuctionHouse.IsThrottledMessageSystemReady() and true or false
  end
  return true
end

local Pump

local function Finish(request, ok, why)
  if current ~= request then
    return
  end
  current = nil
  if not ok and request.fail then
    request.fail(why)
  end
  Pump()
end

local function Send(request)
  request.tries = (request.tries or 0) + 1
  local try = request.tries
  C_Timer.After(TIMEOUT, function()
    if current == request and request.tries == try then
      Finish(request, false, "timeout")
    end
  end)
  local ok, err = pcall(request.send)
  if not ok then
    Auctionwell.RecordError("request", err)
    Finish(request, false, "error")
  end
end

--- Send the next request, or look again shortly while the throttle is closed (gives up after TIMEOUT).
Pump = function()
  if current or polling or not queue[1] then
    return
  end
  if Ready() then
    current = table.remove(queue, 1)
    Send(current)
    return
  end
  local head = queue[1]
  head.waited = (head.waited or 0) + POLL
  if head.waited > TIMEOUT then
    table.remove(queue, 1)
    if head.fail then
      head.fail("throttle")
    end
    return Pump()
  end
  polling = true
  local gen = generation
  C_Timer.After(POLL, function()
    if gen == generation then
      polling = false
      Pump()
    end
  end)
end

--- request = { kind, id, send = fn, fail = fn(why) }. A newer request of the same kind replaces a queued one.
function Requests.Add(request)
  for i = #queue, 1, -1 do
    if queue[i].kind == request.kind then
      table.remove(queue, i)
    end
  end
  -- what the player asked for goes ahead of the background list of own auctions
  local at = #queue + 1
  if request.kind ~= "owned" then
    while at > 1 and queue[at - 1].kind == "owned" do
      at = at - 1
    end
  end
  table.insert(queue, at, request)
  Pump()
end

--- An answer arrived. Returns the request in flight it completes, or nil. Without `id` any request of the kind.
--- A superseded request is completed too, so the queue never waits for an answer that has already come.
function Requests.Done(kind, id)
  local request = current
  if request and request.kind == kind and (id == nil or request.id == id) then
    Finish(request, true)
    return request
  end
end

function Requests.Dropped()
  local request = current
  if not request then
    return
  end
  if request.tries >= MAX_TRIES then
    Finish(request, false, "dropped")
    return
  end
  -- the event names no owner; send again through the queue, so the throttle is checked first
  C_Timer.After(0.5 * request.tries, function()
    if current ~= request then
      return
    end
    current = nil
    for _, queued in ipairs(queue) do
      if queued.kind == request.kind then
        return Pump() -- a newer request replaces it
      end
    end
    request.waited = 0
    table.insert(queue, 1, request)
    Pump()
  end)
end

function Requests.Clear()
  queue, current, polling = {}, nil, false
  generation = generation + 1
end
