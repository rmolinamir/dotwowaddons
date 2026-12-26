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

function addon.dayQuantity(item, cash)
    if not item.soldUnits or not cash then
        return
    end
    return math.min(math.floor(item.soldUnits / 7), math.floor(cash / item.cost), item.available, 999999)
end

function addon.materialFirst(a, b)
    if a.soldUnits ~= b.soldUnits then
        return (a.soldUnits or 0) > (b.soldUnits or 0)
    end
    return a.key < b.key
end
