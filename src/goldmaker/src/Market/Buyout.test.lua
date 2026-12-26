local addon = {}
for _, name in ipairs({ "Variant", "Buyout" }) do
    assert(loadfile("src/goldmaker/src/Market/" .. name .. ".lua"))("goldmaker", addon)
end
local wolf = "item:123::::::::60:::2:1:12721:"

it("checks the original quoted price even if both source rows change", function()
    local live = { itemLink = wolf, quantity = 1, buyoutAmount = 300 }
    live.auctionID = 123
    live.containsOwnerItem = false
    live.containsAccountItem = false
    local search = {
        item = { link = wolf, cost = 300 },
        api = {
            results = function()
                return { live }
            end,
        },
    }
    local quote = addon.findBuyout(search, {}, 100)
    expect(quote.expires).toBe(115)
    expect(quote.valid()).toBe(true)
    live.buyoutAmount = 400
    search.item.cost = 400
    expect(quote.valid()).toBe(false)
end)
