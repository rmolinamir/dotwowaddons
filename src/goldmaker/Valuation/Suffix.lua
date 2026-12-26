local _, addon = ...
local floor = math.floor
local function median(values)
    local n = #values
    if n < 3 then
        return
    end
    table.sort(values)
    return floor((values[floor((n + 1) / 2)] + values[floor((n + 2) / 2)]) / 2)
end

-- Do not sort the caller's chronological history in place.
local function midpoint(prices)
    local copy = {}
    for i, price in ipairs(prices) do
        copy[i] = price
    end
    return median(copy)
end

---@param sold number[] Gross sale prices in copper
---@param asks number[] Daily listing lows in copper
---@param cost number? Total buyout, when reviewing an active listing
---@param house string
function addon.evaluate(sold, asks, cost, house)
    local value, low = midpoint(sold), midpoint(asks)
    local margin
    if value and cost and house ~= "Neutral" then
        margin = floor(value * 95 / 100) - cost
    end
    return {
        value = value,
        floor = low,
        sales = #sold,
        days = #asks,
        margin = margin,
        discount = cost and low and low > 0 and (low - cost) / low or 0,
    }
end

function addon.rank(a, b)
    local am, bm = a.margin or 0, b.margin or 0
    if am ~= bm then
        return am > bm
    end
    if a.discount ~= b.discount then
        return a.discount > b.discount
    end
    return a.key < b.key
end
