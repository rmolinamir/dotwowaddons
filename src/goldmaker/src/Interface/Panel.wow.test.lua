local createWidgets = assert(loadfile("packages/test-kit/src/widgets.lua"))
local objects, fields, find, click
beforeEach(function()
    local ui = createWidgets()
    objects, fields = ui.objects, ui.fields
    find, click = ui.find, ui.click
end)

it("keeps a sale tied to the original selection during a search update", function()
    frame:OnEvent("AUCTION_HOUSE_SHOW")
    click("Open dottrader")
    click("Expert list & tools")
    local panel = find("Refresh").parent
    find("Click Full Scan to find gear across auctions.")
    rows = { auction(wolf, 1, 10), auction(bear, 1, 20) }
    frame:OnEvent("ITEM_SEARCH_RESULTS_UPDATED", key)
    panel.scripts.OnUpdate(panel)
    expect(panel.scripts.OnUpdate).toBeFalsy()
    click("Vendor")
    click("Suffix")
    click("Apply")
    click("Record sale")
    fields[9]:SetText("2")
    fields[10]:SetText("3")
    fields[11]:SetText("4")
    rows = { auction(bear, 1, 50) }
    frame:OnEvent("ITEM_SEARCH_RESULTS_UPDATED", key)
    click("Save")
    local sales = addon.saleHistory(addon.market())
    expect(#sales).toBe(1)
    expect(sales[1].link).toBe(wolf)
    expect(sales[1].value).toBe(20304)
    click("Undo manual sale")
    expect(#addon.saleHistory(addon.market())).toBe(0)
end)

it("pages results and reuses widgets after closing with a pending update", function()
    frame:OnEvent("AUCTION_HOUSE_SHOW")
    click("Open dottrader")
    click("Expert list & tools")
    local panel = find("Refresh").parent
    local allocated = #objects
    rows = { auction(wolf, 1, 10), auction(bear, 1, 20) }
    frame:OnEvent("ITEM_SEARCH_RESULTS_UPDATED", key)
    panel.scripts.OnUpdate(panel)
    click("Skip")
    click("Refresh")
    rows = {}
    for i = 1, 9 do
        rows[i] = auction("item:123::::::::12:::3:1:" .. i, 1, 10)
    end
    click("Refresh")
    click("Next")
    find("Page 2 / 2")
    click("Previous")
    frame:OnEvent("ITEM_SEARCH_RESULTS_UPDATED", key)
    frame:OnEvent("AUCTION_HOUSE_CLOSED")
    expect(panel.shown).toBeFalsy()
    expect(panel.scripts.OnUpdate).toBeFalsy()
    expect(find("Open dottrader").shown).toBeFalsy()
    frame:OnEvent("AUCTION_HOUSE_SHOW")
    click("Open dottrader")
    expect(#objects).toBe(allocated)
    expect(find("Open dottrader").parent).toBe(UIParent)
    frame:OnEvent("AUCTION_HOUSE_CLOSED")
end)

it("anchors to Blizzard when visible and falls back when hidden", function()
    AuctionHouseFrame = CreateFrame("Frame")
    frame:OnEvent("AUCTION_HOUSE_SHOW")
    local button = find("Open dottrader")
    expect(button.parent).toBe(AuctionHouseFrame)
    expect(button.anchor[1]).toBe("TOPRIGHT")
    AuctionHouseFrame:Hide()
    expect(button.parent).toBe(UIParent)
    AuctionHouseFrame:Show()
    expect(button.parent).toBe(AuctionHouseFrame)
    frame:OnEvent("AUCTION_HOUSE_CLOSED")
    AuctionHouseFrame:Hide()
    expect(button.shown).toBeFalsy()
end)

it("clears the old tooltip when a search replaces a hovered item", function()
    frame:OnEvent("AUCTION_HOUSE_SHOW")
    click("Open dottrader")
    click("Expert list & tools")
    local panel = find("Refresh").parent
    rows = { auction(wolf, 1, 10) }
    frame:OnEvent("ITEM_SEARCH_RESULTS_UPDATED", key)
    panel.scripts.OnUpdate(panel)

    local hovered
    for _, row in ipairs(objects) do
        if row.item and row.item.link == wolf then
            hovered = row
            break
        end
    end
    expect(hovered).toBeTruthy()
    GameTooltip = {
        IsOwned = function(_, row)
            return row == hovered
        end,
        Hide = function(self)
            self.hidden = true
        end,
    }

    rows = { auction(bear, 1, 20) }
    frame:OnEvent("ITEM_SEARCH_RESULTS_UPDATED", key)
    panel.scripts.OnUpdate(panel)

    expect(hovered.item.link).toBe(bear)
    expect(GameTooltip.hidden).toBeTruthy()
end)

it("attaches on an auctioneer interaction even when Blizzard loads the frame later", function()
    Enum = { PlayerInteractionType = { Auctioneer = 21 } }
    expect(registered.PLAYER_INTERACTION_MANAGER_FRAME_SHOW).toBeTruthy()
    frame:OnEvent("PLAYER_INTERACTION_MANAGER_FRAME_SHOW", 11)
    expect(addon.house).toBeNil()
    frame:OnEvent("PLAYER_INTERACTION_MANAGER_FRAME_SHOW", 21)
    local launcher = find("Open dottrader")
    expect(launcher.parent).toBe(UIParent)

    AuctionHouseFrame = CreateFrame("Frame")
    frame:OnEvent("ADDON_LOADED", "Blizzard_AuctionHouseUI")
    expect(launcher.parent).toBe(AuctionHouseFrame)
    click("Open dottrader")
    expect(find("Refresh").parent.shown).toBeTruthy()

    frame:OnEvent("PLAYER_INTERACTION_MANAGER_FRAME_HIDE", 11)
    expect(launcher.shown).toBeTruthy()
    frame:OnEvent("PLAYER_INTERACTION_MANAGER_FRAME_HIDE", 21)
    expect(launcher.shown).toBeFalsy()
    expect(addon.house).toBeNil()
end)

it("opens from the native frame when the auction show event is missing", function()
    AuctionHouseFrame = CreateFrame("Frame")
    AuctionHouseFrame:Hide()
    frame:OnEvent("ADDON_LOADED", "Blizzard_AuctionHouseUI")
    AuctionHouseFrame:Show()
    expect(find("Open dottrader").parent).toBe(AuctionHouseFrame)
    expect(addon.house).toBe("Horde")
end)

describe("Goldmaker in the auction house", function()
    local host, searchText, searches, nextFrame
    beforeEach(function()
        host = CreateFrame("Frame", nil, UIParent)
        AuctionHouseFrame = host
        AuctionHouseFrameDisplayMode = { Buy = { "SearchBar" }, ItemSell = { "ItemSellFrame" } }
        host.AuctionsTab = CreateFrame("Button", nil, host)
        host.SellTab = CreateFrame("Button", nil, host)
        host.Tabs = { CreateFrame("Button"), host.SellTab, host.AuctionsTab }
        function host.SellTab:GetRight()
            return 1043
        end
        function host.AuctionsTab:GetLeft()
            return 1046
        end
        function host.AuctionsTab:GetWidth()
            return 84
        end
        function host.AuctionsTab:GetHeight()
            return 32
        end
        function host:SetTitle(text)
            self.title = text
        end
        function host:SetDisplayMode(mode)
            self.displayMode = mode
        end
        function host:SetSearchText(name)
            if self.displayMode ~= AuctionHouseFrameDisplayMode.Buy then
                return false
            end
            searchText = name
            return true
        end
        searches, searchText = 0, nil
        nextFrame = nil
        C_Timer = {
            After = function(_, callback)
                nextFrame = callback
            end,
        }
        function IsShiftKeyDown()
            return true
        end
        host.SearchBar = {
            StartSearch = function()
                searches = searches + 1
            end,
        }
        C_AuctionHouse.IsThrottledMessageSystemReady = function()
            return true
        end
        function hooksecurefunc(target, method, callback)
            local original = target[method]
            target[method] = function(...)
                local result = original(...)
                callback(...)
                return result
            end
        end
        function PanelTemplates_SelectTab(button)
            button.selected = true
            button:SetEnabled(false)
        end
        function PanelTemplates_DeselectTab(button)
            button.selected = false
            button:SetEnabled(true)
        end
        function PanelTemplates_TabResize(tab, padding, absolute, minimum)
            tab.width = absolute or math.max(minimum, 56 + 20 + padding)
        end
    end)

    it("uses the rendered Auctions size and the gap after Sell", function()
        frame:OnEvent("AUCTION_HOUSE_SHOW")
        local tab = find("dottrader")
        expect(tab.width).toBe(84)
        expect(tab.height).toBe(32)
        expect(tab.anchor[2]).toBe(host.AuctionsTab)
        expect(tab.anchor[4]).toBe(3)
        expect(tab.anchor[5]).toBe(0)
    end)

    it("measures the row again after the auction house reopens", function()
        frame:OnEvent("AUCTION_HOUSE_SHOW")
        local tab = find("dottrader")
        frame:OnEvent("AUCTION_HOUSE_CLOSED")
        function host.AuctionsTab:GetWidth()
            return 90
        end
        function host.SellTab:GetRight()
            return 1041
        end
        frame:OnEvent("AUCTION_HOUSE_SHOW")
        expect(tab.width).toBe(90)
        expect(tab.anchor[4]).toBe(5)
    end)

    it("opens inside the native window and yields to Sell without adding a Blizzard mode", function()
        frame:OnEvent("AUCTION_HOUSE_SHOW")
        local tab = find("dottrader")
        expect(tab.anchor[2]).toBe(host.AuctionsTab)
        click("dottrader")
        local content = find("Refresh").parent
        expect(content.parent.parent).toBe(host)
        expect(content:IsVisible()).toBeTruthy()
        expect(host.title).toBe("dottrader")
        expect(tab.selected).toBeTruthy()
        expect(#host.Tabs).toBe(3)
        host:SetDisplayMode(AuctionHouseFrameDisplayMode.ItemSell)
        expect(content:IsVisible()).toBeFalsy()
        expect(tab.selected).toBeFalsy()
        expect(host.displayMode).toBe(AuctionHouseFrameDisplayMode.ItemSell)
    end)

    it("switches to Buy and searches once for a Shift-clicked row", function()
        frame:OnEvent("AUCTION_HOUSE_SHOW")
        click("dottrader")
        function C_Item.GetItemNameByID()
            return "Cap"
        end
        addon.browseLink(wolf)
        expect(host.displayMode).toBe(AuctionHouseFrameDisplayMode.Buy)
        expect(searchText).toBe("Cap")
        expect(searches).toBe(1)
        expect(find("Refresh").parent:IsVisible()).toBeFalsy()
    end)

    local function openItem()
        frame:OnEvent("AUCTION_HOUSE_SHOW")
        click("dottrader")
        rows = { auction(wolf, 1, 10) }
        frame:OnEvent("ITEM_SEARCH_RESULTS_UPDATED", key)
        local panel = find("Refresh").parent
        panel.scripts.OnUpdate(panel)
        function C_Item.GetItemNameByID()
            return "Cap"
        end
    end

    it("searches for the selected item from View in Buy without a modifier", function()
        openItem()
        IsShiftKeyDown = function()
            return false
        end
        click("View in Buy")
        expect(searchText).toBe("Cap")
        expect(searches).toBe(1)
    end)

    it("shows a tooltip on the selected item heading and supports Shift-click", function()
        openItem()
        local heading = find(wolf).parent
        local link
        GameTooltip = {
            SetOwner = function(_, owner)
                expect(owner).toBe(heading)
            end,
            SetHyperlink = function(_, value)
                link = value
            end,
            Show = function() end,
            AddLine = function() end,
            IsOwned = function()
                return false
            end,
        }
        heading.scripts.OnEnter(heading)
        expect(link).toBe(wolf)
        heading.scripts.OnClick(heading)
        expect(searchText).toBe("Cap")
        expect(searches).toBe(1)
    end)

    it("leaves an open chat draft alone when clicking View in Buy", function()
        openItem()
        IsShiftKeyDown = function()
            return false
        end
        ChatFrameUtil = {
            GetActiveWindow = function()
                return {}
            end,
            InsertLink = function()
                error("Unexpected chat insertion")
            end,
        }
        click("View in Buy")
        expect(searches).toBe(0)
    end)

    it("updates the tooltip when the same offer gains more peer evidence", function()
        openItem()
        local heading = find(wolf).parent
        local item, owner, text = heading.item
        GameTooltip = {
            SetOwner = function(_, button)
                owner, text = button, ""
            end,
            SetHyperlink = function() end,
            AddLine = function(_, line)
                text = text .. line
            end,
            Show = function() end,
            Hide = function()
                owner = nil
            end,
            IsOwned = function(_, button)
                return owner == button
            end,
        }
        item.multiple, item.support = 2, 3
        heading.scripts.OnEnter(heading)
        expect(text:find("2.00x", 1, true)).toBeTruthy()
        item.multiple, item.support = 1.1, 7
        heading:ShowItem(item, "suffix")
        expect(text:find("1.10x", 1, true)).toBeTruthy()
    end)

    it("handles a Shift-click forwarded from Blizzard without taking over other tabs", function()
        frame:OnEvent("AUCTION_HOUSE_SHOW")
        click("dottrader")
        host:SetSearchText("Linen Cloth")
        nextFrame()
        expect(searchText).toBe("Linen Cloth")
        expect(searches).toBe(1)
        host:SetDisplayMode(AuctionHouseFrameDisplayMode.ItemSell)
        host:SetSearchText("Wool Cloth")
        expect(host.displayMode).toBe(AuctionHouseFrameDisplayMode.ItemSell)
        expect(searches).toBe(1)
    end)

    it("leaves a Shift-clicked stack with Blizzard's split dialog", function()
        frame:OnEvent("AUCTION_HOUSE_SHOW")
        click("dottrader")
        host:SetSearchText("Linen Cloth")
        StackSplitFrame = CreateFrame("Frame")
        nextFrame()
        expect(searches).toBe(0)
        expect(find("Refresh").parent:IsVisible()).toBeTruthy()
    end)

    it("discards pending bag searches after leaving Goldmaker", function()
        frame:OnEvent("AUCTION_HOUSE_SHOW")
        click("dottrader")
        host:SetSearchText("Linen Cloth")
        host:SetDisplayMode(AuctionHouseFrameDisplayMode.ItemSell)
        click("dottrader")
        nextFrame()
        expect(searches).toBe(0)
    end)

    it("stops if another add-on prevents the switch to Buy", function()
        frame:OnEvent("AUCTION_HOUSE_SHOW")
        click("dottrader")
        function host:SetDisplayMode() end
        addon.browseLink(wolf)
        expect(nextFrame).toBeNil()
        expect(searches).toBe(0)
    end)

    it("opens a standalone panel when TSM parks the auction frame off screen", function()
        frame:OnEvent("AUCTION_HOUSE_SHOW")
        function UIParent:GetEffectiveScale()
            return 1
        end
        function host:GetEffectiveScale()
            return 0.001
        end
        function host:GetCenter()
            return 100000, 100000
        end
        function host:GetWidth()
            return 800
        end
        function host:GetHeight()
            return 538
        end
        addon.togglePanel()
        expect(find("Refresh").parent.parent.parent).toBe(UIParent)
        expect(find("dottrader").selected).toBeFalsy()
    end)

    it("moves the launcher when another add-on parks and restores the visible frame", function()
        local scale = 1
        function UIParent:GetEffectiveScale()
            return 1
        end
        function host:GetEffectiveScale()
            return scale
        end
        function host:GetCenter()
            return nil
        end
        frame:OnEvent("AUCTION_HOUSE_SHOW")
        scale = 0.001
        host:SetDisplayMode({})
        local launcher = find("Open dottrader")
        expect(launcher:IsVisible()).toBeTruthy()
        expect(launcher.parent).toBe(UIParent)
        click("Open dottrader")
        local standalone = find("Refresh").parent.parent
        expect(standalone:IsVisible()).toBeTruthy()

        scale = 1
        host:SetDisplayMode(AuctionHouseFrameDisplayMode.Buy)
        expect(launcher:IsVisible()).toBeFalsy()
        expect(standalone:IsVisible()).toBeFalsy()
        click("dottrader")
        expect(find("Refresh").parent.parent.parent).toBe(host)
    end)

    it("falls back to a native tab when LibStub has no usable tab library", function()
        LibStub = {
            GetLibrary = function()
                return {}
            end,
        }
        frame:OnEvent("AUCTION_HOUSE_SHOW")
        click("dottrader")
        expect(find("dottrader").selected).toBeTruthy()
    end)

    it("joins a shared tab strip provided by another add-on", function()
        local count, attached, button = 0
        local shared = {}
        function shared:CreateTab(id, page, label)
            expect(id).toBe("goldmaker")
            attached = page
            button = CreateFrame("Button", nil, host)
            button:SetText(label)
            button:SetPoint("LEFT", host, "RIGHT", 77, 0)
            count = count + 1
        end
        function shared:GetButton()
            return button
        end
        function shared:SetSelected(id)
            expect(id).toBe("goldmaker")
            attached:Show()
        end
        LibStub = {
            GetLibrary = function(_, name, optional)
                expect(name).toBe("LibAHTab-1-0")
                expect(optional).toBeTruthy()
                return shared
            end,
        }
        frame:OnEvent("AUCTION_HOUSE_SHOW")
        frame:OnEvent("AUCTION_HOUSE_SHOW")
        addon.togglePanel()
        expect(find("Refresh").parent.parent).toBe(attached)
        expect(button.anchor[4]).toBe(77)
        expect(button.width).toBe(84)
        expect(count).toBe(1)
    end)

    it("reuses the tab when the auctioneer opens twice", function()
        frame:OnEvent("AUCTION_HOUSE_SHOW")
        click("dottrader")
        local count = #objects
        frame:OnEvent("AUCTION_HOUSE_SHOW")
        frame:OnEvent("AUCTION_HOUSE_CLOSED")
        expect(find("Refresh").parent:IsVisible()).toBeFalsy()
        frame:OnEvent("AUCTION_HOUSE_SHOW")
        click("dottrader")
        expect(#objects).toBe(count)
        expect(find("Refresh").parent:IsVisible()).toBeTruthy()
    end)
end)

it("sends the clicked row to auction search only while Shift is held", function()
    frame:OnEvent("AUCTION_HOUSE_SHOW")
    click("Open dottrader")
    click("Expert list & tools")
    local panel = find("Refresh").parent
    rows = { auction(bear, 1, 5), auction(wolf, 1, 10) }
    frame:OnEvent("ITEM_SEARCH_RESULTS_UPDATED", key)
    panel.scripts.OnUpdate(panel)
    click("Vendor")

    local row = find(wolf).parent
    local held, searched = false, nil
    IsShiftKeyDown = function()
        return held
    end
    addon.browseLink = function(link)
        searched = link
    end

    row.scripts.OnClick(row)
    expect(searched).toBeNil()
    held = true
    row.scripts.OnClick(row)
    expect(searched).toBe(wolf)
end)

describe("sale rates in an open suffix scan", function()
    local panel, book, offers
    beforeEach(function()
        UnitGUID = function()
            return "seller"
        end
        frame:OnEvent("AUCTION_HOUSE_SHOW")
        book = addon.trading:history()
        local listing = { link = wolf, duration = 3, quantity = 1, deposit = 5, price = 60 }
        for _ = 1, 4 do
            addon.resolvePost(book, listing, false, day - 29)
        end
        book.listings[22] = listing
        TSM_API = {
            GetCustomPriceValue = function(expression)
                if expression == "10000 * dbregionsalerate" then
                    return 9000
                end
            end,
        }
        offers = { auction(wolf, 1, 10), auction(wolf, 1, 60), auction(bear, 1, 10), auction(bear, 1, 40) }
        local feed = addon.newScanFeed({
            read = function(index)
                return offers[index + 1]
            end,
        }, GetServerTime(), "Horde")
        for i = 0, #offers - 1 do
            feed:collect(i)
        end
        feed.count = #offers
        feed:priceBatch(true)
        addon.scan.data, addon.scan.show = feed:complete(), true
        click("Open dottrader")
        click("Expert list & tools")
        click("Sort by sale rate")
        panel = find("Refresh").parent
    end)

    local function paint()
        if panel.scripts.OnUpdate then
            panel.scripts.OnUpdate(panel)
        end
    end

    it("replaces a regional rate with the fifth expiry and keeps the selected roll", function()
        local first = find("R 90%").parent
        expect(first.item.link).toBe(wolf)
        first.scripts.OnClick(first)
        frame:OnEvent("AUCTION_HOUSE_AUCTIONS_EXPIRED", 22)
        paint()
        expect(first.item.link).toBe(bear)
        local expired = find("You 0/5").parent
        expect(expired.item.link).toBe(wolf)
        expect(expired.bg:IsShown()).toBeTruthy()
    end)

    it("keeps the player's selection when a rate changes in Last search", function()
        rows, addon.lastKey = offers, key
        click("Last search")
        local first = find("R 90%").parent
        first.scripts.OnClick(first)
        frame:OnEvent("AUCTION_HOUSE_AUCTIONS_EXPIRED", 22)
        paint()
        expect(find("You 0/5").parent.bg:IsShown()).toBeTruthy()
    end)

    it("counts one confirmed sale even if two owned updates arrive before painting", function()
        Enum = { AuctionStatus = { Sold = 1 } }
        function C_AuctionHouse.GetOwnedAuctions()
            return {
                {
                    auctionID = 22,
                    itemLink = wolf,
                    quantity = 1,
                    status = 1,
                    bidAmount = 60,
                    buyoutAmount = 60,
                },
            }
        end
        frame:OnEvent("OWNED_AUCTIONS_UPDATED")
        frame:OnEvent("OWNED_AUCTIONS_UPDATED")
        paint()
        expect(find("You 1/5").parent.item.link).toBe(wolf)
        expect(panel.scripts.OnUpdate).toBeNil()
        frame:OnEvent("OWNED_AUCTIONS_UPDATED")
        expect(panel.scripts.OnUpdate).toBeNil()
    end)

    it("leaves a buy review alone and refreshes the rate on return", function()
        GetMoney = function()
            return 100
        end
        local row = find("R 90%").parent
        addon.trading:buy(
            { item = row.item, link = wolf, price = 10, id = 45, expires = GetServerTime() + 10 },
            "suffix"
        )
        local review = addon.trading.review
        expect(review).toBeTruthy()
        frame:OnEvent("AUCTION_HOUSE_AUCTIONS_EXPIRED", 22)
        paint()
        expect(addon.trading.review).toBe(review)
        expect(row.item.link).toBe(wolf)
        click("Back")
        expect(find("You 0/5").parent.item.link).toBe(wolf)
    end)

    it("drops aged-out posts on refresh without a new full scan", function()
        frame:OnEvent("AUCTION_HOUSE_AUCTIONS_EXPIRED", 22)
        click("Refresh")
        expect(find("You 0/5").parent.item.link).toBe(wolf)
        day = day + 1
        click("Refresh")
        local first = find("R 90%").parent
        expect(first.item.link).toBe(wolf)
        expect(first.item.posts).toBeNil()
    end)
end)

describe("a vendor purchase with limited cash", function()
    local cash, requested, stone
    beforeEach(function()
        cash = 24
        requested = nil
        frame:OnEvent("AUCTION_HOUSE_SHOW")
        click("Open dottrader")
        click("Expert list & tools")
        function addon.trading:cash()
            return cash
        end
        function addon.trading:quote(item, quantity)
            requested = { item = item, quantity = quantity }
        end
        stone = {
            link = "item:2835",
            key = "2835",
            cost = 5,
            quantity = 1,
            commodity = 2835,
            available = 6,
            value = 7,
            margin = 2,
            discount = 0,
        }
        addon.scan.show = true
        addon.scan.data = { vendor = { stone }, suffix = {}, count = 1, missing = 0 }
        click("Vendor")
    end)

    it("fills only four units without sending a quote until Buy", function()
        click("Max affordable")
        expect(requested).toBeNil()
        click("Buy")
        expect(requested.item).toBe(stone)
        expect(requested.quantity).toBe(4)
    end)

    it("keeps a chosen quantity when more money arrives", function()
        click("Max affordable")
        cash = 100
        frame:OnEvent("PLAYER_MONEY")
        find("Max 6 units     Spend 30c     Vendor payout 42c     Gain |cff70ef65+12c|r")
        click("Buy")
        expect(requested.quantity).toBe(4)
    end)

    it("disables the shortcut when current funds are unknown", function()
        cash = nil
        frame:OnEvent("PLAYER_MONEY")
        expect(find("Max affordable").enabled).toBeFalsy()
        expect(requested).toBeNil()
    end)

    it("resets quantity when a matching search reports a smaller supply", function()
        click("Max affordable")
        local revised = {}
        for field, value in pairs(stone) do
            revised[field] = value
        end
        revised.available = 3
        addon.scan.data.vendor[1] = revised
        addon.scanChanged("stock")
        click("Buy")
        expect(requested.quantity).toBe(1)
    end)

    it("prints the same affordable order in chat", function()
        run("", "x4 | Buyout 0g 0s 20c | Vendor profit 0g 0s 8c")
        expect(requested).toBeNil()
    end)
end)
