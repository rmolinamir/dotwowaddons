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
    prices.plan(item, db, { [addon.variant(wolf)] = 590 }, 2)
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
    local item = { link = wolf, cost = 300 }
    prices.plan(item, db, { [addon.variant(wolf)] = 290 }, 1)
    expect(item.value).toBe(317)
    expect(item.margin).toBe(1)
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
