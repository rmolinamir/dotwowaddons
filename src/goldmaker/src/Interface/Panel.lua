local _, addon = ...
local W = addon.widgets
local panel, launcher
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
    local headings = {}
    for i, x in ipairs({ 17, 241, 359, 489 }) do
        headings[i] = W.text(list, x, 10, i == 4 and 58 or 108, "GameFontNormal")
    end
    local page = W.text(list, 240, 218, 90)
    local rows, tabs = {}, {}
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
    local totals = W.text(f, 432, 466, 278, "GameFontNormalSmall")
    f.dialog = addon.tradeDialog(f)
    local progress = W.text(rail, 10, 304, 122, "GameFontNormalSmall")
    progress:SetWordWrap(true)
    function f:ScanStatus()
        local scan = addon.scan
        local trade = addon.trading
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
                and not scan.busy
                and state.selected ~= nil
                and addon.house ~= nil
                and (inventory or state.selected.quantity == 1)
        )
        scanButton:SetEnabled(not trade.pending)
        scanButton:SetText(scan.busy and "Stop" or "Full Scan")
        scope:SetShown(scan.data ~= nil and offers)
        scope:SetText(scan.show and "Last search" or "Scan results")
        local commodity = offers and state.selected and state.selected.commodity
        quantityLabel:SetShown(commodity ~= nil and commodity ~= false)
        quantity:SetShown(commodity ~= nil and commodity ~= false)
        check:SetShown(offers and not commodity)
        check:SetEnabled(not trade.pending and not scan.busy and state.selected ~= nil)
        progress:SetText(
            trade.message
                or scan.checked and scan.checked ~= state.selected and "Select a deal and click Check."
                or scan.message
                or "Full Scan finds gear across auctions."
        )
    end
    local window, origin, useDay, lastMaterial, search, searchLabel
    local function render()
        local materials = state.mode == "materials"
        local post = state.mode == "post"
        local cancel = state.mode == "cancel"
        local sales = state.mode == "sales"
        local suffix = state.mode == "suffix"
        for mode, tab in pairs(tabs) do
            tab:SetEnabled(mode ~= state.mode)
        end
        filters:SetShown(suffix)
        postControls:SetShown(post)
        if post then
            postControls:display(state.selected)
        end
        local selected = state.selected
        if selected ~= lastMaterial then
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
        local labels = materials and { "Item", "Unit", "At low", "Sold 7d" }
            or post and { "Item", "Cost", "Suggested", "ROI" }
            or cancel and { "Item", "Buyout", "Cancel fee", "Bid" }
            or sales and { "Item", "Source", "Gross sale", "Age" }
            or { "Item", "Buyout", "Profit", "ROI" }
        for i, label in ipairs(labels) do
            headings[i]:SetText(label)
        end
        for i, row in ipairs(rows) do
            local index = (state.page - 1) * state.pageSize + i
            local item = state.items[index]
            -- Scrolling can replace the item without another pointer event.
            if row.item ~= item and GameTooltip and GameTooltip:IsOwned(row) then
                GameTooltip:Hide()
            end
            row:SetShown(item ~= nil)
            row.item = item
            if item then
                row.name:SetText(item.link)
                row.price:SetText(sales and (item.manual and "Manual" or "Auto") or W.money(item.cost))
                if cancel then
                    row.price:SetText(W.money(item.value))
                end
                row.profit:SetText(
                    materials and tostring(item.available)
                        or cancel and W.money(item.cost)
                        or (post or sales) and W.money(item.value)
                        or W.gain(item.margin)
                )
                row.roi:SetText(
                    materials and tostring(item.soldUnits or "—")
                        or cancel and W.money(item.bid)
                        or sales and (item.age .. "d")
                        or item.roi and ("%.0f%%"):format(item.roi)
                        or "—"
                )
                row.mark:SetShown(index <= state.matches and suffix)
                row.bg:SetShown(item == selected)
            end
        end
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
            or addon.scan.show and "Scan results"
            or "Latest item search"
        status:SetText(
            context
                .. "  •  "
                .. #state.items
                .. (#state.items == 1 and " row" or " rows")
                .. (suffix and "  •  " .. state.matches .. " match filters" or "")
                .. (state.missing > 0 and "    •    " .. state.missing .. " incomplete" or "")
        )
    end
    function f:Refresh(mode)
        if mode and mode ~= state.mode and not addon.trading.pending then
            addon.trading.message = nil
        end
        state:refresh(mode)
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
            if state.mode == "sales" then
                f:Refresh("vendor")
            end
            addon.scan:start()
        end
    end)
    scope = W.button(rail, 10, 334, 122, "Last search", function()
        addon.scan.show = not addon.scan.show
        f:Refresh()
    end)
    check = W.button(f, 377, 419, 90, "Check", function()
        addon.trading.message = nil
        addon.scan:check(state.selected)
    end)
    buy = W.button(f, 298, 419, 75, "Buy", function()
        local item, mode = state.selected, state.mode
        local trade = addon.trading
        if not item or not addon.house or trade.pending or trade.review or addon.scan.busy then
            return
        end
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
        local checked = addon.scan.quote
        if checked and checked.item == item and checked.expires > GetServerTime() then
            addon.scan.quote = nil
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
        state.minSales = math.max(3, state.minSales)
        fields.minSales:SetText(tostring(state.minSales))
        state:filter()
        render()
    end)
    for i = 1, state.pageSize do
        local row = CreateFrame("Button", nil, list)
        rows[i] = row
        row:SetSize(539, 29)
        row:SetPoint("TOPLEFT", 9, -28 - (i - 1) * 30)
        row.bg = row:CreateTexture(nil, "BACKGROUND")
        row.bg:SetAllPoints()
        row.bg:SetColorTexture(0.13, 0.42, 0.12, 0.55)
        row.mark = row:CreateTexture(nil, "ARTWORK")
        row.mark:SetSize(3, 23)
        row.mark:SetPoint("LEFT")
        row.mark:SetColorTexture(1, 0.78, 0.26, 1)
        row.name = W.text(row, 8, 8, 222)
        row.price = W.text(row, 232, 8, 116)
        row.profit = W.text(row, 350, 8, 128)
        row.roi = W.text(row, 480, 8, 58)
        row:SetScript("OnClick", function()
            state:select((state.page - 1) * state.pageSize + i)
            render()
        end)
        row:SetScript("OnEnter", function(self)
            if self.item and self.item.link:find("item:", 1, true) then
                GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
                GameTooltip:SetHyperlink(self.item.link)
                local lines = addon.marketLines(self.item.link, W.money)
                if lines then
                    for _, line in ipairs(lines) do
                        GameTooltip:AddLine(line)
                    end
                end
                GameTooltip:Show()
            end
        end)
        row:SetScript("OnLeave", function()
            GameTooltip:Hide()
        end)
    end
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
    quantity:SetScript("OnTextChanged", function()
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
                    state:filter()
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
        for _, row in ipairs(rows) do
            row.item = nil
        end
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
        panel:Hide()
    end
end

function addon.scanChanged(refresh)
    if panel and panel:IsShown() and not panel.editor:IsShown() and not panel.dialog:IsShown() then
        if refresh then
            panel:Refresh(#addon.scan.data.vendor > 0 and "vendor" or "suffix")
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
