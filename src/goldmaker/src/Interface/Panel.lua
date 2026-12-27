local _, addon = ...
local W = addon.widgets
local panel, launcher, activeScan
local state = addon.newPanelState()
local function build()
    local f = W.box(UIParent, nil, nil, 730, 500, true)
    f:SetPoint("RIGHT", UIParent, "RIGHT", -18, 0)
    f:SetFrameStrata("DIALOG")
    f:SetClampedToScreen(true)
    f:SetMovable(true)
    f:EnableMouse(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", function(self)
        self:StartMoving()
    end)
    f:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
    end)
    f:Hide()
    W.text(f, 24, 21, 142, "GameFontNormalLarge"):SetText("goldmaker")
    local close = CreateFrame("Button", nil, f, "UIPanelCloseButton")
    close:SetPoint("TOPRIGHT", -6, -6)
    local rail = W.box(f, 13, 53, 142, 364)
    local detail = W.box(f, 159, 53, 557, 114)
    local list = W.box(f, 159, 170, 557, 247)
    local details = addon.buildDetails(detail, rail)
    local status = W.text(f, 20, 428, 276)
    local page = W.text(list, 248, 218, 110)
    local rows, tabs = nil, {}
    local filters = CreateFrame("Frame", nil, rail)
    filters:SetAllPoints()
    local fields = {}
    local function field(key, label, y)
        W.text(filters, 10, y, 122):SetText(label)
        local box = W.number(filters, 10, y + 16, 105, 7)
        box:SetText(tostring(state[key]))
        fields[key] = box
    end
    local function limit(label, y)
        W.text(filters, 10, y, 122):SetText(label)
        local g = W.number(filters, 10, y + 15, 48, 5)
        local s = W.number(filters, 60, y + 15, 34, 2)
        local c = W.number(filters, 96, y + 15, 34, 2)
        for _, box in ipairs({ g, s, c }) do
            box:SetText("0")
        end
        return function()
            g:ClearFocus()
            s:ClearFocus()
            c:ClearFocus()
            return (tonumber(g:GetText()) or 0) * 10000
                + (tonumber(s:GetText()) or 0) * 100
                + (tonumber(c:GetText()) or 0)
        end
    end
    local buyCap = limit("Buy cap   g / s / c", 34)
    local postCap = limit("Resale cap   g / s / c", 78)
    field("minROI", "Min profit (%)", 122)
    field("minSales", "Min sales", 166)
    local previous, nextPage, skip, undo, record, scanButton, scope, check, buy, postControls, quantity, quantityLabel
    local rollToggle, compare, findRoll, findLabel
    local totals = W.text(f, 432, 466, 278, "GameFontNormalSmall")
    f.dialog = addon.tradeDialog(f)
    local progress = W.text(rail, 10, 304, 122, "GameFontNormalSmall")
    progress:SetWordWrap(true)
    function f:ScanStatus()
        local scan = addon.scan
        local trade = addon.trading
        local blocked = scan.checking or (scan.busy and not scan.preview)
        local inventory = state.mode == "post" or state.mode == "cancel"
        local offers = not inventory and state.mode ~= "sales"
        local cash = trade:cash()
        local count = 1
        if offers and state.selected and state.selected.commodity then
            count = tonumber(quantity:GetText()) or 0
        end
        local share = cash
            and cash > 0
            and state.selected
            and offers
            and state.selected.cost
            and state.selected.cost * count * 100 / cash
        totals:SetText(
            "Bought "
                .. trade.bought
                .. "   Spent "
                .. W.money(trade.spent)
                .. (share and ("   %.1f%% of cash"):format(share) or "")
        )
        buy:SetShown(state.mode ~= "sales")
        buy:SetText(state.mode == "post" and "Post" or state.mode == "cancel" and "Cancel" or "Buy")
        buy:SetEnabled(
            not trade.pending
                and not blocked
                and state.selected ~= nil
                and addon.house ~= nil
                and (inventory or state.selected.quantity == 1)
        )
        scanButton:SetEnabled(not trade.pending)
        scanButton:SetText(scan.busy and "Stop" or "Full Scan")
        scope:SetShown((scan.preview ~= nil or scan.data ~= nil) and offers)
        scope:SetText(scan.show and "Last search" or "Scan results")
        local commodity = offers and state.selected and state.selected.commodity
        quantityLabel:SetShown(commodity ~= nil and commodity ~= false)
        quantity:SetShown(commodity ~= nil and commodity ~= false)
        check:SetShown(offers and not commodity)
        check:SetEnabled(not trade.pending and not blocked and state.selected ~= nil)
        local feedback = scan.feedback
        local different = scan.checked and not addon.sameOffer(scan.checked, state.selected)
        local recent = feedback and feedback.expires > GetServerTime() and feedback.text
        if different and not scan.busy then
            progress:SetText(trade.message or "Select a deal and click Check.")
        else
            progress:SetText(
                scan.checking and scan.message
                    or not different and recent
                    or trade.message
                    or scan.message
                    or "Full Scan finds gear across auctions."
            )
        end
    end
    local window, origin, useDay, lastMaterial, search, searchLabel
    local function render()
        local materials = state.mode == "materials"
        local post = state.mode == "post"
        local cancel = state.mode == "cancel"
        local sales = state.mode == "sales"
        local suffix = state.mode == "suffix"
        local vendorCount, suffixCount = state:tabCounts()
        tabs.vendor:SetText("Vendor" .. vendorCount)
        tabs.suffix:SetText("Suffix" .. suffixCount)
        for mode, tab in pairs(tabs) do
            tab:SetEnabled(mode ~= state.mode)
        end
        filters:SetShown(suffix)
        findRoll:SetShown(suffix and not state.compareID)
        findLabel:SetShown(suffix and not state.compareID)
        rollToggle:SetShown(suffix and addon.scan.show == true and not state.compareID)
        rollToggle:SetText(state.allRolls and "Deals only" or "All rolls")
        compare:SetShown(suffix)
        compare:SetEnabled(state.compareID ~= nil or state.selected ~= nil)
        compare:SetText(state.compareID and "Back to list" or "Compare")
        postControls:SetShown(post)
        if post then
            postControls:display(state.selected)
        end
        local selected = state.selected
        if not addon.sameOffer(selected, lastMaterial) then
            quantity:SetText("1")
            lastMaterial = selected
        end
        search:SetShown(materials)
        searchLabel:SetShown(materials)
        local limit = materials and selected and addon.dayQuantity(selected, addon.trading:cash())
        useDay:SetShown(materials and selected ~= nil)
        useDay:SetEnabled(limit and limit > 0 or false)
        useDay:SetText(limit and ("Use 1 day: " .. limit) or "No daily data")
        details(state)
        window:SetShown(state.mode == "dip")
        window:SetText("History " .. state.window .. "h")
        origin:SetShown(post)
        origin:SetText("From: " .. state.origin)
        f:ScanStatus()
        rows:display()
        local pages = math.max(1, math.ceil(#state.items / state.pageSize))
        page:SetText(("Page %d / %d"):format(state.page, pages))
        previous:SetEnabled(state.page > 1)
        nextPage:SetEnabled(state.page < pages)
        record:SetShown(suffix)
        record:SetEnabled(selected ~= nil)
        skip:SetShown(not sales)
        skip:SetEnabled(selected ~= nil)
        undo:SetShown(sales)
        undo:SetEnabled(selected ~= nil and selected.undoable == true)
        local context = post and "Bags"
            or cancel and "Active"
            or sales and "My sales"
            or addon.scan.show and (addon.scan.preview and "Live results" or "Scan results")
            or "Latest item search"
        if suffix and addon.scan.show then
            status:SetText(
                ("%s  •  %d deal%s  •  %d roll%s"):format(
                    state.compareID and "Compare" or addon.scan.preview and "Live" or "Scan",
                    state.matches,
                    state.matches == 1 and "" or "s",
                    state.total,
                    state.total == 1 and "" or "s"
                )
            )
            return
        end
        status:SetText(
            context
                .. "  •  "
                .. #state.items
                .. (#state.items == 1 and " row" or " rows")
                .. (suffix and "  •  " .. state.matches .. " match filters" or "")
                .. (state.missing > 0 and "    •    " .. state.missing .. " incomplete" or "")
        )
    end
    function f:Refresh(mode, keep)
        if mode and mode ~= state.mode and not addon.trading.pending then
            addon.trading.message = nil
        end
        state:refresh(mode, keep)
        render()
    end
    for index, mode in ipairs({ "vendor", "suffix", "sales" }) do
        tabs[mode] = W.button(
            f,
            164 + (index - 1) * 100,
            18,
            96,
            ({ "Vendor", "Suffix", "My sales" })[index],
            function()
                f:Refresh(mode)
            end
        )
    end
    scanButton = W.button(f, 465, 18, 116, "Full Scan", function()
        addon.trading.message = nil
        if addon.scan.busy then
            addon.scan:stop()
        else
            addon.scan:start()
        end
    end)
    scope = W.button(rail, 10, 334, 122, "Last search", function()
        addon.scan.show = not addon.scan.show
        f:Refresh()
    end)
    check = W.button(f, 377, 419, 90, "Check", function()
        addon.trading.message = nil
        state.pinned = true
        addon.scan:check(state.selected)
    end)
    buy = W.button(f, 298, 419, 75, "Buy", function()
        local item, mode = state.selected, state.mode
        local trade = addon.trading
        if
            not item
            or not addon.house
            or trade.pending
            or trade.review
            or addon.scan.checking
            or (addon.scan.busy and not addon.scan.preview)
        then
            return
        end
        state.pinned = true
        if mode == "post" then
            return trade:post(item, state.duration, postControls:price())
        end
        if mode == "cancel" then
            return trade:cancel(item)
        end
        trade.message = nil
        if item.commodity then
            return trade:quote(item, tonumber(quantity:GetText()), mode)
        end
        local checked = addon.scan:takeQuote(item)
        if checked then
            return trade:buy(checked, mode)
        end
        addon.scan:check(item, function(quote)
            if
                f:IsShown()
                and not f.editor:IsShown()
                and state.selected == item
                and state.mode == mode
                and addon.house
            then
                trade:buy(quote, mode)
            end
        end)
    end)
    for i, mode in ipairs({ "dip", "materials", "destroy", "post", "cancel" }) do
        tabs[mode] = W.button(
            f,
            18 + (i - 1) * 83,
            458,
            82,
            ({ "Dip Watch", "Materials", "Disenchant", "Post", "Cancel" })[i],
            function()
                if mode == "cancel" then
                    addon.trading:query()
                end
                f:Refresh(mode)
            end
        )
    end
    W.button(f, 587, 18, 95, "Refresh", function()
        if state.mode == "cancel" then
            addon.trading:query()
        end
        f:Refresh()
    end)
    W.button(filters, 10, 214, 110, "Apply", function()
        for key, box in pairs(fields) do
            state[key] = tonumber(box:GetText()) or 0
            box:ClearFocus()
        end
        state.maxBuy, state.maxPost = buyCap(), postCap()
        fields.minSales:SetText(tostring(state.minSales))
        state:filter()
        render()
    end)
    rollToggle = W.button(filters, 10, 243, 122, "All rolls", function()
        state.allRolls = not state.allRolls
        state:filter()
        render()
    end)
    compare = W.button(filters, 10, 271, 122, "Compare", function()
        state:toggleCompare()
        render()
    end)
    rows = addon.resultsList(list, state, render)
    previous = W.button(list, 10, 212, 90, "Previous", function()
        state:select((state.page - 2) * state.pageSize + 1)
        render()
    end)
    nextPage = W.button(list, 456, 212, 90, "Next", function()
        state:select(state.page * state.pageSize + 1)
        render()
    end)
    local editor
    editor, record = addon.saleEditor(f, state)
    findLabel = W.text(list, 108, 218, 38, "GameFontNormalSmall")
    findLabel:SetText("Find")
    findRoll = W.input(list, 140, 212, 94, 48, false)
    findRoll:SetScript("OnTextChanged", function(self)
        if state.mode == "suffix" then
            state.suffixQuery = self:GetText()
            state:filter()
            render()
        end
    end)
    skip = W.button(f, 615, 419, 92, "Skip", function()
        state:skip()
        render()
    end)
    undo = W.button(f, 550, 419, 157, "Undo manual sale", function()
        if state.selected and state.selected.undoable then
            addon.undoSale(addon.market())
            f:Refresh()
        end
    end)
    quantityLabel = W.text(rail, 10, 160, 120, "GameFontNormal")
    quantityLabel:SetText("Quantity")
    quantity = W.number(rail, 10, 180, 110, 6)
    quantity:SetText("1")
    quantity:SetScript("OnTextChanged", function(_, userInput)
        if userInput then
            state.pinned = true
        end
        f:ScanStatus()
    end)
    postControls = addon.postControls(rail, state, function(mode)
        f:Refresh(mode)
    end)
    window = W.button(rail, 10, 119, 122, "History 1h", function()
        state.window = state.window == 1 and 24 or 1
        render()
    end)
    searchLabel = W.text(rail, 10, 96, 122, "GameFontNormal")
    searchLabel:SetText("Name or item ID")
    search = W.input(rail, 10, 116, 120, 48, false)
    search:SetScript("OnTextChanged", function(self)
        if state.mode == "materials" then
            state.search = self:GetText()
            state:filter()
            render()
        end
    end)
    useDay = W.button(rail, 10, 213, 122, "Use 1 day", function()
        local item = state.selected
        local count = item and addon.dayQuantity(item, addon.trading:cash())
        if count and count > 0 then
            quantity:SetText(tostring(count))
        end
    end)
    local nextOrigin = {
        all = "suffix",
        suffix = "dip",
        dip = "materials",
        materials = "vendor",
        vendor = "destroy",
        destroy = "other",
        other = "all",
    }
    origin = W.button(rail, 10, 237, 122, "From: all", function()
        state.origin = nextOrigin[state.origin]
        state:filter()
        render()
    end)
    function f:TradeChanged()
        local trade = addon.trading
        self.dialog:showReview(trade.review)
        if not trade.review and not trade.pending then
            if state.mode == "post" or state.mode == "cancel" then
                return self:Refresh()
            end
            -- The player may have selected a different row while awaiting the server.
            for _, item in ipairs(state.items) do
                if item.purchased then
                    state:filter(state.selected)
                    return render()
                end
            end
        end
        self:ScanStatus()
    end
    if list.EnableMouseWheel then
        list:EnableMouseWheel(true)
        list:SetScript("OnMouseWheel", function(_, delta)
            if f.dialog:IsShown() or editor:IsShown() or not state.selected then
                return
            end
            for i, row in ipairs(state.items) do
                if row == state.selected then
                    state:select(math.max(1, math.min(#state.items, i + (delta > 0 and -1 or 1))))
                    render()
                    break
                end
            end
        end)
    end
    f:SetScript("OnHide", function()
        if addon.trading.review or (addon.trading.pending and addon.trading.pending.kind == "Quote") then
            addon.trading:fail("Review closed.")
        end
        f.dialog:Hide()
        editor:Hide()
        f:SetScript("OnUpdate", nil)
        state:clear()
        rows:clear()
    end)
    return f
end

function addon.togglePanel()
    panel = panel or build()
    if panel:IsShown() then
        panel:Hide()
    else
        panel:Show()
        panel:Refresh()
    end
end

-- Anchor inside the title bar, leaving Blizzard's close button and display tabs alone.
-- The default auction UI can load after AUCTION_HOUSE_SHOW or be hidden by another add-on.
local watched, auctionOpen, onOpen
function addon.auctionFrame()
    return AuctionHouseFrame
end

local function placeLauncher()
    local host = addon.auctionFrame()
    if host and host ~= watched then
        watched = host
        host:HookScript("OnShow", function()
            if auctionOpen then
                placeLauncher()
            else
                onOpen()
            end
        end)
        host:HookScript("OnHide", placeLauncher)
    end
    if not auctionOpen then
        return
    end
    launcher:ClearAllPoints()
    if host and host:IsShown() then
        launcher:SetParent(host)
        launcher:SetPoint("TOPRIGHT", host, "TOPRIGHT", -40, -2)
        launcher:SetFrameLevel(host:GetFrameLevel() + 5)
    else
        launcher:SetParent(UIParent)
        launcher:SetPoint("TOP", UIParent, "TOP", 0, -28)
        launcher:SetFrameLevel(UIParent:GetFrameLevel() + 5)
    end
end

-- Observe a frame that loads before the interaction event, or is already visible.
function addon.watchAuctionFrame(open)
    onOpen = open
    placeLauncher()
    if watched and watched:IsShown() and not auctionOpen then
        open()
    end
end

function addon.auctionWindow(open)
    if not UIParent then
        return
    end
    auctionOpen = open
    if open then
        launcher = launcher or W.button(UIParent, 0, 0, 116, "goldmaker", addon.togglePanel)
        placeLauncher()
        if C_Timer and not addon.auctionFrame() then
            C_Timer.After(0, placeLauncher)
        end
    end
    if launcher then
        launcher:SetShown(open)
    end
    if not open and panel then
        activeScan = nil
        panel:Hide()
    end
end

function addon.scanChanged(refresh)
    if panel and panel:IsShown() and not panel.editor:IsShown() and not panel.dialog:IsShown() then
        if refresh then
            if refresh == "stopped" then
                activeScan = nil
            end
            local scan = addon.scan
            if refresh == "removed" then
                addon.trading.message = nil
            end
            local data = scan.preview or scan.data
            local mode = state.mode
            local keep = true
            if refresh == "batch" or refresh == "complete" then
                if not scan.show then
                    return panel:ScanStatus()
                end
                if data.comparisons ~= activeScan then
                    activeScan = data.comparisons
                    keep = false
                    if mode == "sales" or mode == "post" or mode == "cancel" then
                        mode = "suffix"
                    end
                end
                if keep and (mode == "sales" or mode == "post" or mode == "cancel") then
                    return panel:ScanStatus()
                end
            end
            panel:Refresh(mode, keep and refresh ~= "stopped")
        else
            panel:ScanStatus()
        end
    end
end

function addon.invalidatePanel()
    if addon.scan.show and state.mode ~= "sales" and state.mode ~= "cancel" then
        return
    end
    if panel and panel:IsShown() and not panel.editor:IsShown() and not panel.dialog:IsShown() then
        panel:SetScript("OnUpdate", function(self)
            self:SetScript("OnUpdate", nil)
            if not self.editor:IsShown() and not self.dialog:IsShown() then
                self:Refresh()
            end
        end)
    end
end

function addon.refreshScope()
    if panel and panel:IsShown() and not panel.editor:IsShown() and not panel.dialog:IsShown() then
        panel:Refresh()
    end
end

function addon.updateTrade()
    if panel and panel:IsShown() then
        panel:TradeChanged()
    end
end
