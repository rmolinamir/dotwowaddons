local now, cash, ready = 100 * 86400, 500, true
function GetServerTime()
    return now
end
function GetMoney()
    return cash
end
function UnitGUID()
    return "tester"
end
local ah = C_AuctionHouse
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
    assert(id == 123)
    return key
end
function ah.SendSearchQuery() end
local bids = 0
function ah.PlaceBid(id, price)
    assert(id == 99 and price == 400)
    bids = bids + 1
end
local scan, t = addon.scan, addon.trading
local item = { link = wolf, cost = 400 }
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
local function start()
    now = now + 2
    rows = { live() }
    scan:check(item, function(quote)
        t:buy(quote, "suffix")
    end)
    assert(not t.review)
    frame:OnEvent("ITEM_SEARCH_RESULTS_UPDATED", key)
end
cash = 399
start()
assert(not t.review and t.message == "Insufficient funds.")
cash = 500
start()
assert(t.review and bids == 0)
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
    assert(t.review)
    rows[1][field] = value
    t:confirm()
    assert(not t.review and bids == 0)
end
start()
cash = 5
t:confirm()
cash = 500
start()
now = now + 16
frame:OnUpdate()
assert(not t.review)
start()
ready = false
t:confirm()
ready = true
assert(bids == 0)
start()
t:confirm()
t:confirm()
assert(bids == 1 and t.bought == 0 and t.spent == 0)
frame:OnEvent("AUCTION_HOUSE_PURCHASE_COMPLETED", 777)
assert(t.pending and t.bought == 0)
frame:OnEvent("AUCTION_HOUSE_SHOW_ERROR", 1)
assert(not t.pending and t.spent == 0)
start()
t:confirm()
frame:OnEvent("AUCTION_HOUSE_PURCHASE_COMPLETED", 99)
frame:OnEvent("AUCTION_HOUSE_PURCHASE_COMPLETED", 99)
assert(t.bought == 1 and t.spent == 400 and bids == 2 and item.purchased)
assert(t:history().costs[addon.variant(wolf)][1].price == 400)
item.purchased = nil
start()
frame:OnEvent("AUCTION_HOUSE_CLOSED")
t:confirm()
assert(bids == 2 and not t.review)
local slot = { link = wolf, guid = "a", bag = 0, slot = 1 }
local post, confirm, cancel = 0, 0, 0
local deposit = 20
local fee = 0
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
        assert(duration == 3 and price == 600)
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
        assert(id == 80)
        cancel = cancel + 1
    end,
}
t = addon.newTrading(port, addon.market, function() end)
local bag = t:bags(3)[1]
assert(bag.cost == 400 and bag.deposit == 20)
t:post(bag, 3, 0)
assert(not t.review)
t:post(bag, 3, 600)
deposit = 21
t:confirm()
assert(post == 0)
deposit = 20
t:post(bag, 3, 600)
slot = { link = wolf, guid = "replacement" }
t:confirm()
assert(post == 0)
slot = bag
t:post(bag, 3, 600)
t:confirm()
assert(post == 1 and confirm == 0 and t.review.warning)
t:confirm()
assert(confirm == 1 and t.pending)
t:event("AUCTION_HOUSE_AUCTION_CREATED", 80)
assert(not t.pending and t:history().listings[80].deposit == 20)
local listing = t:owned()[1]
t:cancel(listing)
fee = 100
t:confirm()
assert(cancel == 0)
t:cancel(listing)
t:confirm()
assert(cancel == 1)
t:event("AUCTION_CANCELED", 80)
t:event("AUCTION_CANCELED", 80)
assert(t:history().lost == 20 and not t.pending)

-- A commodity quote is never authority to spend without an exact total and a second click.
local quoteLeft, requests, purchases, withdrawn = 8, 0, 0, 0
port.requestQuote = function(id, n)
    assert(id == 42 and n == 3)
    requests = requests + 1
end
port.cancelQuote = function()
    withdrawn = withdrawn + 1
end
port.quoteTime = function()
    return quoteLeft
end
port.buyCommodity = function(id, n)
    assert(id == 42 and n == 3)
    purchases = purchases + 1
end
local mat = { link = "item:42", commodity = 42, available = 5, cost = 10 }
t:quote(mat, 6, "dip")
assert(requests == 0)
t:quote(mat, 3, "dip")
t:event("COMMODITY_PRICE_UPDATED", 10, 40)
assert(not t.review and withdrawn == 1)
t:quote(mat, 3, "dip")
t:event("COMMODITY_PRICE_UPDATED", 10, 30)
assert(t.review and purchases == 0)
quoteLeft = 0
t:confirm()
assert(not t.review and purchases == 0)
quoteLeft = 5
t:quote(mat, 3, "dip")
t:event("COMMODITY_PRICE_UPDATED", 10, 30)
t:confirm()
t:confirm()
assert(purchases == 1 and not t.review and t.spent == 0)
t:event("COMMODITY_PURCHASED", 42, 4)
assert(t.pending)
t:event("COMMODITY_PURCHASED", 42, 3)
assert(t.bought == 3 and t.spent == 30 and not t.pending)

-- The same confirmation button must not issue a command via chat.
run("buy 99", "/goldmaker")
run("ledger", "Bought 1")
assert(bids == 2)
