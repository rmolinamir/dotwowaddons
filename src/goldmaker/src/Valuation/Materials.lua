local _, addon = ...

-- Retain only the cheapest three distinct levels. A discarded price can
-- never become competitive as more rows arrive in the same scan.
function addon.addLevel(levels, price, units)
    for index, level in ipairs(levels) do
        if price == level.price then
            level.units = level.units + units
            return
        end
        if price < level.price then
            table.insert(levels, index, { price = price, units = units })
            levels[4] = nil
            return
        end
    end
    if #levels < 3 then
        levels[#levels + 1] = { price = price, units = units }
    end
end

local function affordable(item, cash, units)
    if cash then
        return math.min(units, math.floor(cash / item.cost), item.available, 999999)
    end
end

function addon.dayQuantity(item, cash)
    if item.soldUnits then
        return affordable(item, cash, math.floor(item.soldUnits / 7))
    end
end

function addon.shareQuantity(item, cash)
    return affordable(item, cash, math.ceil(item.available * 33 / 100))
end

function addon.materialFirst(a, b)
    if a.soldUnits ~= b.soldUnits then
        return (a.soldUnits or 0) > (b.soldUnits or 0)
    end
    return a.key < b.key
end
