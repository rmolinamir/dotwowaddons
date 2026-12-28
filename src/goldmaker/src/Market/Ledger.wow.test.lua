it("posts the second of two identical items without consuming the first purchase cost", function()
    local trading = addon.newTrading({
        character = function()
            return "tester"
        end,
        bags = function()
            return { { link = wolf, guid = "first" }, { link = wolf, guid = "second" } }
        end,
    }, addon.market, function() end)
    local book = trading:history()
    addon.ledger.purchase(book, { link = wolf, charge = 100, source = "vendor" })
    addon.ledger.purchase(book, { link = wolf, charge = 200, source = "suffix" })
    local second = trading:bags(3)[2]
    addon.ledger.post(book, 42, { link = wolf, charge = 10, price = 500, item = second })
    expect(book.listings[42].cost.price).toBe(200)
    expect(book.listings[42].cost.source).toBe("suffix")
    local costs = book.costs[addon.tradeKey(wolf)]
    expect(#costs).toBe(1)
    expect(costs[1].price).toBe(100)
end)

describe("matching purchased lots after collecting mail", function()
    local trading, book, bags
    beforeEach(function()
        bags = {}
        trading = addon.newTrading({
            clock = GetServerTime,
            character = function()
                return "buyer"
            end,
            bags = function()
                return bags
            end,
        }, addon.market, function() end)
        book = trading:history()
    end)

    it("never gives an old pair of boots the cost of a purchase still in the mail", function()
        bags = { { guid = "existing", link = wolf } }
        local trade = { link = wolf, charge = 10000 }
        trade.existing = addon.ledger.existing(trade.link, bags)
        addon.ledger.purchase(book, trade)
        expect(trading:bags(3)[1].paid).toBeNil()
        bags[2] = { guid = "mail", link = wolf }
        expect(trading:bags(3)[2].paid).toBe(10000)
    end)

    it("withholds a partial stack's cost from unrelated stock after cancellation", function()
        addon.ledger.purchase(book, { link = "item:42", quantity = 10, charge = 50 })
        bags = { { guid = "original", link = "item:42", quantity = 10, commodity = 42 } }
        local item = trading:bags(3)[1]
        addon.ledger.post(book, 33, { item = item, link = item.link, price = 12, charge = 10 })
        local partial =
            { auctionID = 33, itemKey = { itemID = 42 }, status = 0, quantity = 6, buyoutAmount = 72 }
        trading:settle({ partial }, 1)
        trading:event("AUCTION_CANCELED", 33)
        bags = {
            { guid = "remaining", link = "item:42", quantity = 6 },
            {
                guid = "other",
                link = "item:42",
                quantity = 10,
            },
        }
        local rows = trading:bags(3)
        expect(rows[1].paid).toBeNil()
        expect(rows[2].paid).toBeNil()
        expect(book.partialReturns).toBe(1)
        expect(book.lost).toBe(0)
    end)

    it("matches equal quantities in purchase order after stacks arrive in reverse order", function()
        local stone = "item:2835"
        addon.ledger.purchase(book, { link = stone, charge = 10, quantity = 2 })
        addon.ledger.purchase(book, { link = stone, charge = 18, quantity = 3 })
        bags = {
            { guid = "one", link = stone, quantity = 3 },
            { guid = "two", link = stone, quantity = 2 },
            { guid = "three", link = stone, quantity = 5 },
        }
        local rows = trading:bags(3)
        expect(rows[1].paid).toBe(18)
        expect(rows[2].paid).toBe(10)
        expect(rows[3].paid).toBeNil()
    end)

    it("keeps a cost assigned to the same copy when bags are sorted", function()
        addon.ledger.purchase(book, { link = wolf, charge = 100, source = "vendor" })
        addon.ledger.purchase(book, { link = wolf, charge = 200, source = "dip" })
        bags = { { guid = "a", link = wolf }, { guid = "b", link = wolf } }
        expect(trading:bags(3)[1].paid).toBe(100)
        bags = { { guid = "b", link = wolf }, { guid = "a", link = wolf } }
        expect(trading:bags(3)[1].paid).toBe(200)
        expect(trading:bags(3)[2].paid).toBe(100)
    end)

    it("reads older unit costs and preserves whole-stack charges", function()
        book.costs["2835"] = { { price = 5, quantity = 2 } }
        addon.ledger.purchase(book, { link = "item:2835", charge = 3213, quantity = 175 })
        bags = {
            { guid = "one", link = "item:2835", quantity = 2 },
            { guid = "two", link = "item:2835", quantity = 175 },
        }
        local rows = trading:bags(3)
        expect(rows[1].paid).toBe(10)
        expect(rows[2].paid).toBe(3213)
        expect(rows[2].costRecord.price).toBeNil()
    end)

    it("carries two lost deposits and one confirmed cancellation fee to the next post", function()
        addon.ledger.purchase(book, { link = wolf, charge = 10000, source = "suffix" })
        bags = { { guid = "a", link = wolf } }
        local function post(id)
            local item = trading:bags(3)[1]
            addon.ledger.post(
                book,
                id,
                { link = wolf, item = item, duration = 3, price = 12000, charge = 1200 }
            )
        end
        post(40)
        trading:event("AUCTION_HOUSE_AUCTIONS_EXPIRED", 40)
        post(41)
        trading.pending = { kind = "Cancel", id = 41, charge = 400, market = addon.market() }
        trading:event("AUCTION_CANCELED", 41)
        trading:event("AUCTION_CANCELED", 41)
        local item = trading:bags(3)[1]
        expect(item.paid).toBe(10000)
        expect(item.charges).toBe(2800)
        expect(book.lost).toBe(2400)
        expect(book.cancelFees).toBe(400)
        expect(addon.postReturn(item, 12000, "Horde")).toBe(-1400)
    end)

    it("never assigns a pending fee from another auction to an external cancellation", function()
        addon.ledger.purchase(book, { link = wolf, charge = 10000 })
        bags = { { guid = "a", link = wolf } }
        addon.ledger.post(book, 42, { link = wolf, item = trading:bags(3)[1], charge = 300, price = 12000 })
        trading.pending = { kind = "Cancel", id = 43, charge = 99, market = addon.market() }
        trading:event("AUCTION_CANCELED", 42)
        local item = trading:bags(3)[1]
        expect(item.unknownFee).toBeTruthy()
        expect(item.charges).toBe(300)
        expect(addon.postReturn(item, 12000, "Horde")).toBeNil()
    end)
end)
