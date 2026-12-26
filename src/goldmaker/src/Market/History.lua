local _, addon = ...
local floor = math.floor
-- Session-only keys let a scan refresh changed estimates without repricing every listing.
addon.changedSales = {}
local function day()
    return floor(GetServerTime() / 86400)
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

---@return GMMarket
function addon.market()
    local today = day()
    local house = addon.house or UnitFactionGroup("player") or "Neutral"
    local scope = table.concat({ GetCurrentRegion(), GetRealmName(), house }, "/")
    goldmakerDB = goldmakerDB or {}
    local db = goldmakerDB[scope] or { items = {} }
    goldmakerDB[scope] = db
    if db.day ~= today then
        prune(db.items, today)
        db.day = today
    end
    db.house = house
    return db
end

local function history(db, key)
    db.items[key] = db.items[key] or { asks = {}, sales = {} }
    return db.items[key]
end

---@param db GMMarket
---@param row GMListing|ItemSearchResultInfo|nil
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
    local h = history(db, key)
    h.link = row.itemLink
    local asks = h.asks
    asks[db.day] = math.min(asks[db.day] or row.buyoutAmount, row.buyoutAmount)
    return key, id
end

function addon.sale(db, key, price, auctionID, link)
    local h = history(db, key)
    h.link = link or h.link
    local sales = h.sales
    if sales[auctionID] then
        return false
    end
    sales[auctionID] = { day = db.day, price = price }
    if addon.opportunities then
        addon.opportunities.prices.record(sales[auctionID], link)
    end
    addon.changedSales[key] = true
    return true
end

function addon.recordOwned(rows, soldStatus)
    local db = addon.market()
    for _, row in ipairs(rows) do
        -- Require a final bid matching the buyout. A posted buyout alone proves nothing.
        local key = addon.variant(row.itemLink)
        if
            key
            and row.status == soldStatus
            and row.quantity == 1
            and row.auctionID
            and row.auctionID > 0
            and row.bidAmount
            and row.bidAmount > 0
            and row.bidAmount == row.buyoutAmount
        then
            addon.sale(db, key, row.bidAmount, row.auctionID, row.itemLink)
        end
    end
end

function addon.manualSale(db, key, price, link)
    db.serial = (db.serial or 0) + 1
    db.lastManual, db.lastID = key, "manual" .. db.serial
    addon.sale(db, key, price, db.lastID, link)
end

function addon.undoSale(db)
    local h = db.items[db.lastManual]
    if not h or not h.sales[db.lastID] then
        return false
    end
    h.sales[db.lastID] = nil
    if addon.opportunities then
        addon.opportunities.prices.invalidate()
    end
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
