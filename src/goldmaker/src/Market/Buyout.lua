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
    local queryKey = {
        itemID = key.itemID,
        itemLevel = key.itemLevel,
        itemSuffix = key.itemSuffix,
        battlePetSpeciesID = key.battlePetSpeciesID,
    }
    return {
        item = search.item,
        key = queryKey,
        id = id,
        price = price,
        link = link,
        expires = now + 15,
        competitor = competitor(rows, id, link),
        valid = function()
            local latest = search.api.results(key)
            if search.item.sales and search.item.target then
                local other = competitor(latest, id, link)
                if other and other < search.item.target then
                    return false
                end
                local scenario = search.item.scenario
                if
                    not other
                    and scenario
                    and scenario.kind == "Next ask"
                    and search.api.complete
                    and search.api.complete(key, latest)
                then
                    return false
                end
            end
            for _, live in ipairs(latest) do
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
    local base = not variant and addon.tradeKey(search.item.link)
    local rows = search.api.results(key)
    local matched, readable = false, true
    local listing
    for _, row in ipairs(rows) do
        if not row.itemLink or not row.quantity or row.quantity < 1 then
            readable = false
        elseif matches(row, search.item, variant) then
            matched = true
            if verified(row) and not listing then
                listing = row
            end
        elseif base and row.buyoutAmount == search.item.cost and addon.tradeKey(row.itemLink) == base then
            -- Another link context can describe the same gear. Keep it for review.
            readable = false
        end
    end
    -- A partial page, a missing link or an unrelated query cannot retire a deal.
    local complete = readable and search.api.complete and search.api.complete(key, rows) == true
    if listing then
        local quote = makeQuote(search, key, rows, listing, now)
        quote.complete = complete
        return quote, true
    end
    return nil, matched, not matched and complete
end
