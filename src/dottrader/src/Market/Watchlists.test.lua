local addon = {}
assert(loadfile("src/dottrader/src/Market/Watchlists.lua"))("dottrader", addon)
local rules = addon.watchlists
local item, rule

beforeEach(function()
    item = {
        key = "123:456",
        link = "|Hitem:123|h[Wand of Frozen Wrath]|h",
        cost = 500,
        gear = { level = 34, slot = "Wand", pick = "Frost Mage", alternate = "Shadow Priest" },
    }
    rule = { name = "Wands", kind = "Any gear", query = "", cap = 0, sales = 0, roi = 0, rate = 0 }
end)

describe("smart watches", function()
    it("finds unpriced items by a literal case-insensitive alternative", function()
        rule.kind, rule.query = "Name / suffix", "Shadow Wrath, FROZEN Wrath "
        expect(rules.matches(rule, item, {})).toBeTruthy()
        rule.query = ".*"
        expect(rules.matches(rule, item, {})).toBeFalsy()
    end)

    it("requires a real price estimate and exact sales for positive limits", function()
        rule.cap, rule.sales, rule.roi = 500, 2, 50
        expect(rules.matches(rule, item, {})).toBeFalsy()
        item.roi, item.sales = 50, 2
        expect(rules.matches(rule, item, {})).toBeTruthy()
        item.cost = 501
        expect(rules.matches(rule, item, {})).toBeFalsy()
    end)

    it("prioritizes resolved personal posts over a regional base-item rate", function()
        rule.rate = 30
        expect(rules.matches(rule, item, {})).toBeFalsy()
        item.reference = { rate = 3000 }
        expect(rules.matches(rule, item, {})).toBeTruthy()
        item.posts = { sold = 1, total = 5 }
        expect(rules.matches(rule, item, {})).toBeFalsy()
    end)

    it("distinguishes a named BiS pick from a build that can use the item", function()
        rule.kind, rule.query = "BiS picks", "Frost Mage"
        expect(rules.matches(rule, item, {})).toBeTruthy()
        rule.query = "Shadow Priest"
        expect(rules.matches(rule, item, {})).toBeFalsy()
        rule.kind = "Gear guide"
        expect(rules.matches(rule, item, {})).toBeTruthy()
        item.gear = nil
        expect(rules.matches(rule, item, {})).toBeFalsy()
    end)

    it("restricts past wins to exact rolls", function()
        rule.kind = "Past wins"
        expect(rules.matches(rule, item, { ["123:345"] = true })).toBeFalsy()
        expect(rules.matches(rule, item, { [item.key] = true })).toBeTruthy()
    end)

    it("rejects a nameless watch, invalid rate and empty name search", function()
        local book = {}
        rule.name = " "
        expect(rules.save(book, rule)).toBeFalsy()
        rule.name, rule.rate = "Mine", 101
        expect(rules.save(book, rule)).toBeFalsy()
        rule.rate, rule.kind, rule.query = 0, "Name / suffix", " , "
        expect(rules.save(book, rule)).toBeFalsy()
        expect(book.watches).toBeNil()
    end)
end)
