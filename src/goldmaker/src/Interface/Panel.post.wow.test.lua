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
