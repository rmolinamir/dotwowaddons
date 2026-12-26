local now = 100 * 86400
function GetServerTime()
    return now
end
local scan = addon.scan
assert(registered.REPLICATE_ITEM_LIST_UPDATE)
run("scan", "Open the auction house")
frame:OnEvent("AUCTION_HOUSE_SHOW")
run("scan", "unavailable")
local ah = C_AuctionHouse
local requests, reads = 0, 0
local another = wolf:gsub("item:123", "item:456")
local sample = {
    { wolf, 20 },
    { another, 10 },
    { wolf, 15 },
    { bear, 90 },
    { wolf, 1, "mine" },
    { wolf, 0 },
    { wolf, 2, nil, 2 },
    { wolf, 3, nil, 1, "alt" },
    { wolf, 4, nil, 1, nil, "" },
    { false, 1 },
    { bear, 40 },
}
function ah.ReplicateItems()
    requests = requests + 1
end
function ah.GetNumReplicateItems()
    return 501
end
function ah.GetReplicateItemInfo(i)
    assert(i >= 0 and i < 501)
    reads = reads + 1
    local r = sample[i + 1] or { wolf, 0 }
    return nil, nil, r[4] or 1, nil, nil, nil, nil, nil, nil, r[2], nil, nil, nil, r[3], r[5], 0, i + 1
end
function ah.GetReplicateItemLink(i)
    if i == 10 and now == 100 * 86400 then
        return nil
    end
    return sample[i + 1][1] or nil
end
function C_Item.GetItemInfoInstant(i)
    if type(i) == "string" then
        return 123, nil, nil, "INVTYPE_HEAD"
    end
    return i, nil, nil, sample[i][6] or "INVTYPE_HEAD"
end
local ready = false
function ah.IsThrottledMessageSystemReady()
    return ready
end
run("scan", "busy")
ready = true
local db = addon.market()
for i = 1, 3 do
    addon.sale(db, addon.variant(wolf), 100, i, wolf)
end
run("scan", "Waiting")
run("scan", "Waiting")
assert(requests == 1)
frame:OnEvent("REPLICATE_ITEM_LIST_UPDATE")
frame:OnUpdate()
assert(reads == 250 and scan.busy and not scan.data)
frame:OnUpdate()
frame:OnUpdate()
assert(reads == 501)
now = now + 2
frame:OnUpdate()
frame:OnUpdate()
assert(not frame.OnUpdate and scan.show and not scan.busy)
local data = scan.data
assert(data.count == 501 and data.missing == 1 and #data.vendor == 4)
assert(data.vendor[1].link == another and data.vendor[1].margin == 41)
assert(#data.suffix == 3 and data.suffix[1].link == wolf and data.suffix[1].margin == 80)
assert(db.items[addon.variant(wolf)].asks[100] == 15)
run("status", "Scanned 501")
run("scan", "cooldown")
run("suffix", "3 variants")
run("search", "Latest item search")
run("results", "Scan results")
key.itemID = 123
function ah.MakeItemKey(id)
    assert(id == 123)
    return key
end
function ah.SendSearchQuery(k, _, separate)
    assert(k == key and separate)
end
addon.manualSale(db, addon.variant(wolf), 300, wolf)
assert(addon.results("suffix").items[1].sales == 4)
addon.undoSale(db)
assert(addon.results("suffix").items[1].sales == 3)
local deal = data.suffix[1]
run("check suffix 1", "Checking listing")
scan:searched({ itemID = 888 })
assert(scan.busy)
rows = { auction(wolf, 1, 16), auction(bear, 1, 15), auction(wolf, 1, 15) }
rows[3].containsAccountItem = true
frame:OnEvent("ITEM_SEARCH_RESULTS_UPDATED", key)
run("status", "not confirmed")
assert(scan.data == data and scan.show)
now = now + 1
rows[3].containsAccountItem = false
scan:check(deal)
frame:OnEvent("ITEM_SEARCH_RESULTS_UPDATED", key)
run("status", "Price confirmed")
now = now + 1
scan:check(deal)
now = now + 16
frame:OnUpdate()
run("status", "timed out")
now = now + 900
run("scan", "Waiting")
run("stop", "Stopped")
frame:OnEvent("REPLICATE_ITEM_LIST_UPDATE")
assert(not frame.OnUpdate and scan.data == data)
now = now + 900
run("scan", "Waiting")
now = now + 121
frame:OnUpdate()
run("status", "No response")
assert(scan.data == data)
now = now + 900
run("scan", "Waiting")
frame:OnEvent("AUCTION_HOUSE_CLOSED")
frame:OnEvent("REPLICATE_ITEM_LIST_UPDATE")
assert(not scan.busy and not scan.show and not scan.data and not frame.OnUpdate)

-- One purchase must not leave a second copy of that listing in another strategy.
local purchased = { link = wolf, cost = 15 }
local variant = addon.variant(wolf)
scan.data = {
    prices = { [variant] = 15 },
    vendor = { purchased },
    suffix = { { link = wolf, cost = 15 } },
    dip = { { link = wolf, cost = 15 } },
    destroy = {},
}
scan:purchased({ link = wolf, quote = { item = purchased, competitor = 23 } })
assert(
    scan.data.prices[variant] == 23
        and #scan.data.vendor == 0
        and #scan.data.dip == 0
        and #scan.data.suffix == 0
)
-- The replication feed gives a stack total. Show an exact unit price only.
function ah.GetReplicateItemInfo()
    return nil, nil, 4, nil, nil, nil, nil, nil, nil, 100, nil, nil, nil, nil, nil, 0, 42
end
function ah.MakeItemKey(id)
    return { itemID = id }
end
function ah.GetItemKeyInfo()
    return { isCommodity = true }
end
function C_Item.GetItemInfoInstant()
    return 42, nil, nil, ""
end
function C_Item.GetItemInfo()
    return "Cloth", "item:42", nil, nil, nil, nil, nil, 20, nil, nil, 12
end
local mat = addon.replication().read(0)
assert(mat.buyoutAmount == 25 and mat.available == 4 and mat.commodity == 42)
