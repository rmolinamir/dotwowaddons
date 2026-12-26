-- These tests load only the pricing rules. No WoW globals or fake auction house.
local pricing = {}
for _, file in ipairs({ "Vendor", "Suffix" }) do
    assert(loadfile("src/goldmaker/Valuation/" .. file .. ".lua"))("goldmaker", pricing)
end

local sold = { 130000, 110000, 120000 }
local estimate = pricing.evaluate(sold, { 110000, 100000, 90000 }, 70000, "Horde")
assert(estimate.margin == 44000 and estimate.value == 120000)
assert(estimate.floor == 100000 and estimate.discount == 0.3)
assert(sold[1] == 130000)
assert(pricing.evaluate(sold, {}, 70000, "Neutral").margin == nil)
assert(pricing.evaluate({}, sold, 70000, "Horde").value == nil)
assert(pricing.evaluate({ 100, 101, 102, 200 }, {}, 99, "Alliance").margin == -4)
assert(pricing.vendorProfit({ quantity = 4, buyoutAmount = 98 }, 26) == 6)
assert(pricing.rank({ margin = 1 }, { margin = -1 }))
assert(pricing.vendorProfit({ quantity = 2, buyoutAmount = 98 }, 51) == 4)
for _, cost in ipairs({ 0, 102, 103 }) do
    assert(not pricing.vendorProfit({ quantity = 2, buyoutAmount = cost }, 51))
end
assert(not pricing.vendorProfit({ quantity = 2 }, 51))
