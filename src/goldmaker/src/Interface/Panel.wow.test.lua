local objects, fields, find, click
beforeEach(function()
    -- Script and lifecycle harness. Does not simulate native rendering or hit testing.
    objects, fields = {}, {}
    local widget = {}
    local function noop() end
    for name in
        ("SetSize SetPoint SetBackdrop SetBackdropColor SetBackdropBorderColor SetAllPoints SetWidth SetJustifyH SetWordWrap SetFrameStrata SetClampedToScreen SetMovable EnableMouse RegisterForDrag SetColorTexture SetTexture SetFontObject SetTextInsets SetAutoFocus SetNumeric SetMaxLetters ClearFocus SetFocus SetFrameLevel ClearAllPoints"):gmatch(
            "%S+"
        )
    do
        widget[name] = noop
    end
    function CreateFrame(kind, _, parent, template)
        local obj = setmetatable(
            { kind = kind, scripts = {}, parent = parent, template = template, shown = true },
            { __index = widget }
        )
        objects[#objects + 1] = obj
        if kind == "EditBox" then
            fields[#fields + 1] = obj
        end
        return obj
    end
    function widget:CreateFontString()
        return CreateFrame("FontString", nil, self)
    end
    function widget:CreateTexture()
        return CreateFrame("Texture", nil, self)
    end
    function widget:SetParent(parent)
        self.parent = parent
    end
    function widget:SetPoint(...)
        self.anchor = { ... }
    end
    function widget:HookScript(name, callback)
        expect(self.scripts[name]).toBeFalsy()
        self.scripts[name] = callback
    end
    function widget:SetText(text)
        self.text = text
    end
    function widget:GetText()
        return self.text
    end
    function widget:SetScript(event, callback)
        self.scripts[event] = callback
    end
    function widget:SetEnabled(enabled)
        self.enabled = enabled
    end
    function widget:GetFrameLevel()
        return 1
    end
    function widget:IsShown()
        return self.shown
    end
    function widget:SetShown(value)
        self.shown = value
    end
    function widget:Show()
        local changed = not self.shown
        self.shown = true
        if changed and self.scripts.OnShow then
            self.scripts.OnShow(self)
        end
    end
    function widget:IsVisible()
        return self.shown and (not self.parent or self.parent:IsVisible())
    end
    function widget:Hide()
        self.shown = false
        if self.scripts.OnHide then
            self.scripts.OnHide(self)
        end
    end
    function find(text)
        for _, obj in ipairs(objects) do
            if obj.text == text then
                return obj
            end
        end
        error("Missing widget " .. text)
    end
    function click(text)
        local obj = find(text)
        assert(obj.enabled ~= false and obj.shown, text)
        obj.scripts.OnClick(obj)
    end
    UIParent = CreateFrame("Frame")
    C_CurrencyInfo = {
        GetCoinTextureString = function(n)
            return n .. "c"
        end,
    }
end)

it("keeps a sale tied to the original selection during a search update", function()
    frame:OnEvent("AUCTION_HOUSE_SHOW")
    click("goldmaker")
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

describe("posting during a full scan", function()
    local action, copper, deposit, guid, requested
    local link = "|Hitem:2589|h[Linen Cloth]|h"
    local function cloth(price)
        return { itemLink = link, commodity = 2589, quantity = 1, available = 20, buyoutAmount = price }
    end

    beforeEach(function()
        frame:OnEvent("AUCTION_HOUSE_SHOW")
        click("goldmaker")
        action, deposit, guid, requested = find("Buy"), 2, "bag-1", nil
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
        click("Full Scan")
        addon.scan:tick()
        click("Post")
        copper = find("31")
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
        find("Paid for 4   100c     Suggested each   25c     Deposit   3c")
        find("Match scan     Gain if sold   |cffff8070-5c|r     Min for profit each   27c")
        action.scripts.OnClick(action)
        expect(requested).toBe(25)
    end)

    it("keeps a typed price for the same stack while updating the suggestion", function()
        editPrice()
        addon.scan:tick()
        addon.scan:tick()
        find("Paid for 4   100c     Suggested each   25c     Deposit   2c")
        expect(copper:GetText()).toBe("38")
        action.scripts.OnClick(action)
        expect(requested).toBe(38)
    end)

    it("rechecks the deposit without changing the player's price on a money event", function()
        editPrice()
        deposit = 3
        frame:OnEvent("PLAYER_MONEY")
        find("Paid for 4   100c     Suggested each   31c     Deposit   3c")
        expect(copper:GetText()).toBe("38")
    end)

    it("withdraws a checked label on passive updates after a failed check", function()
        local snapshot = addon.scan.preview
        snapshot.checkedCommodities["2589"] = true
        addon.scanChanged("stock")
        find("Checked stock     Gain if sold   |cff70ef65+17c|r     Min for profit each   27c")

        snapshot.unverifiedCommodities = { ["2589"] = true }
        addon.scanChanged()
        find("Unverified stock     Gain if sold   |cff70ef65+17c|r     Min for profit each   27c")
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
        find("Market changed. Review and click Post again.")
        expect(copper:GetText()).toBe("25")
        action.scripts.OnClick(action)
        expect(requested).toBe(25)
    end)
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
        click("goldmaker")
        click("Materials")
        click("Check again")
    end)

    local function finishCheck()
        table.insert(scan.data.materials, stone)
        scan.checking = false
        addon.scanChanged("stock")
        expect(quoted).toBeNil()
    end

    it("quotes the checked material even when another row ranks first", function()
        finishCheck()
        click("Buy")
        expect(quoted).toBe(stone)
    end)

    it("keeps following the requested material through a balance update", function()
        frame:OnEvent("PLAYER_MONEY")
        finishCheck()
        click("Buy")
        expect(quoted).toBe(stone)
    end)

    it("keeps a new selection made while the stock check was pending", function()
        frame:OnEvent("PLAYER_MONEY")
        local row = find(wool.link).parent
        row.scripts.OnClick(row)
        finishCheck()
        click("Buy")
        expect(quoted).toBe(wool)
    end)

    it("stops following the purchase when the player changes views", function()
        frame:OnEvent("PLAYER_MONEY")
        click("Dip Watch")
        click("Materials")
        finishCheck()
        click("Buy")
        expect(quoted).toBe(linen)
    end)

    it("does not redirect a later stock update after a failed check", function()
        frame:OnEvent("PLAYER_MONEY")
        scan.checking = false
        scan.message = "Check timed out. Retry."
        addon.scanChanged()
        finishCheck()
        click("Buy")
        expect(quoted).toBe(linen)
    end)
end)

it("pages results and reuses widgets after closing with a pending update", function()
    frame:OnEvent("AUCTION_HOUSE_SHOW")
    click("goldmaker")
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
    expect(find("goldmaker").shown).toBeFalsy()
    frame:OnEvent("AUCTION_HOUSE_SHOW")
    click("goldmaker")
    expect(#objects).toBe(allocated)
    expect(find("goldmaker").parent).toBe(UIParent)
    frame:OnEvent("AUCTION_HOUSE_CLOSED")
end)

it("anchors to Blizzard when visible and falls back when hidden", function()
    AuctionHouseFrame = CreateFrame("Frame")
    frame:OnEvent("AUCTION_HOUSE_SHOW")
    local button = find("goldmaker")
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
    click("goldmaker")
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
    local launcher = find("goldmaker")
    expect(launcher.parent).toBe(UIParent)

    AuctionHouseFrame = CreateFrame("Frame")
    frame:OnEvent("ADDON_LOADED", "Blizzard_AuctionHouseUI")
    expect(launcher.parent).toBe(AuctionHouseFrame)
    click("goldmaker")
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
    expect(find("goldmaker").parent).toBe(AuctionHouseFrame)
    expect(addon.house).toBe("Horde")
end)

describe("Goldmaker in the auction house", function()
    local host, searchText, searches, nextFrame
    beforeEach(function()
        host = CreateFrame("Frame", nil, UIParent)
        AuctionHouseFrame = host
        AuctionHouseFrameDisplayMode = { Buy = { "SearchBar" }, ItemSell = { "ItemSellFrame" } }
        host.AuctionsTab = CreateFrame("Button", nil, host)
        host.Tabs = { CreateFrame("Button"), CreateFrame("Button"), host.AuctionsTab }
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
        function PanelTemplates_TabResize() end
    end)

    it("opens inside the native window and yields to Sell without adding a Blizzard mode", function()
        frame:OnEvent("AUCTION_HOUSE_SHOW")
        local tab = find("Goldmaker")
        expect(tab.anchor[2]).toBe(host.AuctionsTab)
        click("Goldmaker")
        local content = find("Refresh").parent
        expect(content.parent.parent).toBe(host)
        expect(content:IsVisible()).toBeTruthy()
        expect(host.title).toBe("Goldmaker")
        expect(tab.selected).toBeTruthy()
        expect(#host.Tabs).toBe(3)
        host:SetDisplayMode(AuctionHouseFrameDisplayMode.ItemSell)
        expect(content:IsVisible()).toBeFalsy()
        expect(tab.selected).toBeFalsy()
        expect(host.displayMode).toBe(AuctionHouseFrameDisplayMode.ItemSell)
    end)

    it("switches to Buy and searches once for a Shift-clicked row", function()
        frame:OnEvent("AUCTION_HOUSE_SHOW")
        click("Goldmaker")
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
        click("Goldmaker")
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
        click("Goldmaker")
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
        click("Goldmaker")
        host:SetSearchText("Linen Cloth")
        StackSplitFrame = CreateFrame("Frame")
        nextFrame()
        expect(searches).toBe(0)
        expect(find("Refresh").parent:IsVisible()).toBeTruthy()
    end)

    it("discards pending bag searches after leaving Goldmaker", function()
        frame:OnEvent("AUCTION_HOUSE_SHOW")
        click("Goldmaker")
        host:SetSearchText("Linen Cloth")
        host:SetDisplayMode(AuctionHouseFrameDisplayMode.ItemSell)
        click("Goldmaker")
        nextFrame()
        expect(searches).toBe(0)
    end)

    it("stops if another add-on prevents the switch to Buy", function()
        frame:OnEvent("AUCTION_HOUSE_SHOW")
        click("Goldmaker")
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
        expect(find("Goldmaker").selected).toBeFalsy()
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
        local launcher = find("goldmaker")
        expect(launcher:IsVisible()).toBeTruthy()
        expect(launcher.parent).toBe(UIParent)
        click("goldmaker")
        local standalone = find("Refresh").parent.parent
        expect(standalone:IsVisible()).toBeTruthy()

        scale = 1
        host:SetDisplayMode(AuctionHouseFrameDisplayMode.Buy)
        expect(launcher:IsVisible()).toBeFalsy()
        expect(standalone:IsVisible()).toBeFalsy()
        click("Goldmaker")
        expect(find("Refresh").parent.parent.parent).toBe(host)
    end)

    it("falls back to a native tab when LibStub has no usable tab library", function()
        LibStub = {
            GetLibrary = function()
                return {}
            end,
        }
        frame:OnEvent("AUCTION_HOUSE_SHOW")
        click("Goldmaker")
        expect(find("Goldmaker").selected).toBeTruthy()
    end)

    it("joins a shared tab strip provided by another add-on", function()
        local count, attached, button = 0
        local shared = {}
        function shared:CreateTab(id, page, label)
            expect(id).toBe("goldmaker")
            attached = page
            button = CreateFrame("Button", nil, host)
            button:SetText(label)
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
        expect(count).toBe(1)
    end)

    it("reuses the tab when the auctioneer opens twice", function()
        frame:OnEvent("AUCTION_HOUSE_SHOW")
        click("Goldmaker")
        local count = #objects
        frame:OnEvent("AUCTION_HOUSE_SHOW")
        frame:OnEvent("AUCTION_HOUSE_CLOSED")
        expect(find("Refresh").parent:IsVisible()).toBeFalsy()
        frame:OnEvent("AUCTION_HOUSE_SHOW")
        click("Goldmaker")
        expect(#objects).toBe(count)
        expect(find("Refresh").parent:IsVisible()).toBeTruthy()
    end)
end)

it("sends the clicked row to auction search only while Shift is held", function()
    frame:OnEvent("AUCTION_HOUSE_SHOW")
    click("goldmaker")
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
        click("goldmaker")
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
        click("goldmaker")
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
        click("Full Scan")
        addon.scan:tick()
    end)

    local function buyBeforeNextPaint(listing)
        -- The clock has not advanced, so row 250 is ranked but not displayed.
        listings[250] = listing
        addon.scan:tick()
        click("Buy")
        expect(addon.trading.pending).toBeNil()
        find("Stock changed. Review and click Buy again.")
    end

    local function visibleText(fragment, parent)
        for _, widget in ipairs(objects) do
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
        click("Materials")
        click("Use 1 day: 20")
        expect(visibleText("If sold there")).toContain("+89c")
        buyBeforeNextPaint(cloth(25, 1))

        click("Use 1 day: 20")
        expect(visibleText("If sold there")).toContain("-25c")
        click("Buy")
        local request = addon.trading.pending
        expect(request.quote.item.available).toBe(21)
        expect(request.quantity).toBe(20)
    end)

    it("refreshes Dip Watch when the next competing price changes", function()
        click("Dip Watch")
        buyBeforeNextPaint(cloth(26, 15))
        click("Buy")
        expect(addon.trading.pending.quote.item.levels[2].price).toBe(26)
    end)

    it("resets the vendor quantity when a cheaper lot appears", function()
        click("Vendor 1")
        click("Max affordable")
        buyBeforeNextPaint(cloth(23, 4))
        click("Buy")
        expect(addon.trading.pending.quote.item.cost).toBe(23)
        expect(addon.trading.pending.quantity).toBe(1)
    end)

    local function reviewAfterStockChange()
        click("Buy")
        -- The server can confirm our price without confirming the remaining supply.
        addon.addLevel(addon.scan.preview.levels["2589"], 25, 1)
        frame:OnEvent("COMMODITY_PRICE_UPDATED", 25, 25)
        local confirm = find("Confirm Buy")
        expect(confirm:IsVisible()).toBeTruthy()
        return visibleText("Quantity 1 at", confirm.parent)
    end

    it("drops the projected gain if the scan stops before the quote arrives", function()
        click("Materials")
        click("Use 1 day: 20")
        expect(visibleText("Provisional")).toContain("+89c")
        click("Buy")

        run("stop", "Stopped.")
        frame:OnEvent("COMMODITY_PRICE_UPDATED", 25, 500)
        local review = visibleText("Quantity 20 at", find("Confirm Buy").parent)
        expect(review).toContain("Stock changed. Check again before reselling.")
        expect(review).not_.toContain("+89c")
    end)

    it("keeps the warning if Stop restores an older scan with the same low", function()
        local other = addon.commodityOffers(addon.market(), cloth(25, 21), {
            { price = 25, units = 21 },
        }, {})
        addon.scan.data =
            { materials = { other.materials }, vendor = {}, dip = { other.dip }, count = 21, missing = 0 }
        click("Dip Watch")
        click("Buy")

        addon.scan:stop()
        frame:OnEvent("COMMODITY_PRICE_UPDATED", 25, 25)
        local review = visibleText("Quantity 1 at", find("Confirm Buy").parent)
        expect(review).toContain("Stock changed. Check again before reselling.")
        expect(review).not_.toContain("19 left")
    end)

    it("warns in the Materials review when the comparison goes stale", function()
        click("Materials")
        expect(reviewAfterStockChange()).toContain("Stock changed. Check again before reselling.")
    end)

    it("warns in the Dip Watch review when the comparison goes stale", function()
        click("Dip Watch")
        expect(reviewAfterStockChange()).toContain("Stock changed. Check again before reselling.")
    end)
end)

describe("a vendor purchase with limited cash", function()
    local cash, requested, stone
    beforeEach(function()
        cash = 24
        requested = nil
        frame:OnEvent("AUCTION_HOUSE_SHOW")
        click("goldmaker")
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
