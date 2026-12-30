local _, addon = ...

function addon.sale(db, key, price, auctionID, link)
    local sale = addon.storeSale(db, key, price, auctionID, link)
    if not sale then
        return false
    end
    addon.opportunities.prices.record(sale, link)
    return true
end

-- Owned auctions may arrive before the creation ID. Hold untracked sales
-- until we can exclude every ID claimed by the outstanding post.
function addon.recordOwned(db, rows, soldStatus, book, post, at)
    local sales = addon.ledger.settle(book, rows, soldStatus, db.house, db.day, db.postedIDs, at)
    for _, sale in ipairs(sales) do
        if post and not sale.tracked then
            post.deferred = post.deferred or {}
            post.deferred[sale.id] = sale
        else
            addon.sale(db, sale.key, sale.price, sale.id, sale.link)
        end
    end
end

function addon.releaseSales(post)
    for id, sale in pairs(post.deferred or {}) do
        if not post.created[id] then
            addon.sale(post.market, sale.key, sale.price, id, sale.link)
        end
    end
    post.deferred = nil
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
