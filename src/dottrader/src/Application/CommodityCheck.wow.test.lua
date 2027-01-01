local scan, clock, stock, full, ready, searches, pages, old
local link = "|cffffffff|Hitem:2835|h[Rough Stone]|h|r"

local function listing(price, units)
    return {
        itemLink = link,
        quantity = 1,
        vendor = 6,
        commodity = 2835,
        available = units,
        buyoutAmount = price,
    }
end

local function live(price, units)
    return {
        itemID = 2835,
        unitPrice = price,
        quantity = units,
        numOwnerItems = 0,
        containsOwnerItem = false,
        containsAccountItem = false,
    }
end

local function startScan(count)
    addon.replication = function()
        return {
            request = function() end,
            count = function()
                return count
            end,
            read = function(i)
                if i == 0 then
                    return listing(5, 6)
                end
                if i == 250 then
                    return listing(3, 100)
                end
            end,
        }
    end
    scan:start()
    scan:received()
    scan:tick()
end

local function purchaseTwo()
    local item = addon.results("materials").items[1]
    scan:purchased({ link = link, quantity = 2, charge = 10, quote = { item = item } })
end

local function update(id)
    frame:OnEvent("COMMODITY_SEARCH_RESULTS_UPDATED", id or 2835)
end

local function expectQueues(units)
    for _, mode in ipairs({ "materials", "vendor", "dip" }) do
        local offers = addon.results(mode).items
        expect(#offers).toBe(units and 1 or 0)
        if units then
            expect(offers[1].available).toBe(units)
            expect(offers[1].cost).toBe(5)
        end
    end
end

beforeEach(function()
    scan = addon.scan
    clock, ready, full, searches, pages = day * 86400, true, true, 0, 0
    GetServerTime = function()
        return clock
    end
    addon.house = "Horde"
    addon.opportunities = addon.newOpportunities({
        reference = function()
            return { price = 8 }
        end,
    })
    C_Item.GetItemInfo = function()
        return link, link, 0, 0, 0, "", "", 20, "", 0, 6
    end
    stock = { live(5, 4), live(15, 485) }
    C_AuctionHouse = {
        MakeItemKey = function(id)
            return { itemID = id }
        end,
        GetItemKeyInfo = function()
            return { isCommodity = true }
        end,
        IsThrottledMessageSystemReady = function()
            return ready
        end,
        SendSearchQuery = function(key, _, separate)
            expect(key.itemID).toBe(2835)
            expect(separate).toBe(true)
            searches = searches + 1
        end,
        GetNumCommoditySearchResults = function()
            return #stock
        end,
        GetCommoditySearchResultsQuantity = function(id)
            expect(id).toBe(2835)
            local units = 0
            for _, row in ipairs(stock) do
                units = units + row.quantity
            end
            return units
        end,
        GetCommoditySearchResultInfo = function(_, index)
            return stock[index]
        end,
        HasFullCommoditySearchResults = function()
            return full
        end,
        RequestMoreCommoditySearchResults = function()
            pages = pages + 1
        end,
    }
end)

local function completeFirstScan()
    startScan(1)
    scan:tick()
    old = scan.data.materials[1]
end

local function unverified(snapshot)
    return snapshot.unverifiedCommodities and snapshot.unverifiedCommodities["2835"]
end

describe("all below vendor", function()
    beforeEach(function()
        completeFirstScan()
        stock = { live(6, 12), live(4, 2), live(2, 2), live(1, 1), live(5, 1), live(2, 1), live(8, 20) }
        scan:check(old)
        update()
    end)

    it("sums repeated prices across all profitable tiers without the break-even units", function()
        local item = addon.results("vendor").items[1]
        local batch = addon.vendorSweep(item, 100, clock)
        expect(batch.tiers).toBe(4)
        expect(batch.units).toBe(7)
        expect(batch.spend).toBe(20)
        expect(batch.gain).toBe(22)
        expect(batch.highest).toBe(5)
        expect(addon.vendorBatch(item, 100).units).toBe(1)
    end)

    it("takes only whole units up to the available cash", function()
        local item = addon.results("vendor").items[1]
        local batch = addon.vendorSweep(item, 13, clock)
        expect(batch.units).toBe(5)
        expect(batch.spend).toBe(11)
        expect(addon.vendorSweep(item, 13, clock, 6)).toBeNil()
        expect(addon.vendorSweep(item, 99, clock + 15)).toBeNil()
    end)

    it("invalidates the previous depth while waiting for complete data", function()
        local item = addon.results("vendor").items[1]
        clock, full = clock + 2, false
        scan:check(addon.results("materials").items[1])
        update()
        expect(addon.vendorSweep(item, 100, clock)).toBeNil()
    end)
end)

describe("comparing markets across auction house visits", function()
    it("keeps a later item check out of a prior visit's completed scan", function()
        addon.house = "Neutral"
        completeFirstScan()
        scan:close()
        clock = clock + 901
        addon.house = "Horde"
        startScan(0)
        expect(scan.latest.asks["2835"]).toBeNil()
        scan:close()

        clock = clock + 901
        startScan(251)
        purchaseTwo()
        scan:stop()
        scan:check(scan.lastCommodity)
        update()

        expectQueues(4)
        expect(scan.latest.asks["2835"]).toBeNil()
        expect(addon.marketComparison(link)).toBeNil()
    end)

    it("leaves a previous ask intact when a purchase clears the new list", function()
        completeFirstScan()
        scan:close()
        clock = clock + 901
        startScan(251)
        purchaseTwo()
        scan:stop()

        expectQueues(nil)
        expect(scan.latest.asks["2835"]).toBe(5)
    end)
end)

describe("stopping the first scan with a material purchase", function()
    beforeEach(function()
        startScan(251)
        purchaseTwo()
    end)

    it("can check the purchase during the cooldown without publishing incomplete scan history", function()
        scan:stop()
        expect(scan:start()).toContain("cooldown")
        run("check again", "Checking stock")
        update()
        expectQueues(4)
        expect(scan.data).toBeNil()
        expect(scan.latest).toBeNil()
        expect(next(scan.markets)).toBeNil()
        expect(addon.results("suffix")).toBeNil()
        run("materials", "4 at 0g 0s 5c")
        run("search", "Latest item search")
        expect(addon.results("materials")).toBeNil()
        run("results", "Checked stock")
        expectQueues(4)
    end)

    it("keeps a completed check through Stop and forgets it at the next auction house", function()
        scan:check(scan.lastCommodity)
        update()
        scan:stop()
        expectQueues(4)
        scan:close()
        addon.house = "Neutral"
        expect(scan.lastCommodity).toBeNil()
        run("results", "No completed scan")
        expect(addon.results("materials")).toBeNil()
    end)

    it("keeps a checked row outside a scan until empty stock is confirmed", function()
        scan:stop()
        scan:check(scan.lastCommodity)
        update()

        clock = clock + 1
        stock[1].numOwnerItems = nil
        scan:check(scan.stock.materials[1])
        update()
        expectQueues(4)
        expect(unverified(scan.stock)).toBeTruthy()

        clock = clock + 1
        stock = {}
        scan:check(scan.stock.materials[1])
        update()
        expectQueues(nil)
        expect(unverified(scan.stock)).toBeFalsy()
    end)

    it("replaces the item checks with the next complete market", function()
        scan:stop()
        scan:check(scan.lastCommodity)
        update()
        expectQueues(4)
        clock = clock + 901
        completeFirstScan()
        expectQueues(6)
        run("results", "Scan results")
    end)
end)

describe("checking a bag stack before posting", function()
    local bag
    beforeEach(function()
        bag = { link = link, commodity = 2835, quantity = 5, paid = 25, minimum = 6 }
    end)

    it("checks a single material without a full scan or a purchase quote", function()
        local quoted = false
        local function check()
            scan:check({ link = link, commodity = bag.commodity, cost = bag.competingAsk }, function()
                quoted = true
            end)
            update()
        end
        check()
        expect(searches).toBe(1)
        expect(scan.data).toBeNil()
        expect(scan:status()).not_.toContain("Price changed")
        local supply = addon.postStock(scan.stock, bag)
        expect(supply.price).toBe(5)
        expect(supply.units).toBe(4)
        expect(supply.below).toBe(4)
        expect(supply.provisional).toBe(false)

        clock = clock + 1
        bag.competingAsk = supply.price
        stock = { live(6, 10) }
        check()
        expect(scan:status()).toContain("Price changed")
        expect(addon.postStock(scan.stock, bag).below).toBe(0)
        expect(quoted).toBe(false)
        expect(scan.quote).toBeNil()
        expect(addon.trading.review).toBeNil()
        expect(addon.trading.pending).toBeNil()
    end)

    it("only reports empty stock after a complete check, never after a purchase or a timeout", function()
        completeFirstScan()
        purchaseTwo()
        expect(addon.postStock(scan.data, bag)).toBeNil()

        stock = {}
        scan:check(scan.lastCommodity)
        update()
        expect(addon.postStock(scan.data, bag).empty).toBe(true)

        clock = clock + 1
        scan:check(scan.lastCommodity)
        clock = clock + 16
        scan:tick()
        expect(addon.postStock(scan.data, bag)).toBeNil()
    end)

    it("leaves the supply unknown on both sides of Stop after a purchase", function()
        completeFirstScan()
        clock = clock + 901
        startScan(251)
        purchaseTwo()
        expect(addon.postStock(scan.preview, bag)).toBeNil()
        scan:stop()
        expect(addon.postStock(scan.data, bag)).toBeNil()
    end)

    it("counts newly read units even before a live batch ranks the material", function()
        local feed = addon.newScanFeed({
            read = function()
                return listing(5, 6)
            end,
        }, clock, addon.house)
        feed:collect(0)
        expect(addon.postStock(feed, bag).units).toBe(6)
        feed:collect(1)
        expect(addon.postStock(feed, bag).units).toBe(12)
        expect(addon.postStock(feed, bag).provisional).toBe(true)
    end)

    it("distinguishes a live scan, a checked price and a failed recheck", function()
        startScan(251)
        local partial = addon.postStock(scan.preview, bag)
        expect(partial.units).toBe(6)
        expect(partial.provisional).toBe(true)
        expect(partial.lowerBound).toBe(true)

        scan:check(bag)
        update()
        local checked = addon.postStock(scan.preview, bag)
        expect(checked.units).toBe(4)
        expect(checked.provisional).toBe(false)
        expect(checked.lowerBound).toBe(false)

        clock = clock + 1
        stock[1].numOwnerItems = nil
        scan:check(bag)
        update()
        scan:tick()
        scan:tick()
        local cached = addon.postStock(scan.data, bag)
        expect(cached.units).toBe(4)
        expect(cached.provisional).toBe(true)
        expect(cached.lowerBound).toBe(true)
    end)
end)

describe("checking stock after a partial purchase", function()
    beforeEach(completeFirstScan)

    it("restores only the supply confirmed by a new item search during the scan cooldown", function()
        purchaseTwo()
        expectQueues(nil)
        expect(scan:start()).toContain("cooldown")
        scan:check(scan.lastCommodity)
        expect(searches).toBe(1)
        expectQueues(nil)
        update()
        expectQueues(4)
        expect(scan:status()).toContain("Rough Stone")
        expect(scan.data.materials[1].levels[2].units).toBe(485)
        expect(scan.data.vendor[1].margin).toBe(1)
        expect(scan.data.prices["2835"]).toBe(5)
        expect(scan.latest.asks["2835"]).toBe(5)
        expect(addon.trading.review).toBeNil()
        expect(scan.quote).toBeNil()
    end)

    it("does not replace a complete check with later rows in an older scan", function()
        clock = clock + 901
        startScan(251)
        purchaseTwo()
        scan:check(scan.lastCommodity)
        update()
        expectQueues(4)
        scan:tick()
        scan:tick()
        expect(scan.busy).toBeFalsy()
        expectQueues(4)
    end)

    it("keeps the last complete price check if the player stops a scan", function()
        clock = clock + 901
        startScan(251)
        purchaseTwo()
        scan:check(scan.lastCommodity)
        update()
        scan:stop()
        expectQueues(4)
    end)

    it("does not restore a purchased offer when a check is interrupted", function()
        clock = clock + 901
        startScan(251)
        purchaseTwo()
        scan:check(scan.lastCommodity)
        scan:stop()
        update()
        expectQueues(nil)
    end)

    it("shows a price increase only where the new low still qualifies", function()
        purchaseTwo()
        scan:check(scan.lastCommodity)
        stock = { live(15, 485) }
        update()
        expect(scan.data.materials[1].cost).toBe(15)
        expect(#scan.data.vendor).toBe(0)
        expect(#scan.data.dip).toBe(0)
        expect(scan:status()).toContain("Price changed")
        expect(addon.trading.review).toBeNil()
    end)
end)

describe("retaining cached offers after a failed stock check", function()
    beforeEach(completeFirstScan)

    it("marks a previous check as unverified until a new complete response arrives", function()
        scan:check(old)
        update()
        local previous = scan.data.materials[1]

        clock = clock + 1
        full = false
        scan:check(previous)
        update()
        expect(unverified(scan.data)).toBeTruthy()
        expect(scan.data.checkedCommodities["2835"]).toBeTruthy()
        expectQueues(4)

        clock = clock + 16
        scan:tick()
        full = true
        stock[1].quantity = 42
        update()
        expect(scan.data.materials[1]).toBe(previous)
        expect(unverified(scan.data)).toBeTruthy()

        scan:check(previous)
        update()
        expectQueues(42)
        expect(unverified(scan.data)).toBeFalsy()
    end)

    it("keeps the warning on the previous scan when Stop interrupts the check", function()
        clock = clock + 901
        startScan(251)
        scan:check(addon.results("materials").items[1])
        expect(unverified(scan.preview)).toBeTruthy()

        scan:stop()
        expectQueues(6)
        expect(unverified(scan.data)).toBeTruthy()
    end)

    it("keeps a failed check through older scan batches and clears it on a fresh scan", function()
        clock = clock + 901
        startScan(251)
        stock[2].itemID = 2592
        scan:check(addon.results("materials").items[1])
        update()
        scan:tick()
        scan:tick()
        expect(scan.busy).toBeFalsy()
        expect(unverified(scan.data)).toBeTruthy()
        expect(scan.data.unverifiedCommodities["2592"]).toBeNil()

        clock = clock + 901
        completeFirstScan()
        expect(unverified(scan.data)).toBeFalsy()
    end)
end)

describe("confirming a live commodity search", function()
    beforeEach(completeFirstScan)

    it("uses only a complete response for the requested item", function()
        stock = {}
        scan:check(old)
        update(2592)
        frame:OnEvent("ITEM_SEARCH_RESULTS_UPDATED", { itemID = 2835 })
        expectQueues(6)
        expect(scan.checking).toBeTruthy()
        update()
        expectQueues(nil)
        expect(scan:status()).toContain("No stock")
        expect(scan:status()).toContain("Rough Stone")
        expect(scan.latest.asks["2835"]).toBeNil()
    end)

    it("waits for a full page and reads it once, respecting the auction house throttle", function()
        C_AuctionHouse.GetCommoditySearchResultsQuantity = nil
        full = false
        scan:check(old)
        update()
        expect(scan:status()).toContain("Partial")
        expectQueues(6)
        ready = false
        clock = clock + 1
        scan:tick()
        expect(pages).toBe(0)
        ready = true
        scan:tick()
        expect(pages).toBe(1)
        update()
        clock = clock + 1
        scan:tick()
        expect(pages).toBe(1)
        expectQueues(6)
        full = true
        frame:OnEvent("COMMODITY_SEARCH_RESULTS_ADDED", 2835)
        expectQueues(4)
    end)

    it("requests another page when more units arrive at an existing price", function()
        full = false
        scan:check(old)
        update()
        clock = clock + 1
        scan:tick()
        expect(pages).toBe(1)

        stock[1].quantity = 12
        frame:OnEvent("COMMODITY_SEARCH_RESULTS_ADDED", 2835)
        clock = clock + 1
        scan:tick()
        expect(pages).toBe(2)
        expectQueues(6)

        update()
        clock = clock + 1
        scan:tick()
        expect(pages).toBe(2)
        full = true
        frame:OnEvent("COMMODITY_SEARCH_RESULTS_ADDED", 2835)
        expectQueues(12)
    end)

    it("does not accept a late response to a partial search", function()
        purchaseTwo()
        scan:check(scan.lastCommodity)
        full = false
        update()
        clock = clock + 16
        full = true
        update()
        expectQueues(nil)
        expect(scan:status()).toContain("timed out")
        expect(scan.busy).toBeFalsy()
    end)

    it("ignores a character's own units and account-only listings", function()
        local own, mixed = live(1, 50), live(5, 6)
        own.containsAccountItem, own.totalNumberOfOwners = true, 1
        mixed.containsOwnerItem, mixed.numOwnerItems = true, 2
        stock = { own, mixed }
        scan:check(old)
        update()
        expectQueues(4)
    end)

    it("does not assume the quantity of another character in a mixed price level", function()
        stock[1].containsAccountItem, stock[1].totalNumberOfOwners = true, 2
        scan:check(old)
        update()
        expect(scan:status()).toContain("Incomplete")
        expectQueues(6)
    end)

    it("rejects a mismatched price row without publishing the rest", function()
        stock[2].itemID = 2592
        scan:check(old)
        update()
        expect(scan:status()).toContain("Incomplete")
        expectQueues(6)
    end)

    it("waits for every row across frames when the total quantity API is missing", function()
        C_AuctionHouse.GetCommoditySearchResultsQuantity = nil
        stock = {}
        for i = 1, 251 do
            stock[i] = live(5, 1)
        end
        scan:check(old)
        update()
        expectQueues(6)
        scan:tick()
        expectQueues(251)
    end)

    it("rejects a changed quantity across 251 prices and accepts a fresh manual check", function()
        stock = { live(5, 100) }
        for price = 6, 255 do
            stock[#stock + 1] = live(price, 1)
        end
        scan:check(old)
        update()
        expect(scan.checking).toBeTruthy()

        stock[1].quantity = 1
        scan:tick()
        expectQueues(6)
        expect(scan.data.materials[1]).toBe(old)
        expect(scan:status()).toContain("Incomplete")
        expect(scan.busy).toBeFalsy()

        clock = clock + 1
        scan:check(old)
        update()
        scan:tick()
        expect(searches).toBe(2)
        expectQueues(1)
    end)

    it("leaves stock unknown when the client cannot check it", function()
        purchaseTwo()
        C_AuctionHouse.SendSearchQuery = nil
        expect(scan:check(scan.lastCommodity)).toContain("unavailable")
        expect(scan.busy).toBeFalsy()
        expectQueues(nil)
    end)

    it("declines a second request until the shared check cooldown has passed", function()
        ready = false
        expect(scan:check(old)).toContain("busy")
        expect(searches).toBe(0)
        ready = true
        scan:check(old)
        update()
        expect(scan:check(scan.data.materials[1])).toContain("busy")
        expect(searches).toBe(1)
        expect(unverified(scan.data)).toBeFalsy()
    end)
end)

describe("returning to the auction house after a merchant trip", function()
    local character, trade, port

    beforeEach(function()
        character = "Buyer"
        port = {
            character = function()
                return character
            end,
            clock = GetServerTime,
            cash = function()
                return 100
            end,
            ready = function()
                return true
            end,
            quoteTime = function()
                return 8
            end,
            requestQuote = function() end,
            buyCommodity = function() end,
        }
        addon.connectTrading(port)
        trade = addon.trading
        completeFirstScan()
    end)

    local function order(source)
        trade:quote(scan.data[source][1], 2, source)
        trade:event("COMMODITY_PRICE_UPDATED", 5, 10)
        trade:confirm()
    end

    local function collectMail()
        frame:OnEvent("AUCTION_HOUSE_CLOSED")
        expect(addon.lastMaterial()).toBeNil()
        clock = clock + 30
        frame:OnEvent("AUCTION_HOUSE_SHOW")
    end

    it("requests new stock only on demand and uses current prices without starting another scan", function()
        order("vendor")
        trade:event("COMMODITY_PURCHASED", 2835, 2)
        collectMail()

        local last = addon.lastMaterial()
        expect(last.commodity).toBe(2835)
        expect(last.link).toBe(link)
        expect(last.cost).toBeNil()
        expect(last.available).toBeNil()
        expect(scan:hasResults()).toBeFalsy()
        expect(scan:start()).toContain("cooldown")
        expect(searches).toBe(0)

        stock = { live(4, 11) }
        run("check again", "Checking stock")
        expect(searches).toBe(1)
        expect(scan:hasResults()).toBeFalsy()
        update()

        local item = addon.results("vendor").items[1]
        expect(item.cost).toBe(4)
        expect(item.available).toBe(11)
        expect(item.margin).toBe(2)
        expect(scan.latest.asks["2835"]).toBeNil()
        expect(trade.pending).toBeNil()
        expect(trade.review).toBeNil()
    end)

    it("leaves the shortcut unavailable for another buyer or market and after a reload", function()
        order("vendor")
        trade:event("COMMODITY_PURCHASED", 2835, 2)
        collectMail()
        character = "Other"
        expect(addon.lastMaterial()).toBeNil()
        character = "Buyer"
        addon.house = "Neutral"
        expect(addon.lastMaterial()).toBeNil()
        addon.house = "Horde"
        realm = "Other realm"
        expect(addon.lastMaterial()).toBeNil()
        realm = "Test"
        expect(addon.lastMaterial().link).toBe(link)
        addon.connectTrading(port)
        expect(addon.lastMaterial()).toBeNil()
    end)

    it("ignores an unmatched receipt", function()
        order("vendor")
        trade:event("COMMODITY_PURCHASED", 2835, 3)
        collectMail()
        expect(addon.lastMaterial()).toBeNil()
    end)

    it("keeps a Materials purchase available only until the player leaves", function()
        order("materials")
        trade:event("COMMODITY_PURCHASED", 2835, 2)
        expect(addon.lastMaterial().link).toBe(link)
        collectMail()
        expect(addon.lastMaterial()).toBeNil()
    end)

    it("leaves unknown stock unavailable through a partial response and a late event", function()
        order("vendor")
        trade:event("COMMODITY_PURCHASED", 2835, 2)
        collectMail()
        full = false
        run("check again", "Checking stock")
        update()
        expect(scan:hasResults()).toBeFalsy()
        collectMail()
        full = true
        update()
        expect(scan:hasResults()).toBeFalsy()
        expect(addon.lastMaterial().link).toBe(link)
        expect(searches).toBe(1)
    end)
end)
