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
    it("excludes missing, expired, mismatched and partially observed stacks", function()
        addon.ledger.settle(book, {}, 1, "Horde", day)
        addon.ledger.returnListing(book, 80, day)
        for _, change in ipairs({ { quantity = 5 }, { bidAmount = 200 }, { itemKey = { itemID = 99 } } }) do
            addon.ledger.post(book, 80, trade)
            for name, value in pairs(change) do
                local original = row[name]
                row[name] = value
                addon.ledger.settle(book, { row }, 1, "Horde", day)
                row[name] = original
            end
        end
        expect(addon.unitsSold(book, 42, day + 1)).toBeNil()
    end)
end)
