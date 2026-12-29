describe("checking a competing Magic roll", function()
    local shadow = "item:15283::::::::60:::2:1:12761"
    local magic = "item:15283::::::::60:::2:1:12734"
    local scan, now, offers, live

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
        offers = { listing(1, shadow, 10000), listing(2, magic, 35000) }
        local api = {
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
        expect(addon.gearDecision(find(shadow), 100000)).toBe("strong")
    end)

    it("uses the new low even after removing a superseded Magic listing", function()
        local margin = find(shadow).margin
        check(magic, { listing(3, magic, 15000) })
        local item = find(shadow)
        expect(item.magicAsk).toBe(15000)
        expect(addon.gearDecision(item, 100000)).toBe("compare")
        expect(item.value).toBe(30000)
        expect(item.target).toBe(30000)
        expect(item.margin).toBe(margin)
    end)

    it("uses a cheaper copy even while the old Magic listing remains", function()
        check(magic, { offers[2], listing(3, magic, 15000) })
        expect(find(shadow).magicAsk).toBe(15000)
        expect(addon.gearDecision(find(shadow), 100000)).toBe("compare")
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
