describe("saved markets", function()
    it("creates a market on first use", function()
        frame:OnEvent("ADDON_LOADED", "dottrader")
        expect(dottraderDB).toBeNil()

        local market = addon.market()

        expect(dottraderDB["1/Test/Horde"]).toBe(market)
        expect(next(market.items)).toBeNil()
    end)

    it("reopens the saved market for the current realm and auction house", function()
        local saved = { items = {} }
        dottraderDB = { ["1/Test/Horde"] = saved }
        frame:OnEvent("ADDON_LOADED", "dottrader")

        expect(addon.market()).toBe(saved)
    end)
end)
