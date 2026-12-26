local _, addon = ...

function addon.sale(db, key, price, auctionID, link)
    local sale = addon.storeSale(db, key, price, auctionID, link)
    if not sale then
        return false
    end
    addon.opportunities.prices.record(sale, link)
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
    if not addon.removeManualSale(db) then
        return false
    end
    addon.opportunities.prices.invalidate()
    return true
end
