local createWidgets = assert(loadfile("packages/test-kit/src/widgets.lua"))
local ui, picked, ordinary

local function link(id, bonus, name)
    return ("|cff1eff00|Hitem:%d::::::::60:::2:1:%d|h[%s]|h|r"):format(id, bonus, name)
end

beforeEach(function()
    ui = createWidgets()
    frame:OnEvent("AUCTION_HOUSE_SHOW")
    picked = link(10057, 12758, "Duskwoven Tunic of Frozen Wrath")
    ordinary = link(10057, 12719, "Duskwoven Tunic of the Whale")
    rows = { auction(picked, 1, 10000), auction(ordinary, 1, 10000) }
    addon.lastKey = key
    ui.click("Open dottrader")
    ui.click("Expert list & tools")
end)

describe("the Suffix gear guide", function()
    it("finds a buyer with no history while leaving the target unknown", function()
        ui.click("Gear guide")
        ui.find("Latest item search  •  1 row  •  0 match filters")
        ui.find("No resale estimate")
        expect(ui.find("Exit guide"):IsVisible()).toBeTruthy()
        expect(addon.trading.review).toBeNil()
        expect(addon.trading.pending).toBeNil()
    end)

    it("includes unguided siblings during Compare and restores the guide on return", function()
        ui.click("Gear guide")
        ui.click("Compare")
        ui.find("Latest item search  •  2 rows  •  0 match filters")
        ui.click("Back to list")
        ui.find("Latest item search  •  1 row  •  0 match filters")
        ui.click("Exit guide")
        ui.find("Latest item search  •  2 rows  •  0 match filters")
    end)

    it("reports the required first sale in chat without quoting a buy limit", function()
        rows[1] = auction(picked, 1, 12797)
        local text = run("guide", "Needs a sale of 2g 15s 54c for 60% return on the first post.")
        expect(text).not_.toContain("Buy up to")
        expect(text).toContain("Watch  •  No resale estimate")
    end)

    it("shows the matched buyer even when the full build list wraps", function()
        local band = addon.gearProfile("11994:12729")
        local buyer = addon.buyerText(band, nil, true, "balance druid")
        expect(buyer).toContain("Balance Druid")
        expect(buyer).toContain("Alt")
        local cloak = addon.gearProfile("10249:12761")
        expect(addon.buyerText(cloak, nil, true, "t1")).toContain("T1 BiS pick")
        expect(addon.buyerText(cloak)).toContain("Equip L56")
    end)

    it("explains an empty shortlist without inventing a substitute", function()
        rows = { auction(ordinary, 1, 5000) }
        ui.click("Refresh")
        ui.click("Gear guide")
        ui.find("No guide matches. Try Exit guide.")
    end)

    it("gives chat the same identity and cautions without a submission", function()
        local result = run("guide", "Frost Mage")
        expect(result).toContain("No resale estimate")
        expect(result).not_.toContain(ordinary)
        expect(result).not_.toContain("check guide 1")
        expect(run("value " .. picked, "Frost Mage")).toContain("+34 Frost")
        expect(addon.trading.review).toBeNil()
        expect(addon.trading.pending).toBeNil()
    end)

    it("checks the guide position even when an unguided roll ranks first in the scan", function()
        rows[3] = auction(ordinary, 1, 30000)
        local feed = addon.newScanFeed({
            read = function(i)
                return rows[i + 1]
            end,
        }, 0, "Horde")
        for i = 0, #rows - 1 do
            feed:collect(i)
        end
        feed:priceBatch(false)
        local scan = addon.scan
        scan.show, scan.data = true, feed:complete()
        local checked
        function scan:check(item)
            checked = item.link
        end
        expect(addon.results("suffix").items[1].link).toBe(ordinary)
        run("guide", "check guide 1")
        run("check guide 1", picked)
        expect(checked).toBe(picked)
        expect(addon.trading.review).toBeNil()
        expect(addon.trading.pending).toBeNil()
    end)

    it("responds to a wallet change without querying the last search again", function()
        ui.click("Gear guide")
        C_AuctionHouse.GetNumItemSearchResults = function()
            error("Balance updates should use the visible offers")
        end
        GetMoney = function()
            return 9999
        end
        frame:OnEvent("PLAYER_MONEY")
        ui.find("Above your balance")
        GetMoney = function()
            return 10000
        end
        frame:OnEvent("PLAYER_MONEY")
        ui.find("No resale estimate")
    end)

    it("finds the competing Magic price without capping the Shadow target", function()
        local shadow = link(15283, 12761, "Lunar Wand of Shadow Wrath")
        local magic = link(15283, 12734, "Lunar Wand of Magic")
        rows = { auction(shadow, 1, 10000), auction(magic, 1, 15000) }
        for i = 1, 3 do
            addon.sale(addon.market(), addon.variant(shadow), 30000, i, shadow)
        end
        local result = run("guide", "Warlock / Shadow Priest")
        expect(result).toContain("Magic at 1g 50s 0c")
        expect(result).toContain("Affliction 85%")
        expect(result).toContain("median sold 3g 0s 0c")
        rows = { auction(shadow, 1, 10000) }
        expect(run("guide", "Warlock")).not_.toContain("Magic at")
    end)
end)

describe("a guide pick with a profitable 24-hour history", function()
    beforeEach(function()
        UnitGUID = function()
            return "guide-buyer"
        end
        GetMoney = function()
            return 11000
        end
        local listing = { link = picked, duration = 3, quantity = 1, deposit = 500 }
        for i = 1, 5 do
            addon.resolvePost(addon.trading:history(), listing, i <= 3, day)
            if i <= 3 then
                addon.sale(addon.market(), addon.variant(picked), 30000, i, picked)
            end
        end
        C_AuctionHouse.HasFullItemSearchResults = function()
            return true
        end
    end)

    it("waits for all pages before recommending a purchase in chat", function()
        run("guide", "Buy  •  Positive 24h return")
        C_AuctionHouse.HasFullItemSearchResults = function()
            return false
        end
        expect(run("guide", "Provisional estimate")).not_.toContain("Buy  •")
        C_AuctionHouse.HasFullItemSearchResults = nil
        expect(run("guide", "Provisional estimate")).not_.toContain("Buy  •")
    end)

    it("uses the same deposit reserve for the panel tooltip and command", function()
        ui.click("Refresh")
        ui.click("Gear guide")
        local heading = ui.find(picked).parent
        local lines = addon.suffixLines(heading.item, tostring, heading.guideContext)
        expect(table.concat(lines, "\n")).toContain("Buy up to 10500 at 60% return")
        run("guide", "Buy up to 1g 5s 0c at 60% return")
    end)

    it("uses the same caution for a missing row on the panel and in the tooltip", function()
        rows[3] = {}
        ui.click("Refresh")
        ui.click("Gear guide")
        ui.find("Provisional estimate")
        local heading = ui.find(picked).parent
        local lines = addon.suffixLines(heading.item, tostring, heading.guideContext)
        local text = table.concat(lines, "\n")
        expect(text).toContain("Provisional estimate")
        expect(text).not_.toContain("Buy  •")
    end)
end)
