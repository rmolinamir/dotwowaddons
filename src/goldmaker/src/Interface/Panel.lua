local _, addon = ...
local W = addon.widgets
local panel, activeScan, budgetChanged
local state = addon.newPanelState()

function addon.dealFilters()
    return state:limits()
end

local function suffixHistoryChanged()
    return state.mode == "suffix"
        and addon.scan.show
        and not addon.scan.preview
        and next(addon.changedSales) ~= nil
end

local function build(parent)
    local f = CreateFrame("Frame", nil, parent)
    f:SetSize(800, 500)
    f:Hide()
    local rail = W.box(f, 8, 44, 164, 442)
    local detail = W.box(f, 178, 44, 614, 109)
    local list = W.box(f, 178, 159, 614, 280)
    local details, showResale = addon.buildDetails(detail, rail)
    local status = W.text(f, 184, 448, 275)
    local page = W.text(list, 314, 252, 154)
    local rows, tabs = nil, {}
    local filters = CreateFrame("Frame", nil, rail)
    filters:SetAllPoints()
    local fields = {}
    local function field(key, label, y)
        W.text(filters, 10, y, 144):SetText(label)
        local box = W.number(filters, 10, y + 16, 144, 7)
        box:SetText(tostring(state[key]))
        fields[key] = box
    end
    local function limit(label, y)
        W.text(filters, 10, y, 144):SetText(label)
        local g = W.number(filters, 10, y + 15, 60, 5)
        local s = W.number(filters, 73, y + 15, 39, 2)
        local c = W.number(filters, 115, y + 15, 39, 2)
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
    local previous, nextPage, skip, undo, record, scanButton, scope, check, buy, postControls
    local quantity, quantityLabel, shareButton, maxAffordable
    local orderPreview = W.text(rail, 10, 247, 144)
    orderPreview:SetWordWrap(true)
    local rollToggle, compare, findRoll, findLabel, order, rateKey, guideToggle
    local totals = W.text(f, 184, 469, 275, "GameFontNormalSmall")
    local showSources = W.sourceStatus(f)
    f.dialog = addon.tradeDialog(f)
    local editor
    local session = 0
    local lastPurchase = W.text(rail, 10, 299, 144, "GameFontHighlightSmall")
    local recheck = W.button(rail, 10, 316, 144, "Check again", function()
        addon.trading.message = nil
        local last = addon.lastMaterial()
        state.recheck = last and last.commodity
        addon.scan:check(last)
    end)
    local progress = W.text(rail, 10, 351, 144, "GameFontNormalSmall")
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
        local chosen = state.selected
        local showOrder = chosen and chosen.commodity and state:showsCommodities()
        orderPreview:SetShown(showOrder or false)
        if showOrder then
            if state.mode ~= "vendor" then
                showResale(chosen, count)
            end
            orderPreview:SetText(
                addon.orderText(chosen, count, cash, W.money, state.mode == "vendor" and W.gain)
            )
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
        scope:SetShown(scan:hasResults() and offers)
        scope:SetText(scan.show and "Last search" or addon.resultsLabel())
        local commodity = offers and state.selected and state.selected.commodity
        quantityLabel:SetShown(commodity ~= nil and commodity ~= false)
        quantity:SetShown(commodity ~= nil and commodity ~= false)
        local last = (scan.show or not scan:hasResults()) and addon.lastMaterial()
        local canRecheck = last and state:showsCommodities()
        lastPurchase:SetShown(canRecheck or false)
        lastPurchase:SetText(last and last.link or "")
        recheck:SetShown(canRecheck or false)
        recheck:SetEnabled(not trade.pending and not blocked)
        local bagMaterial = state.mode == "post" and chosen ~= nil and chosen.commodity ~= nil
        if state.mode == "post" then
            postControls:showStock(chosen)
        end
        check:SetShown(offers or bagMaterial)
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
                    or canRecheck and "Stock unknown. Check again for a fresh price."
                    or bagMaterial and "Review your price before posting."
                    or "Full Scan finds gear across auctions."
            )
        end
    end
    local window, origin, useDay, lastMaterial, search, searchLabel
    local function render(keepPrice)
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
        local guide = state:inGuide()
        guideToggle:SetShown(suffix and not state.compareID)
        guideToggle:SetText(guide and "Exit guide" or "Gear guide")
        findRoll:SetShown(suffix and not state.compareID)
        findLabel:SetShown(suffix and not state.compareID)
        rollToggle:SetShown(
            suffix
                and not guide
                and addon.scan.show == true
                and addon.scan:hasMarket()
                and not state.compareID
        )
        rollToggle:SetText(state.allRolls and "Deals only" or "All rolls")
        order:SetText(state.byDemand and "Sort by gain" or "Sort by sale rate")
        order:SetShown(not guide)
        rateKey:SetShown(state.byDemand and not guide)
        compare:SetShown(suffix)
        compare:SetEnabled(state.compareID ~= nil or state.selected ~= nil)
        compare:SetText(state.compareID and "Back to list" or "Compare")
        postControls:SetShown(post)
        if post then
            postControls:display(state.selected, keepPrice)
        end
        local selected = state.selected
        if
            not addon.sameOffer(selected, lastMaterial)
            or (lastMaterial and selected and lastMaterial.available ~= selected.available)
        then
            quantity:SetText("1")
        end
        lastMaterial = selected
        search:SetShown(materials)
        searchLabel:SetShown(materials)
        local limit = materials and selected and addon.dayQuantity(selected, addon.trading:cash())
        local vendor = state.mode == "vendor" and selected and selected.commodity
        local batch = vendor and addon.vendorBatch(selected, addon.trading:cash())
        maxAffordable:SetShown(vendor and true or false)
        maxAffordable:SetEnabled(batch and batch.units > 0 or false)
        local share = (materials or state.mode == "dip") and selected and selected.commodity
        shareButton:SetShown(share and true or false)
        shareButton:SetEnabled(
            share and (addon.shareQuantity(selected, addon.trading:cash()) or 0) > 0 or false
        )
        useDay:SetShown(materials and selected ~= nil)
        useDay:SetEnabled(limit and limit > 0 or false)
        useDay:SetText(limit and ("Use 1 day: " .. limit) or "No daily data")
        details(state)
        showSources(state)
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
            or addon.scan.show and (addon.scan.preview and "Live results" or addon.resultsLabel())
            or "Latest item search"
        if suffix and addon.scan.show and addon.scan:hasMarket() then
            status:SetText(
                ("%s  •  %d deal%s  •  %d roll%s"):format(
                    state.compareID and "Compare"
                        or guide and "Guide"
                        or addon.scan.preview and "Live"
                        or "Scan",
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
        budgetChanged = nil
        state:refresh(mode, keep)
        render(keep and state.pinned)
    end

    function f:RefreshGuideBalance()
        local context = state.guideContext
        local cash = addon.trading:cash()
        if not context or context.cash == cash then
            return
        end
        context.cash = cash
        if state:inGuide() then
            state:filter(state.pinned and state.selected)
        end
        render()
    end
    -- Leave the portrait clear. Keep each action in the same position as
    -- players switch views, including while the scan counters change.
    local toolbarX = 58
    local function tool(title, width, click)
        local button = W.button(f, toolbarX, 13, width, title, click)
        toolbarX = toolbarX + width + 2
        return button
    end
    local function view(mode, title, width)
        tabs[mode] = tool(title, width, function()
            if mode == "cancel" then
                addon.trading:query()
            end
            f:Refresh(mode)
        end)
    end
    view("vendor", "Vendor", 79)
    view("suffix", "Suffix", 80)
    view("sales", "My sales", 69)
    scanButton = tool("Full Scan", 77, function()
        addon.trading.message = nil
        if addon.scan.busy then
            addon.scan:stop()
        else
            addon.scan:start()
        end
    end)
    scope = W.button(rail, 10, 408, 144, "Last search", function()
        addon.scan.show = not addon.scan.show
        f:Refresh()
    end)
    check = W.button(f, 463, 454, 68, "Check", function()
        addon.trading.message = nil
        state.pinned = true
        if state.mode == "post" then
            return state:checkBag(state.selected)
        end
        addon.scan:check(state.selected)
    end)
    buy = W.button(f, 535, 454, 73, "Buy", function()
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
            if state:postChanged(item) then
                return trade:fail("Market changed. Review and click Post again.")
            end
            return trade:post(item, state.duration, postControls:price())
        end
        if mode == "cancel" then
            return trade:cancel(item)
        end
        trade.message = nil
        if item.commodity then
            if addon.scan:refreshChangedStock(item, mode) then
                return
            end
            return trade:quote(item, tonumber(quantity:GetText()), mode)
        end
        local checked = addon.scan:takeQuote(item)
        if checked then
            return trade:buy(checked, mode)
        end
        local current = session
        addon.scan:check(item, function(quote)
            if
                f:IsShown()
                and session == current
                and not editor:IsShown()
                and state.selected == item
                and state.mode == mode
                and addon.house
            then
                trade:buy(quote, mode)
            end
        end)
    end)
    tool("Refresh", 67, function()
        if state.mode == "cancel" then
            addon.trading:query()
        end
        f:Refresh()
    end)
    view("dip", "Dip Watch", 79)
    view("materials", "Materials", 71)
    view("destroy", "Disenchant", 83)
    view("post", "Post", 52)
    view("cancel", "Cancel", 59)
    W.button(filters, 10, 215, 144, "Apply", function()
        for key, box in pairs(fields) do
            state[key] = tonumber(box:GetText()) or 0
            box:ClearFocus()
        end
        state.maxBuy, state.maxPost = buyCap(), postCap()
        fields.minSales:SetText(tostring(state.minSales))
        state:filter()
        render()
    end)
    rollToggle = W.button(filters, 10, 246, 144, "All rolls", function()
        state.allRolls = not state.allRolls
        state:filter()
        render()
    end)
    compare = W.button(filters, 10, 276, 144, "Compare", function()
        state:toggleCompare()
        render()
    end)
    order = W.button(filters, 10, 306, 144, "Sort by sale rate", function()
        state.byDemand = not state.byDemand
        f:Refresh("suffix", true)
    end)
    rateKey = W.text(filters, 10, 334, 144, "GameFontNormalSmall")
    rateKey:SetText("You: 24h    R: TSM base")
    rows = addon.resultsList(list, state, render)
    previous = W.button(list, 10, 246, 92, "Previous", function()
        state:select((state.page - 2) * state.pageSize + 1)
        render()
    end)
    nextPage = W.button(list, 511, 246, 92, "Next", function()
        state:select(state.page * state.pageSize + 1)
        render()
    end)
    editor, record = addon.saleEditor(f, state)
    f.editor = editor
    findLabel = W.text(list, 112, 252, 38, "GameFontNormalSmall")
    findLabel:SetText("Find")
    findRoll = W.input(list, 146, 246, 152, 48, false)
    guideToggle = W.button(list, 399, 246, 106, "Gear guide", function()
        state.guide = not state.guide
        -- A buyer name is meaningful only inside the guide.
        if state.guide then
            state.previousQuery = state.suffixQuery
        else
            state.suffixQuery = state.previousQuery or ""
            findRoll:SetText(state.suffixQuery)
        end
        f:Refresh("suffix")
    end)
    findRoll:SetScript("OnTextChanged", function(self)
        if state.mode == "suffix" and state.suffixQuery ~= self:GetText() then
            state.suffixQuery = self:GetText()
            state:filter()
            render()
        end
    end)
    skip = W.button(f, 612, 454, 65, "Skip", function()
        state:skip()
        render()
    end)
    undo = W.button(f, 617, 454, 172, "Undo manual sale", function()
        if state.selected and state.selected.undoable then
            addon.undoSale(addon.market())
            f:Refresh()
        end
    end)
    quantityLabel = W.text(rail, 10, 160, 144, "GameFontNormal")
    quantityLabel:SetText("Quantity")
    quantity = W.number(rail, 10, 180, 75, 6)
    quantity:SetText("1")
    quantity:SetScript("OnTextChanged", function(_, userInput)
        if userInput then
            state.recheck = nil
            state.pinned = true
        end
        f:ScanStatus()
    end)
    postControls = addon.postControls(rail, state, function()
        f:Refresh("post", true)
    end)
    window = W.button(rail, 10, 119, 144, "History 1h", function()
        state.window = state.window == 1 and 24 or 1
        render()
    end)
    searchLabel = W.text(rail, 10, 96, 144, "GameFontNormal")
    searchLabel:SetText("Name or item ID")
    search = W.input(rail, 10, 116, 144, 48, false)
    search:SetScript("OnTextChanged", function(self)
        if state.mode == "materials" then
            state.search = self:GetText()
            state:filter()
            render()
        end
    end)
    local function fillQuantity(calculate)
        local item = state.selected
        local count = item and calculate(item, addon.trading:cash())
        if count and count > 0 then
            state.pinned, state.recheck = true, nil
            quantity:SetText(tostring(count))
            f:ScanStatus()
        end
    end
    maxAffordable = W.button(rail, 10, 213, 144, "Max affordable", function()
        fillQuantity(function(item, cash)
            local batch = addon.vendorBatch(item, cash)
            return batch and batch.units
        end)
    end)
    shareButton = W.button(rail, 89, 180, 65, "33%", function()
        fillQuantity(addon.shareQuantity)
    end)
    useDay = W.button(rail, 10, 213, 144, "Use 1 day", function()
        fillQuantity(addon.dayQuantity)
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
    origin = W.button(rail, 10, 237, 144, "From: all", function()
        state.origin = nextOrigin[state.origin]
        state:filter()
        render()
    end)
    function f:TradeChanged()
        local trade = addon.trading
        -- A new trade message supersedes the short-lived Check notice.
        addon.scan.feedback = nil
        self.dialog:showReview(trade.review)
        if not trade.review and not trade.pending then
            if budgetChanged then
                return self:Refresh(nil, true)
            end
            if state.mode == "post" or state.mode == "cancel" then
                return self:Refresh(nil, state.mode == "post")
            end
            -- A review can stay open across a sale or expiry.
            if suffixHistoryChanged() then
                return self:Refresh(nil, true)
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
        -- A reply to an earlier Buy click must not reopen a review after changing tabs.
        session = session + 1
        state.recheck = nil
        if addon.trading.review or (addon.trading.pending and addon.trading.pending.kind == "Quote") then
            addon.trading:fail("Review closed.")
        end
        f.dialog:Hide()
        editor:Hide()
        f:SetScript("OnUpdate", nil)
        rows:clear()
    end)
    return f
end

-- The auction tab and the standalone window share one set of controls.
function addon.showPanel(parent)
    panel = panel or build(parent)
    panel:SetParent(parent)
    panel:ClearAllPoints()
    panel:SetPoint("CENTER", parent, "CENTER")
    panel:Show()
    panel:Refresh(nil, true)
end

function addon.hidePanel(closed)
    if panel then
        panel:Hide()
    end
    if closed then
        activeScan = nil
        state:clear()
    end
end

function addon.scanChanged(refresh)
    if refresh ~= "stock" and not addon.scan.checking then
        state.recheck = nil
    end
    if panel and panel:IsShown() and not panel.editor:IsShown() and not panel.dialog:IsShown() then
        local scan = addon.scan
        local data = scan.preview or scan.data
        if state.mode == "post" then
            activeScan = data and data.comparisons
            -- A failed stock check can change the evidence without a new price.
            local passive = not refresh or refresh == "batch"
            if passive and not state:postPricesChanged() then
                return panel:ScanStatus()
            end
            return panel:Refresh("post", true)
        end
        if refresh then
            if refresh == "stopped" then
                activeScan = nil
            end
            if refresh == "removed" then
                addon.trading.message = nil
            end
            local mode = state.mode
            local keep = true
            if refresh == "batch" or refresh == "complete" then
                if not scan.show then
                    return panel:ScanStatus()
                end
                if data.comparisons ~= activeScan then
                    activeScan = data.comparisons
                    keep = false
                    if mode == "sales" or mode == "cancel" then
                        mode = "suffix"
                    end
                end
                if keep and (mode == "sales" or mode == "cancel") then
                    return panel:ScanStatus()
                end
            end
            panel:Refresh(mode, keep and refresh ~= "stopped")
        else
            panel:ScanStatus()
        end
    end
end

function addon.invalidatePanel(keepSelection)
    local historyChanged = suffixHistoryChanged()
    if addon.scan.show and not historyChanged and state.mode ~= "sales" and state.mode ~= "cancel" then
        return
    end
    if panel and panel:IsShown() and not panel.editor:IsShown() and not panel.dialog:IsShown() then
        panel:SetScript("OnUpdate", function(self)
            self:SetScript("OnUpdate", nil)
            if not self.editor:IsShown() and not self.dialog:IsShown() then
                local keepSuffix = state.mode == "suffix" and (keepSelection or historyChanged)
                self:Refresh(nil, state.mode == "post" or keepSuffix)
            end
        end)
    end
end

function addon.refreshScope()
    if panel and panel:IsShown() and not panel.editor:IsShown() and not panel.dialog:IsShown() then
        panel:Refresh()
    end
end

-- Avoid changing a reviewed order if a money event arrives during a trade.
function addon.refreshBudget()
    if not panel or not panel:IsShown() then
        return
    end
    if not (state:showsCommodities() or state.mode == "post" or state.mode == "suffix") then
        return
    end
    if addon.trading.pending or panel.dialog:IsShown() then
        budgetChanged = true
        return
    end
    if state.mode == "suffix" then
        if not panel.editor:IsShown() then
            panel:RefreshGuideBalance()
        end
        return
    end
    panel:Refresh(nil, true)
end

function addon.updateTrade()
    if panel and panel:IsShown() then
        panel:TradeChanged()
    end
end
