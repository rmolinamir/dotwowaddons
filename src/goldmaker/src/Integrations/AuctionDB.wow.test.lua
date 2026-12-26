it("merges exact daily lows without importing them and falls back to local history", function()
    day = 133
    local db = addon.market()
    local historyKey = "123:12721"
    local points = {
        { 129 * 86400, 800, 880, 1, 1 },
        { 130 * 86400, 900, 990, 1, 1 },
        { 131 * 86400, 1000, 1100, 1, 1 },
        { 133 * 86400, 1, 1, 1, 1 },
        { 99 * 86400, 1, 1, 1, 1 },
    }
    AuctionDB = {
        SuffixKey = function(_, link)
            return addon.variant(link)
        end,
        DailyHistory = function(_, k, house)
            expect(house).toBe("Horde")
            return k == historyKey and points or {}
        end,
    }
    if os.getenv("AUCTIONDB_HISTORY") then
        -- Optional compatibility check against an external AuctionDB source checkout.
        WOW_PROJECT_ID = 18
        AuctionDB = { Listen = function() end }
        function AuctionDB:SavedHouse(house)
            expect(house).toBe("Horde")
            local encoded = {}
            for i, p in ipairs(points) do
                encoded[i] = table.concat(p, ",")
            end
            return { items = {}, daily = { [historyKey] = table.concat(encoded, " ") } }
        end
        assert(loadfile(os.getenv("AUCTIONDB_HISTORY")))("AuctionDB", AuctionDB)
        expect(AuctionDB:SuffixKey(wolf)).toBe(historyKey)
    end
    run("value " .. wolf, "includes AHDB asks")
    run("value " .. wolf, "median daily low 0g 9s 0c")
    run("value " .. bear, "0 prior ask days")
    expect(next(db.items)).toBeFalsy()
    db.items[historyKey] = { asks = { [130] = 400 }, sales = {} }
    run("value " .. wolf, "3 prior ask days")
    run("value " .. wolf, "median daily low 0g 8s 0c")
    AuctionDB.DailyHistory = function()
        error("not ready")
    end
    run("value " .. wolf, "1 prior ask days")
end)

it("keeps neutral observations separate from faction asks", function()
    day = 133
    local db = addon.market()
    local historyKey = "123:12721"
    db.items[historyKey] = { asks = { [130] = 400 }, sales = {} }
    function UnitFactionGroup(unit)
        if unit == "player" then
            return faction
        end
    end
    frame:OnEvent("AUCTION_HOUSE_SHOW")
    expect(addon.market().house).toBe("Neutral")
    run("value " .. wolf, "0 prior ask days")
    frame:OnEvent("AUCTION_HOUSE_CLOSED")
    expect(addon.market()).toBe(db)
end)
