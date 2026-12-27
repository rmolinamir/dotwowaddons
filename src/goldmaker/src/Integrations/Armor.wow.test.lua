local link = "|cff1eff00|Hitem:15283::::::::60:::2:1:12721|h[Lunar Wand of Shadow Wrath]|h|r"

local function item(class, subclass)
    function C_Item.GetItemInfoInstant()
        return 15283, nil, nil, nil, nil, class, subclass
    end
    function C_Item.GetItemInfo(id)
        expect(id).toBe(15283)
        return "Lunar Wand"
    end
end

describe("localized suffix groups", function()
    it("keeps the saved armor group key", function()
        item(4, 1)
        expect(addon.armorGroup(link)).toBe("1/of Shadow Wrath")
    end)

    it("isolates wands from armor and other weapon subclasses", function()
        item(2, 19)
        expect(addon.armorGroup(link)).toBe("weapon:19/of Shadow Wrath")
        item(2, 1)
        expect(addon.armorGroup(link)).toBeNil()
    end)

    it("leaves the group unknown without an item API", function()
        C_Item = nil
        expect(addon.armorGroup(link)).toBeNil()
    end)

    it("waits for both the base name and a matching display name", function()
        item(2, 19)
        C_Item.GetItemInfo = function() end
        expect(addon.armorGroup(link)).toBeNil()
        C_Item.GetItemInfo = function()
            return "Lunar Wandstone"
        end
        expect(addon.armorGroup(link)).toBeNil()
    end)
end)
