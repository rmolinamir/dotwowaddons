describe("comparing scanned markets", function()
    it("keeps both scans across auction house visits", function()
        local now = GetServerTime()
        GetServerTime = function()
            return now
        end
        local price = 25
        addon.replication = function()
            return {
                request = function() end,
                count = function()
                    return 1
                end,
                read = function()
                    return { itemLink = wolf, buyoutAmount = price, resaleOnly = true }
                end,
            }
        end
        local function visit(house)
            addon.house = house
            addon.scan:start()
            addon.scan:received()
            addon.scan:tick()
            addon.scan:tick()
            addon.scan:close()
        end
        visit("Horde")
        run("markets " .. wolf, "Need a matching ask")
        price = 60
        now = now + 900
        visit("Neutral")
        local result = run("markets " .. wolf, "Horde (15m ago)  0g 0s 25c")
        expect(result).toContain("Neutral (0m ago)  0g 0s 60c")
        run("markets " .. bear, "Need a matching ask")
    end)
end)
