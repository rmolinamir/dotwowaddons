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
