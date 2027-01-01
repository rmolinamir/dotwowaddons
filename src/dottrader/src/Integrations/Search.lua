local _, addon = ...

function addon.vendorPrice(link)
    if C_Item and C_Item.GetItemInfo then
        local price = select(11, C_Item.GetItemInfo(link))
        return price
    end
end

function addon.search(mode)
    if mode == "vendor" and not (C_Item and C_Item.GetItemInfo) then
        return nil, "unavailable"
    end
    local ah = C_AuctionHouse
    if not (ah and ah.GetNumItemSearchResults and ah.GetItemSearchResultInfo) then
        return nil, "unavailable"
    end
    local lastKey = addon.lastKey
    if not lastKey then
        return nil, "no_search"
    end

    local count = ah.GetNumItemSearchResults(lastKey)
    local rows, missing = {}, 0
    for i = 1, count do
        local row = ah.GetItemSearchResultInfo(lastKey, i)
        if row and row.itemLink then
            rows[#rows + 1] = row
        else
            missing = missing + 1
        end
    end
    local complete = ah.HasFullItemSearchResults and ah.HasFullItemSearchResults(lastKey)
    return { rows = rows, count = count, missing = missing, partial = not complete }
end
