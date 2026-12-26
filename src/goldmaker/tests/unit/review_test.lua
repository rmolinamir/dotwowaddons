it("reports the retained scan after a purchase without repeating the price check", function()
    local scan = addon.scan
    run("status", "No scan.")
    scan.data = { count = 10, missing = 2, prices = {}, vendor = {}, suffix = {}, dip = {}, destroy = {} }
    scan.message = "Price confirmed."
    scan:purchased({ link = wolf, quote = { item = { cost = 300 } } })
    expect(scan.message).toBeNil()
    run("status", "Scanned 10 listings. 2 incomplete.")
end)

it("checks the original quoted price even if both source rows change", function()
    local live = auction(wolf, 1, 300)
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
    local quote = addon.findBuyout(search, key)
    expect(quote.valid()).toBe(true)
    live.buyoutAmount = 400
    search.item.cost = 400
    expect(quote.valid()).toBe(false)
end)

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
