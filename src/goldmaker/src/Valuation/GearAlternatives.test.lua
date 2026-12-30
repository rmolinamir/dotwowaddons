local addon = {}
for _, file in ipairs({ "GearAlternatives", "GearDemand", "Comparisons" }) do
    assert(loadfile("src/goldmaker/src/Valuation/" .. file .. ".lua"))("goldmaker", addon)
end

describe("competing gear for one buyer", function()
    local item, other, index
    beforeEach(function()
        item = { key = "1:10", cost = 10000, target = 30000, margin = 18500, value = 30000 }
        other = { key = "1:11", cost = 20000, link = "other roll" }
        index = addon.newComparisons()
    end)

    local function compare()
        index:add(other.key, other.key:match("^(%d+):"), other.link, other.cost)
        index:apply(other, "Horde")
        return addon.gearRecommendation(item, { cash = 50000, comparisons = index })
    end

    local function fit(spec, points)
        return { level = 37, slot = "Chest", fit = spec, scores = { [spec] = points } }
    end

    it(
        "warns about an equally strong choice below the relist price without repricing the original",
        function()
            item.fit, other.fit = fit("Frost Mage", 10), fit("Frost Mage", 10)
            local result = compare()
            expect(result.decision).toBe("watch")
            expect(result.alternative.spec).toBe("Frost Mage")
            expect(result.alternative.price).toBe(20000)
            expect(item.target).toBe(30000)
            expect(result.ceiling).toBe(17812)
        end
    )

    it("ignores a different base even with the same build and stronger score", function()
        item.fit, other.fit = fit("Frost Mage", 10), fit("Frost Mage", 20)
        other.key = "2:11"
        expect(compare().alternative).toBeNil()
    end)

    it("compares only the same buyer at the same level and slot", function()
        item.fit, other.fit = fit("Frost Mage", 10), fit("Fire Mage", 20)
        expect(compare().alternative).toBeNil()
        other.fit = fit("Frost Mage", 20)
        other.fit.level = 39
        expect(compare().alternative).toBeNil()
        other.fit.level, other.fit.slot = 37, "Back"
        expect(compare().alternative).toBeNil()
    end)

    it("ignores a calculated fit for an unrelated guide buyer", function()
        item.gear = { level = 40, pick = "Fire Mage" }
        item.fit, other.fit = fit("Frost Mage", 10), fit("Frost Mage", 11)
        expect(compare().alternative).toBeNil()
    end)

    it("recognizes class and tank labels while comparing only the same modeled spec", function()
        for spec, label in pairs({
            ["Affliction Warlock"] = "Warlock",
            ["Beast Mastery Hunter"] = "Hunter",
            ["Protection Warrior"] = "Warrior Tank",
            ["Protection Paladin"] = "Paladin Tank",
            ["Bear Druid"] = "Druid Tank",
        }) do
            item.gear = { level = 40, alternate = label }
            item.fit, other.fit = fit(spec, 10), fit(spec, 11)
            expect(compare().alternative.spec).toBe(spec)
        end
        item.gear = { level = 40, alternate = "Warlock" }
        item.fit, other.fit = fit("Affliction Warlock", 10), fit("Destruction Warlock", 11)
        expect(compare().alternative).toBeNil()
    end)

    it("uses a cheaper pick for the same tier even without a weight provider", function()
        item.gear = { level = 60, raidAlternate = "Warlock / Shadow Priest" }
        other.gear = { level = 60, pick = "Warlock", raidPick = "Fire Mage" }
        expect(compare().alternative).toBeNil()
        other.gear.raidPick = "Shadow Priest"
        expect(compare().alternative.spec).toBe("Shadow Priest")
        expect(compare().reason).toBe("pick")
    end)
end)
