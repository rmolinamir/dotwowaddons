local rules = {}
local addon = { watchlists = rules }
assert(loadfile("src/dottrader/src/Market/WatchIndex.lua"))("dottrader", addon)
local calls, index, first, second, a, b
beforeEach(function()
    calls = {}
    function rules.matches(rule, item, winners)
        calls[rule] = (calls[rule] or 0) + 1
        return item.roi >= rule.roi or winners[item.key]
    end
    index = addon.newWatchIndex()
    first, second = { name = "First", roi = 10 }, { name = "Second", roi = 50 }
    a, b = { key = "a", roi = 60 }, { key = "b", roi = 20 }
end)

describe("incremental watch results", function()
    it("evaluates only the new rule when an existing rule is edited", function()
        index:update({ first, second }, { a, b }, {})
        local replacement = { name = "Edited", roi = 70 }
        index:update({ replacement, second }, { a, b }, {})
        expect(calls[second]).toBe(2)
        expect(calls[replacement]).toBe(2)
        expect(index.matches.a).toBe("Second")
        expect(index.count).toBe(1)
    end)

    it("keeps counts by rule when overlapping rules move or disappear", function()
        index:update({ first, second }, { a, b }, {})
        first.paused = true
        index:update({ first, second }, { b, a }, {})
        expect(index.count).toBe(1)
        expect(index.matches.a).toBe("Second")
        index:update({ second }, { a }, {})
        expect(index.counts[1]).toBe(1)
        expect(index.counts[2]).toBeNil()
        expect(calls[second]).toBe(2)
    end)

    it("evaluates new, repriced and replacement offers without replaying unchanged rolls", function()
        index:update({ first }, { a }, {})
        index:update({ first }, { b, a }, {})
        expect(calls[first]).toBe(2)
        b.roi = 5
        index:update({ first }, { a, b }, {})
        expect(calls[first]).toBe(3)
        expect(index.count).toBe(1)
        index:update({ first }, { { key = "a", roi = 0 }, b }, { b = true })
        expect(index.matches.a).toBeNil()
        expect(index.matches.b).toBe("First")
        expect(index.counts[1]).toBe(1)
    end)

    it("retires a purchased or missing roll even if a different item takes its place", function()
        index:update({ first }, { a }, {})
        index:update({ first }, { b }, {})
        expect(index.matches.a).toBeNil()
        expect(index.counts[1]).toBe(1)
        b.purchased = true
        index:update({ first }, { b }, {})
        expect(index.count).toBe(0)
        expect(index.counts[1]).toBe(0)
    end)
end)
