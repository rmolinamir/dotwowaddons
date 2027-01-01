local addon = {}
assert(loadfile("src/dottrader/src/Interface/Presentation.lua"))("dottrader", addon)

it("filters displayed names literally and accepts an exact item ID", function()
    local item = { commodity = 2589, link = "|Hitem:2589|h[Linen Cloth]|h" }
    expect(addon.matchesName(item, "LINEN")).toBeTruthy()
    expect(addon.matchesName(item, "2589")).toBeTruthy()
    expect(addon.matchesName(item, "258")).toBeFalsy()
    expect(addon.matchesName(item, ".*")).toBeFalsy()
end)

describe("reading suffixes in the recommendations list", function()
    it("puts the final suffix on its own line and keeps the quality color", function()
        local link = "|cff1eff00|Hitem:123|h[Cloak of Night of the Owl]|h|r"
        expect(addon.rollName(link)).toBe("|cff1eff00Cloak of Night\nof the Owl|r")
    end)

    it("lets the client wrap names without an English suffix boundary", function()
        local tunic = "|cff1eff00|Hitem:123|h[Tunika des Wals]|h|r"
        expect(addon.rollName(tunic)).toBe(tunic)
        expect(addon.rollName("item:123")).toBe("item:123")
    end)

    it("keeps a required first sale separate from an observed price", function()
        local item = { sales = 0, peers = 1, peerPrice = 12797 }
        local advice = { required = "Needs a sale of 21554c" }
        local evidence = addon.suffixEvidenceLine(item, 2, tostring)
        expect(evidence).toContain("No target")
        expect(evidence).toContain("Sales: 0")
        expect(evidence).toContain("Listed: 2")
        expect(evidence).toContain("Median of 1 other roll  12797")
        expect(evidence).not_.toContain("21554")
        expect(addon.suffixNote(item, advice, tostring)).toBe(advice.required)
    end)
end)
