local addon = {}
assert(loadfile("src/goldmaker/src/Valuation/Posting.lua"))("goldmaker", addon)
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

describe("competing with other sellers from bags", function()
    local levels
    beforeEach(function()
        levels = { { price = 25, units = 12 }, { price = 31, units = 20 } }
    end)

    it("keeps the entire current low and excludes a price equal to the profitable minimum", function()
        local stock = addon.materialStock(levels, 31, false)
        expect(stock.price).toBe(25)
        expect(stock.units).toBe(12)
        expect(stock.below).toBe(12)
        expect(stock.lowerBound).toBe(false)
        expect(stock.provisional).toBe(false)
    end)

    it("shows the observed supply without estimating profit when the minimum is unknown", function()
        local stock = addon.materialStock(levels, nil, true)
        expect(stock.price).toBe(25)
        expect(stock.units).toBe(12)
        expect(stock.below).toBeNil()
        expect(stock.lowerBound).toBe(false)
        expect(stock.provisional).toBe(true)
    end)

    it("counts all observed prices and flags a possible fourth level below the minimum", function()
        levels[3] = { price = 32, units = 3 }
        local stock = addon.materialStock(levels, 34, false)
        expect(stock.below).toBe(35)
        expect(stock.lowerBound).toBe(true)
        expect(stock.provisional).toBe(false)
        expect(addon.materialStock(levels, 33, false).lowerBound).toBe(false)
    end)

    it("rejects missing, unordered and incomplete price levels", function()
        expect(addon.materialStock({}, 27)).toBeNil()
        levels[2].price = 25
        expect(addon.materialStock(levels, 27)).toBeNil()
        levels[2] = { price = 31 }
        expect(addon.materialStock(levels, 27)).toBeNil()
    end)
end)

describe("reselling a material against the remaining supply", function()
    local cloth
    beforeEach(function()
        cloth = {
            commodity = 2589,
            cost = 25,
            available = 20,
            levels = { { price = 25, units = 20 }, { price = 31, units = 8 } },
        }
    end)

    it("matches the remaining low even when the regional estimate is higher", function()
        cloth.net = 50
        local resale = addon.materialResale(cloth, 4, "Horde")
        expect(resale.ask).toBe(25)
        expect(resale.remaining).toBe(16)
        expect(resale.gain).toBe(-5)
        expect(resale.minimum).toBe(27)
        expect(resale.below).toBe(16)
        expect(resale.lowerBound).toBe(false)
        expect(cloth.levels[1].units).toBe(20)
    end)

    it("matches the next ask after buying the low and rounds the cut on the whole order", function()
        local resale = addon.materialResale(cloth, 20, "Alliance")
        expect(resale.ask).toBe(31)
        expect(resale.remaining).toBe(8)
        expect(resale.gain).toBe(89)
        expect(resale.minimum).toBe(27)
        expect(resale.below).toBe(0)
    end)

    it("counts all remaining units strictly below the first profitable price", function()
        cloth.levels[2] = { price = 26, units = 4 }
        cloth.levels[3] = { price = 27, units = 10 }
        local resale = addon.materialResale(cloth, 4, "Horde")
        expect(resale.remaining).toBe(16)
        expect(resale.below).toBe(20)
        expect(resale.lowerBound).toBe(false)
    end)

    it("marks a lower bound only if another distinct price could fit below the minimum", function()
        local ore = {
            commodity = 2770,
            cost = 100,
            available = 2,
            levels = { { price = 100, units = 2 }, { price = 101, units = 5 }, { price = 102, units = 3 } },
        }
        local resale = addon.materialResale(ore, 2, "Horde")
        expect(resale.minimum).toBe(106)
        expect(resale.below).toBe(8)
        expect(resale.lowerBound).toBe(true)
        ore.levels[3].price = 105
        expect(addon.materialResale(ore, 2, "Horde").lowerBound).toBe(false)
    end)

    it("marks even a short ladder as provisional during a live scan", function()
        local resale = addon.materialResale(cloth, 4, "Horde", true)
        expect(resale.below).toBe(16)
        expect(resale.lowerBound).toBe(true)
    end)

    it("keeps the known minimum without inventing a resale when no ask remains", function()
        cloth.levels[2] = nil
        local resale = addon.materialResale(cloth, 20, "Horde")
        expect(resale.ask).toBeNil()
        expect(resale.remaining).toBeNil()
        expect(resale.gain).toBeNil()
        expect(resale.minimum).toBe(27)
        expect(resale.below).toBe(0)
    end)

    it("shows observed neutral competition without guessing its cut", function()
        local resale = addon.materialResale(cloth, 4, "Neutral")
        expect(resale.ask).toBe(25)
        expect(resale.remaining).toBe(16)
        expect(resale.gain).toBeNil()
        expect(resale.minimum).toBeNil()
        expect(resale.below).toBeNil()
        expect(resale.lowerBound).toBeNil()
    end)

    it("rejects invalid quantities and purchases that span two price levels", function()
        for _, quantity in ipairs({ 0, -1, 1.5, "1", 21 }) do
            expect(addon.materialResale(cloth, quantity, "Horde")).toBeNil()
        end
        expect(addon.materialResale(cloth, nil, "Horde")).toBeNil()
    end)

    it("does not price gear, vendor offers or a stale material row", function()
        local vendor = { commodity = 2589, cost = 25, available = 20, margin = 2 }
        expect(addon.materialResale(vendor, 1, "Horde")).toBeNil()
        expect(addon.materialResale({ levels = cloth.levels }, 1, "Horde")).toBeNil()
        cloth.levels[1].units = 4
        expect(addon.materialResale(cloth, 1, "Horde", true)).toBeNil()
    end)
end)
