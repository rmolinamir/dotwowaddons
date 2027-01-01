local function loadWithPreviousInstall(enabled)
    registered, SlashCmdList = {}, {}
    C_AddOns = {
        IsAddOnLoaded = function(name)
            expect(name).toBe("goldmaker")
            return enabled, enabled
        end,
    }
    return dofile("packages/test-kit/src/manifest.lua")("dottrader", loadfile)
end

describe("dottrader saved data", function()
    it("creates fresh markets under its own name", function()
        frame:OnEvent("ADDON_LOADED", "dottrader")
        local market = addon.market()

        expect(dottraderDB["1/Test/Horde"]).toBe(market)
        expect(goldmakerDB).toBeNil()
    end)

    it("registers the new commands and auction events if the old copy is disabled", function()
        loadWithPreviousInstall(false)
        frame:OnEvent("ADDON_LOADED", "dottrader")

        expect(registered.AUCTION_HOUSE_SHOW).toBe(true)
        expect(type(SlashCmdList.DOTTRADER)).toBe("function")
    end)

    it("imports a copied save only when dottrader has finished loading", function()
        local horde = { day = day, items = {}, ledger = { character = { watches = {} } } }
        local neutral = { items = {} }
        goldmakerDB = { ["1/Test/Horde"] = horde, ["1/Test/Neutral"] = neutral }

        frame:OnEvent("ADDON_LOADED", "OtherAddon")
        expect(dottraderDB).toBeNil()
        frame:OnEvent("ADDON_LOADED", "dottrader")

        expect(addon.market()).toBe(horde)
        expect(dottraderDB["1/Test/Neutral"]).toBe(neutral)
    end)

    it("preserves existing dottrader data when the previous installation is also enabled", function()
        local saved = { ["1/Test/Horde"] = { items = {} } }
        loadWithPreviousInstall(true)
        dottraderDB, goldmakerDB = saved, {}

        frame:OnEvent("ADDON_LOADED", "dottrader")

        expect(dottraderDB).toBe(saved)
        expect(output[1]).toContain("already has data")
    end)

    it("leaves trading to the old copy during the handoff and saves changes until logout", function()
        local previous = { ["1/Test/Horde"] = { items = {} } }
        goldmakerDB = previous
        loadWithPreviousInstall(true)

        frame:OnEvent("ADDON_LOADED", "dottrader")
        previous["1/Test/Neutral"] = { items = {} }

        expect(dottraderDB).toBe(previous)
        expect(registered.AUCTION_HOUSE_SHOW).toBeNil()
        expect(SlashCmdList.DOTTRADER).toBeNil()
        expect(output[1]).toContain("Interface/AddOns/goldmaker")
    end)

    it("ignores invalid legacy data", function()
        goldmakerDB = "broken"
        frame:OnEvent("ADDON_LOADED", "dottrader")

        expect(type(addon.market().items)).toBe("table")
    end)
end)
