local addon = {}
for _, name in ipairs({ "Variant", "Buyout" }) do
    assert(loadfile("src/goldmaker/src/Market/" .. name .. ".lua"))("goldmaker", addon)
end
local wolf = "item:123::::::::60:::2:1:12721:"

it("checks the original quoted price even if both source rows change", function()
    local live = { itemLink = wolf, quantity = 1, buyoutAmount = 300 }
    live.auctionID = 123
    live.containsOwnerItem = false
    live.containsAccountItem = false
    local search = {
        item = { link = wolf, cost = 300 },
        api = {
            results = function()
                return { live }
            end,
        },
    }
    local quote = addon.findBuyout(search, {}, 100)
    expect(quote.expires).toBe(115)
    expect(quote.valid()).toBe(true)
    live.buyoutAmount = 400
    search.item.cost = 400
    expect(quote.valid()).toBe(false)
end)

describe("live evidence that a scanned offer is gone", function()
    local key, search, rows
    beforeEach(function()
        key = { itemID = 123, itemLevel = 44, itemSuffix = 12 }
        rows = {}
        search = {
            item = { link = wolf, cost = 300 },
            api = {
                results = function()
                    return rows
                end,
                complete = function()
                    return true
                end,
            },
        }
    end)

    it("can retire a price after a complete search returns only a higher offer", function()
        rows[1] = { itemLink = wolf, quantity = 1, buyoutAmount = 400 }
        local _, _, gone = addon.findBuyout(search, key, 100)
        expect(gone).toBe(true)
    end)

    it("keeps a matching price with unknown ownership but withholds the quote", function()
        rows[1] = { itemLink = wolf, quantity = 1, buyoutAmount = 300 }
        local quote, matched, gone = addon.findBuyout(search, key, 100)
        expect(matched).toBeTruthy()
        expect(quote).toBeNil()
        expect(gone).toBeFalsy()
    end)

    it("retains the offer when a row has no link", function()
        rows[1] = { quantity = 1, buyoutAmount = 300 }
        local _, _, gone = addon.findBuyout(search, key, 100)
        expect(gone).toBeFalsy()
    end)

    it("keeps ordinary gear when its link changed but the price is identical", function()
        search.item.link = "item:123::::::::50:"
        rows[1] = { itemLink = "item:123::::::::60:", quantity = 1, buyoutAmount = 300 }
        local quote, _, gone = addon.findBuyout(search, key, 100)
        expect(quote).toBeNil()
        expect(gone).toBeFalsy()
    end)

    it("does not treat incomplete results as proof", function()
        search.api.complete = function()
            return false
        end
        local _, _, gone, stock = addon.findBuyout(search, key, 100)
        expect(gone).toBeFalsy()
        expect(stock.complete).toBeFalsy()
    end)

    it("reports a cheaper exact roll on an incomplete page without retiring the scanned price", function()
        search.api.complete = function()
            return false
        end
        rows[1] = { itemLink = wolf, quantity = 1, buyoutAmount = 250 }
        local quote, _, gone, stock = addon.findBuyout(search, key, 100)
        expect(quote).toBeNil()
        expect(gone).toBeFalsy()
        expect(stock.complete).toBeFalsy()
        expect(stock.low).toBe(250)
    end)

    it("only reports verified competing rolls for the same base item", function()
        local sibling = wolf:gsub("12721", "12722")
        local unrelated = sibling:gsub("123", "456")
        local function listing(id, link, price, owned)
            return {
                itemLink = link,
                quantity = 1,
                buyoutAmount = price,
                auctionID = id,
                containsOwnerItem = false,
                containsAccountItem = owned,
            }
        end
        rows = {
            listing(1, sibling, 500, false),
            listing(2, sibling, 400, false),
            listing(3, sibling, 100, true),
            listing(4, sibling, 150, nil),
            listing(5, unrelated, 50, false),
        }
        local _, _, gone, stock = addon.findBuyout(search, key, 100)
        expect(gone).toBeTruthy()
        expect(stock.siblings[addon.variant(sibling)]).toBe(400)
        expect(stock.siblings[addon.variant(unrelated)]).toBeNil()
        expect(stock.count).toBe(0)
    end)

    it("counts only the requested roll in a complete response, including equal copies", function()
        local other = wolf:gsub("12721", "12722")
        rows = {
            { itemLink = wolf, quantity = 1, buyoutAmount = 500 },
            { itemLink = wolf, quantity = 1, buyoutAmount = 400 },
            { itemLink = wolf, quantity = 1, buyoutAmount = 400 },
            { itemLink = other, quantity = 1, buyoutAmount = 250 },
            { itemLink = wolf, quantity = 1, buyoutAmount = 200, containsOwnerItem = true },
        }
        local _, _, gone, stock = addon.findBuyout(search, key, 100)
        expect(gone).toBeTruthy()
        expect(stock.count).toBe(3)
        expect(stock.low).toBe(400)
        expect(stock.nextAsk).toBe(400)
        expect(stock.prices[400]).toBe(2)
        expect(stock.prices[500]).toBe(1)
    end)

    it("keeps the original key for a fresh query after failure", function()
        rows[1] = {
            auctionID = 7,
            itemLink = wolf,
            quantity = 1,
            buyoutAmount = 300,
            containsOwnerItem = false,
            containsAccountItem = false,
        }
        local quote = addon.findBuyout(search, key, 100)
        key.itemSuffix = 99
        expect(quote.key.itemSuffix).toBe(12)
    end)
end)

describe("rechecking competition at confirmation", function()
    local live, search
    beforeEach(function()
        live = {
            {
                auctionID = 123,
                itemLink = wolf,
                quantity = 1,
                buyoutAmount = 100,
                containsAccountItem = false,
                containsOwnerItem = false,
            },
        }
        search = {
            api = {
                results = function()
                    return live
                end,
            },
            item = { link = wolf, cost = 100, target = 400, resale = "suffix", sales = 0 },
        }
    end)

    it("declines a suffix purchase when a cheaper competitor appears during review", function()
        local quote = addon.findBuyout(search, {}, 100)
        live[2] = { auctionID = 234, itemLink = wolf, quantity = 1, buyoutAmount = 100 }
        expect(quote.valid()).toBeFalsy()
    end)

    it("rejects a new cheaper substitute during review without blocking an already reviewed one", function()
        local sibling = wolf:gsub("12721", "12722")
        search.rivals = { [addon.variant(sibling)] = 300 }
        local quote = addon.findBuyout(search, {}, 100)
        live[2] = {
            auctionID = 234,
            itemLink = sibling,
            quantity = 1,
            buyoutAmount = 300,
            containsAccountItem = false,
            containsOwnerItem = false,
        }
        expect(quote.valid()).toBeTruthy()
        live[2].buyoutAmount = 200
        expect(quote.valid()).toBeFalsy()
    end)

    it("preserves a merchant exit regardless of new competing asking prices", function()
        search.item.resale = nil
        local quote = addon.findBuyout(search, {}, 100)
        live[2] = { auctionID = 234, itemLink = wolf, quantity = 1, buyoutAmount = 100 }
        expect(quote.valid()).toBeTruthy()
    end)
end)
