local addon = {}
for _, name in ipairs({ "Integrations/GearGuide", "Valuation/Suffix", "Valuation/GearDemand" }) do
    assert(loadfile("src/goldmaker/src/" .. name .. ".lua"))("goldmaker", addon)
end

describe("choosing a roll to investigate", function()
    local wand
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
        expect(addon.gearDecision(wand, 10500, false)).toBe("strong")
        expect(addon.gearDecision(wand, 10500, true)).toBe("check")
        expect(addon.gearDecision(wand, nil, false)).toBe("check")
        wand.exit = nil
        expect(addon.gearDecision(wand, 10500, false)).toBe("check")
    end)

    it("never turns a pick or a regional rate into a price", function()
        wand.target, wand.margin, wand.value, wand.posts, wand.exit = nil, nil, nil, nil, nil
        wand.reference = { rate = 9900 }
        expect(addon.gearDecision(wand, 50000)).toBe("watch")
        expect(wand.target).toBeNil()
    end)

    it("warns when even a high regional rate has no support in five local attempts", function()
        wand.reference = { rate = 9900 }
        wand.posts = { sold = 0, total = 5 }
        local action, reason = addon.gearDecision(wand, 50000)
        expect(action).toBe("pass")
        expect(reason).toBe("expired")
    end)

    it("keeps a guide match below a verified loss", function()
        wand.margin = -500
        expect(addon.gearDecision(wand, 50000)).toBe("pass")
    end)

    it("allows for the last deposit without charging it as a lost fee", function()
        wand.cost = 3990
        local action, reason = addon.gearDecision(wand, 4119)
        expect(action).toBe("pass")
        expect(reason).toBe("deposit")
        expect(wand.margin).toBe(6000)
        wand.lastDeposit = nil
        expect(addon.gearDecision(wand, 4119)).toBe("check")
    end)

    it("does not promote one seller's ask to a supported price", function()
        wand.value, wand.exit = nil, nil
        wand.scenario = { kind = "Next ask" }
        expect(addon.gearDecision(wand, 50000)).toBe("watch")
        wand.scenario.kind = "Peer asks"
        expect(addon.gearDecision(wand, 50000)).toBe("check")
    end)

    it("compares spell bonuses without repricing the wand", function()
        wand.magicAsk = 15000
        expect(addon.gearDecision(wand, 50000)).toBe("compare")
        expect(addon.spellPercent(wand.gear, "Affliction")).toBe(85)
        expect(addon.spellPercent(wand.gear, "Shadow Priest")).toBe(85)
        expect(addon.spellPercent(wand.gear, "Fire Mage")).toBeNil()
        expect(wand.target).toBe(30000)
        wand.magicAsk = 30000
        expect(addon.gearDecision(wand, 50000)).toBe("strong")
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
