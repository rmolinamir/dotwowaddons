local trade, item, cash, now, count, vendor, bought
beforeEach(function()
    now, cash, count, vendor, bought = GetServerTime(), 200, 0, 30, 0
    local port = {
        cash = function()
            return cash
        end,
        clock = function()
            return now
        end,
        vendor = function()
            return vendor
        end,
        ready = function()
            return true
        end,
        requestQuote = function(_, quantity)
            count = quantity
        end,
        quoteTime = function()
            return 10
        end,
        buyCommodity = function(_, quantity)
            bought = quantity
        end,
    }
    trade = addon.newTrading(port, addon.market, function() end)
    item = { link = "item:2835", commodity = 2835, cost = 20, available = 2, value = vendor }
    addon.vendorDepth(item, { [20] = 2, [25] = 3, [30] = 10 }, now)
end)

describe("buying multiple checked prices", function()
    it("submits the reviewed quantity only after player confirmation", function()
        trade:quote(item, 5, "vendor")
        expect(count).toBe(5)
        trade:event("COMMODITY_PRICE_UPDATED", 23, 115)
        expect(trade.review.charge).toBe(115)
        expect(trade.review.vendorPayout).toBe(150)
        expect(bought).toBe(0)
        trade:confirm()
        expect(bought).toBe(5)
    end)

    it("rejects changed totals even when still profitable", function()
        trade:quote(item, 5, "vendor")
        trade:event("COMMODITY_PRICE_UPDATED", 23, 116)
        expect(trade.review).toBeNil()
        expect(bought).toBe(0)
    end)

    it("rejects an unverifiable merchant payout at confirmation", function()
        trade:quote(item, 5, "vendor")
        trade:event("COMMODITY_PRICE_UPDATED", 23, 115)
        vendor = nil
        trade:confirm()
        expect(bought).toBe(0)
    end)

    it("keeps materials and stale or unaffordable vendor offers at one price", function()
        trade:quote(item, 5, "materials")
        cash = 114
        trade:quote(item, 5, "vendor")
        cash, now = 200, now + 15
        trade:quote(item, 5, "vendor")
        expect(count).toBe(0)
    end)
end)
