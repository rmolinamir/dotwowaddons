local function statuses(state)
    local scope = addon.scan.show and "scan" or "search"
    return addon.sourceStatus(state, addon.opportunities, scope, tostring)
end

local function loadProviders()
    TSM_API = { GetCustomPriceValue = function() end }
    ForeverLevelingBiS_API = {
        version = 2,
        GetSpecs = function(class)
            if class == "MAGE" then
                return { "frost" }
            end
        end,
        GetWeights = function()
            return { int = 1 }, { source = "model" }
        end,
    }
    function C_Item.GetItemInfo(link)
        return link, link, 2, 32, 27, "", "", 1, "INVTYPE_HEAD", 0, 20, 4, 1
    end
    function C_Item.GetItemStats()
        return { ITEM_MOD_INTELLECT_SHORT = 12 }
    end
end

describe("optional data in the dottrader footer", function()
    local state
    beforeEach(function()
        state = addon.newPanelState()
        addon.lastKey = key
        rows = { auction(wolf, 1, 100) }
    end)

    it("never credits the bundled guide to a missing add-on", function()
        state.selected = { gear = { fit = "Frost Mage" } }
        local tsm, leveling = statuses(state)
        expect(tsm.text).toBe("Unavailable")
        expect(leveling.text).toBe("Unavailable")
    end)

    it("distinguishes an available API from an empty or failed lookup", function()
        loadProviders()
        function TSM_API.GetCustomPriceValue()
            error("not initialized")
        end
        function ForeverLevelingBiS_API.GetWeights()
            return { int = 1 }, { source = "placeholder" }
        end
        local tsm, leveling = statuses(state)
        expect(tsm.text).toBe("Ready to scan")
        expect(leveling.text).toBe("Ready to scan")

        state:refresh()
        tsm, leveling = statuses(state)
        expect(tsm.text).toBe("No data")
        expect(leveling.text).toBe("No data")
    end)

    it("uses the selected roll's cached results without calling either provider again", function()
        loadProviders()
        local reads, weights = 0, 0
        function ForeverLevelingBiS_API.GetWeights()
            weights = weights + 1
            return { int = 1 }, { source = "model" }
        end
        function TSM_API.GetCustomPriceValue(expr)
            reads = reads + 1
            return expr == "dbmarket" and 20800 or 450
        end
        state:refresh()
        local tsm, leveling = statuses(state)
        expect(tsm.text).toBe("Market + sale rate")
        expect(tsm.tip).toContain("20800")
        expect(tsm.tip).toContain("4.50%")
        expect(leveling.text).toBe("Stat fit")
        expect(leveling.tip).toContain("Frost Mage")

        state:filter()
        statuses(state)
        expect(reads).toBe(2)
        expect(weights).toBe(1)
    end)

    it("reports weights even when Stamina alone cannot identify a buyer", function()
        loadProviders()
        function C_Item.GetItemStats()
            return { ITEM_MOD_STAMINA_SHORT = 12 }
        end
        state:refresh()
        local _, leveling = statuses(state)
        expect(leveling.text).toBe("Weights, no fit")
        expect(state.selected.fit).toBeNil()
    end)

    it("retains coverage through filters and forgets it on the next item search", function()
        loadProviders()
        function TSM_API.GetCustomPriceValue(expr)
            if expr == "dbmarket" then
                return 8000
            end
        end
        state:refresh()
        state.suffixQuery = "missing"
        state:filter()
        expect(state.selected).toBeNil()
        local tsm, leveling = statuses(state)
        expect(tsm.text).toBe("Data in search")
        expect(leveling.text).toBe("Data in search")

        loadProviders()
        function ForeverLevelingBiS_API.GetWeights()
            return {}, { source = "model" }
        end
        state:refresh()
        tsm, leveling = statuses(state)
        expect(tsm.text).toBe("No data")
        expect(leveling.text).toBe("No data")
    end)

    it("keeps earlier evidence when a later scan batch has no matches", function()
        loadProviders()
        function TSM_API.GetCustomPriceValue(expr, id)
            if expr == "destroy" and id == "i:123" then
                return 8000
            end
        end
        local feed = addon.newScanFeed({
            read = function(index)
                return rows[index + 1]
            end,
        }, 0, "Horde")
        addon.scan.show, addon.scan.preview = true, feed
        feed.count = 2
        feed:collect(0)
        feed:priceBatch(false)
        state:refresh("destroy")
        local tsm = statuses(state)
        expect(tsm.text).toBe("Disenchant value")

        rows[2] = auction("item:456::::::::60:::2:1:12722:", 1, 20)
        C_Item.GetItemStats = function() end
        feed:collect(1)
        feed:priceBatch(false)
        addon.scan.data, addon.scan.preview = feed:complete(), nil
        state.suffixQuery = "missing"
        state:refresh("suffix")
        local market, leveling = statuses(state)
        expect(market.text).toBe("Data in scan")
        expect(leveling.text).toBe("Data in scan")
    end)

    it("distinguishes returned volume from a sale rate for materials", function()
        loadProviders()
        function TSM_API.GetCustomPriceValue(expr)
            if expr == "100 * dbregionsoldperday" then
                return 4321
            end
        end
        local row = { commodity = 2589, itemLink = "item:2589", buyoutAmount = 10 }
        local offers = addon.commodityOffers(addon.market(), row, { { price = 10, units = 4 } }, {})
        state.mode, state.selected = "materials", offers.materials
        local tsm, leveling = statuses(state)
        expect(tsm.text).toBe("Regional volume")
        expect(tsm.tip).toContain("43.21")
        expect(leveling.text).toBe("Not used here")
    end)
end)
