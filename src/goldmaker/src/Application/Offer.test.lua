local addon = {}
for _, file in ipairs({ "Valuation/Exit", "Valuation/Suffix", "Application/Pricing", "Application/Offer" }) do
    assert(loadfile("src/goldmaker/src/" .. file .. ".lua"))("goldmaker", addon)
end
local key, wolf = "123:12721", "item:123"
it("uses adjusted returns for ranking and ROI while preserving the gross median", function()
    local prices = addon.newPricing({
        reference = function()
            return {}
        end,
        vendor = function()
            return 100
        end,
        samples = function()
            return { 1000, 1000, 1000 }, {}
        end,
        lows = function()
            return {}
        end,
        outcomes = function()
            return { total = 5, sold = 3, deposit = 20 }
        end,
    })
    local offer = addon.present(prices.estimate({ house = "Horde" }, key, "123", wolf, 700))
    expect(offer.margin).toBe(-98)
    expect(offer.roi).toBe(-14)
    expect(offer.value).toBe(1000)
    expect(addon.rank(offer, { margin = 1 })).toBeFalsy()
    expect(prices.estimate({ house = "Neutral" }, key, "123", wolf, 700).exit).toBeNil()
end)
