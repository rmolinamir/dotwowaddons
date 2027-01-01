local addonName, addon = ...
local events = CreateFrame("Frame")
events:RegisterEvent("ADDON_LOADED")
if addon.deferToLegacyInstall(events) then
    return
end

addon.registerCommands()
addon.watch = addon.newWatch(GetServerTime, function()
    if PlaySound and SOUNDKIT and SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON then
        PlaySound(SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON)
    end
end)
addon.opportunities = addon.newOpportunities({
    tsmReady = addon.tsmReady,
    levelingReady = addon.levelingBiS.ready,
    lows = addon.externalLows,
    samples = addon.samples,
    group = addon.armorGroup,
    gear = addon.gearProfile,
    fit = addon.newGearFit(addon.levelingBiS),
    destroy = addon.destroyReference,
    reference = addon.baseReference,
    vendor = addon.vendorPrice,
    regionalVolume = addon.regionalVolume,
    unitsSold = function(id, day)
        return addon.unitsSold(addon.trading:history(), id, day)
    end,
    outcomes = function(key, day, cache)
        -- All variants in one scan or search share the same character ledger.
        cache = cache or {}
        if cache.ledger == nil then
            cache.ledger = addon.trading:history() or false
        end
        return addon.postSample(cache.ledger, key, day)
    end,
    search = addon.search,
})
local function schedule()
    local trade = addon.trading
    local active = addon.scan.busy or trade.pending or trade.review
    events:SetScript("OnUpdate", active and function()
        if not trade.pending and not trade.review then
            addon.scan:tick()
        end
        trade:tick()
    end or nil)
end
function addon.tradeChanged()
    schedule()
    addon.updateTrade()
end
local function recheck(quote, reason)
    if reason and Enum and Enum.AuctionHouseError and reason == Enum.AuctionHouseError.NotEnoughMoney then
        return
    end
    addon.scan:check(quote.item, nil, quote)
end

function addon.connectTrading(port)
    addon.trading = addon.newTrading(port, addon.market, addon.tradeChanged, function(purchase)
        addon.scan:purchased(purchase)
    end, recheck)
end
addon.connectTrading(addon.blizzardTrading())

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
events:RegisterEvent("COMMODITY_SEARCH_RESULTS_UPDATED")
events:RegisterEvent("COMMODITY_SEARCH_RESULTS_ADDED")
events:RegisterEvent("ITEM_SEARCH_RESULTS_UPDATED")
events:RegisterEvent("ITEM_SEARCH_RESULTS_ADDED")
events:RegisterEvent("AUCTION_HOUSE_BROWSE_RESULTS_UPDATED")
events:RegisterEvent("AUCTION_HOUSE_BROWSE_RESULTS_ADDED")
events:RegisterEvent("AUCTION_HOUSE_SHOW")
events:RegisterEvent("PLAYER_INTERACTION_MANAGER_FRAME_SHOW")
events:RegisterEvent("PLAYER_INTERACTION_MANAGER_FRAME_HIDE")
events:RegisterEvent("REPLICATE_ITEM_LIST_UPDATE")
events:RegisterEvent("AUCTION_HOUSE_CLOSED")
events:RegisterEvent("OWNED_AUCTIONS_UPDATED")
events:RegisterEvent("PLAYER_MONEY")
local function openAuctionHouse()
    addon.house = UnitFactionGroup("npc") or "Neutral"
    addon.auctionWindow(true)
end

function addon.closeAuctionHouse()
    addon.trading:close()
    addon.house = nil
    addon.scan:close()
    addon.watch:clear()
    events:SetScript("OnUpdate", nil)
    addon.lastKey = nil
    addon.auctionWindow(false)
end

local function updateSaleViews()
    if addon.scan.preview then
        addon.scan.preview:invalidateSales()
    end
    addon.invalidatePanel(true)
end

local function handleEvent(_, event, key, extra)
    if event == "ADDON_LOADED" then
        if key == addonName then
            addon.importLegacyMarkets()
        elseif key == "Blizzard_AuctionHouseUI" then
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
    if event == "COMMODITY_SEARCH_RESULTS_UPDATED" or event == "COMMODITY_SEARCH_RESULTS_ADDED" then
        return addon.scan:commodityResults(key)
    end
    if event == "REPLICATE_ITEM_LIST_UPDATE" then
        return addon.scan:received()
    end
    if event == "AUCTION_HOUSE_SHOW" then
        return openAuctionHouse()
    end
    -- A late response can belong to a neutral auctioneer. After close the
    -- default database belongs to the player's faction, so discard it.
    if
        not addon.house
        and (
            event == "ITEM_SEARCH_RESULTS_UPDATED"
            or event == "ITEM_SEARCH_RESULTS_ADDED"
            or event == "OWNED_AUCTIONS_UPDATED"
        )
    then
        return
    end
    if event == "PLAYER_MONEY" then
        return addon.refreshBudget()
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
            addon.trading:settle(rows, Enum.AuctionStatus.Sold)
            updateSaleViews()
        end
        return
    end
    if event == "AUCTION_HOUSE_BROWSE_RESULTS_UPDATED" or event == "AUCTION_HOUSE_BROWSE_RESULTS_ADDED" then
        return addon.scan:browsed()
    end
    if event == "ITEM_SEARCH_RESULTS_UPDATED" or event == "ITEM_SEARCH_RESULTS_ADDED" then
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
        addon.closeAuctionHouse()
    else
        addon.trading:event(event, key, extra)
        if
            (event == "AUCTION_HOUSE_AUCTIONS_EXPIRED" or event == "AUCTION_HOUSE_AUCTION_CREATED")
            and next(addon.changedSales)
        then
            updateSaleViews()
        end
    end
end
events:SetScript("OnEvent", handleEvent)

addon.scan = addon.newScanner(function()
    return addon.replication()
end, function(refresh)
    addon.scanChanged(refresh)
    schedule()
end, function(id)
    return addon.commoditySearch(id)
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
