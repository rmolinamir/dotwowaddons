local createWidgets = assert(loadfile("packages/test-kit/src/widgets.lua"))
local ui
beforeEach(function()
    ui = createWidgets()
end)

describe("posting during a full scan", function()
    local action, copper, deposit, guid, requested
    local link = "|Hitem:2589|h[Linen Cloth]|h"
    local function cloth(price)
        return { itemLink = link, commodity = 2589, quantity = 1, available = 20, buyoutAmount = price }
    end

    beforeEach(function()
        frame:OnEvent("AUCTION_HOUSE_SHOW")
        ui.click("goldmaker")
        action, deposit, guid, requested = ui.find("Buy"), 2, "bag-1", nil
        addon.trading.bags = function()
            return {
                {
                    guid = guid,
                    key = guid,
                    link = link,
                    commodity = 2589,
                    quantity = 4,
                    paid = 100,
                    deposit = deposit,
                },
            }
        end
        addon.trading.post = function(_, _, _, price)
            requested = price
        end
        addon.replication = function()
            local listings = { [0] = cloth(31), [250] = cloth(25) }
            return {
                request = function()
                    addon.scan:received()
                end,
                count = function()
                    return 251
                end,
                read = function(index)
                    return listings[index]
                end,
            }
        end
        ui.click("Full Scan")
        addon.scan:tick()
        ui.click("Post")
        copper = ui.find("31")
    end)

    local function editPrice()
        copper:SetText("38")
        copper.scripts.OnTextChanged(copper, true)
    end

    it("updates the suggested price, deposit and loss when a cheaper listing appears", function()
        deposit = 3
        addon.scan:tick()
        addon.scan:tick()
        expect(copper:GetText()).toBe("25")
        ui.find("Paid for 4   100c     Suggested each   25c     Deposit   3c")
        ui.find("Match scan     Gain if sold   |cffff8070-5c|r     Min for profit each   27c")
        action.scripts.OnClick(action)
        expect(requested).toBe(25)
    end)

    it("keeps a typed price for the same stack while updating the suggestion", function()
        editPrice()
        addon.scan:tick()
        addon.scan:tick()
        ui.find("Paid for 4   100c     Suggested each   25c     Deposit   2c")
        expect(copper:GetText()).toBe("38")
        action.scripts.OnClick(action)
        expect(requested).toBe(38)
    end)

    it("rechecks the deposit without changing the player's price on a money event", function()
        editPrice()
        deposit = 3
        frame:OnEvent("PLAYER_MONEY")
        ui.find("Paid for 4   100c     Suggested each   31c     Deposit   3c")
        expect(copper:GetText()).toBe("38")
    end)

    it("withdraws a checked label on passive updates after a failed check", function()
        local snapshot = addon.scan.preview
        snapshot.checkedCommodities["2589"] = true
        addon.scanChanged("stock")
        ui.find("Checked stock     Gain if sold   |cff70ef65+17c|r     Min for profit each   27c")

        snapshot.unverifiedCommodities = { ["2589"] = true }
        addon.scanChanged()
        ui.find("Unverified stock     Gain if sold   |cff70ef65+17c|r     Min for profit each   27c")
    end)

    it("never copies an edited price to a different stack", function()
        editPrice()
        guid = "bag-2"
        addon.scan:tick()
        addon.scan:tick()
        expect(copper:GetText()).toBe("25")
    end)

    it("shows a new low before a click between paints can open the review", function()
        addon.scan:tick()
        action.scripts.OnClick(action)
        expect(requested).toBeNil()
        ui.find("Market changed. Review and click Post again.")
        expect(copper:GetText()).toBe("25")
        action.scripts.OnClick(action)
        expect(requested).toBe(25)
    end)
end)

describe("checking a stack from Post", function()
    local stack, checks, stock
    beforeEach(function()
        frame:OnEvent("AUCTION_HOUSE_SHOW")
        ui.click("goldmaker")
        stack = {
            link = "|Hitem:2589|h[Linen Cloth]|h",
            guid = "linen",
            key = "linen",
            commodity = 2589,
            quantity = 5,
            cost = 25,
            paid = 125,
            origin = "materials",
            deposit = 2,
        }
        addon.trading.bags = function()
            return { stack }
        end
        stock = {
            { price = 25, units = 12 },
            { price = 31, units = 20 },
        }
        checks = 0
        addon.commoditySearch = function(id)
            return {
                ready = function()
                    return true
                end,
                request = function()
                    checks = checks + 1
                    addon.scan:commodityResults(id)
                end,
                count = function()
                    return #stock
                end,
                full = function()
                    return true
                end,
                read = function(index)
                    return {
                        itemID = id,
                        quantity = stock[index].units,
                        unitPrice = stock[index].price,
                        numOwnerItems = 0,
                        containsAccountItem = false,
                        containsOwnerItem = false,
                    }
                end,
            }
        end
    end)

    it("counts every competing unit when the purchased lot is already in the bag", function()
        ui.click("Post")
        expect(ui.find("Check"):IsVisible()).toBeTruthy()
        ui.click("Check")

        expect(checks).toBe(1)
        ui.find("Competing stock\n12 at 25c\n12 below 27c")
        ui.find("Checked stock     Gain if sold   |cffff8070-7c|r     Min for profit each   27c")
        expect(addon.trading.review).toBeNil()
        expect(addon.trading.pending).toBeNil()
    end)

    it("reports the checked price in chat without treating the acquisition cost as an old ask", function()
        stock = { { price = 31, units = 20 } }
        local response = run("check bags 1", "20 at 31c")
        expect(response).not_.toContain("Price changed.")
        local bags = run("bags", "20 at 0g 0s 31c")
        expect(bags).toContain("0 below 0g 0s 27c")
        expect(bags).toContain("Gain if sold 0g 0s 22c")
        expect(addon.trading.review).toBeNil()
    end)

    it("distinguishes an empty response from a stack nobody has checked", function()
        stock = {}
        ui.click("Post")
        ui.find("Check current stock.")
        ui.click("Check")
        ui.find("No competing stock seen.")
    end)

    it("keeps gear out of the commodity search", function()
        stack.commodity, stack.link = nil, wolf
        ui.click("Post")
        expect(ui.find("Check"):IsVisible()).toBeFalsy()
        run("check bags 1", "Select a material stack")
        run("check bags 2", "No bag item")
        expect(checks).toBe(0)
    end)
end)
