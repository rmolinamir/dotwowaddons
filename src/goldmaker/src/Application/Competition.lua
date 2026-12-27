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
    table.sort(list, mode == "suffix" and data.suffixOrder or addon.rank)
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
