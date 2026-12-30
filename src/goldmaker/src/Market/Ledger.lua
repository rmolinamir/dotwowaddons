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

-- The mail cannot have arrived yet. Remember only matching bag GUIDs.
function ledger.existing(link, items)
    local key = addon.tradeKey(link)
    local guids
    for _, item in ipairs(items or {}) do
        if item.guid and addon.tradeKey(item.link) == key then
            guids = guids or {}
            guids[item.guid] = true
        end
    end
    return guids
end

function ledger.purchase(book, trade, at)
    local quantity = trade.quantity or 1
    local paid = trade.charge
    appendCost(book, trade.link, {
        link = trade.link,
        boughtAt = at,
        paid = paid,
        price = paid % quantity == 0 and paid / quantity or nil,
        quantity = quantity,
        source = trade.source,
        plan = trade.plan,
        existing = trade.existing,
    })
end

-- Keep a bag GUID paired with its previous lot while the item is visible.
-- On first sight, use the oldest unassigned purchase with the same quantity.
-- Never divide a cost between unmatched stacks.
function ledger.matchLots(book, items, previous)
    local assignment, used = {}, {}
    if not book then
        return assignment
    end
    local function assign(item, keep)
        local prior = previous[item.guid]
        local lots = book.costs[addon.tradeKey(item.link)]
        for _, lot in ipairs(lots or {}) do
            if
                not used[lot]
                and not (lot.existing and lot.existing[item.guid])
                and (not keep or prior == lot)
                and (lot.quantity or 1) == (item.quantity or 1)
            then
                assignment[item.guid], used[lot] = lot, true
                return
            end
        end
    end
    for _, item in ipairs(items) do
        if previous[item.guid] then
            assign(item, true)
        end
    end
    for _, item in ipairs(items) do
        if not assignment[item.guid] then
            assign(item, false)
        end
    end
    return assignment
end

function ledger.post(book, id, trade, itemKey, at)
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
            listing.cost.link = trade.link
            addon.flips.event(listing.cost, "Listed", at, listing.price * listing.quantity)
            return
        end
    end
end

-- After a partial fill we cannot reconstruct cost or the lost fraction of
-- the deposit from the return event. Never put the full lot back in stock.
function ledger.observeQuantity(book, row)
    local listing = book and book.listings[row.auctionID]
    if
        listing
        and listing.commodity
        and row.quantity
        and row.quantity > 0
        and row.quantity < listing.quantity
    then
        listing.partial = true
    end
end

function ledger.returnListing(book, id, expiryDay, fee, at)
    local listing = book.listings[id]
    if not listing then
        return
    end
    if expiryDay then
        addon.resolvePost(book, listing, false, expiryDay)
    end
    if fee then
        book.cancelFees = (book.cancelFees or 0) + fee
    end
    if listing.partial then
        addon.flips.finish(book, listing, at)
        book.partialReturns = (book.partialReturns or 0) + 1
        book.listings[id] = nil
        return
    end
    local lot = listing.cost
    if lot then
        addon.flips.event(lot, expiryDay and "Expired" or "Canceled", at, listing.deposit)
        if not expiryDay and fee ~= 0 then
            addon.flips.event(lot, "Cancel fee", at, fee)
        end
        lot.charges = (lot.charges or 0) + listing.deposit + (fee or 0)
        if not expiryDay and not fee then
            lot.unknownFee = true
        end
        appendCost(book, listing.link, lot)
    end
    book.lost = book.lost + listing.deposit
    book.listings[id] = nil
end

local function settleListing(book, listing, row, house, day, at)
    addon.flips.finish(book, listing, at, row.bidAmount, house)
    addon.recordVolume(book, listing, day)
    addon.resolvePost(book, listing, true, day)
    if house ~= "Neutral" then
        book.proceeds = (book.proceeds or 0) + math.floor(row.bidAmount * 95 / 100)
    end
    book.listings[row.auctionID] = nil
end

-- Only verified rows can affect either personal proceeds or market history.
function ledger.settle(book, rows, soldStatus, house, day, reserved, at)
    local sales = {}
    for _, row in ipairs(rows) do
        ledger.observeQuantity(book, row)
        local id = row.auctionID
        local listing = book and book.listings[id]
        -- A rejected creation event must not re-enter as an unrelated sale.
        local unverified = not listing and reserved and reserved[id]
        if not unverified and addon.confirmedSale(row, soldStatus, listing) then
            if listing then
                settleListing(book, listing, row, house, day, at)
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
