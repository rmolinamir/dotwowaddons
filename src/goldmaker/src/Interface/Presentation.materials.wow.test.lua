local cloth

beforeEach(function()
    addon.house = "Horde"
    addon.opportunities = addon.newOpportunities({
        reference = function()
            return { price = 45 }
        end,
    })
    local row = {
        commodity = 2589,
        itemLink = "|Hitem:2589|h[Linen Cloth]|h",
        quantity = 1,
        buyoutAmount = 25,
        vendor = 40,
    }
    local levels = { { units = 20, price = 25 }, { units = 20, price = 31 } }
    local offers = addon.commodityOffers(addon.market(), row, levels, {})
    cloth = offers.materials
    addon.scan.show = true
    addon.scan.data = { count = 2, materials = { cloth }, dip = { offers.dip }, vendor = { offers.vendor } }
end)

describe("estimating the selected resale quantity", function()
    it("shows the same loss in Dip Watch and Materials, separate from the TSM spread", function()
        local dip = addon.results("dip").items[1]
        expect(dip.margin).toBe(17)
        expect(dip.levels).toBe(cloth.levels)
        expect(addon.materialResale(dip, 4, addon.house).gain).toBe(-5)
        expect(addon.results("vendor").items[1].levels).toBeNil()
    end)

    it("quotes the remaining ask in chat without requesting a purchase", function()
        local text = run("resale 2589 4", "Linen Cloth")
        expect(text).toContain("Spend 0g 1s 0c")
        expect(text).toContain("16 left at 0g 0s 25c")
        expect(text).toContain("-0g 0s 5c")
        expect(text).toContain("Min for profit 0g 0s 27c")
        expect(text).toContain("16 units below")
        expect(addon.trading.review).toBeNil()
        expect(addon.trading.pending).toBeNil()
    end)

    it("moves to the second price only when the whole first level is consumed", function()
        local text = run("resale 2589 20", "20 left at 0g 0s 31c")
        expect(text).toContain("+0g 0s 89c")
        expect(text).toContain("0 units below")
        expect(cloth.available).toBe(20)
    end)

    it("labels limited supply and unknown fees instead of guessing a gain", function()
        addon.scan.data.missing = 1
        run("resale 2589 1", "at least 19 units below")
        addon.house = "Neutral"
        run("resale 2589 1", "Cut unknown")
        cloth.levels[2] = nil
        run("resale 2589 20", "No other ask seen")
    end)

    it("rejects an absent material, invalid amount or a purchase past the cheapest stock", function()
        run("resale 2589", "/goldmaker resale")
        run("resale 2589 0", "/goldmaker resale")
        run("resale 2589 21", "Choose 1 to 20")
        run("resale 999 4", "No matching material")
    end)
end)
