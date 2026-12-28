local _, addon = ...
local retainedLevels, maxQuantity = 3, 999999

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
            levels[retainedLevels + 1] = nil
            return
        end
    end
    if #levels < retainedLevels then
        levels[#levels + 1] = { price = price, units = units }
    end
end

local function affordable(item, cash, units)
    if cash then
        return math.min(units, math.floor(cash / item.cost), item.available, maxQuantity)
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

local function positiveInteger(value)
    return type(value) == "number" and value > 0 and value == math.floor(value)
end

-- A new live batch can change the shared levels before the selected row
-- repaints. Only project a purchase that still fits the displayed low.
local function matchesLow(item, quantity)
    local low = item.levels[1]
    if not low or item.cost ~= low.price or item.available ~= low.units then
        return false
    end
    local previous = 0
    for _, level in ipairs(item.levels) do
        if
            not positiveInteger(level.price)
            or level.price <= previous
            or not positiveInteger(level.units)
        then
            return false
        end
        previous = level.price
    end
    return quantity <= low.units
end

function addon.materialResale(item, quantity, house, live)
    if not item or not item.commodity or not item.levels then
        return
    end
    if not positiveInteger(quantity) or quantity > maxQuantity or not matchesLow(item, quantity) then
        return
    end
    local levels = item.levels
    local result = {}
    if quantity < item.available then
        result.ask, result.remaining = item.cost, item.available - quantity
    elseif levels[2] then
        result.ask, result.remaining = levels[2].price, levels[2].units
    end
    local order = { cost = item.cost, quantity = quantity }
    result.gain, result.minimum = addon.postReturn(order, result.ask, house)
    if result.minimum then
        local below = 0
        for _, level in ipairs(levels) do
            if level.price >= result.minimum then
                break
            end
            below = below + level.units
        end
        result.below = below - quantity
        -- New batches can add units even at a known price. Once complete,
        -- omitted prices must be at least one copper above the last level.
        result.lowerBound = live == true
            or (#levels == retainedLevels and levels[retainedLevels].price + 1 < result.minimum)
    end
    return result
end
