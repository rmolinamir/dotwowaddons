-- These tests load only the pricing rules. No WoW globals or fake auction house.
local pricing = {}
for _, file in ipairs({ "Vendor", "Suffix" }) do
    assert(loadfile("src/goldmaker/src/Valuation/" .. file .. ".lua"))("goldmaker", pricing)
end

describe("resale", function()
    local sold
    beforeEach(function()
        sold = { 130000, 110000, 120000 }
    end)
    it("uses separate medians for paid and asking prices without mutating input", function()
        local estimate = pricing.evaluate(sold, { 110000, 100000, 90000 }, 70000, "Horde")
        expect(estimate.margin).toBe(44000)
        expect(estimate.value).toBe(120000)
        expect(estimate.floor).toBe(100000)
        expect(estimate.discount).toBe(0.3)
        expect(sold[1]).toBe(130000)
    end)

    it("withholds neutral margins and unobserved values", function()
        expect(pricing.evaluate(sold, {}, 70000, "Neutral").margin).toBeNil()
        expect(pricing.evaluate({}, sold, 70000, "Horde").value).toBeNil()
    end)

    it("rounds even samples and keeps a negative margin", function()
        expect(pricing.evaluate({ 100, 101, 102, 200 }, {}, 99, "Alliance").margin).toBe(-4)
    end)

    it("ranks positive returns before losses", function()
        expect(pricing.rank({ margin = 1 }, { margin = -1 })).toBeTruthy()
    end)
end)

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
