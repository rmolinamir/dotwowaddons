local _, addon = ...

-- OwnedAuctionInfo can omit the link even when the item key is known.
function addon.materialMatches(row, id)
    local key = row.itemKey and row.itemKey.itemID
    local linkID = row.itemLink and tonumber(row.itemLink:match("item:(%d+)"))
    if key and linkID and key ~= linkID then
        return false
    end
    return (key or linkID) == id
end

-- Keep the current UTC day and seven complete days. The sale date here
-- is the day we first observed the confirmed sale, not the posting date.
function addon.recordVolume(book, listing, row, day)
    local id = listing.commodity
    if
        not id
        or not day
        or row.quantity ~= listing.quantity
        or row.bidAmount ~= listing.price * listing.quantity
    then
        return
    end
    if not addon.materialMatches(row, id) then
        return
    end
    book.volume = book.volume or {}
    for date in pairs(book.volume) do
        if date < day - 7 then
            book.volume[date] = nil
        end
    end
    local counts = book.volume[day] or {}
    book.volume[day] = counts
    counts[id] = (counts[id] or 0) + listing.quantity
end

function addon.unitsSold(book, id, today)
    local history = book and book.volume
    if not history then
        return
    end
    local units
    for day = today - 7, today - 1 do
        local count = history[day] and history[day][id]
        if count then
            units = (units or 0) + count
        end
    end
    return units
end
