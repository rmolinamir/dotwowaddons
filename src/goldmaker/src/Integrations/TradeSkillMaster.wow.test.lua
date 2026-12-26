it("reads optional regional daily units without confusing them with sale rate", function()
    expect(addon.regionalVolume("42")).toBeNil()
    TSM_API = {
        GetCustomPriceValue = function()
            error("offline")
        end,
    }
    expect(addon.regionalVolume("42")).toBeNil()
    TSM_API.GetCustomPriceValue = function(expr, id)
        expect(expr).toBe("100 * dbregionsoldperday")
        expect(id).toBe("i:42")
        return 12345
    end
    expect(addon.regionalVolume("42")).toBe(123.45)
end)
