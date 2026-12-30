local catalog = {}
assert(loadfile("src/goldmaker/src/Integrations/GearCatalog.lua"))("goldmaker", catalog)

describe("the Forever guide snapshot", function()
    it("keeps one complete record per auctionable item and bonus", function()
        local seen, levels = {}, {}
        catalog.loadGearCatalog(function(key, level, equip, slot, stat)
            expect(seen[key]).toBeNil()
            seen[key] = true
            expect(key:match("^%d+:%d+$")).toBe(key)
            expect(equip > 0 and equip <= level).toBeTruthy()
            expect(slot).toBeTruthy()
            expect(stat).toBeTruthy()
            levels[level] = (levels[level] or 0) + 1
        end)
        for level, count in pairs({ [20] = 123, [30] = 143, [40] = 136, [50] = 127, [60] = 105 }) do
            expect(levels[level]).toBe(count)
        end
    end)

    it("retains alternative builds and separate Tier 1 choices", function()
        local total, picked, raid, buyers = 0, 0, 0, 0
        catalog.loadGearCatalog(function(_, level, _, _, _, profile)
            total = total + 1
            if profile.pick or profile.raidPick then
                picked = picked + 1
            end
            if profile.raidPick or profile.raidAlternate then
                expect(level).toBe(60)
                raid = raid + 1
            end
            for _, builds in pairs(profile) do
                local _, separators = builds:gsub(" / ", "")
                buyers = buyers + 1 + separators
            end
        end)
        expect(total).toBe(634)
        expect(picked).toBe(251)
        expect(raid).toBe(71)
        expect(buyers).toBe(997)
    end)
end)
