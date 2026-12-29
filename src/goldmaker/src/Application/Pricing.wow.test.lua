local prices, db, calls
beforeEach(function()
    prices = addon.opportunities.prices
    db = addon.market()
    calls = 0
    TSM_API = {
        GetCustomPriceValue = function(expression, id)
            expect(id).toBe("i:123")
            calls = calls + 1
            return ({ dbmarket = 1000, destroy = 600, ["10000 * dbregionsalerate"] = 1100 })[expression]
        end,
    }
end)

it("caches TSM sources per item and separates destroy margins from resale", function()
    local targets = { dip = {}, destroy = {} }
    local cache = {}
    prices.watch(db, auction(wolf, 1, 300), cache, targets)
    prices.watch(db, auction(bear, 1, 700), cache, targets)
    expect(calls).toBe(3)
    expect(#targets.dip).toBe(2)
    expect(#targets.destroy).toBe(1)
    expect(targets.dip[1].margin).toBe(650)
    expect(targets.destroy[1].margin).toBe(270)
    expect(prices.estimate(db, addon.variant(wolf), "123", wolf, 300).value).toBeFalsy()
end)

it("undercuts a cheaper scan and deducts the auction cut", function()
    local item = { link = wolf, cost = 300 }
    prices.plan(item, db, { prices = { [addon.variant(wolf)] = 590 } }, 2)
    expect(item.value).toBe(588)
    expect(item.margin).toBe(258)
end)

it("omits opportunities without a price provider", function()
    TSM_API = nil
    local absent = { dip = {}, destroy = {} }
    prices.watch(db, auction(wolf, 1, 1), {}, absent)
    expect(#absent.dip).toBe(0)
    expect(#absent.destroy).toBe(0)
end)

it("learns an armor premium from three sales and invalidates it on undo", function()
    -- Learn an armor/subclass premium only from recorded sales with contemporaneous base prices.
    function C_Item.GetItemInfoInstant()
        return 123, nil, nil, "INVTYPE_HEAD", nil, 4, 1
    end
    function C_Item.GetItemInfo()
        return "Cap"
    end
    TSM_API = {
        GetCustomPriceValue = function(expr)
            if expr == "dbmarket" then
                return 100
            end
        end,
    }
    for i, value in ipairs({ 150, 200, 700 }) do
        addon.manualSale(db, addon.variant(wolf), value, wolf)
    end
    local estimate = prices.estimate(db, addon.variant(wolf), "123", wolf, 90)
    expect(estimate.premium.ratio).toBe(20000)
    expect(estimate.premium.samples).toBe(3)
    addon.undoSale(db)
    expect(prices.estimate(db, addon.variant(wolf), "123", wolf, 90).premium).toBeFalsy()
end)

describe("posting a purchase", function()
    local item
    beforeEach(function()
        item = { link = wolf, paid = 10000, plan = { price = 30000, basis = "Peer asks" }, planAge = 1800 }
    end)

    it("shows a prior deposit before there are enough outcomes to rank demand", function()
        local history = addon.newPricing({
            lows = function() end,
            outcomes = function()
                return { sold = 0, total = 1, deposit = 500 }
            end,
        })
        local estimate = history.estimate(db, addon.variant(wolf), "123", wolf, 3990)
        expect(estimate.posts).toBeNil()
        local offer = addon.present(estimate)
        local plan = addon.resalePlan({ item = offer, target = 9600 }, 100)
        expect(plan.deposit).toBe(500)
        expect(addon.depositShortfall(plan, 4119 - 3990)).toBe(371)
    end)

    it("retains the reviewed price ahead of a broad base estimate", function()
        prices.plan(item, db, {}, 0)
        expect(item.value).toBe(30000)
        expect(item.margin).toBe(18500)
        expect(item.reason).toBe("Buy plan")
    end)

    it("uses a matching median once it is available", function()
        for _, value in ipairs({ 21000, 22000, 23000 }) do
            addon.manualSale(db, addon.variant(wolf), value, wolf)
        end
        prices.plan(item, db, {}, 0)
        expect(item.value).toBe(22000)
        expect(item.reason).toBe("Median sale")
    end)

    it("caps a plan at a cheaper identical roll even if the suggested price loses money", function()
        prices.plan(item, db, { prices = { [addon.variant(wolf)] = 8901, [addon.variant(bear)] = 1 } }, 1)
        expect(item.value).toBe(8900)
        expect(item.margin).toBe(-1545)
        expect(item.minimum).toBe(10528)
        expect(item.plan.price).toBe(30000)
    end)

    it("keeps a day-old plan as context until a fresh price is available", function()
        TSM_API = nil
        item.planAge = 86400
        prices.plan(item, db, {}, 0)
        expect(item.value).toBeNil()
        expect(item.minimum).toBe(10528)
        expect(item.margin).toBeNil()
    end)

    it("does not raise a losing base price to manufacture a gain", function()
        item.plan = nil
        prices.plan(item, db, {}, 0)
        expect(item.value).toBe(1000)
        expect(item.margin).toBe(-9050)
        expect(item.minimum).toBe(10528)
    end)
end)

it("shows supply even without a price provider or confirmed sales", function()
    local pricing = addon.newPricing({
        reference = function()
            return {}
        end,
    })
    local row = pricing.material(
        addon.market(),
        { commodity = 42, itemLink = "item:42" },
        { { price = 30, units = 15 } }
    )
    expect(row.available).toBe(15)
    expect(row.soldUnits).toBeNil()
    expect(row.regional).toBeNil()
    addon.scan.show = true
    addon.scan.data = { materials = { row } }
    run("materials", "15 at 0g 0s 30c / Sold 7d —")
end)

describe("suffix group sales", function()
    local wand = "|cff1eff00|Hitem:123::::::::60:::2:1:12721|h[Lunar Wand of Shadow Wrath]|h|r"
    local other = "|cff1eff00|Hitem:456::::::::60:::2:1:12790|h[Star Wand of Shadow Wrath]|h|r"

    local function estimate()
        return prices.estimate(db, addon.variant(wand), "123", wand, 90)
    end

    beforeEach(function()
        function C_Item.GetItemInfoInstant(link)
            return link == wand and 123 or 456, nil, nil, nil, nil, 2, 19
        end
        function C_Item.GetItemInfo(id)
            return id == 123 and "Lunar Wand" or "Star Wand"
        end
    end)

    it("updates the other wand's group after a sale and an undo", function()
        TSM_API = nil
        addon.house = "Horde"
        local scan = addon.scan
        scan.show = true
        scan.data = { suffix = { addon.present(estimate()) }, count = 1 }
        addon.manualSale(db, addon.variant(other), 900, other)
        local candidate = addon.results("suffix").items[1]
        expect(candidate.groupSales).toBe(1)
        expect(candidate.sales).toBe(0)
        expect(candidate.value).toBeNil()
        addon.undoSale(db)
        expect(addon.results("suffix").items[1].groupSales).toBe(0)
    end)

    it("can record a group without a base price provider", function()
        local pricing = addon.newPricing({ group = addon.armorGroup })
        local sale = { price = 123 }
        pricing.record(sale, wand)
        expect(sale.group).toBe("weapon:19/of Shadow Wrath")
        expect(sale.base).toBeNil()
    end)

    it("keeps the count unknown when item data is unavailable", function()
        C_Item.GetItemInfoInstant = function() end
        expect(estimate().groupSales).toBeNil()
    end)

    it("counts a matching sale once without TSM and updates an already cached estimate", function()
        TSM_API = nil
        expect(estimate().groupSales).toBe(0)
        addon.sale(db, addon.variant(other), 200, 734, other)
        addon.sale(db, addon.variant(other), 200, 734, other)
        local result = estimate()
        expect(result.groupSales).toBe(1)
        expect(result.sales).toBe(0)
        expect(result.premium).toBeNil()
    end)

    it("counts an exact sale once within the group and removes it on undo", function()
        TSM_API.GetCustomPriceValue = function() end
        addon.manualSale(db, addon.variant(wand), 220, wand)
        expect(estimate().sales).toBe(1)
        expect(estimate().groupSales).toBe(1)
        addon.undoSale(db)
        expect(estimate().groupSales).toBe(0)
    end)

    it("never uses today's base price for older sales without a reference", function()
        local tsm = TSM_API
        TSM_API = nil
        for id = 1, 3 do
            addon.sale(db, addon.variant(other), 200, id, other)
        end
        TSM_API = tsm
        local result = estimate()
        expect(result.groupSales).toBe(3)
        expect(result.reference.price).toBe(1000)
        expect(result.premium).toBeNil()
    end)

    it("keeps the group count when a cached premium loses its current base", function()
        for id = 1, 3 do
            addon.sale(db, addon.variant(wand), 2000, id, wand)
        end
        expect(estimate().premium.ratio).toBe(20000)
        TSM_API = nil
        local result = estimate()
        expect(result.groupSales).toBe(3)
        expect(result.premium).toBeNil()
    end)

    it("isolates the cached group from other markets and expired records", function()
        addon.manualSale(db, addon.variant(wand), 900, wand)
        expect(estimate().groupSales).toBe(1)
        faction = "Alliance"
        db = addon.market()
        expect(estimate().groupSales).toBe(0)
        faction = "Horde"
        db = addon.market()
        expect(estimate().groupSales).toBe(1)
        day = day + 30
        db = addon.market()
        expect(estimate().groupSales).toBe(0)
    end)
end)

describe("demand for the exact roll", function()
    local book, characterReads
    beforeEach(function()
        characterReads = 0
        UnitGUID = function()
            characterReads = characterReads + 1
            return "buyer"
        end
        book = addon.ledger.forCharacter(db, "buyer")
    end)

    local function expire(n)
        local listing = { link = wolf, duration = 3, quantity = 1, deposit = 20 }
        for _ = 1, n do
            addon.resolvePost(book, listing, false, day)
        end
    end

    it("shows five expiries without needing a median price or vendor fallback", function()
        expire(5)
        local cache = {}
        local first = addon.present(prices.estimate(db, addon.variant(wolf), "123", wolf, 100, cache))
        local other = addon.present(prices.estimate(db, addon.variant(bear), "123", bear, 100, cache))
        expect(first.exit).toBeNil()
        expect(first.value).toBeNil()
        expect(first.sales).toBe(0)
        expect(addon.demandText(first, true)).toBe("You 0/5")
        expect(addon.demandText(other, true)).toBe("R 11%")
        expect(first.reference).toBe(other.reference)
        expect(calls).toBe(2)
        expect(characterReads).toBe(1)
    end)

    it("updates a completed scan after a fifth expiry without changing either margin", function()
        expire(4)
        rows = { auction(wolf, 1, 10), auction(wolf, 1, 60), auction(bear, 1, 10), auction(bear, 1, 40) }
        addon.lastKey = key
        local snapshot = addon.results("suffix")
        addon.scan.data = { suffix = snapshot.items, comparisons = snapshot.comparisons, count = 4 }
        addon.scan.show = true
        expect(addon.results("suffix", true).items[1].link).toBe(wolf)
        expire(1)
        local ordered = addon.results("suffix", true).items
        expect(ordered[1].link).toBe(bear)
        expect(ordered[1].margin).toBe(28)
        expect(ordered[2].margin).toBe(47)
        expect(addon.results("suffix").items[1].link).toBe(wolf)
    end)

    it("falls back to regional context before the fifth post and after history expires", function()
        expire(4)
        local function demand()
            return addon.demandText(prices.estimate(db, addon.variant(wolf), "123", wolf, 100), true)
        end
        expect(demand()).toBe("R 11%")
        expire(1)
        expect(demand()).toBe("You 0/5")
        day = day + 30
        db = addon.market()
        expect(demand()).toBe("R 11%")
    end)

    it("leaves the rate unknown when TSM is absent, loading or outside its valid range", function()
        local function rate()
            return prices.reference("123").rate
        end
        TSM_API = nil
        expect(rate()).toBeNil()
        TSM_API = {
            GetCustomPriceValue = function()
                error("not loaded")
            end,
        }
        expect(rate()).toBeNil()
        for _, value in ipairs({ -1, 0, 10001 }) do
            TSM_API.GetCustomPriceValue = function()
                return value
            end
            expect(rate()).toBeNil()
        end
    end)

    it("reads a base rate independently of its market price", function()
        TSM_API.GetCustomPriceValue = function(expression)
            if expression == "10000 * dbregionsalerate" then
                return 10000
            end
        end
        local ref = prices.reference("123")
        expect(ref.rate).toBe(10000)
        expect(ref.price).toBeNil()
        expect(addon.demandText({ reference = ref }, true)).toBe("R 100%")
    end)
end)

describe("posting against checked competition", function()
    local function checked(price)
        return { prices = { ["123"] = price }, checkedCommodities = { ["123"] = true } }
    end

    it("counts every unit below the profitable price of an already purchased stack", function()
        local item = { commodity = 123, link = "item:123", paid = 125, quantity = 5 }
        local snapshot = checked(25)
        local row = { commodity = item.commodity, itemLink = item.link }
        local levels = { { price = 25, units = 12 }, { price = 31, units = 20 } }
        snapshot.materials = { prices.material(db, row, levels) }

        prices.plan(item, db, snapshot, 0)
        local stock = addon.postStock(snapshot, item)
        expect(item.competingAsk).toBe(25)
        expect(item.margin).toBe(-7)
        expect(item.minimum).toBe(27)
        expect(stock.price).toBe(25)
        expect(stock.units).toBe(12)
        expect(stock.below).toBe(12)
        expect(addon.postReturn(item, 31, db.house)).toBe(22)
    end)

    it("shows supply without a profit claim when historical charges are unknown", function()
        local item = { commodity = 123, link = "item:123", paid = 125, quantity = 5, unknownFee = true }
        local snapshot = checked(25)
        local row = { commodity = item.commodity, itemLink = item.link }
        snapshot.materials = { prices.material(db, row, { { price = 25, units = 12 } }) }

        prices.plan(item, db, snapshot, 0)
        local stock = addon.postStock(snapshot, item)
        expect(stock.units).toBe(12)
        expect(stock.price).toBe(25)
        expect(stock.below).toBeNil()
        expect(item.margin).toBeNil()
    end)

    it("never substitutes a gear price, a reference or a missing price level for stock", function()
        local item = { commodity = 123, link = "item:123" }
        prices.plan(item, db, nil, 0)
        expect(item.value).toBe(1000)
        expect(addon.postStock(nil, item)).toBeNil()
        expect(addon.postStock(checked(25), item)).toBeNil()
        expect(addon.postStock(checked(nil), { link = wolf })).toBeNil()
        expect(addon.postStock({ prices = {}, materials = {} }, item)).toBeNil()
    end)

    it("withdraws a checked label when the same price could not be verified again", function()
        local item = { commodity = 123, link = "item:123", paid = 100, quantity = 4 }
        local snapshot = checked(25)
        prices.plan(item, db, snapshot, 0)
        expect(prices.postChanged(item, snapshot)).toBe(false)

        snapshot.unverifiedCommodities = { ["123"] = true }
        expect(prices.postChanged(item, snapshot)).toBe(true)
        prices.plan(item, db, snapshot, 0)
        expect(item.reason).toBe("Unverified stock")
        expect(item.value).toBe(25)
    end)

    it("applies the player's undercut to the checked ask and computes the whole stack loss", function()
        local item = { commodity = 123, link = "item:123", paid = 100, quantity = 4 }
        prices.plan(item, db, checked(25), 2)
        expect(item.value).toBe(23)
        expect(item.reason).toBe("Undercut checked stock")
        expect(item.margin).toBe(-13)
        expect(item.minimum).toBe(27)
    end)

    it("matches a one-copper ask when an undercut is impossible", function()
        local item = { commodity = 123, link = "item:123", paid = 1 }
        prices.plan(item, db, checked(1), 2)
        expect(item.value).toBe(1)
        expect(item.reason).toBe("Checked stock")
    end)

    it("does not label another material's replicated price as checked", function()
        local item = { commodity = 123, link = "item:123", paid = 100, quantity = 4 }
        prices.plan(item, db, { prices = { ["123"] = 25 }, checkedCommodities = { ["456"] = true } }, 0)
        expect(item.reason).toBe("Match scan")
        expect(item.value).toBe(25)
    end)
end)
