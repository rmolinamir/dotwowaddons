local addon = {}
for _, module in ipairs({ "Variant", "Settlement" }) do
    assert(loadfile("src/goldmaker/src/Market/" .. module .. ".lua"))("goldmaker", addon)
end

local sold = 1
local wolf = "item:123::::::::60:::2:1:12721:"
local bear = "item:123::::::::60:::2:1:12722:"

describe("owned sale evidence", function()
    local listing, row
    beforeEach(function()
        listing = { link = wolf, quantity = 1, price = 800 }
        row = {
            auctionID = 13,
            status = sold,
            quantity = 1,
            itemKey = { itemID = 123 },
            itemLink = wolf,
            bidAmount = 800,
            buyoutAmount = 800,
        }
    end)

    it("rejects a different roll even when the base ID and price match", function()
        row.itemLink = bear
        expect(addon.confirmedSale(row, sold, listing)).toBeFalsy()
    end)

    it("rejects a key that disagrees with the link, including untracked sales", function()
        row.itemKey.itemID = 234
        expect(addon.confirmedSale(row, sold, listing)).toBeFalsy()
        expect(addon.confirmedSale(row, sold)).toBeFalsy()
    end)

    it("requires the paid amount even when a listing has a known price", function()
        row.bidAmount = nil
        expect(addon.confirmedSale(row, sold, listing)).toBeFalsy()
    end)

    it("rejects a conflicting optional buyout", function()
        row.buyoutAmount = 801
        expect(addon.confirmedSale(row, sold, listing)).toBeFalsy()
    end)

    it("requires an item identity even for a previously tracked auction", function()
        row.itemLink, row.itemKey = nil, nil
        expect(addon.confirmedSale(row, sold, listing)).toBeFalsy()
    end)

    it("uses a known posted price when the client omits the buyout", function()
        row.buyoutAmount = nil
        expect(addon.confirmedSale(row, sold, listing)).toBeTruthy()
        expect(addon.confirmedSale(row, sold)).toBeFalsy()
    end)

    it("keeps a saved listing without a price unresolved", function()
        listing.price = nil
        expect(addon.confirmedSale(row, sold, listing)).toBeFalsy()
    end)

    it("rejects an absent auction ID", function()
        row.auctionID = nil
        expect(addon.confirmedSale(row, sold, listing)).toBeFalsy()
        expect(addon.confirmedSale(row, sold)).toBeFalsy()
    end)
end)
