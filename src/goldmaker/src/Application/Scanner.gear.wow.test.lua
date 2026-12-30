describe("checking a competing Magic roll", function()
    local shadow = "item:15283::::::::60:::2:1:12761"
    local magic = "item:15283::::::::60:::2:1:12734"
    local modeled = "item:15283::::::::60:::2:1:12749"
    local scan, now, offers, live, api

    local function listing(id, link, price)
        local offer = auction(link, 1, price)
        offer.auctionID = id
        offer.containsAccountItem, offer.containsOwnerItem = false, false
        return offer
    end

    local function find(link)
        for _, item in ipairs(addon.results("suffix").items) do
            if item.link == link then
                return item
            end
        end
        error("Missing roll " .. link)
    end

    local function check(link, rows)
        live = rows
        scan:check(find(link))
        scan:searched({ itemID = 15283 })
        now = now + 1
    end

    local function startScan()
        scan:start()
        scan:received()
        scan:tick()
    end

    beforeEach(function()
        addon.house = "Horde"
        now = GetServerTime()
        GetServerTime = function()
            return now
        end
        addon.opportunities = addon.newOpportunities({
            gear = addon.gearProfile,
            search = function()
                return { rows = offers, count = #offers, missing = 0 }
            end,
            fit = function(link)
                if link == shadow or link == modeled then
                    local points = link == shadow and 13 or 15
                    return { level = 60, slot = "Wand", scores = { ["Shadow Priest"] = points } }
                end
            end,
            lows = function()
                return {}
            end,
            outcomes = function()
                return { sold = 4, total = 5, deposit = 20 }
            end,
            vendor = function()
                return 50
            end,
        })
        for i = 1, 3 do
            addon.sale(addon.market(), addon.variant(shadow), 30000, i, shadow)
        end
        offers = { listing(1, shadow, 10000), listing(2, magic, 35000), listing(4, modeled, 45000) }
        api = {
            request = function() end,
            count = function()
                return #offers
            end,
            read = function(i)
                return offers[i + 1]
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
        startScan()
        scan:tick()
        expect(addon.gearRecommendation(find(shadow), { cash = 100000 }).decision).toBe("buy")
    end)

    local function partial()
        api.complete = function()
            return false
        end
    end

    it("caps the Shadow estimate even when only a cheaper copy is visible", function()
        partial()
        check(shadow, { listing(3, shadow, 9900) })
        local item = find(shadow)
        expect(item.target).toBe(9900)
        expect(item.margin).toBe(-2470)
        expect(item.unverified).toBeTruthy()
        expect(item.cost).toBe(10000)
        expect(scan:takeQuote(item)).toBeNil()
    end)

    it("pauses a review when a partial page reveals a cheaper Magic alternative", function()
        partial()
        live = { offers[1], listing(3, magic, 15000) }
        local reviewed
        scan:check(find(shadow), function(quote)
            reviewed = quote
        end)
        scan:searched({ itemID = 15283 })
        local item = find(shadow)
        expect(reviewed).toBeNil()
        expect(item.magicAsk).toBe(15000)
        expect(item.target).toBe(30000)
        expect(item.unverified).toBeTruthy()
        expect(scan:takeQuote(item)).toBeNil()
    end)

    it("keeps partial observations on revaluation until a complete check of that roll", function()
        local complete = api.complete
        partial()
        check(magic, { listing(3, magic, 15000) })
        check(magic, {})
        addon.changedSales[addon.variant(magic)] = true
        expect(find(magic).unverified).toBeTruthy()
        expect(find(shadow).magicAsk).toBe(15000)
        api.complete = complete
        check(magic, { offers[2] })
        expect(find(magic).unverified).toBeFalsy()
        expect(find(shadow).magicAsk).toBe(35000)
    end)

    it("marks an empty partial check until a fresh scan completes", function()
        partial()
        check(shadow, {})
        expect(find(shadow).unverified).toBeTruthy()
        expect(addon.gearRecommendation(find(shadow), { cash = 100000 }).decision).toBe("check")
        expect(find(magic).unverified).toBeFalsy()
        now = now + 901
        startScan()
        scan:tick()
        expect(find(shadow).unverified).toBeFalsy()
    end)

    it("pauses a review if an equally suitable roll becomes cheaper", function()
        partial()
        check(shadow, { offers[1], listing(5, modeled, 20000) })
        local item = find(shadow)
        local alternative = addon.gearAlternative(item, scan.data.comparisons)
        expect(alternative.price).toBe(20000)
        expect(item.target).toBe(30000)
        expect(scan:takeQuote(item)).toBeNil()
    end)

    it("keeps the new price of a withdrawn roll as competition without offering it for sale", function()
        check(modeled, { listing(8, modeled, 15000) })
        local view = addon.results("suffix")
        expect(#view.items).toBe(2)
        local result =
            addon.gearRecommendation(find(shadow), { cash = 100000, comparisons = view.comparisons })
        expect(result.decision).toBe("watch")
        expect(result.alternative.price).toBe(15000)
        expect(find(shadow).target).toBe(30000)
    end)

    it("pauses Buy for a suitable roll first seen during a check", function()
        offers[3] = nil
        now = now + 901
        startScan()
        scan:tick()
        check(shadow, { offers[1], listing(7, modeled, 15000) })
        expect(scan:takeQuote(find(shadow))).toBeNil()
        expect(addon.gearAlternative(find(shadow), scan.data.comparisons).price).toBe(15000)
    end)

    it("preserves an individual search's comparison through the purchase check", function()
        scan.show = false
        local item = find(shadow)
        live = { offers[1], listing(7, modeled, 15000) }
        local reviewed = false
        scan:check(item, function()
            reviewed = true
        end)
        scan:searched({ itemID = 15283 })
        expect(reviewed).toBeFalsy()
        expect(scan:takeQuote(item)).toBeNil()
    end)

    it("refuses a newly arrived competitor during final review", function()
        offers[3] = nil
        now = now + 901
        startScan()
        scan:tick()
        check(shadow, { offers[1] })
        local quote = scan:takeQuote(find(shadow))
        expect(quote.valid()).toBeTruthy()
        live[2] = listing(7, modeled, 15000)
        expect(quote.valid()).toBeFalsy()
    end)

    it("caps a roll from a sibling search until its own complete check clears the lower price", function()
        check(magic, { offers[2], listing(7, shadow, 9000) })
        expect(find(shadow).target).toBe(9000)
        local complete = api.complete
        partial()
        check(shadow, { offers[1] })
        expect(scan:takeQuote(find(shadow))).toBeNil()
        expect(find(shadow).target).toBe(9000)
        api.complete = complete
        check(shadow, { offers[1] })
        expect(find(shadow).target).toBe(30000)
    end)

    it("rechecks the same buyer's competing roll during purchase review", function()
        check(shadow, { offers[1], offers[3] })
        local quote = scan:takeQuote(find(shadow))
        expect(quote.valid()).toBeTruthy()
        live[2] = listing(5, modeled, 20000)
        expect(quote.valid()).toBeFalsy()
    end)

    it("invalidates a cached quote when another batch reveals a cheaper suitable roll", function()
        api.count = function()
            return 251
        end
        offers[251] = listing(5, modeled, 20000)
        now = now + 901
        startScan()
        check(shadow, { offers[1], offers[3] })
        expect(scan.quote).toBeTruthy()
        scan:tick()
        expect(scan:takeQuote(find(shadow))).toBeNil()
    end)

    it("retains an observed cap when an older batch replaces the scanned offer", function()
        api.count = function()
            return 251
        end
        offers[251] = listing(5, shadow, 9950)
        now = now + 901
        startScan()
        partial()
        check(shadow, { listing(3, shadow, 9900) })
        scan:tick()
        scan:tick()
        local item = find(shadow)
        expect(item.cost).toBe(9950)
        expect(item.target).toBe(9900)
        expect(item.unverified).toBeTruthy()
        expect(scan.data.prices[item.key]).toBe(9900)
        expect(scan.data.counts[item.key]).toBe(2)
    end)

    it("retains a lower price and incomplete status on Stop", function()
        now = now + 901
        startScan()
        partial()
        check(shadow, { listing(3, shadow, 9900) })
        scan:stop()
        expect(find(shadow).unverified).toBeTruthy()
        expect(find(shadow).target).toBe(9900)
    end)

    it("flags an unanswered check without changing the previous price", function()
        scan:check(find(shadow))
        now = now + 15
        scan:tick()
        expect(find(shadow).unverified).toBeTruthy()
        expect(find(shadow).target).toBe(30000)
    end)

    it("shows competition on the first page and pauses a review through the last page", function()
        local waiting = true
        api.accepts = function()
            if waiting then
                return false, "partial"
            end
            return true
        end
        local reviewed
        scan:check(find(shadow), function(quote)
            reviewed = quote
        end)
        live = { listing(3, shadow, 9900) }
        scan:searched({ itemID = 15283 })
        expect(scan.checking).toBeTruthy()
        expect(find(shadow).target).toBe(9900)
        expect(find(shadow).unverified).toBeTruthy()
        expect(reviewed).toBeNil()

        waiting = false
        live[2] = offers[1]
        scan:searched({ itemID = 15283 })
        expect(scan.checking).toBeFalsy()
        expect(find(shadow).unverified).toBeFalsy()
        expect(reviewed).toBeNil()
        expect(scan:takeQuote(find(shadow))).toBeNil()
    end)

    it("uses the new low even after removing a superseded Magic listing", function()
        local margin = find(shadow).margin
        check(magic, { listing(3, magic, 15000) })
        local item = find(shadow)
        expect(item.magicAsk).toBe(15000)
        expect(addon.gearRecommendation(item, { cash = 100000 }).reason).toBe("magic")
        expect(item.value).toBe(30000)
        expect(item.target).toBe(30000)
        expect(item.margin).toBe(margin)
    end)

    it("uses a cheaper copy even while the old Magic listing remains", function()
        check(magic, { offers[2], listing(3, magic, 15000) })
        expect(find(shadow).magicAsk).toBe(15000)
        expect(addon.gearRecommendation(find(shadow), { cash = 100000 }).reason).toBe("magic")
    end)

    it("retains a new Magic low across a live scan and Stop", function()
        now = now + 901
        startScan()
        check(magic, { listing(3, magic, 15000) })
        expect(find(shadow).magicAsk).toBe(15000)
        scan:stop()
        expect(find(shadow).magicAsk).toBe(15000)
    end)

    it("compares a newly observed alternative before opening a Shadow purchase review", function()
        check(shadow, { offers[1], listing(3, magic, 15000) })
        local item = find(shadow)
        expect(item.magicAsk).toBe(15000)
        expect(item.target).toBe(30000)
        expect(scan:takeQuote(item)).toBeNil()
        expect(scan:status()).toContain("New competition")
    end)

    it("clears the competing price only after a complete check of that exact roll", function()
        check(shadow, { offers[1], listing(3, magic, 15000) })
        check(shadow, { offers[1] })
        expect(find(shadow).magicAsk).toBe(15000)
        check(magic, {})
        expect(find(shadow).magicAsk).toBeNil()
    end)
end)
