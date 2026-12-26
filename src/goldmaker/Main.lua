local _, addon = ...
addon.opportunities = addon.newOpportunities({
    lows = addon.externalLows,
    reference = addon.baseReference,
    vendor = addon.vendorPrice,
    search = addon.search,
})
local events = CreateFrame("Frame")
events:RegisterEvent("ITEM_SEARCH_RESULTS_UPDATED")
events:RegisterEvent("AUCTION_HOUSE_SHOW")
events:RegisterEvent("REPLICATE_ITEM_LIST_UPDATE")
events:RegisterEvent("AUCTION_HOUSE_CLOSED")
events:RegisterEvent("OWNED_AUCTIONS_UPDATED")
events:SetScript("OnEvent", function(self, event, key)
    if event == "REPLICATE_ITEM_LIST_UPDATE" then
        return addon.scan:received()
    end
    if event == "AUCTION_HOUSE_SHOW" then
        addon.house = UnitFactionGroup("npc") or "Neutral"
        addon.auctionWindow(true)
        return
    end
    if event == "OWNED_AUCTIONS_UPDATED" then
        if
            C_AuctionHouse
            and C_AuctionHouse.GetOwnedAuctions
            and Enum
            and Enum.AuctionStatus
            and Enum.AuctionStatus.Sold
        then
            addon.recordOwned(C_AuctionHouse.GetOwnedAuctions(), Enum.AuctionStatus.Sold)
            addon.invalidatePanel()
        end
        return
    end
    if event == "ITEM_SEARCH_RESULTS_UPDATED" then
        addon.lastKey = key
        addon.scan:searched(key)
        addon.invalidatePanel()
        local ah = C_AuctionHouse
        if type(key) == "table" and ah and ah.GetNumItemSearchResults and ah.GetItemSearchResultInfo then
            -- Bound work during background scans. Explicit reviews read all rows.
            local db = addon.market()
            for i = 1, math.min(100, ah.GetNumItemSearchResults(key)) do
                addon.observe(db, ah.GetItemSearchResultInfo(key, i))
            end
        end
    else
        addon.house = nil
        addon.scan:close()
        self:SetScript("OnUpdate", nil)
        addon.lastKey = nil
        addon.auctionWindow(false)
    end
end)

addon.scan = addon.newScanner(function()
    return addon.replication()
end, function(refresh)
    addon.scanChanged(refresh)
    events:SetScript("OnUpdate", addon.scan.busy and function()
        addon.scan:tick()
    end or nil)
end)
