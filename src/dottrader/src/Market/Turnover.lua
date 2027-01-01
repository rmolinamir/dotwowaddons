local _, addon = ...

-- Keep the current UTC day and seven complete days. The sale date here
-- is the day we first observed the confirmed sale, not the posting date.
function addon.recordVolume(book, listing, day)
    local id = listing.commodity
    if not id or not day then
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
