local cash, stone, boots, expensive

beforeEach(function()
    cash = 100
    addon.trading.cash = function()
        return cash
    end
    stone = {
        key = "2835",
        link = "item:2835",
        commodity = 2835,
        available = 20,
        cost = 5,
        value = 7,
        margin = 2,
        quantity = 1,
    }
    boots = { key = "boots", link = wolf, cost = 20, value = 30, margin = 10, quantity = 1 }
    expensive = { key = "cap", link = bear, cost = 101, value = 201, margin = 100, quantity = 1 }
    addon.scan.show = true
end)

describe("finding the best affordable vendor purchase", function()
    it("shows the same affordable stack first in the panel and chat", function()
        local source = { expensive, boots, stone }
        addon.scan.data = { vendor = source, count = 3, missing = 0 }
        local panel = addon.newPanelState()
        panel:refresh("vendor")
        expect(panel.selected).toBe(stone)
        expect(panel.items[2]).toBe(boots)
        expect(panel.items[3]).toBe(expensive)
        local chat = run("", stone.link .. " x20")
        expect(chat).toContain("Buyout 0g 1s 0c")
        expect(chat).toContain("Vendor profit 0g 0s 40c")
        expect(source[1]).toBe(expensive)
    end)

    it("merges live changes without re-sorting unchanged batches", function()
        local feed = addon.newScanFeed({}, 1, "Horde")
        addon.scan.preview = feed
        local ranking = feed.rankings.vendor
        ranking:put(boots.key, boots)
        ranking:put(stone.key, stone)
        local first = addon.results("vendor").items
        expect(first[1]).toBe(stone)
        expect(addon.results("vendor").items).toBe(first)
        local smaller = { key = stone.key, commodity = 2835, cost = 5, available = 1, margin = 2 }
        ranking:put(stone.key, smaller)
        expect(addon.results("vendor").items[1]).toBe(boots)
        expect(first[1]).toBe(stone)
    end)

    it("changes live ranks on a cash change without changing Dip Watch", function()
        local feed = addon.newScanFeed({}, 1, "Horde")
        addon.scan.preview = feed
        for _, item in ipairs({ boots, stone, expensive }) do
            feed.rankings.vendor:put(item.key, item)
            feed.rankings.dip:put(item.key, item)
        end
        expect(addon.results("vendor").items[1]).toBe(stone)
        cash = 24
        expect(addon.results("vendor").items[1]).toBe(boots)
        expect(addon.results("dip").items[1]).toBe(expensive)
        cash = nil
        expect(addon.results("vendor").items[1]).toBe(expensive)
    end)

    it("reflects a replacement in an already completed scan", function()
        local data = { vendor = { boots, stone }, count = 2, missing = 0 }
        addon.scan.data = data
        expect(addon.results("vendor").items[1]).toBe(stone)
        data.vendor[2] = expensive
        expect(addon.results("vendor").items[1]).toBe(boots)
        cash = 101
        expect(addon.results("vendor").items[1]).toBe(expensive)
    end)

    it("leaves unsupported multi-item gear out of the panel and chat even when affordable", function()
        cash = 101
        addon.scan.show = false
        addon.lastKey = key
        rows = { auction(wolf, 4, 101), auction(bear, 1, 41) }
        local offers = addon.results("vendor").items
        expect(#offers).toBe(1)
        expect(offers[1].link).toBe(bear)
        run("", bear .. " x1")
    end)

    it("ranks an individual gear search by the cash available", function()
        cash = 24
        addon.scan.show = false
        addon.lastKey = key
        rows = { auction(wolf, 1, 31), auction(bear, 1, 41) }
        run("", "No vendor offer fits your cash.")
        cash = 31
        run("", wolf .. " x1")
    end)
end)
