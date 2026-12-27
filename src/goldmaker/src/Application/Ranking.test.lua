local addon = {}
assert(loadfile("src/goldmaker/src/Application/Ranking.lua"))("goldmaker", addon)

describe("incremental ranking", function()
    local ranked, original
    beforeEach(function()
        ranked = addon.newRanking(function(a, b)
            return a.price < b.price
        end)
        original = { key = "a", price = 20 }
        ranked:put("a", original)
        ranked:put("b", { key = "b", price = 10 })
        ranked:rows()
    end)

    it("keeps unchanged rows in order while inserting and retiring offers", function()
        ranked:put("d", { key = "d", price = 30 })
        ranked:put("c", { key = "c", price = 5 })
        ranked:put("b", nil)
        local rows = ranked:rows()
        expect(#rows).toBe(3)
        expect(rows[1].key).toBe("c")
        expect(rows[2]).toBe(original)
        expect(rows[3].key).toBe("d")
        expect(ranked:rows()).toBe(rows)
    end)

    it("moves a repriced offer once even if it changes twice between paints", function()
        original.price = 5
        ranked:put("a", original)
        ranked:put("a", original)
        expect(#ranked:rows()).toBe(2)
        expect(ranked:rows()[1]).toBe(original)
    end)
end)
