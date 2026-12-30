local robe = "|Hitem:10057::::::::60:::2:2:3524:12758:1:28:26|h[Tunika]|h"

describe("optional Forever Leveling BiS integration", function()
    local ports, api, stats, info
    beforeEach(function()
        ports = addon.levelingBiS
        info = { source = "model", fromLevel = 45, toLevel = 50 }
        api = {
            version = 8,
            GetSpecs = function(class)
                if class == "MAGE" then
                    return { "frost" }
                end
            end,
            GetWeights = function()
                return { frosplpwr = 1 }, info
            end,
        }
        ForeverLevelingBiS_API = api
        stats = { ITEM_MOD_FROST_DAMAGE_DONE_SHORT = 34, RESISTANCE0_NAME = 80 }
        function C_Item.GetItemInfo(link)
            expect(link).toBe(robe)
            return "Tunika", link, 2, 51, 46, "", "", 1, "INVTYPE_ROBE", 0, 1400, 4, 1
        end
        function C_Item.GetItemStats(link)
            expect(link).toBe(robe)
            return stats
        end
    end)

    it("reads the localized roll at its equip level without using the seller's spec", function()
        function api.GetWeights(class, spec, level, setup)
            expect(class).toBe("MAGE")
            expect(spec).toBe("frost")
            expect(level).toBe(46)
            expect(setup).toBe("twohand")
            return { frosplpwr = 1 }, info
        end
        local fit = addon.newGearFit(ports)(robe)
        expect(fit.slot).toBe("Chest")
        expect(fit.stat).toBe("+34 Frost")
        expect(fit.fit).toBe("Frost Mage")
        expect(fit.scores["Frost Mage"]).toBe(34)
    end)

    it("does no client stat work when the dependency is absent or outdated", function()
        local reads = 0
        function C_Item.GetItemStats()
            reads = reads + 1
        end
        local fit = addon.newGearFit(ports)
        ForeverLevelingBiS_API = nil
        expect(fit(robe)).toBeNil()
        ForeverLevelingBiS_API = api
        api.version = 1
        expect(fit(robe)).toBeNil()
        api.version, api.GetWeights = 2, nil
        expect(fit(robe)).toBeNil()
        expect(reads).toBe(0)
    end)

    it("rejects personal, placeholder, unknown and out-of-range models", function()
        local fit = addon.newGearFit(ports)
        info.profile = true
        expect(fit(robe)).toBeNil()
        info.profile = false
        for _, source in ipairs({ "placeholder", "My Frost", "unknown" }) do
            info.source = source
            expect(fit(robe)).toBeNil()
        end
        info.source, info.toLevel = "model", 45
        expect(fit(robe)).toBeNil()
        info = nil
        expect(fit(robe)).toBeNil()
    end)

    it("leaves an incomplete, unavailable or exceptional response unknown", function()
        local fit = addon.newGearFit(ports)
        local function fail()
            error("not ready")
        end
        local original = api.GetSpecs
        api.GetSpecs = fail
        expect(fit(robe)).toBeNil()
        api.GetSpecs, api.GetWeights = original, fail
        expect(fit(robe)).toBeNil()
        C_Item.GetItemStats = fail
        expect(ports.item(robe)).toBeNil()
        C_Item = nil
        expect(ports.item(robe)).toBeNil()
    end)

    it("requires an exact roll and usable, supported linked stats", function()
        expect(ports.item("item:10057")).toBeNil()
        expect(ports.item("item:10057::::::::60:::2:1:3524")).toBeNil()
        stats = {}
        expect(ports.item(robe)).toBeNil()
        stats.RESISTANCE0_NAME = 80
        expect(ports.item(robe)).toBeNil()
        stats.ITEM_MOD_INTELLECT_SHORT = 15
        stats.ITEM_MOD_HIT_RATING_SHORT = 4
        expect(ports.item(robe)).toBeNil()
        stats.ITEM_MOD_HIT_RATING_SHORT = nil
        stats.ITEM_MOD_INTELLECT_SHORT = 0 / 0
        expect(ports.item(robe)).toBeNil()
        stats = nil
        expect(ports.item(robe)).toBeNil()
    end)

    it("distinguishes healing and damage from generic spell power on a wand", function()
        local link = "|Hitem:15283::::::::60:::2:1:12735|h[Wand]|h"
        function C_Item.GetItemInfo()
            return "Wand", link, 2, 51, 46, "", "", 1, "INVTYPE_RANGEDRIGHT", 0, 1400, 2, 19
        end
        function C_Item.GetItemStats(itemLink)
            expect(itemLink).toBe(link)
            return stats
        end
        stats = { ITEM_MOD_SPELL_HEALING_DONE_SHORT = 53, ITEM_MOD_SPELL_DAMAGE_DONE_SHORT = 18 }
        local wand = ports.item(link)
        expect(wand.slot).toBe("Wand")
        expect(wand.stats.splheal).toBe(53)
        expect(wand.stats.spldmg).toBe(18)
        expect(wand.stats.splpwr).toBeNil()
        link = "|Hitem:15283::::::::60:::2:1:12734|h[Wand]|h"
        stats = { ITEM_MOD_SPELL_POWER_SHORT = 11 }
        expect(ports.item(link).stats.splpwr).toBe(11)
    end)

    it("does not treat another weapon or a missing equip requirement as a wand", function()
        local level, subclass = 46, 18
        function C_Item.GetItemInfo()
            return "Bow", robe, 2, 51, level, "", "", 1, "INVTYPE_RANGEDRIGHT", 0, 1400, 2, subclass
        end
        expect(ports.item(robe)).toBeNil()
        level, subclass = nil, 19
        expect(ports.item(robe)).toBeNil()
    end)
end)
