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
