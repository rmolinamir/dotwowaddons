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

it("compares complete prior hours and expires old lows", function()
    local dip = { key = "42", cost = 310 }
    addon.recordDips(db, { dip }, 0)
    dip.cost = 400
    addon.recordDips(db, { dip }, 3600)
    expect(dip.previousHour).toBe(310)
    dip.cost = 500
    addon.recordDips(db, { dip }, 7200)
    expect(dip.previousDay).toBe(310)
    expect(dip.previousHour).toBe(400)
    addon.recordDips(db, { dip }, 30 * 3600)
    expect(dip.previousHour).toBeFalsy()
    expect(dip.previousDay).toBeFalsy()
end)
