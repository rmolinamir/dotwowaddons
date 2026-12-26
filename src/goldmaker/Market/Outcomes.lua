local _, addon = ...

-- Only explicit sold and expired events resolve a post. A cancellation
-- tells us nothing about whether a buyer would have appeared.
function addon.resolvePost(book, listing, sold, day)
    local key = addon.variant(listing.link)
    if not key or listing.duration ~= 3 or listing.quantity ~= 1 then
        return
    end
    book.outcomes = book.outcomes or {}
    local history = book.outcomes[key] or {}
    book.outcomes[key] = history
    history[#history + 1] = { day = day, sold = sold, deposit = listing.deposit }
    if #history > 30 then
        table.remove(history, 1)
    end
    addon.changedSales[key] = true
end

function addon.postSample(book, key, day)
    local history = book and book.outcomes and book.outcomes[key]
    if not history then
        return
    end
    local sample = { sold = 0, total = 0 }
    for _, event in ipairs(history) do
        if day >= event.day and day - event.day < 30 then
            sample.total = sample.total + 1
            sample.sold = sample.sold + (event.sold and 1 or 0)
            sample.deposit = event.deposit
        end
    end
    return sample
end
