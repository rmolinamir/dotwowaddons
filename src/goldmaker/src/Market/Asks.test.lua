local addon = {}
assert(loadfile("src/goldmaker/src/Market/Asks.lua"))("goldmaker", addon)

describe("comparing two auction houses", function()
    local markets
    beforeEach(function()
        markets = {
            Horde = { house = "Horde", at = 100, asks = { ["42"] = 25 } },
            Neutral = { house = "Neutral", at = 1000, asks = { ["42"] = 70 } },
        }
    end)

    it("shows separate prices and scan ages", function()
        local pair = addon.compareAsks(markets, "Horde", "42", 1120)
        expect(pair.home.ask).toBe(25)
        expect(pair.home.minutes).toBe(17)
        expect(pair.neutral.ask).toBe(70)
        expect(pair.neutral.minutes).toBe(2)
    end)

    it("requires the exact variant in both scans", function()
        markets.Neutral.asks["42:123"] = 80
        expect(addon.compareAsks(markets, "Horde", "42:123", 1120)).toBeNil()
    end)

    it("rejects a pair when the older scan expires", function()
        expect(addon.compareAsks(markets, "Horde", "42", 3700)).toBeNil()
    end)

    it("rejects a timestamp in the future", function()
        expect(addon.compareAsks(markets, "Horde", "42", 999)).toBeNil()
    end)

    it("does not borrow a scan from another faction", function()
        expect(addon.compareAsks(markets, "Alliance", "42", 1120)).toBeNil()
    end)

    it("cannot compare the neutral house with itself", function()
        expect(addon.compareAsks(markets, "Neutral", "42", 1120)).toBeNil()
    end)
end)
