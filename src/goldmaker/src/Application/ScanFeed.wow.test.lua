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
