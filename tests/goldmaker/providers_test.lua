-- Supply all external data directly. Neither TSM nor AHDB is installed.
local lows = { [97] = 600, [98] = 500, [99] = 700 }
local providerCalls = 0
addon.opportunities = addon.newOpportunities({
    search = function()
        return {
            rows = { auction(wolf, 1, 400), auction(wolf, 1, 200), auction(bear, 1, 150) },
            count = 3,
            missing = 0,
        }
    end,
    vendor = function()
        return 500
    end,
    reference = function(id)
        assert(id == "123")
        providerCalls = providerCalls + 1
        return { price = 100 }
    end,
    lows = function(_, variant)
        return variant == "123:12721" and lows or {}
    end,
})
local market = addon.market()
for _, value in ipairs({ 390, 400, 410 }) do
    addon.manualSale(market, "123:12721", value, wolf)
end
local model = addon.results("suffix")
local top = model.items[1]
assert(#model.items == 2 and top.cost == 200 and top.value == 400 and top.margin == 180)
assert(top.floor == 600 and top.external and top.roi == 90 and top.reference.price == 100)
assert(providerCalls == 1 and not model.items[2].floor)
local state = addon.newPanelState()
state:refresh("suffix")
assert(state.matches == 1 and state.selected.link == wolf)
state.minROI = 100
state:filter()
assert(state.matches == 0 and providerCalls == 2)
state:skip()
assert(state.selected.link == bear)
run("suffix", "after 5% +0g 1s 80c")
state:refresh("vendor")
assert(state.selected.link == bear and state.selected.margin == 350)
run("", "Vendor profit 0g 3s 50c")
