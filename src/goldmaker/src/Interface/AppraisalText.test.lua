local addon = {}
for _, module in ipairs({
    "Valuation/GearDemand",
    "Interface/Presentation",
    "Interface/GearAdvice",
    "Interface/AppraisalText",
}) do
    assert(loadfile("src/goldmaker/src/" .. module .. ".lua"))("goldmaker", addon)
end

describe("explaining the offer without inventing demand", function()
    local context, cloak
    beforeEach(function()
        context = { cash = 40000, factionMarket = true, filters = { minROI = 60 } }
        cloak = {
            cost = 10000,
            gear = { pick = "Frost Mage", level = 20, stat = "+7 Frost" },
            sales = 0,
        }
    end)

    it("explains the needed first sale without presenting it as a resale estimate", function()
        local text = addon.appraisalText(cloak, context, tostring)
        expect(text.buyer).toContain("Frost Mage")
        expect(text.basis).toBe("No target")
        expect(text.returnText).toBe("Return unknown")
        expect(text.downside).toContain("Needs a sale of 16843")
        expect(text.history).toBe("0 exact sales in 30 days")
    end)

    it("keeps a competing ask distinct from past sales", function()
        cloak.scenario = { kind = "Next ask", samples = 1 }
        cloak.target, cloak.margin, cloak.roi = 30000, 18500, 185
        local text = addon.appraisalText(cloak, context, tostring)
        expect(text.basis).toContain("Next ask")
        expect(text.downside).toContain("Only one other copy")
        expect(text.history).toContain("0 exact sales")
        expect(text.returnText).toBe("185% after 5% cut")
    end)

    it("warns about a deposit shortfall even on a strong sale record", function()
        context.cash = 10001
        cloak.value, cloak.sales, cloak.lastDeposit = 30000, 3, 500
        cloak.target, cloak.margin, cloak.roi = 30000, 18500, 185
        cloak.posts = { total = 5, sold = 5 }
        cloak.exit = cloak.posts
        local text = addon.appraisalText(cloak, context, tostring)
        expect(text.verdict).toContain("Pass")
        expect(text.downside).toContain("deposit")
        expect(text.basis).toBe("Median of 3 exact sales")
        expect(text.history).toContain("5/5 of your 24h posts sold")
        expect(text.returnText).toBe("185% with expiry risk")
    end)
end)
