local _, addon = ...

-- The buyout covers the listing. The vendor price covers one item.
function addon.vendorProfit(row, unitPrice)
    if row.containsOwnerItem or row.containsAccountItem then
        return
    end
    if not row.buyoutAmount or row.buyoutAmount <= 0 then
        return
    end
    if not unitPrice or not row.quantity or row.quantity < 1 then
        return
    end
    local profit = unitPrice * row.quantity - row.buyoutAmount
    if profit > 0 then
        return profit
    end
end

-- The scanner supplies unit prices for commodities and totals for every
-- indivisible listing. Keep sort comparisons free of temporary batch tables.
local function affordableGain(item, cash)
    if not cash or not item.cost or item.cost <= 0 or not (item.margin or item.value) then
        return
    end
    local margin = item.margin or item.value - item.cost
    if item.commodity then
        if not item.available then
            return
        end
        local units = math.min(item.available, math.floor(cash / item.cost), 999999)
        return units * margin, units, units * item.cost
    end
    if cash < item.cost then
        return 0, 0, 0
    end
    return margin, item.quantity or 1, item.cost
end

function addon.vendorBatch(item, cash)
    local gain, units, spend = affordableGain(item, cash)
    if gain then
        return { units = units, spend = spend, payout = spend + gain, gain = gain }
    end
end

function addon.vendorDepth(offer, depth, now)
    local levels = {}
    for price, units in pairs(depth) do
        if price > 0 and price < offer.value and units > 0 then
            levels[#levels + 1] = { price = price, units = units }
        end
    end
    table.sort(levels, function(a, b)
        return a.price < b.price
    end)
    offer.vendorLevels, offer.checkedAt = levels, now
end

-- The auction house fills the lowest prices first. Never use an average
-- to justify crossing a price at which one more unit loses money.
function addon.vendorSweep(item, cash, now, requested)
    if
        not item
        or not item.commodity
        or item.purchased
        or not cash
        or cash < 0
        or not item.vendorLevels
        or not item.checkedAt
        or now < item.checkedAt
        or now - item.checkedAt >= 15
    then
        return
    end
    local limit = math.min(requested or 999999, 999999)
    local units, spend, tiers, highest = 0, 0, 0, nil
    for _, level in ipairs(item.vendorLevels) do
        if level.price >= item.value then
            break
        end
        local take = math.min(limit - units, level.units, math.floor((cash - spend) / level.price))
        if take <= 0 then
            break
        end
        tiers, highest = tiers + 1, level.price
        units = units + take
        spend = spend + level.price * take
        if units == limit or take < level.units then
            break
        end
    end
    if units > 0 and (not requested or requested == units) then
        local payout = units * item.value
        return {
            units = units,
            tiers = tiers,
            highest = highest,
            spend = spend,
            payout = payout,
            gain = payout - spend,
        }
    end
end

function addon.vendorOrder(cash)
    return function(a, b)
        local left = affordableGain(a, cash) or 0
        local right = affordableGain(b, cash) or 0
        if left ~= right then
            return left > right
        end
        return addon.rank(a, b)
    end
end
