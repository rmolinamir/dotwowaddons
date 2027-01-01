-- Simulator-only fixture. Append after Main.lua in a disposable preview ZIP.
local _, addon = ...
local db = { items = {}, day = 100, house = "Horde" }
addon.market = function()
    return db
end
local rows = {}
local wands = {
    { bonus = 12761, suffix = "Shadow Wrath", buyout = 65099, median = 366430 },
    { bonus = 12718, suffix = "the Eagle", buyout = 12000, median = 31500 },
    { bonus = 12729, suffix = "Intellect", buyout = 9600, median = 11100 },
    { bonus = 12719, suffix = "the Whale", buyout = 17500, median = 8700 },
    { bonus = 12758, suffix = "Frozen Wrath", buyout = 8900, median = 13800 },
    { bonus = 12720, suffix = "the Owl", buyout = 28000, median = 19500 },
    { bonus = 12735, suffix = "Healing", buyout = 11000, median = 30000 },
    { bonus = 12757, suffix = "Fiery Wrath", buyout = 12500, median = 15700 },
    { bonus = 12734, suffix = "Magic", buyout = 27800, median = 13300 },
}

for i, wand in ipairs(wands) do
    local link = ("|cff1eff00|Hitem:15283::::::::60:::2:1:%d|h[Lunar Wand of %s]|h|r"):format(
        wand.bonus,
        wand.suffix
    )
    local row = { auctionID = i, quantity = 1, itemLink = link, buyoutAmount = wand.buyout }
    rows[i] = row
    local key = addon.observe(db, row)
    for j = 1, (i == 3 and 1 or 5) do
        addon.sale(db, key, wand.median + (j - 3) * 50, i * 100 + j, link)
    end
end

addon.opportunities = addon.newOpportunities({
    gear = addon.gearProfile,
    search = function()
        return { rows = rows, count = #rows, missing = 0 }
    end,
    unitsSold = function(id)
        if id == 2589 then
            return 35
        end
    end,
    regionalVolume = function()
        return 212.5
    end,
    outcomes = function(key)
        if key == "15283:12718" then
            return { total = 5, sold = 4, deposit = 1250 }
        end
    end,
    vendor = function()
        return 12500
    end,
    reference = function(id)
        return { price = ({ ["2589"] = 45, ["9876"] = 11200, ["15283"] = 11900 })[id], rate = 4200 }
    end,
    destroy = function()
        return 22200
    end,
    lows = function()
        return { [97] = 31000, [98] = 32500, [99] = 33500 }
    end,
})
-- AuctionHouseFrame and its tabs come from the simulator's Forever client.
function DottraderSetMarket()
    addon.house = db.house
end

-- Drive the same scanner and panel as the game, replacing only the network and item cache.
local gear = {
    {
        itemLink = "|cff1eff00|Hitem:9876::::::::60:::2:1:12721|h[Travel Boots of the Bear]|h|r",
        quantity = 1,
        buyoutAmount = 3000,
        vendor = 9200,
    },
    { itemLink = rows[1].itemLink, quantity = 1, buyoutAmount = 65099, vendor = 2400 },
    {
        itemLink = "|cffffffff|Hitem:2589|h[Linen Cloth]|h|r",
        commodity = 2589,
        quantity = 1,
        available = 20,
        buyoutAmount = 25,
        vendor = 13,
    },
    { itemLink = rows[2].itemLink, quantity = 1, buyoutAmount = 12000, vendor = 13100 },
}
gear[#gear + 1] = {
    itemLink = "|cffffffff|Hitem:2592|h[Wool Cloth]|h|r",
    commodity = 2592,
    quantity = 1,
    available = 8,
    buyoutAmount = 95,
    vendor = 33,
}
for _, price in ipairs({ 40, 31, 31 }) do
    gear[#gear + 1] = {
        itemLink = gear[3].itemLink,
        commodity = 2589,
        quantity = 1,
        available = 10,
        buyoutAmount = price,
        vendor = 13,
    }
end
function addon.replication()
    return {
        request = function()
            addon.scan:received()
        end,
        count = function()
            return #gear
        end,
        read = function(index)
            return gear[index + 1]
        end,
        check = function(id)
            addon.scan:searched({ itemID = id })
        end,
        results = function()
            return gear
        end,
        complete = function()
            return true
        end,
    }
end

local function commoditySearch(id, levels, vendor)
    return {
        ready = function()
            return true
        end,
        request = function()
            addon.scan:commodityResults(id)
        end,
        count = function()
            return #levels
        end,
        full = function()
            return true
        end,
        read = function(index)
            return {
                itemID = id,
                quantity = levels[index].units,
                unitPrice = levels[index].price,
                numOwnerItems = 0,
                containsOwnerItem = false,
                containsAccountItem = false,
            }
        end,
        vendor = function()
            return vendor
        end,
    }
end

local linenStock = 20
function addon.commoditySearch(id)
    if id == 2589 then
        return commoditySearch(id, { { units = linenStock, price = 25 }, { units = 20, price = 31 } }, 13)
    end
end

-- Never call a trading API from the simulator. Only matching fake server events count.
for i, row in ipairs(gear) do
    row.auctionID = 700 + i
    row.containsOwnerItem = false
    row.containsAccountItem = false
end
local bag = { guid = "fixture", bag = 0, slot = 1, link = gear[1].itemLink }
local bagRows, owned = { bag }, {}
local fake = {
    -- Browser assertions and screenshots can take longer than a quote.
    -- The interactive preview leaves the clock running.
    clock = function()
        return DottraderReviewTime or GetServerTime()
    end,
    character = function()
        return "sample"
    end,
    cash = GetMoney,
    ready = function()
        return true
    end,
    requestQuote = function(id, n)
        assert(id == 2589)
        addon.trading:event("COMMODITY_PRICE_UPDATED", 25, 25 * n)
    end,
    quoteTime = function()
        return 10
    end,
    cancelQuote = function() end,
    buyCommodity = function(id, n)
        assert(id == 2589 and n == 5)
        -- A second buyer takes three while our purchase is pending.
        linenStock = linenStock - n - 3
        addon.trading:event("COMMODITY_PURCHASED", id, n)
    end,
    buy = function(id, cost)
        assert(id == 701 and cost == 3000)
        addon.trading:event("AUCTION_HOUSE_PURCHASE_COMPLETED", id)
        -- Simulate collecting mail with another copy already in our bags.
        bag = { guid = "collected", bag = 0, slot = 2, link = gear[1].itemLink }
        table.insert(bagRows, 1, bag)
    end,
    vendor = function(link)
        return link == gear[1].itemLink and 9200 or nil
    end,
    bags = function()
        return bagRows
    end,
    slot = function()
        return bag
    end,
    deposit = function()
        return 1350
    end,
    post = function(item, duration, price)
        assert(#bagRows == 1 and item.guid == bag.guid and duration == 3 and price == 11200)
        bagRows = {}
        owned = { { auctionID = 901, status = 0, itemLink = item.link, quantity = 1, buyoutAmount = price } }
        addon.trading:event("AUCTION_HOUSE_AUCTION_CREATED", 901)
    end,
    owned = function()
        return owned
    end,
    query = function() end,
    cancelCost = function()
        return 0
    end,
    cancel = function(id)
        assert(#owned == 1 and id == 901)
        owned = {}
        addon.trading:event("AUCTION_CANCELED", id)
    end,
}
addon.connectTrading(fake)

-- A first-time buyer has no price provider, sales history or earlier cloth stack.
function DottraderLinenMarket()
    local cloth = gear[3]
    gear, bagRows, db.items = { cloth }, {}, {}
    addon.opportunities = addon.newOpportunities({
        search = function()
            return nil, "no_search"
        end,
    })
    local buy, mailed, cash = fake.buyCommodity, 0, GetMoney()
    function fake.cash()
        return cash
    end
    function fake.buyCommodity(id, units)
        cash = cash - units * cloth.buyoutAmount
        buy(id, units)
        mailed = units
    end
    function fake.vendor(link)
        return link == cloth.itemLink and cloth.vendor or nil
    end
    function fake.deposit()
        return 39
    end

    function DottraderCollectClothAndReturn()
        assert(not AuctionHouseFrame:IsVisible() and mailed == 5)
        if addon.house then
            addon.closeAuctionHouse()
        end
        bag = {
            guid = "mailed-cloth",
            bag = 0,
            slot = 1,
            link = cloth.itemLink,
            commodity = cloth.commodity,
            quantity = mailed,
        }
        bagRows, mailed = { bag }, 0
        DottraderOpenAuctionHouse()
        AuctionHouseFrame.MoneyFrameBorder.MoneyFrame:SetAmount(cash)
    end
end

-- One silver is enough for the stone or the blade, but not the axe.
function DottraderVendorBudget()
    local cash, mailed = 100, 0
    -- Match the simulated player's purse to the trading port.
    local purse = AuctionHouseFrame.MoneyFrameBorder.MoneyFrame
    purse:SetAmount(cash)
    local stone = {
        itemLink = "|cffffffff|Hitem:2835|h[Rough Stone]|h|r",
        commodity = 2835,
        quantity = 1,
        available = 20,
        buyoutAmount = 5,
        vendor = 7,
    }
    gear = {
        {
            itemLink = "|cffffffff|Hitem:2480|h[Battle Axe]|h|r",
            quantity = 1,
            buyoutAmount = 101,
            vendor = 201,
        },
        {
            itemLink = "|cffffffff|Hitem:25|h[Practice Blade]|h|r",
            quantity = 1,
            buyoutAmount = 50,
            vendor = 60,
        },
        stone,
    }
    for i, row in ipairs(gear) do
        row.auctionID = 800 + i
        row.containsOwnerItem = false
        row.containsAccountItem = false
    end
    function fake.cash()
        return cash
    end
    function fake.vendor(link)
        for _, row in ipairs(gear) do
            if row.itemLink == link then
                return row.vendor
            end
        end
    end
    function fake.requestQuote(id, units)
        assert(id == stone.commodity and units <= stone.available)
        addon.trading:event("COMMODITY_PRICE_UPDATED", stone.buyoutAmount, stone.buyoutAmount * units)
    end
    function fake.buyCommodity(id, units)
        assert(id == stone.commodity and units == 20 and cash == 100)
        cash = cash - stone.buyoutAmount * units
        purse:SetAmount(cash)
        stone.available = stone.available - units
        mailed = units
        addon.trading:event("COMMODITY_PURCHASED", id, units)
    end

    function DottraderSellStoneAndReturn()
        assert(not AuctionHouseFrame:IsVisible() and mailed == 20 and cash == 0)
        -- UIForever can hide the native frame without a server close event.
        if addon.house then
            addon.closeAuctionHouse()
        end

        cash = cash + mailed * stone.vendor
        mailed = 0
        rows = {}
        stone.available, stone.buyoutAmount = 11, 6
        function addon.commoditySearch(id)
            if id == stone.commodity then
                return commoditySearch(
                    id,
                    { { units = stone.available, price = stone.buyoutAmount } },
                    stone.vendor
                )
            end
        end

        DottraderOpenAuctionHouse()
        purse:SetAmount(cash)
    end
end

function DottraderVendorDepth()
    DottraderVendorBudget()
    local stone = gear[3]
    stone.available = 2
    function addon.commoditySearch(id)
        assert(id == stone.commodity)
        return commoditySearch(id, {
            { units = 2, price = 5 },
            { units = 3, price = 6 },
            { units = 20, price = 7 },
        }, stone.vendor)
    end
    function fake.requestQuote(id, units)
        assert(id == stone.commodity and units == 5)
        addon.trading:event("COMMODITY_PRICE_UPDATED", 6, 28)
    end
end

function DottraderSettledFlip()
    local book = addon.trading:history()
    local link = rows[1].itemLink
    local now = GetServerTime()
    addon.ledger.purchase(book, { link = link, charge = 10000, source = "suffix" }, now - 10800)
    local lot = book.costs[addon.tradeKey(link)][1]
    local post = { item = { costRecord = lot }, link = link, price = 30000, charge = 500, duration = 3 }
    addon.ledger.post(book, 999, post, nil, now - 10500)
    addon.ledger.returnListing(book, 999, nil, 50, now - 9600)
    addon.ledger.post(book, 1000, post, nil, now - 9450)
    local sold = { auctionID = 1000, status = 1, quantity = 1, itemLink = link, bidAmount = 30000 }
    addon.ledger.settle(book, { sold }, 1, db.house, db.day, nil, now - 3600)
end

function DottraderAddCheaperBoots()
    gear[#gear + 1] = {
        auctionID = 799,
        itemLink = gear[1].itemLink,
        quantity = 1,
        buyoutAmount = 8000,
        containsOwnerItem = false,
        containsAccountItem = false,
    }
end

function DottraderLoseAuction()
    function fake.buy(id, cost)
        assert(id == 701 and cost == 3000)
        table.remove(gear, 1)
        addon.trading:event("AUCTION_HOUSE_SHOW_ERROR")
    end
end

-- UIForever has no live merchant. Use its game tooltip and the completed scan.
function DottraderVisitMerchant()
    addon.scan:close()
    addon.house = nil
    local review = addon.newResale(
        function()
            return { link = gear[3].itemLink, units = 5, cost = 50 }
        end,
        addon.scan,
        function()
            return "Horde"
        end,
        GetServerTime
    )
    GameTooltip:SetOwner(UIParent, "ANCHOR_CURSOR")
    GameTooltip:SetText("Linen Cloth")
    addon.showResale(GameTooltip, review(1))
end

function DottraderPriorNeutralScan()
    addon.playerFaction = function()
        return "Horde"
    end
    addon.scan.markets.Neutral = {
        house = "Neutral",
        at = GetServerTime() - 1200,
        asks = { ["2589"] = 80 },
    }
end

-- Pause the simulated client between frames. The player can still query the
-- server and open the real confirmation dialog while replication is incomplete.
function DottraderHoldFirstBatch()
    local tick = addon.scan.tick
    function addon.scan:tick()
        if not self.preview or self.preview.index == 0 or self.checking then
            tick(self)
        end
    end
    -- Leave one unread listing after the first 250.
    gear[251] = gear[2]
    local provider = addon.replication
    function addon.replication()
        local api = provider()
        function api.count()
            return 251
        end
        return api
    end
end

-- A new player has no history or external data. Three other cloth items
-- list Intellect for three times the price of their other rolls.
function DottraderFirstMarket()
    db.items = {}
    gear = {}
    local names = { "Duskwoven Tunic", "Lunar Robe", "Elder's Hat", "Mystic's Slippers" }
    for base, name in ipairs(names) do
        for roll, suffix in ipairs({ "Intellect", "the Whale", "Spirit", "the Owl" }) do
            local link = ("|cff1eff00|Hitem:%d::::::::60:::2:1:%d|h[%s of %s]|h|r"):format(
                10000 + base,
                12720 + roll,
                name,
                suffix
            )
            gear[#gear + 1] = {
                itemLink = link,
                quantity = 1,
                buyoutAmount = base > 1 and roll == 1 and 30000 or 10000,
                vendor = 2500,
            }
        end
    end
    addon.opportunities = addon.newOpportunities({
        gear = addon.gearProfile,
        group = function(link)
            return link:match(" of (.-)%]")
        end,
        reference = function()
            return {}
        end,
        lows = function()
            return {}
        end,
        search = function()
            return nil, "no_search"
        end,
    })
end

function DottraderGuideMarket()
    DottraderFirstMarket()
    gear = {}
    for _, roll in ipairs({ { 12758, "Frozen Wrath" }, { 12719, "the Whale" } }) do
        gear[#gear + 1] = {
            itemLink = ("|cff1eff00|Hitem:10057::::::::60:::2:1:%d|h[Duskwoven Tunic of %s]|h|r"):format(
                roll[1],
                roll[2]
            ),
            quantity = 1,
            buyoutAmount = 12797,
            vendor = 12711,
        }
    end
end

-- Mixed gear with an exact local exit, an unpriced pick and one calculated
-- match between guide brackets. All prices and weights are simulator data.
function DottraderBuyerMarket()
    db.items, gear = {}, {}
    local function add(id, bonus, name, cost, sale)
        local link = ("|cff1eff00|Hitem:%d::::::::60:::2:1:%d|h[%s]|h|r"):format(id, bonus, name)
        gear[#gear + 1] = {
            auctionID = 501 + #gear,
            containsOwnerItem = false,
            containsAccountItem = false,
            itemLink = link,
            quantity = 1,
            buyoutAmount = cost,
            vendor = 1000,
        }
        if sale then
            local key = addon.observe(db, gear[#gear])
            for i = 1, 3 do
                addon.sale(db, key, sale, id * 10 + i, link)
            end
        end
    end
    add(9794, 12758, "Ivycloth Cloak of Frozen Wrath", 10000, 30000)
    add(7413, 12728, "Infiltrator Cap of Agility", 8500, 25000)
    add(10249, 12761, "Master's Cloak of Shadow Wrath", 28000, 68000)
    add(10057, 12758, "Duskwoven Tunic of Frozen Wrath", 12797)
    add(7524, 12727, "Gossamer Cape of the Tiger", 17800, 14100)
    add(10001, 12758, "Stargazer Robe of Frozen Wrath", 7500, 13500)
    local fit = addon.newGearFit({
        item = function(link)
            if addon.variant(link) == "10001:12758" then
                return {
                    level = 37,
                    slot = "Chest",
                    armor = 1,
                    stat = "+22 Frost",
                    stats = { frosplpwr = 22 },
                }
            end
        end,
        specs = function(class)
            if class == "MAGE" then
                return { "frost" }
            end
        end,
        weights = function()
            return { frosplpwr = 1 }
        end,
    })
    addon.opportunities = addon.newOpportunities({
        gear = addon.gearProfile,
        fit = fit,
        reference = function(id)
            if id == "9794" then
                return { price = 14500, rate = 4200 }
            elseif id == "10001" then
                return { rate = 1800 }
            end
            return {}
        end,
        lows = function()
            return {}
        end,
        outcomes = function(key)
            if key == "9794:12758" then
                return { total = 5, sold = 5, deposit = 500 }
            end
        end,
        vendor = function()
            return 1000
        end,
        search = function()
            return nil, "no_search"
        end,
    })
end
