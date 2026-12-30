local _, addon = ...
function addon.tsmReady()
    return type(TSM_API) == "table" and type(TSM_API.GetCustomPriceValue) == "function"
end

local function tsm(id, expression)
    if not addon.tsmReady() then
        return
    end
    -- Use an explicit base item. TSM's variant coverage can differ by source.
    local ok, price = pcall(TSM_API.GetCustomPriceValue, expression, "i:" .. id)
    if ok and type(price) == "number" and price > 0 and price < math.huge then
        return price
    end
end

function addon.baseReference(id)
    local rate = tsm(id, "10000 * dbregionsalerate")
    return { price = tsm(id, "dbmarket"), rate = rate and rate <= 10000 and rate or nil }
end

function addon.regionalVolume(id)
    local scaled = tsm(id, "100 * dbregionsoldperday")
    return scaled and scaled / 100
end

function addon.destroyReference(id)
    return tsm(id, "destroy")
end
