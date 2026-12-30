local book, lot, now, post, sold
local function close(id, house)
    sold.auctionID = id
    addon.ledger.settle(book, { sold }, 1, house or "Horde", 100, nil, now - 10)
end

beforeEach(function()
    now = GetServerTime()
    book = addon.ledger.forCharacter(addon.market(), "buyer")
    addon.ledger.purchase(book, { link = wolf, charge = 10000, source = "suffix" }, now - 100)
    lot = book.costs[addon.tradeKey(wolf)][1]
    post = { item = { costRecord = lot }, link = wolf, charge = 500, duration = 3, price = 30000 }
    sold = { itemLink = wolf, quantity = 1, status = 1, bidAmount = 30000 }
end)

describe("My Flips", function()
    it("deducts lost deposits and fees once and releases the final deposit", function()
        addon.ledger.post(book, 1, post, nil, now - 95)
        addon.ledger.returnListing(book, 1, 99, nil, now - 85)
        addon.ledger.post(book, 2, post, nil, now - 80)
        addon.ledger.returnListing(book, 2, nil, 5, now - 70)
        addon.ledger.post(book, 3, post, nil, now - 60)
        close(3)
        close(3)
        local report = addon.flips.report(book, now, 7)
        expect(report.sold).toBe(1)
        expect(report.gain).toBe(17495)
        expect(report.invested).toBe(0)
        expect(report.bought).toBe(1)
        expect(report.paid).toBe(10000)
        expect(report.suffix).toBe("of the Wolf")
        expect(report.median).toBe(90)
        expect(#lot.events).toBe(6)
        expect(addon.flips.winners(book, now)[addon.variant(wolf)]).toBeTruthy()
    end)

    it("keeps open cost once through a missing auction, unrelated sale and manual observation", function()
        addon.ledger.post(book, 1, post, nil, now)
        addon.ledger.settle(book, {}, 1, "Horde", 100, nil, now)
        close(2)
        addon.manualSale(addon.market(), addon.variant(wolf), 30000, wolf)
        local report = addon.flips.report(book, now, 7)
        expect(report.invested).toBe(10000)
        expect(report.open).toBe(1)
        expect(report.rows[1].status).toBe("Listed")
        expect(report.known).toBe(0)
        expect(next(addon.flips.winners(book, now))).toBeNil()
    end)

    it("excludes unknown cancellation fees from the result", function()
        addon.ledger.post(book, 1, post, nil, now - 95)
        addon.ledger.returnListing(book, 1, nil, nil, now - 85)
        addon.ledger.post(book, 2, post, nil, now - 80)
        close(2)
        local report = addon.flips.report(book, now, 7)
        expect(report.unknown).toBe(1)
        expect(report.rows[1].gain).toBeNil()
        expect(report.wins).toBe(0)
    end)

    it("never invents a neutral cut or turns a loss into a winner", function()
        addon.ledger.post(book, 1, post, nil, now - 80)
        close(1, "Neutral")
        expect(addon.flips.report(book, now, 7).known).toBe(0)
        expect(next(addon.flips.winners(book, now))).toBeNil()
    end)

    it("records losses in the period when the sale was observed", function()
        post.price, sold.bidAmount = 9000, 9000
        addon.ledger.post(book, 1, post, nil, now - 80)
        close(1)
        local later = now + 8 * 86400
        expect(#addon.flips.report(book, later, 7).rows).toBe(0)
        expect(addon.flips.report(book, later, 30).gain).toBe(-1450)
        expect(next(addon.flips.winners(book, later))).toBeNil()
    end)

    it("keeps a partial return unresolved", function()
        post.item.commodity, post.item.quantity = 123, 5
        addon.ledger.post(book, 1, post, nil, now - 80)
        addon.ledger.observeQuantity(book, { auctionID = 1, quantity = 3 })
        addon.ledger.returnListing(book, 1, 100, nil, now)
        local report = addon.flips.report(book, now, 7)
        expect(report.rows[1].status).toBe("Partial")
        expect(report.sold).toBe(0)
        expect(report.unknown).toBe(1)
        expect(report.invested).toBe(0)
    end)

    it("retains a bounded history and excludes aged wins", function()
        for i = 1, 510 do
            addon.flips.finish(book, { cost = { paid = 300 }, link = wolf }, now - i, 500, "Horde")
        end
        expect(#book.finished).toBe(500)
        expect(next(addon.flips.winners(book, now + 30 * 86400))).toBeNil()
    end)
end)
