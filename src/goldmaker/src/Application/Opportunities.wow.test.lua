describe("adding buyer information to an offer", function()
    local function inspect(gear)
        local service = addon.newOpportunities({ lows = addon.externalLows, gear = gear })
        return service.inspect(addon.market(), "123:12721", "123", wolf, 100)
    end

    it("works without a guide provider", function()
        expect(inspect(nil).gear).toBeNil()
    end)

    it("leaves unsupported variants unclassified", function()
        expect(inspect(addon.gearProfile).gear).toBeNil()
    end)

    it("attaches an exact guide entry without setting a price", function()
        local profile = { level = 40, slot = "Head" }
        local item = inspect(function(variant)
            expect(variant).toBe("123:12721")
            return profile
        end)
        expect(item.gear).toBe(profile)
        expect(item.value).toBeNil()
        expect(item.target).toBeNil()
    end)
end)

it("shares ranked results between commands and panel filters without redundant lookups", function()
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
            expect(id).toBe("123")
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
    expect(#model.items).toBe(2)
    expect(top.cost).toBe(200)
    expect(top.value).toBe(400)
    expect(top.margin).toBe(180)
    expect(top.floor).toBe(600)
    expect(top.external).toBeTruthy()
    expect(top.roi).toBe(90)
    expect(top.reference.price).toBe(100)
    expect(providerCalls).toBe(1)
    expect(model.items[2].floor).toBeFalsy()
    local state = addon.newPanelState()
    state:refresh("suffix")
    expect(state.matches).toBe(1)
    expect(state.selected.link).toBe(wolf)
    state.minROI = 100
    state:filter()
    expect(state.matches).toBe(0)
    expect(providerCalls).toBe(2)
    state:skip()
    expect(state.selected.link).toBe(bear)
    run("suffix", "after 5% +0g 1s 80c")
    state:refresh("vendor")
    expect(state.selected.link).toBe(bear)
    expect(state.selected.margin).toBe(350)
    run("", "Vendor profit 0g 3s 50c")
end)
