describe("commodity depth", function()
    it("merges stacks at equal prices and retains the cheapest three levels in any order", function()
        local levels = {}
        for _, price in ipairs({ 31, 21, 44, 20, 21, 60, 31, 20 }) do
            addon.addLevel(levels, price, 5)
        end
        expect(#levels).toBe(3)
        expect(levels[1].price).toBe(20)
        expect(levels[2].price).toBe(21)
        expect(levels[3].price).toBe(31)
        for _, level in ipairs(levels) do
            expect(level.units).toBe(10)
        end
    end)

    it("limits one day of local sales to affordable units at the lowest price", function()
        local item = { cost = 25, available = 20, regional = 5000 }
        expect(addon.dayQuantity(item, 100)).toBeNil()
        item.soldUnits = 39
        expect(addon.dayQuantity(item, 400)).toBe(5)
        expect(addon.dayQuantity(item, 99)).toBe(3)
        expect(addon.dayQuantity(item, 0)).toBe(0)
        expect(addon.dayQuantity(item, nil)).toBeNil()
        item.available = 2
        expect(addon.dayQuantity(item, 500)).toBe(2)
    end)

    it("shows supply even without a price provider or confirmed sales", function()
        local pricing = addon.newPricing({
            reference = function()
                return {}
            end,
        })
        local row = pricing.material(
            addon.market(),
            { commodity = 42, itemLink = "item:42" },
            { { price = 30, units = 15 } }
        )
        expect(row.available).toBe(15)
        expect(row.soldUnits).toBeNil()
        expect(row.regional).toBeNil()
        addon.scan.show = true
        addon.scan.data = { materials = { row } }
        run("materials", "15 at 0g 0s 30c / Sold 7d —")
    end)

    it("filters displayed names literally and accepts an exact item ID", function()
        local item = { commodity = 2589, link = "|Hitem:2589|h[Linen Cloth]|h" }
        expect(addon.matchesMaterial(item, "LINEN")).toBeTruthy()
        expect(addon.matchesMaterial(item, "2589")).toBeTruthy()
        expect(addon.matchesMaterial(item, "258")).toBeFalsy()
        expect(addon.matchesMaterial(item, ".*")).toBeFalsy()
    end)

    it("reads optional regional daily units without confusing them with sale rate", function()
        expect(addon.regionalVolume("42")).toBeNil()
        TSM_API = {
            GetCustomPriceValue = function()
                error("offline")
            end,
        }
        expect(addon.regionalVolume("42")).toBeNil()
        TSM_API.GetCustomPriceValue = function(expr, id)
            expect(expr).toBe("100 * dbregionsoldperday")
            expect(id).toBe("i:42")
            return 12345
        end
        expect(addon.regionalVolume("42")).toBe(123.45)
    end)
end)

describe("tracked material turnover", function()
    local book, trade, row
    beforeEach(function()
        book = addon.ledger.forCharacter(addon.market(), "seller")
        trade = { link = "item:42", price = 15, charge = 4, item = { commodity = 42, quantity = 20 } }
        row = { auctionID = 80, itemKey = { itemID = 42 }, status = 1, quantity = 20, bidAmount = 300 }
        addon.ledger.post(book, 80, trade)
    end)
    it("counts each matched stack once across the last seven complete days", function()
        addon.ledger.settle(book, { row, row }, 1, "Horde", day)
        expect(addon.unitsSold(book, 42, day)).toBeNil()
        expect(addon.unitsSold(book, 42, day + 1)).toBe(20)
        expect(addon.unitsSold(book, 42, day + 7)).toBe(20)
        expect(addon.unitsSold(book, 42, day + 8)).toBeNil()
        expect(addon.unitsSold(book, 43, day + 1)).toBeNil()
        expect(addon.unitsSold(addon.ledger.forCharacter(addon.market(), "other"), 42, day + 1)).toBeNil()
    end)
    it("excludes missing, expired, mismatched and partially observed stacks", function()
        addon.ledger.settle(book, {}, 1, "Horde", day)
        addon.ledger.returnListing(book, 80, day)
        for _, change in ipairs({ { quantity = 5 }, { bidAmount = 200 }, { itemKey = { itemID = 99 } } }) do
            addon.ledger.post(book, 80, trade)
            for name, value in pairs(change) do
                local original = row[name]
                row[name] = value
                addon.ledger.settle(book, { row }, 1, "Horde", day)
                row[name] = original
            end
        end
        expect(addon.unitsSold(book, 42, day + 1)).toBeNil()
    end)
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
