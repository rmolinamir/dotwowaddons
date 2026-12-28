local _, addon = ...

-- This port only reads supply. A separately confirmed purchase uses the trading port.
function addon.commoditySearch(id)
    local ah = C_AuctionHouse
    if
        not (
            ah
            and ah.MakeItemKey
            and ah.GetItemKeyInfo
            and ah.SendSearchQuery
            and ah.IsThrottledMessageSystemReady
            and ah.GetNumCommoditySearchResults
            and ah.GetCommoditySearchResultInfo
            and ah.HasFullCommoditySearchResults
        )
    then
        return
    end
    local key = ah.MakeItemKey(id)
    local info = key and ah.GetItemKeyInfo(key)
    if not info or info.isCommodity ~= true then
        return
    end
    return {
        ready = ah.IsThrottledMessageSystemReady,
        request = function()
            -- Ask for owner rows separately. A mixed account row may still be unreadable.
            ah.SendSearchQuery(key, {}, true)
        end,
        full = function()
            return ah.HasFullCommoditySearchResults(id)
        end,
        count = function()
            return ah.GetNumCommoditySearchResults(id)
        end,
        quantity = ah.GetCommoditySearchResultsQuantity and function()
            return ah.GetCommoditySearchResultsQuantity(id)
        end,
        read = function(index)
            return ah.GetCommoditySearchResultInfo(id, index)
        end,
        more = ah.RequestMoreCommoditySearchResults and function()
            return ah.RequestMoreCommoditySearchResults(id)
        end,
        vendor = function()
            return addon.vendorPrice(id)
        end,
    }
end
