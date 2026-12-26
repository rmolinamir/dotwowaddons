local addon = {}
assert(loadfile("src/goldmaker/src/Market/Variant.lua"))("goldmaker", addon)
local wolf = "|cff1eff00|Hitem:123::::::::60:::2:1:12721:1:28:123:|h[Cap of the Wolf]|h|r"
local bear = "item:123::::::::60:::2:1:12722:"
it("distinguishes bonus suffixes on the same base item", function()
    expect(addon.variant(wolf)).toBe("123:12721")
    expect(addon.variant(bear)).toBe("123:12722")
end)

it("rejects absent suffixes and recognizes signed legacy IDs", function()
    expect(addon.variant("item:123::::::0:42")).toBeFalsy()
    expect(addon.variant("item:123:::::::42")).toBeFalsy()
    expect(addon.variant("item:123::::::-42:10")).toBe("123:legacy:-42")
end)

it("ignores unrelated bonuses and rejects truncated lists", function()
    expect(addon.variant("item:123::::::::12:::3:2:3524:12721")).toBe("123:12721")
    expect(addon.variant("item:123::::::::12:::3:1:3524")).toBeFalsy()
    expect(addon.variant("item:123::::::::12:::3:2:12721")).toBeFalsy()
end)
