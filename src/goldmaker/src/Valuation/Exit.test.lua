local addon = {}
assert(loadfile("src/goldmaker/src/Valuation/Exit.lua"))("goldmaker", addon)

it("charges the cut on sale and loses the deposit only on expiry", function()
    local sample = { total = 5, sold = 3, deposit = 20 }
    local estimate = addon.exitEstimate(1000, 100, sample)
    expect(estimate.breakEven).toBe(602)
    expect(addon.exitEstimate(1000, nil, sample)).toBeNil()
    sample.total = 4
    expect(addon.exitEstimate(1000, 100, sample)).toBeNil()
end)
