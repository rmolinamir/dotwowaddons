local _, addon = ...

-- Providers can independently supply daily asks, base-item statistics and vendor prices.
---@param sources DottraderProviders
function addon.newOpportunities(sources)
    local service = {
        prices = addon.newPricing(sources),
        tsmReady = sources.tsmReady,
        levelingReady = sources.levelingReady,
    }
    function service.identify(offer, cache)
        offer.gear = sources.gear and sources.gear(offer.key)
        if sources.fit and offer.link and offer.key:match("^%d+:%d+$") then
            offer.fit, offer.hasWeights = sources.fit(offer.link, cache)
            local coverage = cache and cache.coverage
            if coverage then
                coverage.leveling = coverage.leveling or offer.hasWeights or offer.fit ~= nil
            end
        end
        return offer
    end

    function service.inspect(db, key, id, link, cost, cache)
        local offer = service.prices.estimate(db, key, id, link, cost, cache)
        return service.identify(offer, cache)
    end

    function service.compare(index, key, id, link, cost)
        index:add(key, id, link, cost, sources.group and sources.group(link))
    end

    local function suffix(db, rows, order)
        local index = addon.newComparisons()
        local lowest, cache, results = {}, { coverage = {} }, {}
        for _, row in ipairs(rows) do
            local key, id = addon.observe(db, row)
            if key then
                service.compare(index, key, id, row.itemLink, row.buyoutAmount)
            end
            if key and (not lowest[key] or row.buyoutAmount < lowest[key].cost) then
                lowest[key] = { id = id, cost = row.buyoutAmount, link = row.itemLink }
            end
        end
        for key, row in pairs(lowest) do
            local offer = service.inspect(db, key, row.id, row.link, row.cost, cache)
            index:apply(offer, db.house)
            results[#results + 1] = offer
        end
        table.sort(results, order or addon.rank)
        return results, index, cache.coverage
    end

    local function vendor(snapshot)
        local results = {}
        for index, row in ipairs(snapshot.rows) do
            if addon.singleBuyout(row) then
                local price = sources.vendor(row.itemLink)
                local gain = addon.vendorProfit(row, price)
                if not price then
                    snapshot.missing = snapshot.missing + 1
                elseif gain then
                    results[#results + 1] = {
                        key = tostring(row.auctionID or index),
                        link = row.itemLink,
                        quantity = row.quantity,
                        cost = row.buyoutAmount,
                        value = row.buyoutAmount + gain,
                        margin = gain,
                        discount = 0,
                    }
                end
            end
        end
        table.sort(results, addon.rank)
        return results
    end

    function service.review(mode, order)
        local snapshot, reason = sources.search(mode)
        if not snapshot then
            return nil, reason
        end
        if mode == "vendor" then
            snapshot.items = vendor(snapshot)
        else
            snapshot.items, snapshot.comparisons, snapshot.coverage =
                suffix(addon.market(), snapshot.rows, order)
        end
        return snapshot
    end
    return service
end

-- Persisted rows from older builds may have a variant key but no link.
function addon.saleHistory(db)
    local items = {}
    for key, history in pairs(db.items) do
        for id, sale in pairs(history.sales) do
            items[#items + 1] = {
                key = key .. "/" .. tostring(id),
                link = history.link or ("Variant " .. key),
                value = sale.price,
                age = db.day - sale.day,
                manual = type(id) == "string",
                undoable = db.lastManual == key and db.lastID == id,
            }
        end
    end
    table.sort(items, function(a, b)
        if a.undoable ~= b.undoable then
            return a.undoable
        end
        if a.age ~= b.age then
            return a.age < b.age
        end
        return a.key < b.key
    end)
    return items
end
