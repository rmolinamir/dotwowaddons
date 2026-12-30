describe("acting on a scan in progress", function()
    local scan, api, offers, now, live
    beforeEach(function()
        addon.house = "Horde"
        now = GetServerTime()
        GetServerTime = function()
            return now
        end
        offers = {
            [0] = { itemLink = wolf, quantity = 1, buyoutAmount = 10, vendor = 30 },
            [1] = { itemLink = wolf, quantity = 1, buyoutAmount = 40, vendor = 30 },
            [500] = { itemLink = bear, quantity = 1, buyoutAmount = 5, vendor = 50 },
        }
        live = {}
        api = {
            request = function() end,
            count = function()
                return 501
            end,
            read = function(i)
                return offers[i]
            end,
            check = function() end,
            results = function()
                return live
            end,
            complete = function()
                return true
            end,
        }
        local function provider()
            return api
        end
        scan = addon.newScanner(provider, function() end)
        addon.scan = scan
        scan:start()
        scan:received()
        scan:tick()
    end)

    it("exposes a vendor bargain and the next exact ask before reading the last batch", function()
        expect(scan.data).toBeNil()
        expect(addon.results("vendor").items[1].margin).toBe(20)
        local row = addon.results("suffix").items[1]
        expect(row.sales).toBe(0)
        expect(row.scenario.price).toBe(40)
        expect(row.margin).toBe(28)
    end)

    local function checkedCopy(id, price)
        local item = auction(wolf, 1, price)
        item.auctionID = id
        item.containsAccountItem, item.containsOwnerItem = false, false
        return item
    end

    local function checkRoll()
        local row = addon.results("suffix").items[1]
        scan:check(row)
        scan:searched({ itemID = 123 })
        return row
    end

    local function nextScan()
        for _ = 1, 4 do
            scan:tick()
        end
        now = now + 901
        scan:start()
        scan:received()
        scan:tick()
    end

    it("lets the panel query a verified buyout repeatedly without consuming the review", function()
        live = { checkedCopy(7, 10), checkedCopy(9, 40) }
        local row = checkRoll()
        expect(scan:canReview(row)).toBeTruthy()
        expect(scan:canReview(row)).toBeTruthy()
        expect(scan:takeQuote(row)).toBeTruthy()
        expect(scan:canReview(row)).toBeFalsy()
    end)

    it("requires another check when the displayed offer expires", function()
        live = { checkedCopy(7, 10), checkedCopy(9, 40) }
        local row = checkRoll()
        expect(scan:canReview(row)).toBeTruthy()
        now = now + 15
        expect(scan:canReview(row)).toBeFalsy()
        expect(scan:takeQuote(row)).toBeNil()
    end)

    it("does not open a review for a reply at the check deadline before the next frame", function()
        live = { checkedCopy(7, 10), checkedCopy(9, 40) }
        local row = addon.results("suffix").items[1]
        local reviewed
        scan:check(row, function(quote)
            reviewed = quote
        end)
        now = now + 15
        scan:searched({ itemID = 123 })
        expect(reviewed).toBeNil()
        expect(scan:takeQuote(row)).toBeNil()
        expect(scan:status()).toContain("timed out")
        expect(scan.checking).toBeFalsy()
        expect(scan.busy).toBeTruthy()
    end)

    it("keeps a listing when an empty search arrives after the deadline", function()
        local row = addon.results("suffix").items[1]
        scan:check(row)
        now = now + 16
        scan:searched({ itemID = 123 })
        expect(scan:status()).toContain("timed out")
        expect(addon.results("suffix").items[1]).toBe(row)
        expect(row.target).toBe(40)
    end)

    it("does not continue a browse request in a different auction house", function()
        local continued = false
        api.browsed = function()
            continued = true
        end
        scan:check(addon.results("suffix").items[1])
        addon.house = "Neutral"
        scan:browsed()
        expect(continued).toBe(false)
        expect(scan.checking).toBeFalsy()
    end)

    it("keeps verified equal competition when Stop restores the previous scan", function()
        nextScan()
        live = { checkedCopy(7, 10), checkedCopy(9, 10) }
        expect(checkRoll().margin).toBe(-1)
        scan:stop()
        local restored = addon.results("suffix").items[2]
        expect(restored.link).toBe(wolf)
        expect(restored.margin).toBe(-1)
        expect(restored.nextAsk).toBe(10)
    end)

    it("does not revive an older low missing from the complete check on Stop", function()
        offers[0] = auction(wolf, 1, 12)
        nextScan()
        live = { checkedCopy(7, 12) }
        checkRoll()
        scan:stop()
        expect(scan.data.prices[addon.variant(wolf)]).toBe(12)
        for _, item in ipairs(scan.data.suffix) do
            expect(item.cost).not_.toBe(10)
        end
    end)

    it("ignores obsolete later prices while retaining verified vendor offers and other rolls", function()
        live = { checkedCopy(7, 10), checkedCopy(9, 10) }
        checkRoll()
        offers[250] = { itemLink = wolf, quantity = 1, buyoutAmount = 2, vendor = 30 }
        offers[251] = { itemLink = wolf, quantity = 1, buyoutAmount = 10, vendor = 30 }
        for _ = 1, 4 do
            scan:tick()
        end
        local key = addon.variant(wolf)
        expect(scan.data.prices[key]).toBe(10)
        expect(scan.data.counts[key]).toBe(2)
        expect(#scan.data.vendor).toBe(3)
        expect(scan.data.vendor[1].link).toBe(bear)
        expect(scan.data.vendor[2].cost).toBe(10)
        expect(scan.data.vendor[3].cost).toBe(10)
        expect(#scan.data.suffix).toBe(2)
    end)

    it("removes a disproven extra vendor copy when returning to the previous scan", function()
        offers[250] = { itemLink = wolf, quantity = 1, buyoutAmount = 15, vendor = 30 }
        nextScan()
        expect(#scan.data.vendor).toBe(3)
        live = { checkedCopy(7, 10) }
        checkRoll()
        scan:stop()
        expect(#scan.data.vendor).toBe(2)
        expect(scan.data.vendor[2].cost).toBe(10)
    end)

    it("uses the freshly observed lower price for the completed day's low", function()
        live = { checkedCopy(7, 10), checkedCopy(9, 8) }
        checkRoll()
        for _ = 1, 4 do
            scan:tick()
        end
        local db = addon.market()
        expect(db.items[addon.variant(wolf)].asks[db.day]).toBe(8)
    end)

    it("keeps a partial result open to later prices but withholds an unsupported plan", function()
        api.complete = function()
            return false
        end
        live = { checkedCopy(7, 10) }
        local row = checkRoll()
        local quote = scan:takeQuote(row)
        expect(quote.target).toBe(40)
        expect(addon.resalePlan(quote, now)).toBeNil()
        offers[250] = auction(wolf, 1, 8)
        scan:tick()
        expect(addon.results("suffix").items[1].cost).toBe(8)
    end)

    it("accepts a live purchase review during processing and never revives a bought offer", function()
        local item = addon.results("vendor").items[1]
        local reviewed
        scan:check(item, function(quote)
            reviewed = quote
        end)
        live[1] = {
            auctionID = 9,
            itemLink = wolf,
            quantity = 1,
            buyoutAmount = 10,
            containsOwnerItem = false,
            containsAccountItem = false,
        }
        scan:searched({ itemID = 123 })
        expect(reviewed.id).toBe(9)
        expect(scan.busy).toBeTruthy()
        scan:purchased({ link = wolf, quote = reviewed })
        for _ = 1, 4 do
            scan:tick()
        end
        expect(#scan.data.vendor).toBe(1)
        expect(scan.data.vendor[1].link).toBe(bear)
        expect(scan.data.suffix[1].link).toBe(bear)
    end)

    it("does not remove a listing for an incomplete search", function()
        api.complete = function()
            return false
        end
        scan:check(addon.results("vendor").items[1])
        scan:searched({ itemID = 123 })
        expect(#addon.results("vendor").items).toBe(1)
    end)

    it("removes a confirmed miss from every strategy and from later batches", function()
        scan:check(addon.results("vendor").items[1])
        scan:searched({ itemID = 123 })
        expect(#addon.results("vendor").items).toBe(0)
        expect(#addon.results("suffix").items).toBe(0)
        for _ = 1, 4 do
            scan:tick()
        end
        expect(#scan.data.vendor).toBe(1)
        expect(scan.data.prices[addon.variant(wolf)]).toBeNil()
    end)

    it("rejects a stale click without replacing a newer low between paints", function()
        local old = addon.results("suffix").items[1]
        offers[250] = auction(wolf, 1, 8)
        scan:tick()
        scan:check(old)
        expect(scan.checking).toBeFalsy()
        for _ = 1, 3 do
            scan:tick()
        end
        expect(scan.data.suffix[1].cost).toBe(8)
        expect(scan.data.prices[old.key]).toBe(8)
        local db = addon.market()
        expect(db.items[old.key].asks[db.day]).toBe(8)
    end)

    it("retires the next-ask estimate after a complete search finds no other copy", function()
        local deal = addon.results("suffix").items[1]
        live[1] = {
            auctionID = 12,
            itemLink = wolf,
            quantity = 1,
            buyoutAmount = 10,
            containsOwnerItem = false,
            containsAccountItem = false,
        }
        local reviewed
        scan:check(deal, function(quote)
            reviewed = quote
        end)
        scan:searched({ itemID = 123 })
        expect(reviewed).toBeNil()
        expect(deal.nextAsk).toBeNil()
        expect(deal.margin).toBeNil()
        expect(deal.target).toBeNil()
    end)

    it("recalculates a surviving variant when a higher vendor deal is gone", function()
        local higher = { key = "listing:1", link = wolf, cost = 40 }
        scan:check(higher)
        scan:searched({ itemID = 123 })
        local deal = addon.results("suffix").items[1]
        expect(deal.cost).toBe(10)
        expect(deal.nextAsk).toBeNil()
        expect(deal.target).toBeNil()
    end)

    it("discards the preview on stop", function()
        expect(#addon.results("vendor").items).toBe(1)
        scan:stop()
        expect(scan.preview).toBeNil()
        expect(scan.show).toBeFalsy()
    end)
end)

describe("a premium that emerges in the next batch", function()
    local feed, offers, roll
    beforeEach(function()
        offers = {}
        local api = {
            read = function(i)
                return offers[i]
            end,
        }
        addon.opportunities = addon.newOpportunities({
            lows = function()
                return {}
            end,
            group = function(link)
                return link:match(":(%d+)$")
            end,
        })
        function roll(index, id, suffix, price)
            local link = ("item:%d::::::::60:::2:1:%d"):format(id, suffix)
            offers[index] = auction(link, 1, price)
        end
        -- Start a new response and put the supporting items after row 250.
        for suffix = 1, 4 do
            roll(10 + suffix, 999, suffix, 100)
        end
        for base = 1, 3 do
            for suffix = 1, 4 do
                roll(270 + base * 4 + suffix, 1000 + base, suffix, suffix == 1 and 300 or 100)
            end
        end
        feed = addon.newScanFeed(api, GetServerTime(), "Horde")
    end)

    local function batch(first)
        for index = first, first + 249 do
            feed:collect(index)
        end
        feed:priceBatch(false)
        return feed:rows("suffix")
    end

    it("finds an earlier lead without waiting for the final pass", function()
        batch(0)
        expect(feed.rankings.suffix.items["999:1"].target).toBeNil()
        batch(250)
        expect(feed.rankings.suffix.items["999:1"].target).toBe(300)
    end)

    it("promotes a supported price even when the next copy cost the same", function()
        roll(30, 999, 1, 300)
        roll(31, 888, 1, 100)
        roll(32, 888, 1, 1000)
        local early = batch(0)
        expect(early[1].key).toBe("888:1")
        expect(early[2].scenario.kind).toBe("Next ask")
        local later = batch(250)
        expect(later[1].key).toBe("999:1")
        expect(later[1].scenario.kind).toBe("Peer asks")
        expect(later[1].target).toBe(300)
    end)
end)

describe("a confirmed price across batches", function()
    local scan, item
    beforeEach(function()
        addon.house = "Horde"
        local now = GetServerTime()
        GetServerTime = function()
            return now
        end
        local row = {
            quantity = 1,
            itemLink = wolf,
            buyoutAmount = 10,
            auctionID = 7,
            containsOwnerItem = false,
            containsAccountItem = false,
        }
        local api = {
            request = function() end,
            count = function()
                return 2
            end,
            read = function(i)
                return i == 0 and row or auction(wolf, 1, 40)
            end,
            check = function() end,
            results = function()
                return { row }
            end,
        }
        scan = addon.newScanner(function()
            return api
        end, function() end)
        addon.scan = scan
        scan:start()
        scan:received()
        scan:tick()
        item = addon.results("suffix").items[1]
        scan:check(item)
        scan:searched({ itemID = 123 })
    end)

    it("keeps a checked buyout through final pricing", function()
        scan:tick()
        local reviewed = scan:takeQuote(addon.results("suffix").items[1])
        expect(reviewed.id).toBe(7)
        expect(scan:takeQuote(item)).toBeNil()
    end)

    it("rejects a cached quote after a change to the projected resale price", function()
        item.target = 20
        expect(scan:takeQuote(item)).toBeNil()
    end)
end)
