local _, addon = ...
local flips = {}
addon.flips = flips

-- An open lot lives in costs OR on an auction. The journal only takes
-- ownership once the lot can no longer return to the posting queue.
function flips.event(lot, kind, at, amount)
    if not lot then
        return
    end
    lot.events = lot.events or {}
    local events = lot.events
    events[#events + 1] = { kind = kind, at = at, amount = amount }
    if #events > 24 then
        table.remove(events, 1)
    end
end

function flips.finish(book, listing, at, gross, house)
    local lot = listing.cost
    if not lot then
        return
    end
    lot.link = lot.link or listing.link
    lot.closedAt, lot.gross = at, gross
    lot.partial = listing.partial or nil
    if gross and not lot.partial and (house == "Horde" or house == "Alliance") then
        lot.proceeds = math.floor(gross * 95 / 100)
    end
    lot.existing, lot.plan = nil, nil
    book.finished = book.finished or {}
    local history = book.finished
    history[#history + 1] = lot
    if #history > 500 then
        table.remove(history, 1)
    end
end

local function recent(lot, now, days)
    local at = lot.closedAt
    return at and at <= now and now - at < days * 86400
end

local function net(lot)
    if lot.proceeds and lot.paid and not lot.unknownFee and not lot.partial then
        return lot.proceeds - lot.paid - (lot.charges or 0)
    end
end

function flips.winners(book, now)
    local winners = {}
    for _, lot in ipairs(book and book.finished or {}) do
        if recent(lot, now, 30) and (net(lot) or 0) > 0 then
            local key = addon.variant(lot.link)
            if key then
                winners[key] = true
            end
        end
    end
    return winners
end

local function addRow(report, lot, status, listing, key)
    if lot.boughtAt and lot.boughtAt <= report.now and report.now - lot.boughtAt < report.days * 86400 then
        report.bought = report.bought + 1
        report.paid = report.paid + (lot.paid or 0)
    end
    local rows = report.rows
    local open = status == "Listed" or status == "Open"
    if open then
        report.invested = report.invested + (lot.paid or 0)
        report.open = report.open + 1
    end
    local gain = net(lot)
    if gain then
        report.known = report.known + 1
        report.gain = report.gain + gain
        report.spend = report.spend + lot.paid
        if gain > 0 then
            report.wins = report.wins + 1
        end
        local suffix = lot.link:match("|h%[.+ (of .-)%]|h")
        if suffix and addon.variant(lot.link) then
            report.suffixes[suffix] = (report.suffixes[suffix] or 0) + gain
        end
    elseif not open then
        report.unknown = report.unknown + 1
    end
    rows[#rows + 1] = {
        lot = lot,
        status = status,
        listing = listing,
        link = lot.link or (listing and listing.link) or ("Item " .. (key or "unknown")),
        gain = gain,
        at = lot.closedAt or lot.boughtAt or 0,
    }
end

function flips.report(book, now, days)
    local report = {
        rows = {},
        invested = 0,
        open = 0,
        known = 0,
        unknown = 0,
        gain = 0,
        spend = 0,
        wins = 0,
        sold = 0,
        suffixes = {},
        days = days,
        paid = 0,
        bought = 0,
        now = now,
    }
    book = book or {}
    local times = {}
    for _, lot in ipairs(book.finished or {}) do
        if recent(lot, now, days) then
            local sold = lot.gross and not lot.partial
            if sold then
                report.sold = report.sold + 1
                if lot.boughtAt and lot.boughtAt <= lot.closedAt then
                    times[#times + 1] = lot.closedAt - lot.boughtAt
                end
            end
            addRow(report, lot, sold and "Sold" or "Partial")
        end
    end
    for key, lots in pairs(book.costs or {}) do
        for _, lot in ipairs(lots) do
            addRow(report, lot, "Open", nil, key)
        end
    end
    for _, listing in pairs(book.listings or {}) do
        if listing.cost then
            addRow(report, listing.cost, listing.partial and "Partial" or "Listed", listing)
        end
    end
    for suffix, profit in pairs(report.suffixes) do
        if profit > (report.best or 0) or (profit == report.best and suffix < report.suffix) then
            report.suffix, report.best = suffix, profit
        end
    end
    if #times > 0 then
        table.sort(times)
        report.median = math.floor((times[math.ceil(#times / 2)] + times[math.floor(#times / 2) + 1]) / 2)
    end
    table.sort(report.rows, function(a, b)
        if a.at ~= b.at then
            return a.at > b.at
        end
        return a.link < b.link
    end)
    return report
end
