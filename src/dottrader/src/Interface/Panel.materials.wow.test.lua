local createWidgets = assert(loadfile("packages/test-kit/src/widgets.lua"))
local ui
beforeEach(function()
    ui = createWidgets()
end)

describe("checking the last material purchase", function()
    local scan, stone, linen, wool, quoted
    local function material(id, name)
        return {
            key = tostring(id),
            link = ("|cffffffff|Hitem:%d|h[%s]|h|r"):format(id, name),
            commodity = id,
            cost = 5,
            quantity = 1,
            available = 4,
            levels = { { price = 5, units = 4 } },
        }
    end

    beforeEach(function()
        frame:OnEvent("AUCTION_HOUSE_SHOW")
        scan = addon.scan
        stone, wool = material(2835, "Rough Stone"), material(2592, "Wool Cloth")
        linen = material(2589, "Linen Cloth")
        scan.lastCommodity = { link = stone.link, commodity = stone.commodity, cost = 5 }
        scan.show = true
        scan.data = {
            materials = { linen, wool },
            vendor = {},
            suffix = {},
            count = 2,
            missing = 0,
        }
        function scan:check(item)
            expect(item).toBe(self.lastCommodity)
            self.checking = true
            addon.scanChanged()
        end
        quoted = nil
        function addon.trading:quote(item)
            quoted = item
        end
        ui.click("Open dottrader")
        ui.click("Expert list & tools")
        ui.click("Materials")
        ui.click("Check again")
    end)

    local function finishCheck()
        table.insert(scan.data.materials, stone)
        scan.checking = false
        addon.scanChanged("stock")
        expect(quoted).toBeNil()
    end

    it("quotes the checked material even when another row ranks first", function()
        finishCheck()
        ui.click("Buy")
        expect(quoted).toBe(stone)
    end)

    it("keeps following the requested material through a balance update", function()
        frame:OnEvent("PLAYER_MONEY")
        finishCheck()
        ui.click("Buy")
        expect(quoted).toBe(stone)
    end)

    it("keeps a new selection made while the stock check was pending", function()
        frame:OnEvent("PLAYER_MONEY")
        local row = ui.find(wool.link).parent
        row.scripts.OnClick(row)
        finishCheck()
        ui.click("Buy")
        expect(quoted).toBe(wool)
    end)

    it("stops following the purchase when the player changes views", function()
        frame:OnEvent("PLAYER_MONEY")
        ui.click("Dip Watch")
        ui.click("Materials")
        finishCheck()
        ui.click("Buy")
        expect(quoted).toBe(linen)
    end)

    it("does not redirect a later stock update after a failed check", function()
        frame:OnEvent("PLAYER_MONEY")
        scan.checking = false
        scan.message = "Check timed out. Retry."
        addon.scanChanged()
        finishCheck()
        ui.click("Buy")
        expect(quoted).toBe(linen)
    end)
end)

describe("buying a commodity between live scan updates", function()
    local listings

    local function cloth(price, units)
        return {
            itemLink = "|Hitem:2589|h[Linen Cloth]|h",
            commodity = 2589,
            quantity = 1,
            available = units,
            buyoutAmount = price,
            vendor = 30,
        }
    end

    beforeEach(function()
        frame:OnEvent("AUCTION_HOUSE_SHOW")
        ui.click("Open dottrader")
        ui.click("Expert list & tools")
        addon.opportunities = addon.newOpportunities({
            reference = function()
                return { price = 45 }
            end,
            unitsSold = function()
                return 140
            end,
        })
        listings = { [0] = cloth(25, 20), [1] = cloth(31, 20) }
        addon.replication = function()
            return {
                request = function()
                    addon.scan:received()
                end,
                count = function()
                    return 501
                end,
                read = function(index)
                    return listings[index]
                end,
            }
        end
        addon.connectTrading({
            clock = GetServerTime,
            cash = function()
                return 1000
            end,
            ready = function()
                return true
            end,
            requestQuote = function() end,
            quoteTime = function()
                return 10
            end,
        })
        ui.click("Full Scan")
        addon.scan:tick()
    end)

    local function buyBeforeNextPaint(listing)
        -- The clock has not advanced, so row 250 is ranked but not displayed.
        listings[250] = listing
        addon.scan:tick()
        ui.click("Buy")
        expect(addon.trading.pending).toBeNil()
        ui.find("Stock changed. Review and click Buy again.")
    end

    local function visibleText(fragment, parent)
        for _, widget in ipairs(ui.objects) do
            if
                (not parent or widget.parent == parent)
                and widget.text
                and widget.text:find(fragment, 1, true)
                and widget:IsVisible()
            then
                return widget.text
            end
        end
        error("Missing visible text " .. fragment)
    end

    it("shows the new competition before a player buys cloth for personal use", function()
        ui.click("Materials")
        ui.click("Use 1 day: 20")
        expect(visibleText("If sold there")).toContain("+89c")
        buyBeforeNextPaint(cloth(25, 1))

        ui.click("Use 1 day: 20")
        expect(visibleText("If sold there")).toContain("-25c")
        ui.click("Buy")
        local request = addon.trading.pending
        expect(request.quote.item.available).toBe(21)
        expect(request.quantity).toBe(20)
    end)

    it("refreshes Dip Watch when the next competing price changes", function()
        ui.click("Dip Watch")
        buyBeforeNextPaint(cloth(26, 15))
        ui.click("Buy")
        expect(addon.trading.pending.quote.item.levels[2].price).toBe(26)
    end)

    it("resets the vendor quantity when a cheaper lot appears", function()
        ui.click("Vendor 1")
        ui.click("Max affordable")
        buyBeforeNextPaint(cloth(23, 4))
        ui.click("Buy")
        expect(addon.trading.pending.quote.item.cost).toBe(23)
        expect(addon.trading.pending.quantity).toBe(1)
    end)

    local function reviewAfterStockChange()
        ui.click("Buy")
        -- The server can confirm our price without confirming the remaining supply.
        addon.addLevel(addon.scan.preview.levels["2589"], 25, 1)
        frame:OnEvent("COMMODITY_PRICE_UPDATED", 25, 25)
        local confirm = ui.find("Confirm Buy")
        expect(confirm:IsVisible()).toBeTruthy()
        return visibleText("Quantity 1 at", confirm.parent)
    end

    it("drops the projected gain if the scan stops before the quote arrives", function()
        ui.click("Materials")
        ui.click("Use 1 day: 20")
        expect(visibleText("Provisional")).toContain("+89c")
        ui.click("Buy")

        run("stop", "Stopped.")
        frame:OnEvent("COMMODITY_PRICE_UPDATED", 25, 500)
        local review = visibleText("Quantity 20 at", ui.find("Confirm Buy").parent)
        expect(review).toContain("Stock changed. Check again before reselling.")
        expect(review).not_.toContain("+89c")
    end)

    it("keeps the warning if Stop restores an older scan with the same low", function()
        local other = addon.commodityOffers(addon.market(), cloth(25, 21), {
            { price = 25, units = 21 },
        }, {})
        addon.scan.data =
            { materials = { other.materials }, vendor = {}, dip = { other.dip }, count = 21, missing = 0 }
        ui.click("Dip Watch")
        ui.click("Buy")

        addon.scan:stop()
        frame:OnEvent("COMMODITY_PRICE_UPDATED", 25, 25)
        local review = visibleText("Quantity 1 at", ui.find("Confirm Buy").parent)
        expect(review).toContain("Stock changed. Check again before reselling.")
        expect(review).not_.toContain("19 left")
    end)

    it("warns in the Materials review when the comparison goes stale", function()
        ui.click("Materials")
        expect(reviewAfterStockChange()).toContain("Stock changed. Check again before reselling.")
    end)

    it("warns in the Dip Watch review when the comparison goes stale", function()
        ui.click("Dip Watch")
        expect(reviewAfterStockChange()).toContain("Stock changed. Check again before reselling.")
    end)
end)
