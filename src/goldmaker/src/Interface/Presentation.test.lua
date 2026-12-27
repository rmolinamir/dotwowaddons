local addon = {}
assert(loadfile("src/goldmaker/src/Interface/Presentation.lua"))("goldmaker", addon)

it("filters displayed names literally and accepts an exact item ID", function()
    local item = { commodity = 2589, link = "|Hitem:2589|h[Linen Cloth]|h" }
    expect(addon.matchesName(item, "LINEN")).toBeTruthy()
    expect(addon.matchesName(item, "2589")).toBeTruthy()
    expect(addon.matchesName(item, "258")).toBeFalsy()
    expect(addon.matchesName(item, ".*")).toBeFalsy()
end)
