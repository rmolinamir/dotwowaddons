local addon = {}
assert(loadfile("src/goldmaker/src/Application/LiveCheck.lua"))("goldmaker", addon)

describe("live selection checks", function()
    it("checks only after navigation settles and limits new requests", function()
        local live = addon.newLiveCheck()
        local a, b = { key = "a" }, { key = "b" }
        expect(live:due(a, 1)).toBeFalsy()
        expect(live:due(a, 0.5)).toBeFalsy()
        expect(live:due(b, 1)).toBeFalsy()
        expect(live:due(b, 0.8)).toBeTruthy()
        expect(live:due(a, 0.1)).toBeFalsy()
        expect(live:due(a, 1)).toBeFalsy()
        expect(live:due(a, 1)).toBeTruthy()
    end)

    it("waits for a review to close and ignores a repainted price", function()
        local live = addon.newLiveCheck()
        local item = { commodity = 123 }
        live:due(item, 0)
        expect(live:due(item, 5, true)).toBeFalsy()
        expect(live:due(item, 0.5)).toBeFalsy()
        expect(live:due(item, 0.3)).toBeTruthy()
        expect(live:due({ commodity = 123, cost = 100 }, 14)).toBeFalsy()
        expect(live:due(item, 1)).toBeTruthy()
        item.purchased = true
        expect(live:due(item, 30)).toBeFalsy()
    end)
end)
