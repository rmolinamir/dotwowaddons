local addon = {}
assert(loadfile("src/goldmaker/src/Market/History.lua"))("goldmaker", addon)

it("deduplicates sales without a pricing provider or client", function()
    local db = addon.prepareMarket({ items = {} }, 10, "Horde")
    local sale = addon.storeSale(db, "123", 250, 7, "item:123")
    expect(sale.price).toBe(250)
    expect(addon.storeSale(db, "123", 900, 7, "item:123")).toBeNil()
    expect(db.items["123"].sales[7].price).toBe(250)
end)

it("compares complete prior hours and expires old lows", function()
    local db = {}
    local dip = { key = "42", cost = 310 }
    addon.recordDips(db, { dip }, 0)
    dip.cost = 400
    addon.recordDips(db, { dip }, 3600)
    expect(dip.previousHour).toBe(310)
    dip.cost = 500
    addon.recordDips(db, { dip }, 7200)
    expect(dip.previousDay).toBe(310)
    expect(dip.previousHour).toBe(400)
    addon.recordDips(db, { dip }, 30 * 3600)
    expect(dip.previousHour).toBeFalsy()
    expect(dip.previousDay).toBeFalsy()
end)

it("deduplicates auction IDs across rolls and reads old sales before building the index", function()
    local db = addon.prepareMarket(
        { items = { wolf = { asks = {}, sales = { [9] = { day = 10, price = 250 } } } } },
        10,
        "Horde"
    )
    expect(addon.storeSale(db, "bear", 900, 9, "item:123")).toBeNil()
    addon.prepareMarket(db, 40, "Horde")
    expect(addon.storeSale(db, "bear", 900, 9, "item:123")).toBeTruthy()
end)
