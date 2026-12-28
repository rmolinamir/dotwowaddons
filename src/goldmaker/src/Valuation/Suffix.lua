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

function addon.premiums(db)
    local groups, counts = {}, {}
    for _, history in pairs(db.items) do
        for _, sale in pairs(history.sales) do
            if sale.group then
                counts[sale.group] = (counts[sale.group] or 0) + 1
            end
            if sale.group and sale.base and sale.base > 0 then
                groups[sale.group] = groups[sale.group] or {}
                local list = groups[sale.group]
                list[#list + 1] = math.floor(sale.price * 10000 / sale.base)
            end
        end
    end
    local model = {}
    for group, list in pairs(groups) do
        local ratio = median(list)
        if ratio then
            model[group] = { ratio = ratio, samples = #list }
        end
    end
    return model, counts
end

local function confidence(offer)
    if offer.value or not offer.scenario then
        return 3
    end
    if offer.scenario.kind == "Next ask" then
        return 1
    end
    return 2
end

-- Compare rates only within their source. A failed local history carries
-- more information than a regional rate, even when the latter is high.
local function demand(offer)
    local posts = offer.posts
    if posts then
        return posts.sold > 0 and 3 or 0, posts.sold / posts.total
    end
    local rate = offer.reference and offer.reference.rate
    if rate then
        return 2, rate
    end
    return 1, 0
end

function addon.rank(a, b, byDemand)
    local am = a.scenario and a.scenario.margin or a.margin or 0
    local bm = b.scenario and b.scenario.margin or b.margin or 0
    -- Keep estimated sales ahead of listings. A lone optimistic seller
    -- should never outrank a supported estimate solely on price.
    local bothProfitable = am > 0 and bm > 0
    if bothProfitable then
        local ca, cb = confidence(a), confidence(b)
        if ca ~= cb then
            return ca > cb
        end
    end
    -- All rolls can include items with no target. Order those among
    -- themselves without letting a popular item displace a profitable one.
    if byDemand and (bothProfitable or am == bm) then
        local sourceA, rateA = demand(a)
        local sourceB, rateB = demand(b)
        if sourceA ~= sourceB then
            return sourceA > sourceB
        end
        if rateA ~= rateB then
            return rateA > rateB
        end
    end
    if am ~= bm then
        return am > bm
    end
    if a.discount ~= b.discount then
        return a.discount > b.discount
    end
    return a.key < b.key
end

function addon.rankDemand(a, b)
    return addon.rank(a, b, true)
end
