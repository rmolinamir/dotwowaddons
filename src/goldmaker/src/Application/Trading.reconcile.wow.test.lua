local trading, now, owned, item, book, queries
local created = "AUCTION_HOUSE_AUCTION_CREATED"

beforeEach(function()
    now, owned, queries = 1, {}, 0
    item = { link = wolf, guid = "gear", quantity = 1 }
    trading = addon.newTrading({
        clock = function()
            return now
        end,
        character = function()
            return "tester"
        end,
        cash = function()
            return 100
        end,
        ready = function()
            return true
        end,
        slot = function()
            return item
        end,
        deposit = function()
            return 10
        end,
        owned = function()
            return owned
        end,
        query = function()
            queries = queries + 1
        end,
        post = function() end,
    }, addon.market, function() end)
    book = trading:history()
end)

local function submit()
    trading:post(item, 3, 50)
    trading:confirm()
    expect(trading.pending).toBeTruthy()
end

local function listing(id)
    return { auctionID = id, itemLink = wolf, quantity = 1, buyoutAmount = 50, status = 0 }
end

it("keeps cost unassigned until both the created ID and exact listing are available", function()
    item.costRecord = { price = 20, quantity = 1 }
    local costs = { item.costRecord }
    book.costs[addon.tradeKey(wolf)] = costs
    submit()
    trading:settle({ listing(22) }, 1)
    trading:event(created, 21)
    trading:event(created, 21)
    trading:event(created, 22)
    expect(queries).toBe(1)
    local other = listing(21)
    other.itemLink = bear
    trading:settle({ other, listing(23) }, 1)
    expect(#costs).toBe(1)
    expect(book.listings[21]).toBeNil()
    expect(trading.pending).toBeTruthy()
    trading:settle({ other, listing(22) }, 1)
    expect(trading.pending).toBeNil()
    expect(trading.message).toBe("Auction posted.")
    expect(book.listings[22].cost.price).toBe(20)
    expect(#costs).toBe(0)
end)

it("matches the total buyout and exact quantity for commodity stacks", function()
    item = { link = "item:42", guid = "stack", commodity = 42, quantity = 3 }
    submit()
    local row = listing(10)
    row.itemLink = item.link
    row.quantity = 3
    owned = { row }
    trading:event(created, 10)
    expect(trading.pending).toBeTruthy()
    row.buyoutAmount = 150
    row.quantity = 2
    trading:settle(owned, 1)
    expect(trading.pending).toBeTruthy()
    row.quantity = 3
    trading:settle(owned, 1)
    expect(book.listings[10].deposit).toBe(10)
    expect(trading.pending).toBeNil()
end)

it("leaves ambiguous IDs unverified and ignores late rows after timeout", function()
    submit()
    trading:event(created, 11)
    trading:event(created, 12)
    trading:settle({ listing(11), listing(12) }, 1)
    expect(trading.pending).toBeTruthy()
    trading:settle({ listing(11) }, 1)
    expect(trading.pending).toBeTruthy()
    now = 21
    trading:settle({ listing(11) }, 1)
    expect(trading.pending).toBeNil()
    expect(trading.message).toContain("Unconfirmed")
    expect(next(book.listings)).toBeNil()
end)

describe("material turnover from owned auctions", function()
    it("reconciles a linkless commodity by ID and counts only a confirmed sale", function()
        item = { link = "item:42", guid = "stack", commodity = 42, quantity = 3 }
        submit()
        local row =
            { auctionID = 70, itemKey = { itemID = 43 }, quantity = 3, buyoutAmount = 150, status = 0 }
        owned = { row }
        trading:event(created, 70)
        expect(trading.pending).toBeTruthy()
        row.itemKey.itemID = 42
        trading:settle(owned, 1)
        expect(trading.pending).toBeNil()
        expect(addon.unitsSold(book, 42, day + 1)).toBeNil()
        row.status, row.bidAmount = 1, 150
        trading:settle(owned, 1)
        expect(addon.unitsSold(book, 42, day + 1)).toBe(3)
    end)
end)

describe("immediate commodity sales", function()
    it(
        "requires the matching created ID, item and full paid total even when no active row was seen",
        function()
            item = { link = "item:42", guid = "instant", commodity = 42, quantity = 3 }
            submit()
            trading:event(created, 72)
            local row =
                { auctionID = 72, itemKey = { itemID = 42 }, quantity = 3, status = 1, bidAmount = 50 }
            trading:settle({ row }, 1)
            expect(trading.pending).toBeTruthy()
            row.bidAmount = 150
            trading:settle({ row }, 1)
            expect(trading.pending).toBeNil()
            expect(addon.unitsSold(book, 42, day + 1)).toBe(3)
        end
    )
end)

describe("sales of a posted suffix item", function()
    local variant, costs
    beforeEach(function()
        variant = addon.variant(wolf)
        item.costRecord = { price = 20, quantity = 1 }
        costs = { item.costRecord }
        book.costs[variant] = costs
        submit()
        trading:event(created, 75)
    end)

    local function sold()
        local row = listing(75)
        row.itemKey = { itemID = 123 }
        row.status, row.bidAmount = 1, 50
        return row
    end

    local function expectSettledOnce()
        expect(trading.pending).toBeNil()
        expect(#costs).toBe(0)
        expect(book.listings[75]).toBeNil()
        expect(book.proceeds).toBe(47)
        expect(addon.postSample(book, variant, day).total).toBe(1)
        local sales = addon.samples(addon.market(), variant)
        expect(#sales).toBe(1)
        expect(sales[1]).toBe(50)
    end

    it("consumes the lot once if the first owned update already shows a sale", function()
        trading:settle({ sold() }, 1)
        trading:settle({ sold() }, 1)
        expectSettledOnce()
    end)

    it("checks the exact roll before accepting an immediate sale", function()
        local row = sold()
        row.itemLink = bear
        trading:settle({ row }, 1)
        expect(trading.pending).toBeTruthy()
        expect(#costs).toBe(1)
        expect(next(addon.market().items)).toBeNil()
        trading:settle({ sold() }, 1)
        expectSettledOnce()
    end)

    it("keeps an immediate sale pending without an exact link", function()
        local row = sold()
        row.itemLink = nil
        trading:settle({ row }, 1)
        expect(trading.pending).toBeTruthy()
        expect(#costs).toBe(1)
        expect(book.proceeds).toBeNil()
    end)

    it("uses an already verified listing if the sold row omits its link and buyout", function()
        trading:settle({ listing(75) }, 1)
        local row = sold()
        row.itemLink, row.buyoutAmount = nil, nil
        trading:settle({ row }, 1)
        expectSettledOnce()
    end)

    it("rejects a sold row if its Blizzard suffix changed since the linked auction", function()
        local row = listing(75)
        row.itemKey = { itemID = 123, itemSuffix = 72, itemLevel = 50 }
        trading:settle({ row }, 1)
        row.itemLink, row.status, row.bidAmount = nil, 1, 50
        row.itemKey.itemSuffix = 99
        trading:settle({ row }, 1)
        expect(book.proceeds).toBeNil()
        expect(book.listings[75]).toBeTruthy()
        row.itemKey.itemSuffix = 72
        trading:settle({ row }, 1)
        expectSettledOnce()
    end)

    it("leaves the original listing open for a later correction to a contradictory sale", function()
        trading:settle({ listing(75) }, 1)
        local original = book.listings[75]
        local row = sold()
        row.bidAmount, row.buyoutAmount = 5, 5
        trading:settle({ row }, 1)
        expect(book.listings[75]).toBe(original)
        expect(book.proceeds).toBeNil()
        expect(addon.postSample(book, variant, day)).toBeNil()
        expect(next(addon.market().items)).toBeNil()
        trading:settle({ sold() }, 1)
        expectSettledOnce()
    end)
end)

describe("a sale visible before the auction creation event", function()
    it("matches the later creation ID without waiting for another owned update", function()
        submit()
        local row = listing(93)
        row.status, row.bidAmount = 1, 50
        owned = { row }
        trading:settle(owned, 1)
        expect(trading.pending).toBeTruthy()
        trading:event(created, 93)
        expect(trading.pending).toBeNil()
        expect(book.proceeds).toBe(47)
        expect(addon.postSample(book, addon.variant(wolf), day).sold).toBe(1)
    end)
end)

describe("auction identity across owned updates", function()
    local function sale(id, link, price)
        local row = listing(id)
        row.status, row.itemLink = 1, link
        row.bidAmount, row.buyoutAmount = price, price
        return row
    end

    local function prices(link)
        return addon.samples(addon.market(), (addon.variant(link)))
    end

    it(
        "checks a provisional sold row against the later creation ID without losing unrelated sales",
        function()
            submit()
            trading:settle({ sale(79, wolf, 1), sale(80, bear, 30) }, 1)
            expect(#prices(wolf)).toBe(0)
            owned = { sale(79, wolf, 50) }
            trading:event(created, 79)
            expect(prices(wolf)[1]).toBe(50)
            expect(prices(bear)[1]).toBe(30)
            expect(book.proceeds).toBe(47)
        end
    )

    it("never imports a contradictory sale after the created ID times out", function()
        submit()
        trading:event(created, 77)
        now = 21
        trading:settle({ sale(77, bear, 40) }, 1)
        trading:settle({ sale(77, bear, 40) }, 1)
        expect(#prices(bear)).toBe(0)
        expect(book.proceeds).toBeNil()
    end)

    it("does not count the same auction for a different roll after settlement", function()
        submit()
        trading:event(created, 78)
        trading:settle({ sale(78, wolf, 50) }, 1)
        trading:settle({ sale(78, bear, 50) }, 1)
        expect(#prices(wolf)).toBe(1)
        expect(#prices(bear)).toBe(0)
    end)
end)
