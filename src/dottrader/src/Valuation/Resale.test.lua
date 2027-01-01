local addon = {}
assert(loadfile("src/dottrader/src/Valuation/Resale.lua"))("dottrader", addon)

describe("merchant bundle resale", function()
    it("rounds the proceeds once for the whole bundle", function()
        local quote = addon.resaleEstimate({ units = 5, cost = 50 }, 13)
        expect(quote.margin).toBe(11)
    end)

    it("shows the loss when the auction cut erases the spread", function()
        expect(addon.resaleEstimate({ units = 1, cost = 99 }, 100).margin).toBe(-4)
    end)

    it("leaves a missing ask unknown", function()
        expect(addon.resaleEstimate({ units = 5, cost = 50 }, nil)).toBeNil()
    end)
end)
