local pricing = {}
assert(loadfile("src/dottrader/src/Valuation/Vendor.lua"))("dottrader", pricing)

describe("vendor profit", function()
    it("multiplies only the unit vendor price by stack size", function()
        expect(pricing.vendorProfit({ quantity = 4, buyoutAmount = 98 }, 26)).toBe(6)
        expect(pricing.vendorProfit({ quantity = 2, buyoutAmount = 98 }, 51)).toBe(4)
    end)

    it("omits unavailable and unprofitable buyouts", function()
        for _, cost in ipairs({ 0, 102, 103 }) do
            expect(pricing.vendorProfit({ quantity = 2, buyoutAmount = cost }, 51)).toBeFalsy()
        end
        expect(pricing.vendorProfit({ quantity = 2 }, 51)).toBeFalsy()
    end)
end)

describe("affordable vendor returns", function()
    local stone = { commodity = 2835, cost = 5, available = 6, value = 7, margin = 2 }

    it("rounds down to whole units within the balance", function()
        local batch = pricing.vendorBatch(stone, 24)
        expect(batch.units).toBe(4)
        expect(batch.spend).toBe(20)
        expect(batch.payout).toBe(28)
        expect(batch.gain).toBe(8)
    end)

    it("stops at the cheapest supply and the six-digit entry limit", function()
        expect(pricing.vendorBatch(stone, 500).units).toBe(6)
        local many = { commodity = 2835, cost = 1, available = 1000000, margin = 2 }
        expect(pricing.vendorBatch(many, 1000000).units).toBe(999999)
    end)

    it("uses a single buyout and payout for an indivisible listing", function()
        local stack = { cost = 98, quantity = 4, value = 104, margin = 6 }
        local batch = pricing.vendorBatch(stack, 98)
        expect(batch.units).toBe(4)
        expect(batch.spend).toBe(98)
        expect(batch.payout).toBe(104)
        expect(batch.gain).toBe(6)
        expect(pricing.vendorBatch(stack, 97).units).toBe(0)
    end)

    it("distinguishes an empty purse from an unknown balance", function()
        local empty = pricing.vendorBatch(stone, 0)
        expect(empty.units).toBe(0)
        expect(empty.spend).toBe(0)
        expect(empty.payout).toBe(0)
        expect(empty.gain).toBe(0)
        expect(pricing.vendorBatch(stone, nil)).toBeNil()
    end)
end)
