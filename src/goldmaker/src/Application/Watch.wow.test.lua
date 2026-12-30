local book, watch, offer, snapshot, sounds
beforeEach(function()
    book = addon.ledger.forCharacter(addon.market(), "buyer")
    book.watchSound = true
    offer = { link = wolf, key = addon.variant(wolf), cost = 5 }
    snapshot, sounds = {}, 0
    watch = addon.newWatch(GetServerTime, function()
        sounds = sounds + 1
    end)
    for _, query in ipairs({ "Wolf", "Cap" }) do
        addon.watchlists.save(
            book,
            { name = query, kind = "Name / suffix", query = query, cap = 0, roi = 0, sales = 0, rate = 0 }
        )
    end
end)

describe("watching a scan", function()
    it("counts overlapping rules once in the queue and once per rule", function()
        watch:observe(book, { offer }, snapshot)
        expect(watch.counts[1]).toBe(1)
        expect(watch.counts[2]).toBe(1)
        expect(watch.count).toBe(1)
        expect(sounds).toBe(1)
    end)

    it("stays quiet across repaints and removes a purchased roll", function()
        watch:observe(book, { offer }, snapshot)
        day = day + 1
        watch:observe(book, { offer }, snapshot)
        expect(sounds).toBe(1)
        offer.purchased = true
        watch:observe(book, { offer }, snapshot)
        expect(watch.count).toBe(0)
    end)

    it("remembers alerts for a scan across a search or a stopped scan", function()
        watch:observe(book, { offer }, snapshot)
        day = day + 1
        watch:observe(book, { offer }, nil)
        watch:observe(book, { offer }, snapshot)
        expect(sounds).toBe(1)
        watch:observe(book, { offer }, {})
        day = day + 1
        watch:observe(book, { offer }, snapshot)
        expect(sounds).toBe(2)
    end)

    it("isolates characters and markets", function()
        watch:observe(book, { offer }, snapshot)
        watch:observe(addon.ledger.forCharacter(addon.market(), "other"), { offer }, snapshot)
        expect(watch.count).toBe(0)
        realm = "Other"
        watch:observe(addon.ledger.forCharacter(addon.market(), "buyer"), { offer }, snapshot)
        expect(watch.count).toBe(0)
    end)

    it("releases the last set of offers on close without removing saved rules", function()
        addon.watch:observe(book, { offer }, snapshot)
        addon.closeAuctionHouse()
        expect(addon.watch.count).toBe(0)
        expect(next(addon.watch.matches)).toBeNil()
        expect(#book.watches).toBe(2)
    end)

    it("rechecks a changing return and invalidates cached matches when rules change", function()
        local rule = book.watches[1]
        rule.roi = 70
        addon.watchlists.remove(book, 2)
        watch:observe(book, { offer }, snapshot)
        expect(watch.count).toBe(0)
        offer.roi = 71
        watch:observe(book, { offer }, snapshot)
        expect(watch.count).toBe(1)
        addon.watchlists.toggle(book, 1)
        watch:observe(book, { offer }, snapshot)
        expect(watch.count).toBe(0)
    end)

    it("ignores ordinary filters while reviewing a watch", function()
        addon.watch:observe(book, { offer }, snapshot)
        addon.scan.show = true
        local state = addon.newPanelState()
        state.watching, state.source = true, { offer }
        state.suffixQuery, state.minROI = "ignored", 200
        state:filter()
        expect(state.selected).toBe(offer)
        state:skip()
        expect(state.selected).toBeNil()
    end)
end)
