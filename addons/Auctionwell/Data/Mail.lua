--[[
  Auctionwell.Mail — reads sale invoices from the mailbox and books them. It never opens, takes or deletes mail.
  The client may give an invoice only after the player opened that mail; what was seen is noted in the diagnostics.
]]

Auctionwell = Auctionwell or {}

local Mail = {}
Auctionwell.Mail = Mail

local Number = Auctionwell.Money.Number
local T = Auctionwell.Lang.T

local SAME = 120 -- two readings of one mail give expiry times this close
local warned = false -- the hint about unread sale mail, once per mailbox visit
local MAX_SEEN = 500

--- The item name and count from the subject of a returned auction ("Auction expired: %s"), or nil.
local function Returned(format, subject)
  if type(format) ~= "string" or type(subject) ~= "string" then
    return nil
  end
  local prefix = format:match("^(.-)%%s")
  if not prefix or prefix == "" or subject:sub(1, #prefix) ~= prefix then
    return nil
  end
  local rest = subject:sub(#prefix + 1)
  local name, count = rest:match("^(.-)%s*%((%d+)%)$")
  return name or rest, tonumber(count)
end

--- Returns false when the sale cannot be matched yet (an item name is not loaded): try again later.
local function Book(sale)
  if Auctionwell.Sell.WasBooked(sale.name, sale.bid, sale.consignment) then
    return true
  end
  local pl, sold = Auctionwell.Ledger.Sale(sale.name, sale.count, sale.bid - sale.consignment)
  if sold == 0 and Auctionwell.Ledger.Unnamed() then
    return false
  end
  Auctionwell.Sell.Sold(sale.name, sale.count, sale.bid, sale.consignment)
  Auctionwell.Sell.MailBooked(sale.name, sale.bid)
  if sold > 0 then
    Auctionwell.Print(string.format(T("sale booked: %s x%d, result %s"), sale.name, sold,
      (pl < 0 and "-" or "+") .. Auctionwell.Money.Format(math.abs(pl))))
  end
  return true
end

--- A sale mail by its subject, for one whose invoice the client does not give yet.
local function SoldSubject(subject)
  local format = AUCTION_SOLD_MAIL_SUBJECT
  if type(format) ~= "string" or type(subject) ~= "string" then
    return false
  end
  local prefix = format:match("^(.-)%%s")
  return prefix ~= nil and prefix ~= "" and subject:sub(1, #prefix) == prefix
end

--- The invoice of inbox mail `i` when it is a sale: { name, count, bid, deposit, consignment }.
local function Invoice(i)
  local kind, name, _, bid, _, deposit, consignment, _, _, _, count = GetInboxInvoiceInfo(i)
  if kind ~= "seller" or type(name) ~= "string" then
    return nil
  end
  bid, consignment = Number(bid), Number(consignment)
  if not bid or not consignment then
    return nil
  end
  local base, n = name:match("^(.-)%s*%((%d+)%)$")
  count = Number(count)
  return {
    name = base or name, count = (count and count > 0 and count) or tonumber(n) or 1,
    bid = bid, deposit = Number(deposit) or 0, consignment = consignment,
  }
end

--- Each mail is booked once: remembered by its contents and the time it expires.
local function Known(seen, used, fingerprint, expiry)
  for i, s in ipairs(seen) do
    if not used[i] and s.f == fingerprint and math.abs(s.e - expiry) < SAME then
      used[i] = true
      return true
    end
  end
end

function Mail.Read()
  if not (GetInboxNumItems and GetInboxInvoiceInfo) then
    return
  end
  local db = Auctionwell.Ledger.DB()
  db.invoices = db.invoices or {}
  local seen, used = db.invoices, {}
  local total, invoices, unread = GetInboxNumItems() or 0, 0, 0
  for i = 1, total do
    local sale = Invoice(i)
    local subject, daysLeft
    if not sale and GetInboxHeaderInfo then
      local _, _, _, s, _, _, d = GetInboxHeaderInfo(i)
      subject, daysLeft = s, Number(d) or 0
    end
    local kind, name, count = "expired", Returned(AUCTION_EXPIRED_MAIL_SUBJECT, subject)
    if not name then
      kind, name, count = "removed", Returned(AUCTION_REMOVED_MAIL_SUBJECT, subject)
    end
    if name then
      local expiry = math.floor(time() + daysLeft * 86400)
      local fingerprint = table.concat({ kind, name, count or 0 }, "|")
      if not Known(seen, used, fingerprint, expiry) then
        seen[#seen + 1] = { f = fingerprint, e = expiry }
        used[#seen] = true
        Auctionwell.Sell.Returned(name, count, kind)
      end
    elseif sale then
      invoices = invoices + 1
      local left = Number((select(7, GetInboxHeaderInfo(i)))) or 0
      local expiry = math.floor(time() + left * 86400)
      local fingerprint = table.concat({ sale.name, sale.count, sale.bid, sale.deposit, sale.consignment }, "|")
      if not Known(seen, used, fingerprint, expiry) and Book(sale) then
        seen[#seen + 1] = { f = fingerprint, e = expiry }
        used[#seen] = true
      end
    elseif GetInboxHeaderInfo and SoldSubject((select(4, GetInboxHeaderInfo(i)))) then
      unread = unread + 1
    end
  end
  while #seen > MAX_SEEN do
    table.remove(seen, 1)
  end
  if unread > 0 and not warned then
    warned = true
    Auctionwell.Print(string.format(T("%d sale mails are not read yet: open each once before taking the money"), unread))
  end
  Auctionwell.Config.EnsureDB().diag.mail = { mails = total, saleInvoices = invoices, unreadSales = unread, t = time() }
end

local events = CreateFrame("Frame")
pcall(events.RegisterEvent, events, "MAIL_INBOX_UPDATE")
pcall(events.RegisterEvent, events, "MAIL_CLOSED")
events:SetScript("OnEvent", function(_, event)
  if event == "MAIL_CLOSED" then
    warned = false
    return
  end
  local ok, err = pcall(Mail.Read)
  if not ok then
    Auctionwell.RecordError("mail", err)
  end
end)
