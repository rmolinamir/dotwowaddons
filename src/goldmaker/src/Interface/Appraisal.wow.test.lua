local createWidgets = assert(loadfile("packages/test-kit/src/widgets.lua"))
local ui

beforeEach(function()
    ui = createWidgets()
    frame:OnEvent("AUCTION_HOUSE_SHOW")
end)

local function openDeals()
    rows = { auction(wolf, 1, 10), auction(bear, 1, 20) }
    addon.lastKey = key
    ui.click("Open dottrader")
end

local function resultRow(link)
    for _, widget in ipairs(ui.objects) do
        if widget.canAppraise and widget.item and widget.item.link == link then
            return widget
        end
    end
    error("Missing result for " .. link)
end

describe("reviewing one roll at a time", function()
    it("opens the first visit with a choice of goals and a way into the full toolset", function()
        ui.click("Open dottrader")
        expect(ui.find("Scan for gear"):IsVisible()).toBeTruthy()
        expect(ui.find("Find vendor bargains"):IsVisible()).toBeTruthy()
        expect(ui.find("Manage sales"):IsVisible()).toBeTruthy()
        expect(ui.find("Check price"):IsVisible()).toBeFalsy()
        ui.click("Expert list & tools")
        expect(ui.find("Materials"):IsVisible()).toBeTruthy()
        expect(ui.find("Appraise"):IsVisible()).toBeTruthy()
    end)

    it("retains the selected roll when moving between the card and the expert list", function()
        openDeals()
        ui.click("Next deal")
        expect(ui.find("2 / 2"):IsVisible()).toBeTruthy()
        ui.click("Expert list & tools")
        ui.click("Appraise")
        expect(ui.find("2 / 2"):IsVisible()).toBeTruthy()
        ui.click("Previous deal")
        expect(ui.find("1 / 2"):IsVisible()).toBeTruthy()
    end)

    it("opens the clicked row directly without a price check or trade", function()
        openDeals()
        ui.click("Expert list & tools")
        local row = resultRow(bear)
        row.scripts.OnClick(row, "LeftButton")
        expect(ui.find("Appraise"):IsVisible()).toBeTruthy()
        row.scripts.OnDoubleClick(row, "LeftButton")
        expect(ui.find("Back to list"):IsVisible()).toBeTruthy()
        expect(ui.find(bear):IsVisible()).toBeTruthy()
        expect(ui.find("Compare rolls"):IsVisible()).toBeTruthy()
        expect(addon.scan.checking).toBeFalsy()
        expect(addon.trading.review).toBeNil()
        expect(addon.trading.pending).toBeNil()
    end)

    it("keeps rapid clicks on two different rolls in the list", function()
        GetTime = function()
            return 10
        end
        openDeals()
        ui.click("Expert list & tools")
        local first, second = resultRow(wolf), resultRow(bear)
        first.scripts.OnClick(first, "LeftButton")
        second.scripts.OnClick(second, "LeftButton")
        expect(ui.find("Appraise"):IsVisible()).toBeTruthy()
        expect(ui.find("Check price"):IsVisible()).toBeFalsy()
    end)

    it("keeps two separate selections of the same roll in the list", function()
        local now = 10
        GetTime = function()
            return now
        end
        openDeals()
        ui.click("Expert list & tools")
        local row = resultRow(bear)
        row.scripts.OnClick(row, "LeftButton")
        now = now + 1
        row.scripts.OnClick(row, "LeftButton")
        expect(ui.find("Appraise"):IsVisible()).toBeTruthy()
        expect(ui.find("Check price"):IsVisible()).toBeFalsy()
    end)

    it("restores the source row when leaving a comparison opened from the list", function()
        openDeals()
        ui.click("Expert list & tools")
        ui.click("Appraise")
        ui.click("Compare rolls")
        ui.click("Next roll")
        ui.click("Back to list")
        expect(ui.find("Compare"):IsVisible()).toBeTruthy()
        ui.click("Appraise")
        expect(ui.find("1 / 2"):IsVisible()).toBeTruthy()
    end)

    it("restores all passed offers even after the queue empties", function()
        openDeals()
        ui.click("Pass")
        expect(ui.find("1 / 1"):IsVisible()).toBeTruthy()
        ui.click("Pass")
        expect(ui.find("Check price"):IsVisible()).toBeFalsy()
        ui.click("Restore passed")
        expect(ui.find("1 / 2"):IsVisible()).toBeTruthy()
        expect(addon.trading.review).toBeNil()
        expect(addon.trading.pending).toBeNil()
    end)

    it("omits a resale marker for unpriced rolls and returns to the selected offer", function()
        openDeals()
        ui.click("Next deal")
        ui.click("Compare rolls")
        expect(ui.find("Unknown"):IsVisible()).toBeTruthy()
        expect(ui.find("Check price"):IsVisible()).toBeFalsy()
        ui.click("Back to appraisal")
        expect(ui.find("2 / 2"):IsVisible()).toBeTruthy()
        expect(ui.find("Check price"):IsVisible()).toBeTruthy()
    end)

    it("resumes an appraisal without losing the position or issuing a new scan", function()
        openDeals()
        ui.click("Next deal")
        ui.click("Start here")
        ui.click("Resume appraisals")
        expect(ui.find("2 / 2"):IsVisible()).toBeTruthy()
        expect(addon.scan.busy).toBeFalsy()
    end)
end)
