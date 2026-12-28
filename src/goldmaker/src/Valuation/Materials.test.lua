local addon = {}
assert(loadfile("src/goldmaker/src/Valuation/Materials.lua"))("goldmaker", addon)

describe("commodity depth", function()
    it("merges stacks at equal prices and retains the cheapest three levels in any order", function()
        local levels = {}
        for _, price in ipairs({ 31, 21, 44, 20, 21, 60, 31, 20 }) do
            addon.addLevel(levels, price, 5)
        end
        expect(#levels).toBe(3)
        expect(levels[1].price).toBe(20)
        expect(levels[2].price).toBe(21)
        expect(levels[3].price).toBe(31)
        for _, level in ipairs(levels) do
            expect(level.units).toBe(10)
        end
    end)

    it("limits one day of local sales to affordable units at the lowest price", function()
        local item = { cost = 25, available = 20, regional = 5000 }
        expect(addon.dayQuantity(item, 100)).toBeNil()
        item.soldUnits = 39
        expect(addon.dayQuantity(item, 400)).toBe(5)
        expect(addon.dayQuantity(item, 99)).toBe(3)
        expect(addon.dayQuantity(item, 0)).toBe(0)
        expect(addon.dayQuantity(item, nil)).toBeNil()
        item.available = 2
        expect(addon.dayQuantity(item, 500)).toBe(2)
    end)
end)

describe("the 33% shortcut", function()
    it("rounds up only the cheapest observed price level", function()
        expect(addon.shareQuantity({ cost = 1, available = 1776 }, 10000)).toBe(587)
        expect(addon.shareQuantity({ cost = 25, available = 20 }, 10000)).toBe(7)
        expect(addon.shareQuantity({ cost = 25, available = 1 }, 10000)).toBe(1)
    end)

    it("stops at the wallet, known stock and field limit", function()
        local item = { cost = 25, available = 20 }
        expect(addon.shareQuantity(item, 99)).toBe(3)
        expect(addon.shareQuantity(item, 24)).toBe(0)
        expect(addon.shareQuantity(item, nil)).toBeNil()
        expect(addon.shareQuantity({ cost = 1, available = 5000000 }, 6000000)).toBe(999999)
    end)
end)
