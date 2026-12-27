local function scanThreeDays()
    frame:OnEvent("AUCTION_HOUSE_SHOW")
    local db = addon.market()
    for d = 100, 102 do
        day = d
        rows = {
            auction(wolf, 1, 900),
            auction(wolf, 1, 800),
            auction(bear, 1, 100),
            auction(wolf, 1, 1),
            auction(wolf, 2, 2),
        }
        rows[4].containsAccountItem = true
        frame:OnEvent("ITEM_SEARCH_RESULTS_UPDATED", key)
        frame:OnEvent("ITEM_SEARCH_RESULTS_UPDATED", key)
    end
    day = 103
    rows[1].buyoutAmount = 400
    return db
end

it("deduplicates scans and never treats an ask as a sale", function()
    local db = scanThreeDays()
    day = 102
    local _, priorDays = addon.samples(db, "123:12721")
    expect(#priorDays).toBe(2)
    day = 103
    local log = run("suffix", "50% of prior low median")
    expect(log).toContain("median daily low 0g 8s 0c")
    expect(log).toContain("Prior low")
    expect(log).toContain("0 sales")
    expect(log).not_.toContain("median sold")
end)

local function recordSales()
    Enum = { AuctionStatus = { Sold = 1 } }
    function C_AuctionHouse.GetOwnedAuctions()
        return {
            {
                auctionID = 11,
                status = 1,
                itemLink = wolf,
                quantity = 1,
                bidAmount = 1000,
                buyoutAmount = 1000,
            },
            {
                auctionID = 12,
                status = 0,
                itemLink = wolf,
                quantity = 1,
                bidAmount = 300,
                buyoutAmount = 300,
            },
            { auctionID = 13, status = 1, itemLink = wolf, quantity = 1, buyoutAmount = 300 },
        }
    end
    frame:OnEvent("OWNED_AUCTIONS_UPDATED")
    frame:OnEvent("OWNED_AUCTIONS_UPDATED")
    run("value " .. wolf, "1 sale")
    run("sold 1200 " .. wolf, "need 3 sales")
    run("sold 1000000 " .. wolf, "median sold 0g 12s 0c")
    run("value " .. bear, "0 sales")
end

it("deduplicates auction events and preserves sales estimates when TSM fails", function()
    scanThreeDays()
    recordSales()
    local calls = 0
    TSM_API = {
        GetCustomPriceValue = function(expr, item)
            calls = calls + 1
            expect(item).toBe("i:123")
            if expr == "dbmarket" then
                return 600
            end
            if expr == "10000 * dbregionsalerate" then
                return 1250
            end
        end,
    }
    local log = run("suffix", "after 5% +0g 3s 60c")
    expect(calls).toBe(2)
    expect(log).toContain("median sold 0g 12s 0c")
    expect(log).toContain("Next ask 0g 8s 0c")
    expect(log).toContain("2.00x base")
    expect(log).toContain("12.50%")
    TSM_API.GetCustomPriceValue = function()
        error("not ready")
    end
    run("suffix", "after 5% +0g 3s 60c")
end)

it("undoes once, isolates markets and expires old records", function()
    local db = scanThreeDays()
    recordSales()
    run("undo", "Removed")
    run("undo", "No manual")
    run("sold 0 " .. wolf, "COPPER")
    run("value " .. wolf, "2 sales")
    frame:OnEvent("AUCTION_HOUSE_CLOSED")
    realm = "Other"
    run("value " .. wolf, "0 sales")
    realm, faction = "Test", "Alliance"
    run("value " .. wolf, "0 sales")
    faction = "Horde"
    day = 133
    run("value " .. wolf, "0 sales / 0 prior ask days")
    expect(next(db.items)).toBeFalsy()
end)
