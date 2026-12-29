local function scanMarket()
    local now = 100 * 86400
    function GetServerTime()
        return now
    end
    local scan = addon.scan
    expect(registered.REPLICATE_ITEM_LIST_UPDATE).toBeTruthy()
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
        expect(i >= 0).toBeTruthy()
        expect(i < 501).toBeTruthy()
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
    expect(requests).toBe(1)
    frame:OnEvent("REPLICATE_ITEM_LIST_UPDATE")
    frame:OnUpdate()
    expect(reads).toBe(250)
    expect(scan.busy).toBeTruthy()
    expect(scan.data).toBeFalsy()
    frame:OnUpdate()
    frame:OnUpdate()
    expect(reads).toBe(501)
    now = now + 2
    frame:OnUpdate()
    frame:OnUpdate()
    expect(frame.OnUpdate).toBeFalsy()
    expect(scan.show).toBeTruthy()
    expect(scan.busy).toBeFalsy()
    local data = scan.data
    return scan, data, db, function(seconds)
        now = now + seconds
    end
end

it("batches replication, ranks both strategies and respects cooldown", function()
    local _, data, db = scanMarket()
    local another = wolf:gsub("item:123", "item:456")
    expect(data.count).toBe(501)
    expect(data.missing).toBe(1)
    expect(#data.vendor).toBe(4)
    expect(data.vendor[1].link).toBe(another)
    expect(data.vendor[1].margin).toBe(41)
    expect(#data.suffix).toBe(3)
    expect(data.suffix[1].link).toBe(wolf)
    -- The 100c sale median remains visible, but the next copy costs just 20c.
    expect(data.suffix[1].value).toBe(100)
    expect(data.suffix[1].target).toBe(20)
    expect(data.suffix[1].margin).toBe(4)
    expect(db.items[addon.variant(wolf)].asks[100]).toBe(15)
    run("status", "Scanned 501")
    run("scan", "cooldown")
    run("suffix", "3 variants")
    run("search", "Latest item search")
    run("results", "Scan results")
end)

it("rechecks ownership, price and suffix while keeping the queue on timeout", function()
    local scan, data, db, advance = scanMarket()
    local ah = C_AuctionHouse
    key.itemID = 123
    function ah.MakeItemKey(id)
        expect(id).toBe(123)
        return key
    end
    function ah.SendSearchQuery(k, _, separate)
        expect(k).toBe(key)
        expect(separate).toBeTruthy()
    end
    addon.manualSale(db, addon.variant(wolf), 300, wolf)
    expect(addon.results("suffix").items[1].sales).toBe(4)
    addon.undoSale(db)
    expect(addon.results("suffix").items[1].sales).toBe(3)
    local deal = data.suffix[1]
    run("check suffix 1", "Checking listing")
    scan:searched({ itemID = 888 })
    expect(scan.busy).toBeTruthy()
    rows = { auction(wolf, 1, 16), auction(bear, 1, 15), auction(wolf, 1, 15) }
    rows[3].containsAccountItem = true
    frame:OnEvent("ITEM_SEARCH_RESULTS_UPDATED", key)
    run("status", "not confirmed")
    expect(scan.data).toBe(data)
    expect(scan.show).toBeTruthy()
    advance(1)
    rows[3].containsAccountItem = false
    scan:check(deal)
    frame:OnEvent("ITEM_SEARCH_RESULTS_UPDATED", key)
    run("status", "Price confirmed")
    advance(1)
    scan:check(deal)
    advance(16)
    frame:OnUpdate()
    run("status", "timed out")
end)

it("retains the previous snapshot when replication arrives at the deadline before a tick", function()
    local scan, data, _, advance = scanMarket()
    advance(900)
    run("scan", "Waiting")
    advance(120)
    frame:OnEvent("REPLICATE_ITEM_LIST_UPDATE")
    run("status", "No response")
    expect(scan.busy).toBeFalsy()
    expect(scan.preview).toBeNil()
    expect(scan.data).toBe(data)
end)

it("preserves the prior scan on stop or timeout and clears it on close", function()
    local scan, data, _, advance = scanMarket()
    advance(900)
    run("scan", "Waiting")
    run("stop", "Stopped")
    frame:OnEvent("REPLICATE_ITEM_LIST_UPDATE")
    expect(frame.OnUpdate).toBeFalsy()
    expect(scan.data).toBe(data)
    advance(900)
    run("scan", "Waiting")
    advance(121)
    frame:OnUpdate()
    run("status", "No response")
    expect(scan.data).toBe(data)
    advance(900)
    run("scan", "Waiting")
    frame:OnEvent("AUCTION_HOUSE_CLOSED")
    frame:OnEvent("REPLICATE_ITEM_LIST_UPDATE")
    expect(scan.busy).toBeFalsy()
    expect(scan.show).toBeFalsy()
    expect(scan.data).toBeFalsy()
    expect(frame.OnUpdate).toBeFalsy()
end)

it("removes purchased listings and their confirmation across all strategies", function()
    local scan = addon.scan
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
    scan.message = "Price confirmed. Verify before buying."
    scan:purchased({ link = wolf, quote = { item = purchased, competitor = 23 } })
    expect(scan.message).toBeNil()
    expect(scan.data.prices[variant]).toBe(23)
    expect(#scan.data.vendor).toBe(0)
    expect(#scan.data.dip).toBe(0)
    expect(#scan.data.suffix).toBe(0)
end)

it("converts a commodity stack total to a unit price", function()
    local ah = C_AuctionHouse
    ah.ReplicateItems = function() end
    ah.GetNumReplicateItems = function()
        return 1
    end
    ah.GetReplicateItemLink = function()
        return "item:42"
    end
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
    expect(mat.buyoutAmount).toBe(25)
    expect(mat.available).toBe(4)
    expect(mat.commodity).toBe(42)
end)

describe("full commodity scan", function()
    it("combines low stacks across batches and shares the same quantity with dip and vendor", function()
        addon.house = "Horde"
        addon.opportunities = addon.newOpportunities({
            reference = function()
                return { price = 50 }
            end,
            unitsSold = function(id)
                if id == 42 then
                    return 70
                end
            end,
        })
        local function listing(id, price, units)
            return {
                itemLink = "item:" .. id,
                commodity = id,
                available = units,
                buyoutAmount = price,
                vendor = 25,
                quantity = 1,
            }
        end
        local offers = {
            [0] = listing(42, 27, 50),
            [1] = listing(42, 20, 3),
            [2] = listing(17, 90, 2),
            [250] = listing(42, 20, 2),
        }
        local scan = addon.newScanner(function()
            return {
                request = function() end,
                count = function()
                    return 251
                end,
                read = function(index)
                    return offers[index]
                end,
            }
        end, function() end)
        scan:start()
        scan:received()
        for _ = 1, 3 do
            scan:tick()
        end
        expect(scan.busy).toBeFalsy()
        local first = scan.data.materials[1]
        expect(first.commodity).toBe(42)
        expect(first.net).toBe(47)
        expect(first.available).toBe(5)
        expect(first.levels[2].units).toBe(50)
        expect(scan.data.dip[1].available).toBe(5)
        expect(scan.data.vendor[1].available).toBe(5)
        scan:purchased({ link = first.link, quote = { item = first } })
        expect(#scan.data.materials).toBe(1)
        expect(scan.data.materials[1].commodity).toBe(17)
        expect(#scan.data.dip).toBe(0)
        expect(#scan.data.vendor).toBe(0)
    end)
end)

it("reports the retained scan after a purchase without repeating the price check", function()
    local scan = addon.scan
    run("status", "No scan.")
    scan.data = { count = 10, missing = 2, prices = {}, vendor = {}, suffix = {}, dip = {}, destroy = {} }
    scan.message = "Price confirmed."
    scan:purchased({ link = wolf, quote = { item = { cost = 300 } } })
    expect(scan.message).toBeNil()
    run("status", "Scanned 10 listings. 2 incomplete.")
end)
