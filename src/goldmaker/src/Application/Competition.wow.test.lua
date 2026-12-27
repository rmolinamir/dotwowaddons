describe("reselling one piece of gear", function()
    local scan, listings, live, other, api
    beforeEach(function()
        addon.house = "Horde"
        addon.opportunities = addon.newOpportunities({
            reference = function()
                return { price = 50000 }
            end,
            destroy = function()
                return 30000
            end,
            lows = function()
                return {}
            end,
        })
        local function copy(id, cost)
            return {
                auctionID = id,
                itemLink = wolf,
                quantity = 1,
                buyoutAmount = cost,
                vendor = 20000,
                containsOwnerItem = false,
                containsAccountItem = false,
            }
        end
        local first = copy(70, 10000)
        other = copy(71, 20000)
        listings = { first, other }
        live = { first }
        api = {
            request = function() end,
            count = function()
                return #listings
            end,
            read = function(i)
                return listings[i + 1]
            end,
            check = function() end,
            results = function()
                return live
            end,
            complete = function()
                return true
            end,
        }
        scan = addon.newScanner(function()
            return api
        end, function() end)
        addon.scan = scan
    end)

    local function start()
        scan:start()
        scan:received()
        scan:tick()
    end

    local function finish()
        for _ = 1, 5 do
            if not scan.busy then
                break
            end
            scan:tick()
        end
        expect(scan.busy).toBeFalsy()
    end

    local function check(item)
        local review
        scan:check(item, function(quote)
            review = quote
        end)
        scan:searched({ itemID = 123 })
        return review
    end

    it("rejects a 5g TSM dip when a second copy still costs 1g", function()
        other.buyoutAmount = 10000
        start()
        expect(#addon.results("dip").items).toBe(0)
        finish()
        expect(#scan.data.dip).toBe(0)
        expect(scan.data.suffix[1].margin).toBe(-500)
        expect(scan.data.vendor[1].margin).toBe(10000)
        expect(scan.data.destroy[1].margin).toBe(18500)
    end)

    it("caps ordinary gear too without using it as a suffix comparison", function()
        listings[1].itemLink, other.itemLink = "item:123", "item:123"
        start()
        finish()
        expect(#scan.data.suffix).toBe(0)
        expect(scan.data.dip[1].target).toBe(20000)
        expect(scan.data.dip[1].margin).toBe(9000)
    end)

    it("keeps the TSM base value separate from a cheaper copy of this roll", function()
        start()
        finish()
        local dip = scan.data.dip[1]
        expect(dip.reference.price).toBe(50000)
        expect(dip.nextAsk).toBe(20000)
        expect(dip.target).toBe(20000)
        expect(dip.margin).toBe(9000)
        expect(dip.roi).toBe(90)
    end)

    it("does not cap an item using a cheaper roll with different stats", function()
        other.itemLink = bear
        start()
        finish()
        expect(scan.data.dip[1].target).toBe(50000)
        expect(scan.data.dip[1].nextAsk).toBeNil()
    end)

    it("drops a stale dip from the preview when a live check removes the spread", function()
        start()
        local dip = addon.results("dip").items[1]
        live[2] = auction(wolf, 1, 10000)
        expect(check(dip)).toBeNil()
        expect(#addon.results("dip").items).toBe(0)
        expect(addon.results("suffix").items[1].margin).toBe(-500)
        expect(scan:takeQuote(dip)).toBeNil()
        finish()
        expect(#scan.data.dip).toBe(0)
    end)

    it("revises Dip Watch after the player checks a different competing price in Suffix", function()
        start()
        finish()
        live[2] = auction(wolf, 1, 15000)
        expect(check(scan.data.suffix[1])).toBeNil()
        expect(scan.data.dip[1].target).toBe(15000)
        expect(scan.data.dip[1].margin).toBe(4250)
    end)

    it("restores an eligible dip after a complete check retires the cheaper competitor", function()
        other.buyoutAmount = 10000
        start()
        finish()
        expect(#scan.data.dip).toBe(0)
        expect(check(scan.data.suffix[1])).toBeNil()
        expect(scan.data.dip[1].target).toBe(50000)
    end)

    it("drops the old cap in both lists after a complete miss on the higher vendor offer", function()
        start()
        finish()
        live = {}
        expect(check({ key = "listing:1", link = wolf, cost = 20000 })).toBeNil()
        expect(scan.data.suffix[1].target).toBeNil()
        expect(scan.data.dip[1].target).toBe(50000)
    end)

    it("never trades the dip from a stale paint after an equal copy arrived", function()
        api.count = function()
            return 251
        end
        listings[251] = auction(wolf, 1, 10000)
        start()
        local old = addon.results("dip").items[1]
        scan:tick()
        scan:check(old)
        expect(scan.checking).toBeFalsy()
        expect(scan.message).toContain("Offer changed")
    end)

    it("keeps the observed price ceiling when live results are incomplete", function()
        api.complete = function()
            return false
        end
        start()
        finish()
        local quote = check(scan.data.dip[1])
        expect(quote.target).toBe(20000)
    end)

    it("rechecks pricing when the only other copy vanishes", function()
        start()
        finish()
        expect(check(scan.data.dip[1])).toBeNil()
        expect(scan.data.dip[1].target).toBe(50000)
        expect(scan.data.suffix[1].target).toBeNil()
    end)

    it("requires a new check when a cheaper copy appears during purchase review", function()
        start()
        finish()
        live[2] = other
        local quote = check(scan.data.dip[1])
        expect(quote.valid()).toBeTruthy()
        other.buyoutAmount = 7000
        expect(quote.valid()).toBeFalsy()
    end)
end)
