local addon = {}
assert(loadfile("src/goldmaker/src/Interface/Presentation.lua"))("goldmaker", addon)

it("filters displayed names literally and accepts an exact item ID", function()
    local item = { commodity = 2589, link = "|Hitem:2589|h[Linen Cloth]|h" }
    expect(addon.matchesMaterial(item, "LINEN")).toBeTruthy()
    expect(addon.matchesMaterial(item, "2589")).toBeTruthy()
    expect(addon.matchesMaterial(item, "258")).toBeFalsy()
    expect(addon.matchesMaterial(item, ".*")).toBeFalsy()
end)
