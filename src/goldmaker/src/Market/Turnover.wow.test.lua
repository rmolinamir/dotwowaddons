describe("tracked material turnover", function()
    local book, trade, row
    beforeEach(function()
        book = addon.ledger.forCharacter(addon.market(), "seller")
        trade = { link = "item:42", price = 15, charge = 4, item = { commodity = 42, quantity = 20 } }
        row = { auctionID = 80, itemKey = { itemID = 42 }, status = 1, quantity = 20, bidAmount = 300 }
        addon.ledger.post(book, 80, trade)
    end)
    it("counts each matched stack once across the last seven complete days", function()
        addon.ledger.settle(book, { row, row }, 1, "Horde", day)
        expect(addon.unitsSold(book, 42, day)).toBeNil()
        expect(addon.unitsSold(book, 42, day + 1)).toBe(20)
        expect(addon.unitsSold(book, 42, day + 7)).toBe(20)
        expect(addon.unitsSold(book, 42, day + 8)).toBeNil()
        expect(addon.unitsSold(book, 43, day + 1)).toBeNil()
        expect(addon.unitsSold(addon.ledger.forCharacter(addon.market(), "other"), 42, day + 1)).toBeNil()
    end)

    it("leaves a partial fill unresolved until the full stack sale is confirmed", function()
        row.quantity, row.bidAmount = 5, 75
        addon.ledger.settle(book, { row }, 1, "Horde", day)
        expect(book.listings[80]).toBeTruthy()
        expect(book.proceeds).toBeNil()
        expect(addon.unitsSold(book, 42, day + 1)).toBeNil()

        row.quantity, row.bidAmount = 20, 300
        addon.ledger.settle(book, { row }, 1, "Horde", day)
        expect(book.listings[80]).toBeNil()
        expect(book.proceeds).toBe(285)
        expect(addon.unitsSold(book, 42, day + 1)).toBe(20)
    end)

    it("rejects a unit price presented as the complete paid total", function()
        row.bidAmount = 15
        addon.ledger.settle(book, { row }, 1, "Horde", day)
        expect(book.listings[80]).toBeTruthy()
        expect(book.proceeds).toBeNil()
        expect(addon.unitsSold(book, 42, day + 1)).toBeNil()
    end)

    it("rejects an item link that contradicts the matching item key", function()
        row.itemLink = "item:43"
        addon.ledger.settle(book, { row }, 1, "Horde", day)
        expect(book.listings[80]).toBeTruthy()
        expect(book.proceeds).toBeNil()
        expect(addon.unitsSold(book, 42, day + 1)).toBeNil()
    end)

    it("keeps expired and absent auctions out of volume", function()
        addon.ledger.settle(book, {}, 1, "Horde", day)
        addon.ledger.returnListing(book, 80, day)
        addon.ledger.settle(book, { row }, 1, "Horde", day)
        expect(book.proceeds).toBeNil()
        expect(addon.unitsSold(book, 42, day + 1)).toBeNil()
    end)
end)
