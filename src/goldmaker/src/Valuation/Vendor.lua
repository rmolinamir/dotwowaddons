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
