local trading, scan, item, now, cash, ready, bids, start, ah
beforeEach(function()
    now, cash, ready = 100 * 86400, 500, true
    function GetServerTime()
        return now
    end
    function GetMoney()
        return cash
    end
    function UnitGUID()
        return "tester"
    end
    ah = C_AuctionHouse
    function ah.IsThrottledMessageSystemReady()
        return ready
    end
    ah.ReplicateItems = function() end
    ah.GetNumReplicateItems = function()
        return 0
    end
    ah.GetReplicateItemInfo = function() end
    ah.GetReplicateItemLink = function() end
    C_Item.GetItemInfoInstant = function() end
    key.itemID = 123
    function ah.MakeItemKey(id)
        expect(id).toBe(123)
        return key
    end
    function ah.SendSearchQuery() end
    bids = 0
    function ah.PlaceBid(id, price)
        expect(id).toBe(99)
        expect(price).toBe(400)
        bids = bids + 1
    end
    scan, trading = addon.scan, addon.trading
    item = { link = wolf, cost = 400 }
    local function live()
        return {
            auctionID = 99,
            itemLink = wolf,
            buyoutAmount = 400,
            quantity = 1,
            containsOwnerItem = false,
            containsAccountItem = false,
        }
    end
    frame:OnEvent("AUCTION_HOUSE_SHOW")
    function start()
        now = now + 2
        rows = { live() }
        scan:check(item, function(quote)
            trading:buy(quote, "suffix")
        end)
        expect(trading.review).toBeFalsy()
        frame:OnEvent("ITEM_SEARCH_RESULTS_UPDATED", key)
    end
end)

it("rejects insufficient funds, canceled reviews and changed listings", function()
    local t = trading
    cash = 399
    start()
    expect(t.review).toBeFalsy()
    expect(t.message).toBe("Insufficient funds.")
    cash = 500
    start()
    expect(t.review).toBeTruthy()
    expect(bids).toBe(0)
    t:fail("Canceled")
    t:confirm()
    for field, value in pairs({
        auctionID = 101,
        buyoutAmount = 401,
        quantity = 2,
        itemLink = bear,
        containsOwnerItem = true,
        containsAccountItem = true,
    }) do
        start()
        expect(t.review).toBeTruthy()
        rows[1][field] = value
        t:confirm()
        -- A changed listing triggers a read-only recheck, never a new review.
        expect(scan.checking).toBeTruthy()
        frame:OnEvent("ITEM_SEARCH_RESULTS_UPDATED", key)
        expect(t.review).toBeFalsy()
        expect(bids).toBe(0)
    end
end)

describe("a failed gear purchase", function()
    it("stops before bidding and reprices when competition removes the gain", function()
        local index = addon.newComparisons()
        local variant = addon.variant(wolf)
        index:add(variant, "123", wolf, 400)
        index:add(variant, "123", wolf, 1600)
        item = addon.present({ key = variant, link = wolf, cost = 400, resale = "suffix", sales = 0 })
        addon.reprice(item, index, "Horde")
        scan.show = true
        scan.data = { suffix = { item }, dip = {}, comparisons = index }
        start()
        expect(trading.review).toBeTruthy()
        rows[2] = { auctionID = 100, itemLink = wolf, quantity = 1, buyoutAmount = 400 }
        trading:confirm()
        expect(bids).toBe(0)
        expect(scan.checking).toBeTruthy()
        frame:OnEvent("ITEM_SEARCH_RESULTS_UPDATED", key)
        expect(item.target).toBe(400)
        expect(item.margin).toBe(-20)
        expect(trading.review).toBeNil()
        expect(scan.quote).toBeNil()
    end)

    it("withdraws only after the original key returns a complete miss", function()
        ah.HasFullItemSearchResults = function()
            return true
        end
        start()
        trading:confirm()
        ready = false
        local queries = 0
        ah.SendSearchQuery = function(k)
            expect(k.itemID).toBe(key.itemID)
            queries = queries + 1
        end
        frame:OnEvent("AUCTION_HOUSE_SHOW_ERROR", 4)
        expect(queries).toBe(0)
        expect(item.purchased).toBeFalsy()
        ready = true
        frame:OnUpdate()
        expect(queries).toBe(1)
        rows = {}
        frame:OnEvent("ITEM_SEARCH_RESULTS_UPDATED", key)
        expect(scan.message).toContain("Listing gone")
        expect(trading.spent).toBe(0)
        expect(trading.bought).toBe(0)
        expect(bids).toBe(1)
    end)

    it("keeps a fresh identical offer and never reopens its review", function()
        ah.HasFullItemSearchResults = function()
            return true
        end
        start()
        trading:confirm()
        frame:OnEvent("AUCTION_HOUSE_SHOW_ERROR", 4)
        rows[1].auctionID = 888
        frame:OnEvent("ITEM_SEARCH_RESULTS_UPDATED", key)
        expect(scan.checking).toBeFalsy()
        expect(trading.review).toBeFalsy()
        expect(item.purchased).toBeFalsy()
        expect(bids).toBe(1)
    end)

    it("does not recheck a server rejection for insufficient funds", function()
        Enum = { AuctionHouseError = { NotEnoughMoney = 0 } }
        start()
        trading:confirm()
        frame:OnEvent("AUCTION_HOUSE_SHOW_ERROR", 0)
        expect(scan.checking).toBeFalsy()
        expect(item.purchased).toBeFalsy()
        expect(bids).toBe(1)
    end)
end)

it("rechecks cash, expiry and throttling at confirmation", function()
    local t = trading
    start()
    cash = 5
    t:confirm()
    cash = 500
    start()
    now = now + 16
    frame:OnUpdate()
    expect(t.review).toBeFalsy()
    start()
    ready = false
    t:confirm()
    ready = true
    expect(bids).toBe(0)
end)

it("ignores duplicate clicks, unrelated completions and failed purchases", function()
    local t = trading
    start()
    t:confirm()
    t:confirm()
    expect(bids).toBe(1)
    expect(t.bought).toBe(0)
    expect(t.spent).toBe(0)
    frame:OnEvent("AUCTION_HOUSE_PURCHASE_COMPLETED", 777)
    expect(t.pending).toBeTruthy()
    expect(t.bought).toBe(0)
    frame:OnEvent("AUCTION_HOUSE_SHOW_ERROR", 1)
    expect(t.pending).toBeFalsy()
    expect(t.spent).toBe(0)
end)

it("records cost only once for repeated completion events", function()
    local t = trading
    start()
    t:confirm()
    frame:OnEvent("AUCTION_HOUSE_PURCHASE_COMPLETED", 99)
    frame:OnEvent("AUCTION_HOUSE_PURCHASE_COMPLETED", 99)
    expect(t.bought).toBe(1)
    expect(t.spent).toBe(400)
    expect(bids).toBe(1)
    expect(item.purchased).toBeTruthy()
    expect(t:history().costs[addon.variant(wolf)][1].price).toBe(400)
end)

it("invalidates a review when the auction house closes", function()
    start()
    frame:OnEvent("AUCTION_HOUSE_CLOSED")
    trading:confirm()
    expect(bids).toBe(0)
    expect(trading.review).toBeFalsy()
end)

describe("selling a purchased item", function()
    local slot, post, confirm, cancel, deposit, fee, t, bag
    beforeEach(function()
        start()
        trading:confirm()
        frame:OnEvent("AUCTION_HOUSE_PURCHASE_COMPLETED", 99)
        slot = { link = wolf, guid = "a", bag = 0, slot = 1 }
        post, confirm, cancel = 0, 0, 0
        deposit = 20
        fee = 0
        local port = {
            clock = GetServerTime,
            cash = GetMoney,
            character = UnitGUID,
            ready = function()
                return true
            end,
            bags = function()
                return { slot }
            end,
            slot = function()
                return slot
            end,
            deposit = function()
                return deposit
            end,
            post = function(_, duration, price, warning)
                expect(duration).toBe(3)
                expect(price).toBe(600)
                if warning then
                    confirm = confirm + 1
                else
                    post = post + 1
                    return true
                end
            end,
            owned = function()
                return { { auctionID = 80, itemLink = wolf, quantity = 1, buyoutAmount = 600, status = 0 } }
            end,
            cancelCost = function()
                return fee
            end,
            cancel = function(id)
                expect(id).toBe(80)
                cancel = cancel + 1
            end,
        }
        t = addon.newTrading(port, addon.market, function() end)
        bag = t:bags(3)[1]
    end)

    it("rejects zero prices, changed deposits and replacement items", function()
        expect(bag.cost).toBe(400)
        expect(bag.deposit).toBe(20)
        t:post(bag, 3, 0)
        expect(t.review).toBeFalsy()
        t:post(bag, 3, 600)
        deposit = 21
        t:confirm()
        expect(post).toBe(0)
        deposit = 20
        t:post(bag, 3, 600)
        slot = { link = wolf, guid = "replacement" }
        t:confirm()
        expect(post).toBe(0)
    end)

    it("confirms the warning, rechecks fees and records the lost deposit once", function()
        t:post(bag, 3, 600)
        t:confirm()
        expect(post).toBe(1)
        expect(confirm).toBe(0)
        expect(t.review.warning).toBeTruthy()
        t:confirm()
        expect(confirm).toBe(1)
        expect(t.pending).toBeTruthy()
        t:event("AUCTION_HOUSE_AUCTION_CREATED", 80)
        expect(t.pending).toBeFalsy()
        expect(t:history().listings[80].deposit).toBe(20)
        local listing = t:owned()[1]
        t:cancel(listing)
        fee = 100
        t:confirm()
        expect(cancel).toBe(0)
        t:cancel(listing)
        t:confirm()
        expect(cancel).toBe(1)
        t:event("AUCTION_CANCELED", 80)
        t:event("AUCTION_CANCELED", 80)
        expect(t:history().lost).toBe(20)
        expect(t.pending).toBeFalsy()
    end)
end)

it("requires a fresh exact quote and a matching commodity purchase event", function()
    local port = {
        clock = GetServerTime,
        cash = GetMoney,
        character = UnitGUID,
        ready = function()
            return true
        end,
    }
    local t = addon.newTrading(port, addon.market, function() end)
    -- A commodity quote is never authority to spend without an exact total and a second click.
    local quoteLeft, requests, purchases, withdrawn = 8, 0, 0, 0
    port.requestQuote = function(id, n)
        expect(id).toBe(42)
        expect(n).toBe(3)
        requests = requests + 1
    end
    port.cancelQuote = function()
        withdrawn = withdrawn + 1
    end
    port.quoteTime = function()
        return quoteLeft
    end
    port.buyCommodity = function(id, n)
        expect(id).toBe(42)
        expect(n).toBe(3)
        purchases = purchases + 1
    end
    local mat = { link = "item:42", commodity = 42, available = 5, cost = 10 }
    mat.purchased = true
    t:quote(mat, 3, "materials")
    expect(requests).toBe(0)
    mat.purchased = nil
    t:quote(mat, 6, "dip")
    expect(requests).toBe(0)
    t:quote(mat, 3, "dip")
    t:event("COMMODITY_PRICE_UPDATED", 10, 40)
    expect(t.review).toBeFalsy()
    expect(withdrawn).toBe(1)
    t:quote(mat, 3, "dip")
    t:event("COMMODITY_PRICE_UPDATED", 10, 30)
    expect(t.review).toBeTruthy()
    expect(purchases).toBe(0)
    quoteLeft = 0
    t:confirm()
    expect(t.review).toBeFalsy()
    expect(purchases).toBe(0)
    quoteLeft = 5
    t:quote(mat, 3, "dip")
    t:event("COMMODITY_PRICE_UPDATED", 10, 30)
    t:confirm()
    t:confirm()
    expect(purchases).toBe(1)
    expect(t.review).toBeFalsy()
    expect(t.spent).toBe(0)
    t:event("COMMODITY_PURCHASED", 42, 4)
    expect(t.pending).toBeTruthy()
    t:event("COMMODITY_PURCHASED", 42, 3)
    expect(t.bought).toBe(3)
    expect(t.spent).toBe(30)
    expect(t.pending).toBeFalsy()
end)

it("permits ledger reads but no buying by command", function()
    start()
    trading:confirm()
    frame:OnEvent("AUCTION_HOUSE_PURCHASE_COMPLETED", 99)
    run("buy 99", "/goldmaker")
    run("ledger", "Bought 1")
    expect(bids).toBe(1)
end)

it("uses the native argument order for gear and commodity stacks", function()
    -- Exercise native argument order for both selling paths without a live auction house.
    local adapter = addon.blizzardTrading()
    NUM_BAG_SLOTS = 0
    Enum = { ItemCommodityStatus = { Item = 1, Commodity = 2 } }
    ItemLocation = {
        CreateFromBagAndSlot = function(_, bagIndex, slotIndex)
            expect(bagIndex).toBe(0)
            expect(slotIndex).toBe(1)
            return "location"
        end,
    }
    local stack = 1
    C_Container = {
        GetContainerNumSlots = function()
            return 1
        end,
        GetContainerItemInfo = function()
            return { stackCount = stack, hyperlink = wolf, itemID = 123 }
        end,
    }
    function C_Item.GetItemGUID(loc)
        expect(loc).toBe("location")
        return "guid"
    end
    function C_Item.GetItemInfoInstant()
        return 123, nil, nil, "INVTYPE_HEAD"
    end
    function ah.IsSellItemValid(loc, displayError)
        return loc == "location" and displayError == false
    end
    function ah.GetItemCommodityStatus()
        return stack == 1 and 1 or 2
    end
    function ah.CalculateItemDeposit(loc, duration, n)
        expect(loc).toBe("location")
        expect(duration).toBe(2)
        expect(n).toBe(1)
        return 12
    end
    function ah.PostItem(loc, duration, n, bid, buyout)
        expect(loc).toBe("location")
        expect(duration).toBe(2)
        expect(n).toBe(1)
        expect(bid).toBeNil()
        expect(buyout).toBe(100)
        return true
    end
    function ah.CalculateCommodityDeposit(id, duration, n)
        expect(id).toBe(123)
        expect(duration).toBe(1)
        expect(n).toBe(8)
        return 6
    end
    function ah.PostCommodity(loc, duration, n, unit)
        expect(loc).toBe("location")
        expect(duration).toBe(1)
        expect(n).toBe(8)
        expect(unit).toBe(25)
        return false
    end
    local single = adapter.bags()[1]
    expect(adapter.deposit(single, 2)).toBe(12)
    expect(adapter.post(single, 2, 100)).toBe(true)
    stack = 8
    local bundle = adapter.bags()[1]
    expect(adapter.deposit(bundle, 1)).toBe(6)
    expect(adapter.post(bundle, 1, 25)).toBe(false)
end)

describe("saving a gear purchase plan", function()
    local function review()
        item.target, item.resale, item.scenario = 850, "suffix", { kind = "Peer asks" }
        item.posts = { deposit = 123 }
        trading:buy({
            item = item,
            id = 99,
            link = wolf,
            price = 400,
            target = 850,
            competitor = 900,
            expires = now + 12,
            valid = function()
                return true
            end,
        }, "suffix")
    end

    it("records the reviewed terms only after the matching server confirmation", function()
        review()
        local reviewed = now
        item.target, item.scenario.kind, item.posts.deposit = 700, "Next ask", 1
        trading:confirm()
        expect(next(trading:history().costs)).toBeNil()
        now = now + 4
        frame:OnEvent("AUCTION_HOUSE_PURCHASE_COMPLETED", 99)
        local lot = trading:history().costs[addon.variant(wolf)][1]
        expect(lot.plan.at).toBe(reviewed)
        expect(lot.plan.price).toBe(850)
        expect(lot.plan.basis).toBe("Peer asks")
        expect(lot.plan.competitor).toBe(900)
        expect(lot.plan.deposit).toBe(123)
        expect(lot.paid).toBe(400)
    end)

    it("discards a canceled review without creating inventory", function()
        review()
        trading:discard()
        frame:OnEvent("AUCTION_HOUSE_PURCHASE_COMPLETED", 99)
        expect(next(trading:history().costs)).toBeNil()
    end)
end)
