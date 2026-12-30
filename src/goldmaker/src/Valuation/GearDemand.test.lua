local addon = {}
for _, name in ipairs({
    "Integrations/GearCatalog",
    "Integrations/GearGuide",
    "Valuation/Suffix",
    "Valuation/GearDemand",
}) do
    assert(loadfile("src/goldmaker/src/" .. name .. ".lua"))("goldmaker", addon)
end

describe("choosing a roll to investigate", function()
    local wand
    local function advice(cash, provisional)
        return addon.gearRecommendation(wand, { cash = cash, provisional = provisional })
    end

    beforeEach(function()
        wand = {
            key = "15283:12761",
            gear = addon.gearProfile("15283:12761"),
            cost = 10000,
            margin = 6000,
            target = 30000,
            sales = 3,
            value = 30000,
            lastDeposit = 500,
            posts = { sold = 3, total = 5 },
            exit = { sold = 3, total = 5 },
        }
    end)

    it("requires a positive modeled exit, cash and completed results for the strongest label", function()
        expect(advice(10500, false).decision).toBe("buy")
        expect(advice(10500, true).decision).toBe("check")
        expect(advice(nil, false).decision).toBe("check")
        wand.exit = nil
        expect(advice(10500, false).decision).toBe("check")
    end)

    it("never turns a pick or a regional rate into a price", function()
        wand.target, wand.margin, wand.value, wand.posts, wand.exit = nil, nil, nil, nil, nil
        wand.reference = { rate = 9900 }
        expect(advice(50000).decision).toBe("watch")
        expect(wand.target).toBeNil()
    end)

    it("warns when even a high regional rate has no support in five local attempts", function()
        wand.reference = { rate = 9900 }
        wand.posts = { sold = 0, total = 5 }
        local result = advice(50000)
        expect(result.decision).toBe("pass")
        expect(result.reason).toBe("expired")
    end)

    it("keeps a guide match below a verified loss", function()
        wand.margin = -500
        expect(advice(50000).decision).toBe("pass")
    end)

    it("allows for the last deposit without charging it as a lost fee", function()
        wand.cost = 3990
        local result = advice(4119)
        expect(result.decision).toBe("pass")
        expect(result.reason).toBe("deposit")
        expect(wand.margin).toBe(6000)
        wand.lastDeposit = nil
        expect(advice(4119).decision).toBe("check")
    end)

    it("does not promote one seller's ask to a supported price", function()
        wand.value, wand.exit = nil, nil
        wand.scenario = { kind = "Next ask" }
        expect(advice(50000).decision).toBe("watch")
        wand.scenario.kind = "Peer asks"
        expect(advice(50000).decision).toBe("check")
    end)

    it("compares spell bonuses without repricing the wand", function()
        wand.magicAsk = 15000
        expect(advice(50000).decision).toBe("watch")
        expect(advice(50000).reason).toBe("magic")
        expect(addon.spellPercent(wand.gear, "Affliction")).toBe(85)
        expect(addon.spellPercent(wand.gear, "Shadow Priest")).toBe(85)
        expect(addon.spellPercent(wand.gear, "Fire Mage")).toBeNil()
        expect(wand.target).toBe(30000)
        wand.magicAsk = 30000
        expect(advice(50000).decision).toBe("buy")
    end)

    it("keeps the input demand order within one verdict", function()
        local first = { key = "unpriced", gear = wand.gear, cost = 200 }
        local second = { key = "cheaper", gear = wand.gear, cost = 100 }
        local guide = addon.guideRows({ first, wand, second }, { cash = 20000 })
        expect(guide[1]).toBe(wand)
        expect(guide[2]).toBe(first)
        expect(guide[3]).toBe(second)
    end)

    it("ranks a separate shortlist without changing the market order", function()
        local other = { key = "other", margin = 71000 }
        local loss = { key = "loss", gear = wand.gear, margin = -1, cost = 200 }
        local market = { other, loss, wand }
        local guide = addon.guideRows(market, { cash = 20000 })
        expect(#guide).toBe(2)
        expect(guide[1]).toBe(wand)
        expect(guide[2]).toBe(loss)
        expect(market[1]).toBe(other)
    end)
end)

describe("how much to pay for a roll", function()
    local offer, limits, context
    beforeEach(function()
        offer = {
            key = "9794:12758",
            cost = 10000,
            sales = 3,
            value = 30000,
            target = 30000,
            margin = 18500,
            lastDeposit = 500,
            exit = { total = 5, sold = 5 },
            gear = addon.gearProfile("9794:12758"),
        }
        limits = { minROI = 60 }
        context = { cash = 50000, filters = limits, factionMarket = true }
    end)

    local function recommend()
        return addon.gearRecommendation(offer, context)
    end

    it("rounds down to the last copper that still earns the selected return", function()
        expect(recommend().ceiling).toBe(17812)
        offer.cost, offer.margin = 17812, 10688
        expect(recommend().decision).toBe("buy")
        offer.cost, offer.margin = 17813, 10687
        expect(recommend().reason).toBe("returnLimit")
    end)

    it("still requires a copper of gain at zero minimum return", function()
        limits.minROI = 0
        expect(recommend().ceiling).toBe(28499)
        offer.margin = -12000
        expect(recommend().ceiling).toBe(0)
    end)

    it("reserves only the refundable deposit after accounting for modeled losses", function()
        offer.exit.sold, offer.margin = 3, 7300
        expect(recommend().ceiling).toBe(10812)
        context.cash = 10800
        expect(recommend().ceiling).toBe(10300)
        context.cash = 10499
        expect(recommend().ceiling).toBe(9999)
        expect(recommend().reason).toBe("deposit")
    end)

    it("applies both caps without inventing a listing at the seller's cap", function()
        limits.maxBuy = 9000
        expect(recommend().reason).toBe("buyCap")
        expect(recommend().ceiling).toBe(9000)
        limits.maxBuy, limits.maxPost = 0, 28000
        expect(recommend().reason).toBe("postCap")
        expect(offer.target).toBe(30000)
    end)

    it("waits for the requested number of exact sales", function()
        limits.minSales = 4
        expect(recommend().reason).toBe("minSales")
        limits.minSales = 3
        expect(recommend().decision).toBe("buy")
    end)

    it("shows the required first sale on a cold start without creating an estimate", function()
        offer.cost, offer.margin, offer.target, offer.value = 12797, nil, nil, nil
        local result = recommend()
        expect(result.decision).toBe("watch")
        expect(result.required).toBe(21554)
        expect(result.ceiling).toBeNil()
        expect(offer.target).toBeNil()
        context.factionMarket = false
        expect(recommend().required).toBeNil()
    end)

    it("leaves the ceiling unknown when the auction cut is unavailable", function()
        offer.margin = nil
        expect(recommend().ceiling).toBeNil()
        expect(recommend().reason).toBe("cut")
    end)

    it("requires independent buyer evidence for Buy even with profitable history", function()
        offer.gear, offer.fit = nil, { fit = "Frost Mage" }
        expect(recommend().decision).toBe("check")
        expect(recommend().reason).toBe("model")
        expect(addon.guideRows({ offer }, context)[1]).toBe(offer)
    end)
end)
