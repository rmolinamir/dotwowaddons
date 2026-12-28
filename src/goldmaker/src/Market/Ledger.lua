local _, addon = ...

-- Saved costs are queued per variant. Two identical items cannot be distinguished
-- until the client supplies bag GUIDs, so keep their purchase order.
local ledger = {}
addon.ledger = ledger

function ledger.forCharacter(market, character)
    if not character then
        return
    end
    market.ledger = market.ledger or {}
    local books = market.ledger
    books[character] = books[character] or { costs = {}, listings = {}, lost = 0 }
    return books[character]
end

local function appendCost(book, link, cost)
    local key = addon.tradeKey(link)
    if not key then
        return
    end
    local costs = book.costs[key] or {}
    book.costs[key] = costs
    costs[#costs + 1] = cost
end

function ledger.purchase(book, trade)
    local quantity = trade.quantity or 1
    appendCost(
        book,
        trade.link,
        { price = trade.charge / quantity, quantity = quantity, source = trade.source }
    )
end

function ledger.post(book, id, trade, itemKey)
    local listing = addon.postedListing(trade, itemKey)
    book.posted = (book.posted or 0) + 1
    book.listings[id] = listing

    -- Posting order need not match bag order. Remove only the record
    -- assigned to the selected bag item, even if two prices are equal.
    local assigned = trade.item.costRecord
    if not assigned then
        return
    end
    local costs = book.costs[addon.tradeKey(trade.link)]
    for index, cost in ipairs(costs or {}) do
        if cost == assigned then
            listing.cost = table.remove(costs, index)
            return
        end
    end
end

function ledger.returnListing(book, id, expiryDay)
    local listing = book.listings[id]
    if not listing then
        return
    end
    if expiryDay then
        addon.resolvePost(book, listing, false, expiryDay)
    end
    if listing.cost then
        appendCost(book, listing.link, listing.cost)
    end
    book.lost = book.lost + listing.deposit
    book.listings[id] = nil
end

local function settleListing(book, listing, row, house, day)
    addon.recordVolume(book, listing, day)
    addon.resolvePost(book, listing, true, day)
    if house ~= "Neutral" then
        book.proceeds = (book.proceeds or 0) + math.floor(row.bidAmount * 95 / 100)
    end
    book.listings[row.auctionID] = nil
end

-- Only verified rows can affect either personal proceeds or market history.
function ledger.settle(book, rows, soldStatus, house, day, reserved)
    local sales = {}
    for _, row in ipairs(rows) do
        local id = row.auctionID
        local listing = book and book.listings[id]
        -- A rejected creation event must not re-enter as an unrelated sale.
        local unverified = not listing and reserved and reserved[id]
        if not unverified and addon.confirmedSale(row, soldStatus, listing) then
            if listing then
                settleListing(book, listing, row, house, day)
            end
            local link = listing and listing.link or row.itemLink
            local key = not (listing and listing.commodity) and addon.variant(link)
            if key then
                sales[#sales + 1] =
                    { key = key, link = link, price = row.bidAmount, id = id, tracked = listing ~= nil }
            end
        end
    end
    return sales
end
