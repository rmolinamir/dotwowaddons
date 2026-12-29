describe("retaining the results of a scan", function()
    local api, scan, listings, db
    beforeEach(function()
        addon.house = "Horde"
        db = addon.market()
        listings = {}
        api = {
            request = function() end,
            count = function()
                return #listings
            end,
            read = function(i)
                return listings[i + 1]
            end,
        }
        scan = addon.newScanner(function()
            return api
        end, function() end)
        addon.scan = scan
    end)

    local function begin()
        scan:start()
        scan:received()
        scan:tick()
    end

    it("shows a suffix spread while the merchant price is still loading", function()
        local early = auction(wolf, 1, 100)
        local copy = auction(wolf, 1, 400)
        api.read = function(i)
            if i == 0 then
                return early, early.vendor == nil
            end
            return copy, false
        end
        local feed = addon.newScanFeed(api, 0, addon.house)
        feed:collect(0)
        feed:collect(1)
        feed:priceBatch(false)
        expect(feed:rows("suffix")[1].target).toBe(400)
        expect(#feed:rows("vendor")).toBe(0)
        early.vendor = 150
        feed:collect(0, true)
        feed:priceBatch(true)
        expect(feed:rows("vendor")[1].margin).toBe(50)
        expect(feed:rows("suffix")[1].target).toBe(400)
        expect(feed.counts[addon.variant(wolf)]).toBe(2)
    end)

    it("revalues a previous daily low at midnight even without personal sales", function()
        local key = addon.variant(wolf)
        db.items[key] = { asks = { [day - 29] = 50000, [day - 2] = 40000, [day - 1] = 10000 }, sales = {} }
        listings = { auction(wolf, 1, 10000) }
        begin()
        scan:tick()
        expect(addon.results("suffix").items[1].margin).toBe(28000)

        day = day + 1
        local updated = addon.results("suffix").items[1]
        expect(updated.floor).toBe(10000)
        expect(updated.margin).toBe(-500)
    end)

    it("uses the scan as a third prior day without requesting base prices again", function()
        local calls = 0
        addon.opportunities = addon.newOpportunities({
            lows = function() end,
            reference = function()
                calls = calls + 1
                return {}
            end,
        })
        db.items[addon.variant(wolf)] = { asks = { [day - 2] = 200, [day - 1] = 300 }, sales = {} }
        listings = { auction(wolf, 1, 100) }
        begin()
        scan:tick()
        expect(addon.results("suffix").items[1].floor).toBeNil()
        expect(calls).toBe(1)

        day = day + 1
        expect(addon.results("suffix").items[1].floor).toBe(200)
        expect(calls).toBe(1)
    end)

    it("retains a checked competitor as a posting cap after a live purchase", function()
        local key = addon.variant(wolf)
        listings = { auction(wolf, 1, 100), auction(wolf, 1, 900) }
        local feed = addon.newScanFeed(api, 0, addon.house)
        feed:collect(0)
        feed:withdraw(key, 100, 400)
        expect(feed.prices[key]).toBe(400)
        feed:collect(1)
        expect(feed:complete().prices[key]).toBe(400)
    end)

    it("does not write partial daily lows when stopped during pricing", function()
        for i = 1, 250 do
            local link = wolf:gsub("item:123", "item:" .. i)
            listings[i] = auction(link, 1, 50)
        end
        begin()
        scan:tick()
        expect(scan.busy).toBeTruthy()
        scan:stop()
        expect(next(db.items)).toBeNil()
    end)

    it("drops an old commodity level even if another stack arrives after purchase", function()
        local function cloth(cost)
            return { itemLink = "item:42", commodity = 42, quantity = 1, available = 3, buyoutAmount = cost }
        end
        listings[1], listings[2] = cloth(25), cloth(50)
        local feed = addon.newScanFeed(api, 0, addon.house)
        feed:collect(0)
        feed:priceBatch(false)
        feed:withdraw("42", 25)
        feed:collect(1)
        feed:priceBatch(true)

        local items = feed:rows("materials")
        expect(#feed.keys).toBe(1)
        expect(#items).toBe(1)
        expect(items[1].cost).toBe(50)
        expect(items[1].levels[1].units).toBe(3)
    end)

    it("updates the median for every sibling after removing a listing", function()
        for i, cost in ipairs({ 10, 20, 30, 40 }) do
            local link = wolf:gsub("12721", "1272" .. i)
            listings[i] = auction(link, 1, cost)
        end
        begin()
        scan:tick()
        local item = scan.data.suffix[1]
        expect(item.peers).toBe(3)
        scan:purchased({ link = item.link, quote = { item = item } })
        expect(#scan.data.suffix).toBe(3)
        for _, survivor in ipairs(scan.data.suffix) do
            expect(survivor.peers).toBe(2)
            expect(survivor.peerPrice).toBe((100 - item.cost - survivor.cost) / 2)
        end
    end)
end)

describe("suffix demand while a scan is live", function()
    local feed, scan, book
    beforeEach(function()
        addon.house = "Horde"
        UnitGUID = function()
            return "buyer"
        end
        local listings = {
            auction(wolf, 1, 10),
            auction(wolf, 1, 60),
            auction(bear, 1, 10),
            auction(bear, 1, 40),
        }
        book = addon.trading:history()
        local listing = { link = bear, duration = 3, quantity = 1, deposit = 5 }
        for i = 1, 5 do
            addon.resolvePost(book, listing, i <= 2, day)
        end
        feed = addon.newScanFeed({
            read = function(i)
                return listings[i + 1]
            end,
        }, 0, addon.house)
        for i = 0, #listings - 1 do
            feed:collect(i)
        end
        feed:priceBatch(false)
        scan = addon.scan
        scan.show, scan.preview = true, feed
    end)

    local function complete()
        scan.data, scan.preview = feed:complete(), nil
    end

    it("keeps matches, gain and a pinned offer when switching order and finishing", function()
        local state = addon.newPanelState()
        state:refresh("suffix")
        local first = state.items[1]
        expect(first.link).toBe(wolf)
        expect(first.margin).toBe(47)
        state:select(1)
        state.byDemand = true
        state:refresh("suffix", true)
        expect(state.matches).toBe(2)
        expect(state.items[1].link).toBe(bear)
        expect(state.items[1].sales).toBe(0)
        expect(state.selected).toBe(first)
        expect(state.selected.margin).toBe(47)
        complete()
        state:refresh("suffix", true)
        expect(state.items[1].link).toBe(bear)
        expect(state.selected.link).toBe(wolf)
        state.minSales = 1
        state:filter()
        expect(state.matches).toBe(0)
    end)

    it("updates a resolved post in the next batch without repricing an unrelated roll", function()
        local earlier = addon.results("suffix", true).items
        expect(earlier[1].posts.total).toBe(5)
        book.listings[23] = { link = bear, duration = 3, quantity = 1, deposit = 5, price = 40 }
        frame:OnEvent("AUCTION_HOUSE_AUCTIONS_EXPIRED", 23)
        expect(feed.rankings.suffix.items[earlier[1].key]).toBe(earlier[1])
        feed:priceBatch(false)
        local updated = addon.results("suffix", true).items
        expect(updated[1].posts.total).toBe(6)
        expect(updated[1].posts.sold).toBe(2)
        expect(updated[2]).toBe(earlier[2])
    end)

    it("does not change the panel order when a command asks for gain", function()
        complete()
        local list = addon.results("suffix", true).items
        expect(addon.results("suffix", true).items).toBe(list)
        run("suffix", "2 variants")
        expect(output[2]).toContain(wolf)
        expect(list[1].link).toBe(bear)
        local log = run("suffix demand", "Your 24h posts for this roll: 2/5")
        expect(log).toContain("Sale rate unknown")
        expect(output[3]).toContain(bear)
    end)

    it("uses the displayed order for a targeted demand check", function()
        local checked
        scan.check = function(_, item)
            checked = item.link
        end
        run("check suffix demand 1", bear)
        expect(checked).toBe(bear)
        run("check suffix 1", wolf)
        expect(checked).toBe(wolf)
    end)
end)
