describe("one 24-hour suffix listing", function()
    local book, listing, key
    beforeEach(function()
        book = addon.ledger.forCharacter(addon.market(), "buyer")
        key = addon.variant(wolf)
        listing = { link = wolf, duration = 3, quantity = 1, deposit = 20 }
    end)

    it("charges the cut on sale and loses the deposit only on expiry", function()
        local sample = { total = 5, sold = 3, deposit = 20 }
        local estimate = addon.exitEstimate(1000, 100, sample)
        expect(estimate.breakEven).toBe(602)
        expect(addon.exitEstimate(1000, nil, sample)).toBeNil()
        sample.total = 4
        expect(addon.exitEstimate(1000, 100, sample)).toBeNil()
    end)

    it("keeps unresolved posts and cancellations out of both counts", function()
        book.listings[11] = listing
        addon.ledger.settle(book, {}, 1, "Horde", day)
        expect(book.listings[11]).toBe(listing)
        addon.ledger.returnListing(book, 11)
        expect(addon.postSample(book, key, day)).toBeNil()
    end)

    it("records each sale or expiration once and excludes older and shorter posts", function()
        for i = 1, 6 do
            book.listings[i] = listing
            if i <= 3 then
                local sold = { auctionID = i, status = 1, bidAmount = 1000 }
                addon.ledger.settle(book, { sold, sold }, 1, "Horde", day)
            else
                addon.ledger.returnListing(book, i, day)
                addon.ledger.returnListing(book, i, day)
            end
        end
        listing.duration = 2
        addon.resolvePost(book, listing, true, day)
        local sample = addon.postSample(book, key, day)
        expect(sample.total).toBe(6)
        expect(sample.sold).toBe(3)
        expect(addon.postSample(book, key, day + 30).total).toBe(0)
        expect(addon.postSample(book, addon.variant(bear), day)).toBeNil()
    end)

    it("uses adjusted returns for ranking and ROI while preserving the gross median", function()
        local prices = addon.newPricing({
            reference = function()
                return {}
            end,
            vendor = function()
                return 100
            end,
            samples = function()
                return { 1000, 1000, 1000 }, {}
            end,
            lows = function()
                return {}
            end,
            outcomes = function()
                return { total = 5, sold = 3, deposit = 20 }
            end,
        })
        local offer = addon.present(prices.estimate(addon.market(), key, "123", wolf, 700))
        expect(offer.margin).toBe(-98)
        expect(offer.roi).toBe(-14)
        expect(offer.value).toBe(1000)
        expect(addon.rank(offer, { margin = 1 })).toBeFalsy()
        expect(prices.estimate({ house = "Neutral" }, key, "123", wolf, 700).exit).toBeNil()
    end)
end)
