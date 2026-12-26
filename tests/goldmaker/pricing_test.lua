local calls = 0
TSM_API = {
    GetCustomPriceValue = function(expression, id)
        assert(id == "i:123")
        calls = calls + 1
        return ({ dbmarket = 1000, destroy = 600, ["10000 * dbregionsalerate"] = 1100 })[expression]
    end,
}
local prices = addon.opportunities.prices
local db = addon.market()
local targets = { dip = {}, destroy = {} }
local cache = {}
prices.watch(db, auction(wolf, 1, 300), cache, targets)
prices.watch(db, auction(bear, 1, 700), cache, targets)
assert(calls == 3 and #targets.dip == 2 and #targets.destroy == 1)
assert(targets.dip[1].margin == 650 and targets.destroy[1].margin == 270)
assert(not prices.estimate(db, addon.variant(wolf), "123", wolf, 300).value)
local item = { link = wolf, cost = 300 }
prices.plan(item, db, { [addon.variant(wolf)] = 590 }, 2)
assert(item.value == 588 and item.margin == 258)
TSM_API = nil
local absent = { dip = {}, destroy = {} }
prices.watch(db, auction(wolf, 1, 1), {}, absent)
assert(#absent.dip == 0 and #absent.destroy == 0)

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
assert(estimate.premium.ratio == 20000 and estimate.premium.samples == 3)
addon.undoSale(db)
assert(not prices.estimate(db, addon.variant(wolf), "123", wolf, 90).premium)
prices.plan(item, db, { [addon.variant(wolf)] = 290 }, 1)
assert(item.value == 317 and item.margin == 1)

local dip = { key = "42", cost = 310 }
addon.recordDips(db, { dip }, 0)
dip.cost = 400
addon.recordDips(db, { dip }, 3600)
assert(dip.previousHour == 310)
dip.cost = 500
addon.recordDips(db, { dip }, 7200)
assert(dip.previousDay == 310 and dip.previousHour == 400)
addon.recordDips(db, { dip }, 30 * 3600)
assert(not dip.previousHour and not dip.previousDay)
