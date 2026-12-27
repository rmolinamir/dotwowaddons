local pricing = {}
assert(loadfile("src/goldmaker/src/Valuation/Suffix.lua"))("goldmaker", pricing)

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

describe("group evidence", function()
    it("counts all grouped sales but uses only positive base prices for a premium", function()
        local db = {
            items = {
                cap = {
                    sales = {
                        { price = 200, group = "1/Healing", base = 100 },
                        { price = 300, group = "1/Healing", base = 100 },
                        { price = 999, group = "1/Healing" },
                        { price = 999, group = "1/Healing", base = 0 },
                        { price = 100 },
                    },
                },
                robe = { sales = { { price = 100, group = "1/Healing", base = 100 } } },
            },
        }
        local premiums, counts = pricing.premiums(db)
        expect(counts["1/Healing"]).toBe(5)
        expect(premiums["1/Healing"].samples).toBe(3)
        expect(premiums["1/Healing"].ratio).toBe(20000)
    end)
end)

describe("confidence of a flip", function()
    it("shows recorded sale estimates ahead of larger asking-price spreads", function()
        local sold = { value = 100, margin = 30, sales = 3 }
        local other = { scenario = { kind = "Peer asks", margin = 3000 } }
        local single = { scenario = { kind = "Next ask", margin = 10000 } }
        expect(pricing.rank(sold, other)).toBeTruthy()
        expect(pricing.rank(other, single)).toBeTruthy()
        expect(pricing.rank(single, sold)).toBeFalsy()
    end)
end)
