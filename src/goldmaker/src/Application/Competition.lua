local _, addon = ...

-- One competing copy caps the resale of the same gear in both queues.
-- It does not change a merchant payout or the value of enchanting materials.
function addon.watchOffer(mode, house, ref, row, nextAsk)
    local cost = row.buyoutAmount
    local value = ref.price
    if mode == "destroy" then
        value = ref.destroy
    end
    if not value or house == "Neutral" then
        return
    end
    local resale = mode == "dip" and not row.commodity and "dip" or nil
    local ceiling = resale and nextAsk
    local target, margin = addon.resaleSpread(cost, value, ceiling)
    if margin <= 0 then
        return
    end
    return addon.present({
        link = row.itemLink,
        commodity = row.commodity,
        available = row.available,
        key = addon.tradeKey(row.itemLink),
        cost = cost,
        resale = resale,
        value = value,
        target = target,
        nextAsk = ceiling,
        margin = margin,
        discount = 1 - cost / target,
        reference = ref,
    })
end

-- A live scan has incremental rankings. A finished scan retains only the
-- ordered arrays. Revisit one key on a player check, never every scan frame.
local function find(data, mode, key)
    if data.rankings then
        return data.rankings[mode].items[key]
    end
    for i, item in ipairs(data[mode]) do
        if item.key == key then
            return item, i
        end
    end
end

-- A later, incomplete check leaves the last observed offer in place. Its
-- checked flag still blocks older scan batches from replacing that offer.
function addon.commodityStatus(snapshot, key)
    if snapshot.unverifiedCommodities and snapshot.unverifiedCommodities[key] then
        return "unverified"
    end
    if snapshot.checkedCommodities and snapshot.checkedCommodities[key] then
        return "checked"
    end
end

-- A quote verifies the purchase total only. If Stop restored a previous
-- scan, even an offer at the same price can have different competitors.
function addon.isCurrentCommodity(data, mode, item)
    return data ~= nil and find(data, mode, item.key) == item
end

local function publish(data, mode, key, item, index)
    if data.rankings then
        data.rankings[mode]:put(key, item)
        return
    end
    local list = data[mode]
    if item then
        list[index or #list + 1] = item
    elseif index then
        table.remove(list, index)
    end
    local order = mode == "materials" and addon.materialFirst or mode == "suffix" and data.suffixOrder
    table.sort(list, order or addon.rank)
end

function addon.refreshCompetition(data, key, house)
    local suffix, suffixIndex = find(data, "suffix", key)
    if suffix and addon.reprice(suffix, data.comparisons, house) then
        publish(data, "suffix", key, suffix, suffixIndex)
    end

    local dip, dipIndex = find(data, "dip", key)
    local item = dip or suffix
    local ceiling = data.comparisons:nextAsk(key)
    if not item or not item.reference or (dip and dip.nextAsk == ceiling) then
        return
    end
    local row = { itemLink = item.link, buyoutAmount = item.cost }
    local updated = addon.watchOffer("dip", house, item.reference, row, ceiling)
    if updated and dip then
        updated.previousHour, updated.previousDay = dip.previousHour, dip.previousDay
    end
    if dip or updated then
        publish(data, "dip", key, updated, dipIndex)
    end
end

-- Replace the entire item. Any later rows from an older replication response
-- are stale, even those at prices we have not seen yet.
function addon.replaceCommodity(data, item, offers)
    local key = tostring(item.commodity)
    local low = offers.materials and offers.materials.cost
    data.prices[key] = low
    data.checkedCommodities = data.checkedCommodities or {}
    data.checkedCommodities[key] = true
    if data.unverifiedCommodities then
        data.unverifiedCommodities[key] = nil
    end
    if data.rankings then
        data.lowest[key], data.levels[key], data.counts[key] = nil, nil, nil
        data.asks[key] = low
    end
    for _, mode in ipairs({ "materials", "vendor", "dip" }) do
        local prior, index = find(data, mode, key)
        local replacement = offers[mode]
        if prior then
            prior.purchased = true
        end
        if mode == "dip" then
            if prior then
                item.previousHour, item.previousDay = prior.previousHour, prior.previousDay
            end
            if replacement then
                replacement.previousHour, replacement.previousDay = item.previousHour, item.previousDay
            end
        end
        if prior or replacement then
            publish(data, mode, key, replacement, index)
        end
    end
end
