local _, addon = ...

function addon.sale(db, key, price, auctionID, link)
    local sale = addon.storeSale(db, key, price, auctionID, link)
    if not sale then
        return false
    end
    addon.opportunities.prices.record(sale, link)
    return true
end

function addon.recordOwned(db, rows, soldStatus, book, created)
    local sales = addon.ledger.settle(book, rows, soldStatus, db.house, db.day, created)
    for _, sale in ipairs(sales) do
        addon.sale(db, sale.key, sale.price, sale.id, sale.link)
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
