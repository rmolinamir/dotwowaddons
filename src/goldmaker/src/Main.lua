local _, addon = ...
addon.opportunities = addon.newOpportunities({
    lows = addon.externalLows,
    samples = addon.samples,
    group = addon.armorGroup,
    destroy = addon.destroyReference,
    reference = addon.baseReference,
    vendor = addon.vendorPrice,
    regionalVolume = addon.regionalVolume,
    unitsSold = function(id, day)
        return addon.unitsSold(addon.trading:history(), id, day)
    end,
    outcomes = function(key, day)
        return addon.postSample(addon.trading:history(), key, day)
    end,
    search = addon.search,
})
local events = CreateFrame("Frame")
local function schedule()
    local trade = addon.trading
    local active = addon.scan.busy or trade.pending or trade.review
    events:SetScript("OnUpdate", active and function()
        addon.scan:tick()
        trade:tick()
    end or nil)
end
function addon.tradeChanged()
    schedule()
    addon.updateTrade()
end
addon.trading = addon.newTrading(
    addon.blizzardTrading(),
    function()
        return addon.market()
    end,
    addon.tradeChanged,
    function(q)
        addon.scan:purchased(q)
    end
)
local tradeEvents = {
    "COMMODITY_PRICE_UPDATED",
    "COMMODITY_PURCHASED",
    "COMMODITY_PURCHASE_FAILED",
    "COMMODITY_PRICE_UNAVAILABLE",
    "AUCTION_HOUSE_PURCHASE_COMPLETED",
    "AUCTION_HOUSE_SHOW_ERROR",
    "AUCTION_HOUSE_POST_ERROR",
    "AUCTION_HOUSE_AUCTION_CREATED",
    "AUCTION_CANCELED",
    "AUCTION_HOUSE_AUCTIONS_EXPIRED",
}
for _, event in ipairs(tradeEvents) do
    events:RegisterEvent(event)
end
events:RegisterEvent("ITEM_SEARCH_RESULTS_UPDATED")
events:RegisterEvent("AUCTION_HOUSE_SHOW")
events:RegisterEvent("PLAYER_INTERACTION_MANAGER_FRAME_SHOW")
events:RegisterEvent("PLAYER_INTERACTION_MANAGER_FRAME_HIDE")
events:RegisterEvent("ADDON_LOADED")
events:RegisterEvent("REPLICATE_ITEM_LIST_UPDATE")
events:RegisterEvent("AUCTION_HOUSE_CLOSED")
events:RegisterEvent("OWNED_AUCTIONS_UPDATED")
local function openAuctionHouse()
    addon.house = UnitFactionGroup("npc") or "Neutral"
    addon.auctionWindow(true)
end

local function handleEvent(self, event, key, extra)
    if event == "ADDON_LOADED" then
        if key == "Blizzard_AuctionHouseUI" then
            addon.watchAuctionFrame(openAuctionHouse)
        end
        return
    end
    -- Forever opens the load-on-demand auction frame via the interaction manager.
    if
        event == "PLAYER_INTERACTION_MANAGER_FRAME_SHOW"
        or event == "PLAYER_INTERACTION_MANAGER_FRAME_HIDE"
    then
        if not key or key ~= Enum.PlayerInteractionType.Auctioneer then
            return
        end
        event = event == "PLAYER_INTERACTION_MANAGER_FRAME_SHOW" and "AUCTION_HOUSE_SHOW"
            or "AUCTION_HOUSE_CLOSED"
    end
    if event == "REPLICATE_ITEM_LIST_UPDATE" then
        return addon.scan:received()
    end
    if event == "AUCTION_HOUSE_SHOW" then
        return openAuctionHouse()
    end
    if event == "OWNED_AUCTIONS_UPDATED" then
        if
            C_AuctionHouse
            and C_AuctionHouse.GetOwnedAuctions
            and Enum
            and Enum.AuctionStatus
            and Enum.AuctionStatus.Sold
        then
            local rows = C_AuctionHouse.GetOwnedAuctions()
            addon.recordOwned(rows, Enum.AuctionStatus.Sold)
            addon.trading:settle(rows, Enum.AuctionStatus.Sold)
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
    elseif event == "AUCTION_HOUSE_CLOSED" then
        addon.trading:close()
        addon.house = nil
        addon.scan:close()
        self:SetScript("OnUpdate", nil)
        addon.lastKey = nil
        addon.auctionWindow(false)
    else
        addon.trading:event(event, key, extra)
    end
end
events:SetScript("OnEvent", handleEvent)

addon.scan = addon.newScanner(function()
    return addon.replication()
end, function(refresh)
    addon.scanChanged(refresh)
    schedule()
end)

function addon.playerFaction()
    return UnitFactionGroup("player")
end

addon.reviewMerchant = addon.newResale(addon.merchantOffer, addon.scan, addon.playerFaction, GetServerTime)
addon.installMerchantTooltip(addon.reviewMerchant)

function addon.marketComparison(link)
    local key = addon.tradeKey(link)
    if key then
        return addon.compareAsks(addon.scan.markets, addon.playerFaction(), key, GetServerTime())
    end
end

addon.watchAuctionFrame(openAuctionHouse)
