local addon = {}
assert(loadfile("src/goldmaker/src/Valuation/Posting.lua"))("goldmaker", addon)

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
