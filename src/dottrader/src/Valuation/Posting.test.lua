local addon = {}
assert(loadfile("src/dottrader/src/Valuation/Posting.lua"))("dottrader", addon)

describe("the return on one listing", function()
    it(
        "subtracts the cut once, paid cost and past losses, excluding the current refundable deposit",
        function()
            local lot = { paid = 10000, charges = 2800, deposit = 1200 }
            local gain, minimum = addon.postReturn(lot, 12000, "Horde")
            expect(gain).toBe(-1400)
            expect(minimum).toBe(13475)
            expect(addon.postReturn(lot, minimum - 1, "Horde")).toBe(0)
            expect(addon.postReturn(lot, minimum, "Horde")).toBe(1)
        end
    )

    it("rounds proceeds on the complete stack and keeps a whole-copper unit floor", function()
        local lot = { quantity = 175, paid = 3213 }
        local gain, minimum = addon.postReturn(lot, 20, "Alliance")
        expect(gain).toBe(112)
        expect(minimum).toBe(20)
    end)

    it("withholds gain for an unknown paid amount, external fee, or neutral cut", function()
        expect(addon.postReturn({}, 200, "Horde")).toBeNil()
        expect(addon.postReturn({ paid = 100, unknownFee = true }, 200, "Horde")).toBeNil()
        expect(addon.postReturn({ paid = 100 }, 200, "Neutral")).toBeNil()
    end)

    it("shows a minimum price even with no supported resale estimate", function()
        local gain, minimum = addon.postReturn({ paid = 10000 }, nil, "Horde")
        expect(gain).toBeNil()
        expect(minimum).toBe(10528)
    end)
end)

describe("keeping only supported resale plans", function()
    local quote
    beforeEach(function()
        quote = {
            item = { resale = "suffix", scenario = { kind = "Next ask" } },
            target = 120000,
            complete = false,
        }
    end)

    it("does not use a scanned second copy as a plan after an incomplete search", function()
        expect(addon.resalePlan(quote, 10)).toBeNil()
        quote.competitor = 120000
        expect(addon.resalePlan(quote, 10)).toBeNil()
    end)

    it("requires a matching checked second copy for a Dip Watch cap", function()
        quote.item = { resale = "dip", value = 150000 }
        quote.complete, quote.competitor = true, 110000
        expect(addon.resalePlan(quote, 10)).toBeNil()
        quote.competitor = 120000
        expect(addon.resalePlan(quote, 10).basis).toBe("Next ask")
    end)

    it("keeps an independent sale estimate when the item search is incomplete", function()
        quote.item.scenario = nil
        expect(addon.resalePlan(quote, 10).basis).toBe("Median sale")
    end)
end)
