local addon = {}
assert(loadfile("src/dottrader/src/Valuation/GearFit.lua"))("dottrader", addon)

describe("calculated gear buyers", function()
    local item, ports, fit
    beforeEach(function()
        item = { level = 37, slot = "Chest", armor = 1, stat = "+22 Frost", stats = { frosplpwr = 22 } }
        ports = {
            item = function()
                return item
            end,
            specs = function(class)
                if class == "MAGE" then
                    return { "frost", "frostpvp", "frostfire", "unknown" }
                end
            end,
            weights = function()
                return { frosplpwr = 2 }
            end,
        }
        fit = addon.newGearFit(ports)
    end)

    it("uses the equip level and keeps model scores separate from guide picks", function()
        function ports.weights(class, spec, level, setup)
            expect(class).toBe("MAGE")
            expect(spec).toBe("frost")
            expect(level).toBe(37)
            expect(setup).toBe("twohand")
            return { frosplpwr = 2 }
        end
        local result = fit("robe")
        expect(result.level).toBe(37)
        expect(result.slot).toBe("Chest")
        expect(result.stat).toBe("+22 Frost")
        expect(result.fit).toBe("Frost Mage")
        expect(result.scores["Frost Mage"]).toBe(44)
        expect(result.pick).toBeNil()
        expect(result.alternate).toBeNil()
    end)

    it("keeps level 60 and personal PvP weights out of the leveling guide", function()
        item.level = 59
        expect(fit("cloak").fit).toBe("Frost Mage")
        item.level = 60
        expect(fit("cloak").fit).toBe("Frost Mage / Frostfire Mage")
    end)

    it("uses the named build's weights from its starting level", function()
        function ports.specs(class)
            if class == "PALADIN" then
                return { "shockadin" }
            end
        end
        function ports.weights(_, spec, _, setup)
            expect(spec).toBe("shockadin")
            expect(setup).toBe("twohand")
            return { int = 1 }
        end
        item.level, item.stats = 29, { int = 6 }
        expect(fit("cloak")).toBeNil()
        item.level = 30
        expect(fit("cloak").fit).toBe("Shockadin Paladin")
    end)

    it("keeps every relevant build without ranking different specs by their point scales", function()
        item.stats = { int = 10, sta = 8 }
        function ports.specs(class)
            return ({ PRIEST = { "shadow" }, MAGE = { "frost" }, WARRIOR = { "arms" } })[class]
        end
        function ports.weights(class)
            return {
                int = ({ PRIEST = 7, MAGE = 1 })[class],
                sta = 0.5,
            }
        end
        local result = fit("robe")
        expect(result.fit).toBe("Frost Mage / Shadow Priest")
        expect(result.scores["Frost Mage"]).toBe(14)
        expect(result.scores["Shadow Priest"]).toBe(74)
        expect(result.scores["Arms Warrior"]).toBeNil()
    end)

    it("limits armor by class proficiency at the level the piece can be worn", function()
        item.stats = { int = 12 }
        function ports.specs(class)
            return ({ SHAMAN = { "elemental" }, PALADIN = { "holy" }, MAGE = { "frost" } })[class]
        end
        function ports.weights()
            return { int = 1 }
        end
        item.armor, item.level = 3, 39
        expect(fit("mail").fit).toBe("Holy Paladin")
        item.armor = 4
        expect(fit("plate")).toBeNil()
        item.level = 40
        expect(fit("plate").fit).toBe("Holy Paladin")
        item.armor = 3
        expect(fit("mail").fit).toBe("Elemental Shaman / Holy Paladin")
    end)

    it("distinguishes a wand, a held off-hand and a shield", function()
        local cache = {}
        item.stats = { int = 12, str = 8 }
        function ports.specs(class)
            return ({ MAGE = { "frost" }, SHAMAN = { "enhancement" }, WARRIOR = { "protection" } })[class]
        end
        function ports.weights(class, _, _, setup)
            if class == "SHAMAN" then
                expect(setup).toBe("shield")
            elseif class == "MAGE" then
                expect(setup).toBe(item.slot == "Wand" and "twohand" or "held")
            end
            return { int = 1, str = 1 }
        end
        item.armor, item.slot = nil, "Wand"
        expect(fit("wand", cache).fit).toBe("Frost Mage")
        item.slot = "Off-hand"
        expect(fit("orb", cache).fit).toBe("Enhancement Shaman / Frost Mage")
        item.slot = "Shield"
        expect(fit("shield", cache).fit).toBe("Enhancement Shaman / Protection Warrior")
    end)

    it("does not attribute a buyer to Stamina alone", function()
        item.stats = { sta = 15 }
        function ports.weights()
            return { sta = 1 }
        end
        expect(fit("robe")).toBeNil()
    end)

    it("scopes spec and weight caches to one scan, independent of the linked stats", function()
        local cache, specCalls, weightCalls = {}, 0, 0
        function ports.specs(class)
            if class == "MAGE" then
                specCalls = specCalls + 1
                return { "frost", "fire" }
            end
        end
        function ports.weights(_, spec)
            weightCalls = weightCalls + 1
            if spec == "frost" then
                return { frosplpwr = 1 }
            end
        end
        expect(fit("cap", cache).scores["Frost Mage"]).toBe(22)
        item.stats.frosplpwr = 12
        expect(fit("shoes", cache).scores["Frost Mage"]).toBe(12)
        expect(specCalls).toBe(1)
        expect(weightCalls).toBe(2)
        item.level = 38
        fit("cloak", cache)
        expect(weightCalls).toBe(4)
        fit("cloak", {})
        expect(specCalls).toBe(2)
        expect(weightCalls).toBe(6)
    end)

    it("drops unsupported stats, unusable weights and empty matches", function()
        for _, weights in ipairs({ {}, { frosplpwr = 0 }, { frosplpwr = math.huge }, { frosplpwr = "2" } }) do
            function ports.weights()
                return weights
            end
            expect(fit("robe")).toBeNil()
        end
        item = nil
        expect(fit("loading")).toBeNil()
    end)
end)
