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
    local page = W.text(list, 296, 252, 100)
    page:SetJustifyH("CENTER")
    local appraisal, appraise, portfolio, allBelow, requestedStock
    local tools = {}
    local rows, tabs = nil, {}
    local previous, nextPage, skip, undo, record, scanButton, scope, check, buy, postControls
    local quantity, quantityLabel, shareButton, maxAffordable
    local orderPreview = W.text(rail, 10, 247, 144)
    orderPreview:SetWordWrap(true)
    local showFilters, findRoll, findLabel, findHint, guideToggle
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
    local progress = W.text(rail, 10, 359, 144, "GameFontNormalSmall")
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
        local vendor = showOrder and state.mode == "vendor"
        allBelow:SetShown(vendor or false)
        allBelow:SetEnabled(not trade.pending and not blocked and addon.house ~= nil)
        if requestedStock and not scan.checking then
            local id = requestedStock
            requestedStock = nil
            local batch = vendor
                and chosen
                and chosen.commodity == id
                and addon.vendorSweep(chosen, cash, GetServerTime())
            if batch then
                count = batch.units
                quantity:SetText(tostring(count))
            end
        end
        local sweep
        if vendor and chosen and count > chosen.available then
            sweep = addon.vendorSweep(chosen, cash, GetServerTime(), count)
        end
        orderPreview:SetShown(showOrder or false)
        if showOrder then
            if state.mode ~= "vendor" then
                showResale(chosen, count)
            end
            orderPreview:SetText(
                addon.orderText(chosen, count, cash, W.money, state.mode == "vendor" and W.gain, sweep)
            )
        end
        local share = cash
            and cash > 0
            and state.selected
            and offers
            and state.selected.cost
            and (sweep and sweep.spend or state.selected.cost * count) * 100 / cash
        totals:SetText(
            "Bought "
                .. trade.bought
                .. "   Spent "
                .. W.money(trade.spent)
                .. (share and ("   %.1f%% of cash"):format(share) or "")
        )
        buy:SetShown(not state:appraising() and state.mode ~= "sales")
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
        check:SetShown(not state:appraising() and (offers or bagMaterial))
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
        if state:appraising() then
            appraisal:status(progress:GetText(), blocked or trade.pending)
        end
        portfolio:display()
    end
    local window, origin, useDay, lastMaterial, search, searchLabel
    local function render(keepPrice)
        local materials = state.mode == "materials"
        local post = state.mode == "post"
        local cancel = state.mode == "cancel"
        local sales = state.mode == "sales"
        local suffix = state.mode == "suffix"
        local focused = state:appraising()
        appraisal:SetShown(focused)
        rail:SetShown(not focused)
        list:SetShown(not focused)
        detail:SetShown(not focused)
        for _, button in ipairs(tools) do
            button:SetShown(not focused or button == scanButton)
        end
        scanButton:SetPoint("TOPLEFT", f, "TOPLEFT", focused and 58 or 292, -13)
        appraise:SetShown(suffix)
        if focused then
            appraisal:display()
        end
        local vendorCount, suffixCount = state:tabCounts()
        tabs.vendor:SetText("Vendor" .. vendorCount)
        tabs.suffix:SetText("Suffix" .. suffixCount)
        for mode, tab in pairs(tabs) do
            tab:SetEnabled(mode ~= state.mode)
        end
        showFilters()
        local guide = state:inGuide()
        guideToggle:SetShown(suffix and not state.compareID)
        guideToggle:SetText(state.watching and "Exit watches" or guide and "Exit guide" or "Gear guide")
        findHint:SetText(guide and "|cffaaaaaaBuild, slot or level|r" or "|cffaaaaaaItem name or ID|r")
        findHint:SetShown(state.suffixQuery == "" and not findRoll.editing)
        findRoll:SetShown(suffix and not state.compareID and not state.watching)
        findLabel:SetShown(suffix and not state.compareID and not state.watching)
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
        if not focused then
            details(state)
            rows:display()
        end
        showSources(state)
        window:SetShown(state.mode == "dip")
        window:SetText("History " .. state.window .. "h")
        origin:SetShown(post)
        origin:SetText("From: " .. state.origin)
        f:ScanStatus()
        local pages = math.max(1, math.ceil(#state.items / state.pageSize))
        page:SetText(("Page %d / %d"):format(state.page, pages))
        previous:SetEnabled(state.page > 1)
        nextPage:SetEnabled(state.page < pages)
        record:SetShown(suffix)
        record:SetEnabled(selected ~= nil)
        skip:SetShown(not focused and not sales)
        skip:SetEnabled(selected ~= nil)
        undo:SetShown(sales)
        undo:SetEnabled(selected ~= nil and selected.undoable == true)
        local context = post and "Bags"
            or cancel and "Active"
            or sales and "My sales"
            or addon.scan.show and (addon.scan.preview and "Live results" or addon.resultsLabel())
            or "Latest item search"
        if state.watching and not state.compareID then
            status:SetText(("Watch matches   •   %d rolls"):format(#state.items))
            return
        end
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
        tools[#tools + 1] = button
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
    local function scanMarket()
        appraisal:reset()
        addon.trading.message = nil
        if addon.scan.busy then
            addon.scan:stop()
        else
            addon.scan:start()
        end
    end
    scanButton = tool("Full Scan", 77, scanMarket)
    local function changeScope()
        appraisal:reset()
        addon.scan.show = not addon.scan.show
        f:Refresh()
    end
    scope = W.button(rail, 10, 408, 144, "Last search", changeScope)
    local function checkPrice()
        addon.trading.message = nil
        state.pinned = true
        if state.mode == "post" then
            return state:checkBag(state.selected)
        end
        addon.scan:check(state.selected)
    end
    check = W.button(f, 463, 454, 68, "Check", checkPrice)
    local function requestBuy()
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
    end
    buy = W.button(f, 535, 454, 73, "Buy", requestBuy)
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
    showFilters = addon.buildSuffixFilters(rail, state, render, function()
        f:Refresh("suffix", true)
    end)
    local function inspectRoll()
        state:openAppraisal()
        appraisal:reset()
        render()
    end
    appraise = W.button(detail, 382, 6, 102, "Appraise", inspectRoll)
    rows = addon.resultsList(list, state, render, inspectRoll)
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
    findLabel = W.text(list, 112, 252, 34, "GameFontNormalSmall")
    findLabel:SetText("Find")
    findRoll = W.input(list, 146, 246, 148, 48, false)
    findHint = W.text(findRoll, 7, 6, 134)
    findRoll:SetScript("OnEditFocusGained", function(self)
        self.editing = true
        findHint:Hide()
    end)
    findRoll:SetScript("OnEditFocusLost", function(self)
        self.editing = nil
        findHint:SetShown(self:GetText() == "")
    end)
    local function toggleGuide()
        if state.watching then
            state.watching = nil
            return f:Refresh("suffix")
        end
        state.guide = not state.guide
        -- A buyer name is meaningful only inside the guide.
        if state.guide then
            state.previousQuery = state.suffixQuery
        else
            state.suffixQuery = state.previousQuery or ""
            findRoll:SetText(state.suffixQuery)
        end
        f:Refresh("suffix")
    end
    guideToggle = W.button(list, 399, 246, 106, "Gear guide", toggleGuide)
    W.rule(guideToggle, 6, 1, 94)
    findRoll:SetScript("OnTextChanged", function(self)
        if state.mode == "suffix" and state.suffixQuery ~= self:GetText() then
            state.suffixQuery = self:GetText()
            state:filter()
            render()
        end
    end)
    local function pass()
        state:skip()
        render()
    end
    skip = W.button(f, 612, 454, 65, "Skip", pass)
    local function expert()
        state:openList()
        render()
    end
    appraisal = addon.buildAppraisal(f, state, {
        render = render,
        mode = function(mode)
            appraisal:reset()
            f:Refresh(mode)
        end,
        scan = scanMarket,
        scope = changeScope,
        check = checkPrice,
        buy = requestBuy,
        pass = pass,
        expert = expert,
        guide = function()
            state:openList()
            state.watching = nil
            if state:inGuide() then
                return render()
            end
            state.compareID = nil
            if state.guide then
                return f:Refresh("suffix", true)
            end
            toggleGuide()
        end,
        allRolls = function()
            state.allRolls = true
            state:filter()
            expert()
        end,
    })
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
            requestedStock = nil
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
    allBelow = W.button(rail, 10, 119, 144, "All below vendor", function()
        local item = state.selected
        if not item then
            return
        end
        local batch = addon.vendorSweep(item, addon.trading:cash(), GetServerTime())
        if batch then
            fillQuantity(function()
                return batch.units
            end)
        else
            requestedStock = item.commodity
            checkPrice()
        end
    end)
    maxAffordable = W.button(rail, 10, 213, 144, "Max affordable", function()
        requestedStock = nil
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
    portfolio = addon.buildPortfolio(f, rail, state, appraisal)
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
                    addon.watch:update(state.mode == "suffix" and state.source or nil)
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
        requestedStock = nil
        portfolio:close()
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
