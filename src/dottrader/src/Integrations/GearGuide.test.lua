local guide = {}
assert(loadfile("src/dottrader/src/Integrations/GearCatalog.lua"))("dottrader", guide)
assert(loadfile("src/dottrader/src/Integrations/GearGuide.lua"))("dottrader", guide)
assert(loadfile("src/dottrader/src/Market/Variant.lua"))("dottrader", guide)

describe("Forever gear guide", function()
    it("identifies a level 50 Frost Mage chest across languages and link context", function()
        local key = guide.variant("|Hitem:10057::::::::60:::2:2:3524:12758:1:28:26|h[Tunika]|h")
        local chest = guide.gearProfile(key)
        expect(chest.pick).toBe("Frost Mage")
        expect(chest.level).toBe(50)
        expect(chest.slot).toBe("Chest")
        expect(chest.stat).toBe("+34 Frost")
        expect(chest.magic).toBeNil()
    end)

    it("separates a guide alternative from a first choice for each spec", function()
        local cloak = guide.gearProfile("10249:12761")
        expect(cloak.pick).toBe("Warlock")
        expect(cloak.alternate).toBe("Shadow Priest")
        local wand = guide.gearProfile("15283:12761")
        expect(wand.pick).toBeNil()
        expect(wand.alternate).toBe("Warlock / Shadow Priest")
    end)

    it("does not guess from a base id, another bonus or a legacy suffix", function()
        for _, key in ipairs({ "10057", "10057:12719", "10057:12758:999", "10057:legacy:12758", "1:12758" }) do
            expect(guide.gearProfile(key)).toBeNil()
        end
    end)

    it("keeps a Magic stat comparison outside the BiS picks", function()
        local magic = guide.gearProfile("15283:12734")
        expect(magic.fit).toBeTruthy()
        expect(magic.pick).toBeNil()
        expect(magic.alternate).toBeNil()
    end)
end)
