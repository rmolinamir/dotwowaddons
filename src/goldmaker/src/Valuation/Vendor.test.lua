local pricing = {}
assert(loadfile("src/goldmaker/src/Valuation/Vendor.lua"))("goldmaker", pricing)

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
