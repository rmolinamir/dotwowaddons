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

    it("follows new leads in the list until the player selects a row", function()
        state:openList()
        addon.scan.data = { suffix = { better, lead, ordinary }, count = 3 }
        state:refresh("suffix", true)
        expect(state.selected).toBe(better)
        state:select(2)
        state:refresh("suffix", true)
        expect(state.selected).toBe(lead)
    end)

    it("keeps a live appraisal stable without pinning the next automatic list sort", function()
        addon.scan.data = { suffix = { better, lead, ordinary }, count = 3 }
        state:refresh("suffix", true)
        expect(state.selected).toBe(lead)
        expect(state.index).toBe(2)
        state:openList()
        state:refresh("suffix", true)
        expect(state.selected).toBe(better)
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

describe("posting a material after a stock check", function()
    local state, scan, cloth
    beforeEach(function()
        state = addon.newPanelState()
        scan = addon.scan
        addon.house = "Horde"
        cloth = { commodity = 2589, link = "item:2589", quantity = 4, paid = 100, key = "bag-1" }
        addon.trading.bags = function()
            return { cloth }
        end
        addon.opportunities = addon.newOpportunities({
            reference = function()
                return { price = 45 }
            end,
        })
    end)

    local function checkedCloth(snapshot)
        local row = { commodity = 2589, itemLink = cloth.link, quantity = 1, buyoutAmount = 25 }
        local levels = { { price = 25, units = 16 } }
        local offers = addon.commodityOffers(addon.market(), row, levels, {})
        addon.replaceCommodity(snapshot, cloth, offers)
    end

    it("uses the checked low without a full scan and leaves the old market snapshot alone", function()
        scan.latest = { house = addon.house, asks = { ["2589"] = 1 } }
        scan.stock = { materials = {}, vendor = {}, dip = {}, prices = {} }
        checkedCloth(scan.stock)
        state:refresh("post")
        expect(state.selected.reason).toBe("Checked stock")
        expect(state.selected.value).toBe(25)
        expect(state.selected.margin).toBe(-5)
        expect(state.selected.minimum).toBe(27)

        scan:close()
        state:refresh("post")
        expect(state.selected.reason).toBe("TSM base")
        expect(state.selected.value).toBe(45)
        expect(scan.latest.asks["2589"]).toBe(1)
    end)

    it("retains the checked source after a live scan completes", function()
        local feed = addon.newScanFeed({}, GetServerTime(), addon.house)
        scan.preview = feed
        checkedCloth(feed)
        state:refresh("post")
        expect(state.selected.reason).toBe("Checked stock")
        scan.data, scan.preview = feed:complete(), nil
        state:refresh("post")
        expect(state.selected.reason).toBe("Checked stock")
        expect(state.selected.margin).toBe(-5)
    end)

    it("uses a prior check until the new scan reaches that material", function()
        scan.stock = { materials = {}, vendor = {}, dip = {}, prices = {} }
        checkedCloth(scan.stock)
        scan.preview = addon.newScanFeed({}, GetServerTime(), addon.house)
        state:refresh("post")
        expect(state.selected.reason).toBe("Checked stock")
        expect(state.selected.value).toBe(25)

        scan.preview.prices["2589"] = 22
        state:refresh("post")
        expect(state.selected.reason).toBe("Match scan")
        expect(state.selected.value).toBe(22)
    end)

    it("drops the checked price after a purchase invalidates supply", function()
        scan.data = { materials = {}, vendor = {}, dip = {}, prices = {} }
        checkedCloth(scan.data)
        state:refresh("post")
        expect(state.selected.reason).toBe("Checked stock")
        addon.replaceCommodity(scan.data, cloth, {})
        state:refresh("post")
        expect(state.selected.value).toBe(45)
        expect(state.selected.reason).toBe("TSM base")
    end)
end)
