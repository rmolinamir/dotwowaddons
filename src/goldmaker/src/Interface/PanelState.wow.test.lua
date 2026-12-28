describe("finding a first suffix deal", function()
    local state, lead, ordinary, better
    beforeEach(function()
        state = addon.newPanelState()
        addon.scan.show = true
        lead = { key = "123:12721", link = wolf, cost = 10, roi = 90, target = 20, sales = 0 }
        ordinary = { key = "123:12722", link = bear, cost = 10, sales = 0 }
        better = {
            key = "987:12722",
            link = bear:gsub("123", "987"),
            cost = 10,
            roi = 100,
            target = 22,
            sales = 1,
        }
        state.source = { lead, ordinary }
        state:filter()
    end)

    it("shows promising rolls without sales and honors a positive sales minimum", function()
        expect(#state.items).toBe(1)
        expect(state.selected).toBe(lead)
        state.minSales = 1
        state:filter()
        expect(state.selected).toBeNil()
        expect(state.total).toBe(2)
    end)

    it("explains why a promising roll missed the active filter", function()
        expect(state:miss(lead)).toBeNil()
        state.minSales = 3
        expect(state:miss(lead)).toBe("Min sales")
        state.minSales, state.minROI = 0, 100
        expect(state:miss(lead)).toBe("Min profit")
        state.minROI, state.maxPost = 60, 15
        expect(state:miss(lead)).toBe("Resale cap")
        state.maxPost, state.maxBuy = 0, 9
        expect(state:miss(lead)).toBe("Buy cap")
    end)

    it("distinguishes an unsupported estimate from an unprofitable one", function()
        state.minROI = 0
        expect(state:miss(ordinary)).toBe("No target")
        lead.roi = 0
        expect(state:miss(lead)).toBe("No gain")
        expect(state:meetsFilters(lead)).toBeFalsy()
    end)

    it("shows every sibling during comparison and returns to the filtered results", function()
        state.source = { better, lead, ordinary }
        state.suffixQuery = "Wolf"
        state:filter()
        state:toggleCompare()
        expect(#state.items).toBe(2)
        expect(state.items[2]).toBe(ordinary)
        state:toggleCompare()
        expect(#state.items).toBe(1)
        expect(state.selected).toBe(lead)
    end)

    it("follows new leads until the player selects a row", function()
        addon.scan.data = { suffix = { better, lead, ordinary }, count = 3 }
        state:refresh("suffix", true)
        expect(state.selected).toBe(better)
        state:select(2)
        state:refresh("suffix", true)
        expect(state.selected).toBe(lead)
    end)

    it("keeps Skip across batches and clears it on an explicit refresh", function()
        addon.scan.data = { suffix = state.source, count = 2 }
        state:skip()
        state:refresh("suffix", true)
        expect(state.selected).toBeNil()
        state:refresh()
        expect(state.selected).toBe(lead)
    end)
end)

describe("reviewing a refreshed material", function()
    it("waits for fresh stock even when a larger budget puts the old offer first", function()
        local state = addon.newPanelState()
        local cash = 24
        addon.trading.cash = function()
            return cash
        end
        local cached = { key = "2835", commodity = 2835, cost = 5, margin = 2, available = 20 }
        local boots = { key = "boots", cost = 20, margin = 10 }
        addon.scan.show = true
        addon.scan.data = { vendor = { cached, boots }, count = 2 }
        state:refresh("vendor")
        expect(state.selected).toBe(boots)

        state.recheck = cached.commodity
        addon.scan.checking = true
        cash = 100
        state:refresh(nil, true)
        expect(state.items[1]).toBe(cached)
        expect(state.selected).toBe(boots)

        local fresh = { key = "2835", commodity = 2835, cost = 6, margin = 1, available = 4 }
        addon.scan.data.vendor[1] = fresh
        addon.scan.checking = false
        state:refresh(nil, true)
        expect(state.selected).toBe(fresh)
    end)

    it("follows the selected commodity when the checked price changes its position", function()
        local state = addon.newPanelState()
        local stone = { key = "2835", commodity = 2835, cost = 5 }
        local cloth = { key = "2589", commodity = 2589, cost = 6 }
        state.mode = "materials"
        state.source = { stone, cloth }
        state:filter()
        state:select(1)
        local repriced = { key = "2835", commodity = 2835, cost = 15 }
        state.source = { cloth, repriced }
        state:filter(state.selected)
        expect(state.selected).toBe(repriced)
    end)
end)
