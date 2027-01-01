local _, addon = ...

function addon.singleBuyout(row)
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

local function competitor(rows, id, link, rivals, newRival)
    local key = addon.tradeKey(link)
    local lowest
    for _, other in ipairs(rows) do
        if other.auctionID ~= id and addon.singleBuyout(other) then
            local roll = addon.tradeKey(other.itemLink)
            if roll == key then
                lowest = math.min(lowest or other.buyoutAmount, other.buyoutAmount)
            elseif rivals and verified(other) then
                local threshold = rivals[roll] or (newRival and newRival(roll, other.itemLink))
                if threshold and other.buyoutAmount < threshold then
                    return nil, true
                end
            end
        end
    end
    return lowest, false
end

-- Keep one count per price. A later replication batch can contain several
-- copies at that price but cannot establish that they are still for sale.
function addon.gearStock(rows, link, complete)
    local key = addon.tradeKey(link)
    local _, base = addon.variant(link)
    local stock = { complete = complete == true, prices = {}, count = 0, siblings = {}, links = {} }
    for _, row in ipairs(rows) do
        local current = addon.singleBuyout(row) and addon.tradeKey(row.itemLink)
        local price = row.buyoutAmount
        if current and current == key then
            stock.count = stock.count + 1
            stock.prices[price] = (stock.prices[price] or 0) + 1
            if not stock.low or price < stock.low then
                stock.low, stock.nextAsk = price, stock.low
            elseif not stock.nextAsk or price < stock.nextAsk then
                stock.nextAsk = price
            end
        elseif current and base and verified(row) then
            local _, other = addon.variant(row.itemLink)
            if other == base and (not stock.siblings[current] or price < stock.siblings[current]) then
                stock.siblings[current], stock.links[current] = price, row.itemLink
            end
        end
    end
    return stock
end

local function matches(row, item, variant)
    if not addon.singleBuyout(row) or row.buyoutAmount ~= item.cost then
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
    local target = search.item.resale and search.item.target
    local rivals = search.rivals
    local needsCopy = search.item.scenario and search.item.scenario.kind == "Next ask"
    local queryKey = {
        itemID = key.itemID,
        itemLevel = key.itemLevel,
        itemSuffix = key.itemSuffix,
        battlePetSpeciesID = key.battlePetSpeciesID,
    }
    return {
        item = search.item,
        key = queryKey,
        target = target,
        id = id,
        price = price,
        link = link,
        expires = now + 15,
        competitor = competitor(rows, id, link),
        valid = function()
            local latest = search.api.results(key)
            if target then
                local other, cheaperRival = competitor(latest, id, link, rivals, search.newRival)
                if cheaperRival or other and other < target then
                    return false
                end
                if not other and needsCopy and search.api.complete and search.api.complete(key, latest) then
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
    local stock = addon.gearStock(rows, search.item.link, complete)
    if listing then
        local quote = makeQuote(search, key, rows, listing, now)
        quote.complete = complete
        return quote, true, nil, stock
    end
    return nil, matched, not matched and complete, stock
end
