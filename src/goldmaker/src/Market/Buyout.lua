local _, addon = ...

local function singleBuyout(row)
    return row.itemLink
        and not row.containsOwnerItem
        and not row.containsAccountItem
        and row.quantity == 1
        and row.buyoutAmount
        and row.buyoutAmount > 0
end

-- Price checks can display a match even if ownership is unknown.
-- A purchase requires explicit ownership flags and a stable auction ID.
local function verified(row)
    return row.auctionID
        and row.auctionID > 0
        and row.containsOwnerItem == false
        and row.containsAccountItem == false
end

local function competitor(rows, id, link)
    local key = addon.tradeKey(link)
    local lowest
    for _, other in ipairs(rows) do
        if other.auctionID ~= id and singleBuyout(other) and addon.tradeKey(other.itemLink) == key then
            lowest = math.min(lowest or other.buyoutAmount, other.buyoutAmount)
        end
    end
    return lowest
end

local function matches(row, item, variant)
    if not singleBuyout(row) or row.buyoutAmount ~= item.cost then
        return false
    end
    if variant then
        return addon.variant(row.itemLink) == variant
    end
    return row.itemLink == item.link
end

local function makeQuote(search, key, rows, row, now)
    -- Capture immutable values. The provider may reuse or mutate its result rows.
    local id, link, price = row.auctionID, row.itemLink, row.buyoutAmount
    return {
        item = search.item,
        id = id,
        price = price,
        link = link,
        expires = now + 15,
        competitor = competitor(rows, id, link),
        valid = function()
            for _, live in ipairs(search.api.results(key)) do
                if
                    live.auctionID == id
                    and live.itemLink == link
                    and verified(live)
                    and live.quantity == 1
                    and live.buyoutAmount == price
                then
                    return true
                end
            end
            return false
        end,
    }
end

function addon.findBuyout(search, key, now)
    local variant = addon.variant(search.item.link)
    local rows = search.api.results(key)
    local matched = false
    for _, row in ipairs(rows) do
        if matches(row, search.item, variant) then
            matched = true
            if verified(row) then
                return makeQuote(search, key, rows, row, now), true
            end
        end
    end
    return nil, matched
end
