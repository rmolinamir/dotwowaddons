local _, addon = ...

-- Providers can independently supply daily asks, base-item statistics and vendor prices.
---@param sources GMProviders
function addon.newOpportunities(sources)
    local service = {}

    ---@return GMOpportunity
    function service.inspect(db, key, id, link, cost, cache)
        local lows = sources.lows(db, key, link)
        local sold, asks, external = addon.samples(db, key, lows)
        local result = addon.evaluate(sold, asks, cost, db.house)
        cache = cache or {}
        cache[id] = cache[id] or sources.reference(id)
        result.reference = cache[id]
        result.external = external
        result.link = link
        result.key = key
        result.cost = cost
        return result
    end

    local function suffix(db, rows)
        local lowest, cache, results = {}, {}, {}
        for _, row in ipairs(rows) do
            local key, id = addon.observe(db, row)
            if key and (not lowest[key] or row.buyoutAmount < lowest[key].cost) then
                lowest[key] = { id = id, cost = row.buyoutAmount, link = row.itemLink }
            end
        end
        for key, row in pairs(lowest) do
            results[#results + 1] = service.inspect(db, key, row.id, row.link, row.cost, cache)
        end
        table.sort(results, addon.rank)
        return results
    end

    local function vendor(snapshot)
        local results = {}
        for index, row in ipairs(snapshot.rows) do
            if
                row.buyoutAmount
                and row.buyoutAmount > 0
                and not row.containsOwnerItem
                and not row.containsAccountItem
            then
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

    function service.review(mode)
        local snapshot, reason = sources.search(mode)
        if not snapshot then
            return nil, reason
        end
        if mode == "vendor" then
            snapshot.items = vendor(snapshot)
        else
            snapshot.items = suffix(addon.market(), snapshot.rows)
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
