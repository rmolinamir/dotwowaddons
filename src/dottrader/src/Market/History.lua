local _, addon = ...
-- Session-only keys let a scan refresh changed estimates without repricing every listing.
addon.changedSales = {}
-- Saved history is organized by roll. Index the auction IDs once per market
-- so an update with a different link cannot count the same auction twice.
local saleIDs = setmetatable({}, { __mode = "k" })
local function knownSales(db)
    if not saleIDs[db] then
        local ids = {}
        for _, item in pairs(db.items) do
            for id in pairs(item.sales) do
                if type(id) == "number" then
                    ids[id] = true
                end
            end
        end
        saleIDs[db] = ids
    end
    return saleIDs[db]
end

local function prune(items, today)
    for key, history in pairs(items) do
        for d in pairs(history.asks) do
            if today - d >= 30 then
                history.asks[d] = nil
            end
        end
        for id, sale in pairs(history.sales) do
            if today - sale.day >= 30 then
                history.sales[id] = nil
            end
        end
        if not next(history.asks) and not next(history.sales) then
            items[key] = nil
        end
    end
end

---@return DottraderMarket
function addon.prepareMarket(db, today, house)
    if db.day ~= today then
        prune(db.items, today)
        saleIDs[db] = nil
        for id, day in pairs(db.postedIDs or {}) do
            if today - day >= 30 then
                db.postedIDs[id] = nil
            end
        end
        db.day = today
    end
    db.house = house
    return db
end

local function history(db, key)
    db.items[key] = db.items[key] or { asks = {}, sales = {} }
    return db.items[key]
end

-- A completed scan has already validated each row and resolved its exact key.
function addon.recordAsk(db, key, link, cost)
    local h = history(db, key)
    h.link = link
    local asks = h.asks
    asks[db.day] = math.min(asks[db.day] or cost, cost)
end

---@param db DottraderMarket
---@param row DottraderListing|ItemSearchResultInfo|nil
function addon.observe(db, row)
    if
        not row
        or row.quantity ~= 1
        or not row.buyoutAmount
        or row.buyoutAmount <= 0
        or row.containsOwnerItem
        or row.containsAccountItem
    then
        return
    end
    local key, id = addon.variant(row.itemLink)
    if not key then
        return
    end
    addon.recordAsk(db, key, row.itemLink, row.buyoutAmount)
    return key, id
end

function addon.reservePost(db, id)
    db.postedIDs = db.postedIDs or {}
    db.postedIDs[id] = db.day
end

function addon.storeSale(db, key, price, auctionID, link)
    if type(auctionID) == "number" then
        local ids = knownSales(db)
        if ids[auctionID] then
            return
        end
        ids[auctionID] = true
    end
    local h = history(db, key)
    h.link = link or h.link
    local sales = h.sales
    if sales[auctionID] then
        return nil
    end
    sales[auctionID] = { day = db.day, price = price }
    addon.changedSales[key] = true
    return sales[auctionID]
end

function addon.removeManualSale(db)
    local h = db.items[db.lastManual]
    if not h or not h.sales[db.lastID] then
        return false
    end
    h.sales[db.lastID] = nil
    addon.changedSales[db.lastManual] = true
    db.lastManual = nil
    return true
end

function addon.samples(db, key, externalLows)
    local h = db.items[key]
    local sold, asks = {}, {}
    local lows = {}
    for dayIndex, price in pairs(externalLows or {}) do
        lows[dayIndex] = price
    end
    local external = next(lows) ~= nil
    if h then
        for _, sale in pairs(h.sales) do
            sold[#sold + 1] = sale.price
        end
        for d, price in pairs(h.asks) do
            if d < db.day then
                lows[d] = math.min(lows[d] or price, price)
            end
        end
    end
    for _, price in pairs(lows) do
        asks[#asks + 1] = price
    end
    return sold, asks, external
end

-- Keep at most one completed scan low per hour and per item in Dip Watch.
function addon.recordDips(db, items, now)
    local hour = math.floor(now / 3600)
    local history = db.dips or {}
    db.dips = history
    for h in pairs(history) do
        if h < hour - 24 then
            history[h] = nil
        end
    end
    local current = history[hour] or {}
    history[hour] = current
    for _, item in ipairs(items) do
        local key = item.key
        item.previousHour = history[hour - 1] and history[hour - 1][key]
        local low
        for h, bucket in pairs(history) do
            if h < hour and bucket[key] then
                low = math.min(low or bucket[key], bucket[key])
            end
        end
        item.previousDay = low
        current[key] = math.min(item.cost, current[key] or item.cost)
    end
end
