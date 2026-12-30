local addon = {}
assert(loadfile("src/goldmaker/src/Valuation/Exit.lua"))("goldmaker", addon)
assert(loadfile("src/goldmaker/src/Valuation/Comparisons.lua"))("goldmaker", addon)

local cloth = "1/of Intellect"
local leather = "2/of Intellect"
local comparisons, offer

local function add(id, suffix, cost, group)
    local key = id .. ":" .. suffix
    comparisons:add(key, id, "item:" .. key, cost, group)
end

local function comparable(id, ordinary, premium, group)
    add(id, "spirit", ordinary)
    add(id, "whale", ordinary)
    add(id, "intellect", premium, group or cloth)
end

beforeEach(function()
    comparisons = addon.newComparisons()
    comparable("1", 100, 100)
    add("1", "healing", 450)
    offer = { key = "1:intellect", cost = 100, sales = 0 }
end)

describe("same item, different rolls", function()
    it("keeps one low per roll and excludes the candidate's own price from its baseline", function()
        add("1", "spirit", 50)
        add("1", "spirit", 70)
        comparisons:apply(offer, "Horde")

        expect(offer.peers).toBe(3)
        expect(offer.peerPrice).toBe(100)
        expect(offer.scenario).toBeNil()
        local siblings = comparisons:siblings("1")
        expect(#siblings).toBe(4)
        expect(siblings[1].cost).toBe(50)
        expect(siblings[1].link).toBe("item:1:spirit")
        expect(siblings[4].key).toBe("1:healing")
    end)

    it("finds the next exact copy regardless of arrival order", function()
        add("1", "intellect", 500, cloth)
        add("1", "intellect", 250, cloth)
        add("1", "intellect", 80, cloth)
        offer.cost = 80
        comparisons:apply(offer, "Horde")

        expect(offer.nextAsk).toBe(100)
        expect(offer.scenario.kind).toBe("Next ask")
        expect(offer.scenario.margin).toBe(15)
        expect(offer.value).toBeNil()
    end)

    it("replaces an apparent spread when an equal competitor arrives", function()
        add("1", "intellect", 500, cloth)
        comparisons:apply(offer, "Alliance")
        expect(offer.scenario.margin).toBe(375)

        add("1", "intellect", 100, cloth)
        comparisons:apply(offer, "Alliance")
        expect(offer.scenario.margin).toBe(-5)
    end)
end)

describe("cross-item suffix premiums", function()
    it("withholds a projection when one expensive roll can skew the sibling median", function()
        comparable("2", 100, 200)
        comparable("3", 100, 300)
        comparable("4", 100, 400)
        comparisons:withdraw("1:whale", 100)
        comparisons:apply(offer, "Horde")

        expect(offer.peerPrice).toBe(275)
        expect(offer.multiple).toBe(3)
        expect(offer.scenario).toBeNil()
    end)

    it("learns from other base items at different price levels without counting a sale", function()
        comparable("2", 400, 800)
        comparable("3", 50, 150)
        comparable("4", 120, 24000)
        comparisons:apply(offer, "Horde")

        expect(offer.support).toBe(3)
        expect(offer.multiple).toBe(3)
        expect(offer.scenario.kind).toBe("Peer asks")
        expect(offer.scenario.samples).toBe(3)
        expect(offer.scenario.price).toBe(300)
        expect(offer.scenario.margin).toBe(185)
        expect(offer.sales).toBe(0)
        expect(offer.value).toBeNil()
    end)

    it("does not count the candidate, repeated copies or a different armor type", function()
        comparable("2", 100, 200)
        add("2", "intellect", 210, cloth)
        comparable("3", 50, 150)
        comparable("4", 120, 360, leather)
        comparisons:apply(offer, "Horde")

        expect(offer.support).toBe(2)
        expect(offer.scenario).toBeNil()
    end)

    it("recomputes the group median after a sibling price changes", function()
        comparable("2", 100, 200)
        comparable("3", 100, 300)
        comparable("4", 100, 400)
        comparisons:apply(offer, "Horde")
        expect(offer.multiple).toBe(3)

        add("2", "spirit", 20)
        comparisons:apply(offer, "Horde")
        expect(offer.scenario.price).toBe(333)
    end)

    it("drops a confirmed miss from both the sibling list and the group evidence", function()
        comparable("2", 100, 200)
        comparable("3", 100, 300)
        comparable("4", 100, 400)
        comparisons:apply(offer, "Horde")
        expect(offer.support).toBe(3)

        comparisons:withdraw("2:intellect", 200)
        comparisons:apply(offer, "Horde")

        expect(#comparisons:siblings("2")).toBe(2)
        expect(offer.support).toBe(2)
        expect(offer.scenario).toBeNil()
    end)

    it("drops a ratio when the last comparable sibling is gone", function()
        add("2", "intellect", 300, cloth)
        add("2", "spirit", 100)
        comparisons:apply(offer, "Horde")
        expect(offer.support).toBe(1)

        comparisons:withdraw("2:spirit", 100)
        comparisons:apply(offer, "Horde")
        expect(offer.support).toBe(0)
    end)
end)

describe("sale evidence and competition", function()
    it("never quotes the base reference alone", function()
        offer.reference = { price = 1000 }
        comparisons:apply(offer, "Alliance")
        expect(offer.scenario).toBeNil()
    end)

    it("uses a sale premium with its matching base reference", function()
        offer.reference = { price = 200 }
        offer.premium = { ratio = 15000, samples = 4 }
        comparisons:apply(offer, "Alliance")

        expect(offer.scenario.kind).toBe("Group sales")
        expect(offer.scenario.price).toBe(300)
        expect(offer.sales).toBe(0)
    end)

    it("uses prior lows before a higher next listing", function()
        offer.floor, offer.days = 201, 3
        comparisons:apply(offer, "Alliance", 500)

        expect(offer.scenario.kind).toBe("Prior low")
        expect(offer.scenario.price).toBe(201)
        expect(offer.scenario.margin).toBe(90)
    end)

    it("caps group sales and historical asks at the lower reference", function()
        offer.reference = { price = 200 }
        offer.premium = { ratio = 15000, samples = 4 }
        offer.floor, offer.days = 400, 3
        comparisons:apply(offer, "Alliance")
        expect(offer.scenario.price).toBe(300)
        expect(offer.scenario.kind).toBe("Group sales")

        offer.floor = 225
        comparisons:apply(offer, "Alliance")
        expect(offer.scenario.price).toBe(225)
        expect(offer.scenario.kind).toBe("Prior low")
    end)

    it("leaves the exact median intact when no cheaper copy limits resale", function()
        offer.value, offer.sales, offer.margin = 250, 3, 137
        comparisons:apply(offer, "Alliance", 500)
        expect(offer.scenario).toBeNil()
        expect(offer.value).toBe(250)
        expect(offer.margin).toBe(137)
    end)

    it("caps the sale projection with a live competitor and preserves the expiry loss", function()
        offer.value, offer.sales, offer.margin = 1000, 3, 502
        offer.exit = addon.exitEstimate(1000, 100, { sold = 3, total = 5, deposit = 20 })
        comparisons:apply(offer, "Horde", 500)

        expect(offer.value).toBe(1000)
        expect(offer.scenario.price).toBe(500)
        expect(offer.scenario.margin).toBe(217)
        expect(offer.scenario.breakEven).toBe(217 + offer.cost)
    end)

    it("rounds the weighted exit once at the competing price", function()
        local sample = { sold = 3, total = 5, deposit = 20 }
        offer.cost, offer.value = 601, 1000
        offer.exit = addon.exitEstimate(1000, 102, sample)
        comparisons:apply(offer, "Horde", 999)

        expect(offer.scenario.breakEven).toBe(602)
        expect(offer.scenario.margin).toBe(1)
    end)

    it("does not estimate a margin in the neutral market", function()
        comparisons:apply(offer, "Neutral", 250)
        expect(offer.nextAsk).toBe(250)
        expect(offer.scenario).toBeNil()
    end)
end)
