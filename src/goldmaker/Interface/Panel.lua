local _, addon = ...
local W = addon.widgets
local panel, launcher
local state = addon.newPanelState()
local function build()
    local f = W.box(UIParent, nil, nil, 730, 457, true)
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
    local title = W.text(detail, 12, 12, 532, "GameFontNormalLarge")
    local summary = W.text(detail, 12, 41, 532, "GameFontHighlight")
    local evidence = W.text(detail, 12, 65, 532)
    local note = W.text(detail, 12, 88, 532)
    local status = W.text(f, 20, 428, 360)
    local headings = {}
    for i, x in ipairs({ 17, 241, 359, 489 }) do
        headings[i] = W.text(list, x, 10, i == 4 and 58 or 108, "GameFontNormal")
    end
    local page = W.text(list, 240, 218, 90)
    local rows, tabs = {}, {}
    local action = W.text(rail, 10, 12, 125, "GameFontNormal")
    local filters = CreateFrame("Frame", nil, rail)
    filters:SetAllPoints()
    local fields = {}
    local function field(key, label, y)
        W.text(filters, 10, y, 122):SetText(label)
        local box = W.number(filters, 10, y + 16, 105, 7)
        box:SetText(tostring(state[key]))
        fields[key] = box
    end
    field("maxGold", "Max gold (0 = any)", 40)
    field("minROI", "Min profit (%)", 92)
    field("minSales", "Min sales", 144)
    local help = W.text(rail, 10, 42, 120)
    help:SetWordWrap(true)
    local footer = W.text(rail, 10, 248, 120)
    footer:SetWordWrap(true)
    local previous, nextPage, skip, undo, record, scanButton, scope, check
    local progress = W.text(rail, 10, 304, 122, "GameFontNormalSmall")
    progress:SetWordWrap(true)
    function f:ScanStatus()
        local scan = addon.scan
        scanButton:SetText(scan.busy and "Stop" or "Full Scan")
        scope:SetShown(scan.data ~= nil and state.mode ~= "sales")
        scope:SetText(scan.show and "Last search" or "Scan results")
        check:SetShown(scan.show == true and state.mode ~= "sales")
        check:SetEnabled(not scan.busy and state.selected ~= nil)
        progress:SetText(
            scan.checked and scan.checked ~= state.selected and "Select a deal and click Check."
                or scan.message
                or "Full Scan finds gear across auctions."
        )
    end
    local function render()
        local vendor = state.mode == "vendor"
        local sales = state.mode == "sales"
        local suffix = state.mode == "suffix"
        for mode, tab in pairs(tabs) do
            tab:SetEnabled(mode ~= state.mode)
        end
        filters:SetShown(suffix)
        help:SetShown(not suffix)
        help:SetText(
            sales and "Last 30 days in this market. Gross sale prices before fees."
                or "Verify that a merchant accepts the item before buying."
        )
        action:SetText(suffix and "Deal filters" or sales and "Sales history" or "Vendor returns")
        footer:SetText(
            suffix and "Matches appear first. Other variants stay visible for review."
                or sales and "Undo removes only the latest manual entry."
                or "Only profitable buyouts appear here."
        )
        local selected = state.selected
        local empty = state.message
            or (
                next(state.skipped) and "Refresh to restore skipped rows."
                or sales and "No recorded sales."
                or vendor and "No vendor deals found."
                or "No suffix variants loaded."
            )
        if not selected and not sales and not addon.scan.show and state.message == addon.errors.no_search then
            empty = "Click Full Scan to find gear across auctions."
            summary:SetText("Or open an individual gear search in the auction house.")
        else
            summary:SetText("")
        end
        title:SetText(selected and selected.link or empty)
        evidence:SetText("")
        note:SetText("")
        if selected then
            if sales then
                summary:SetText("Gross sale   " .. W.money(selected.value))
                evidence:SetText(
                    (selected.manual and "Manual entry" or "Owned auction")
                        .. "   •   "
                        .. selected.age
                        .. " days ago"
                )
            else
                summary:SetText(
                    "Buy   "
                        .. W.money(selected.cost)
                        .. (vendor and "     Vendor   " or "     Median sale   ")
                        .. W.money(selected.value)
                        .. "     Profit   "
                        .. W.gain(selected.margin)
                )
                if suffix then
                    evidence:SetText(
                        ("Sales: %d    Prior days: %d    Median daily low: %s"):format(
                            selected.sales,
                            selected.days,
                            W.money(selected.floor)
                        )
                    )
                    local base = selected.reference.price
                    note:SetText(
                        (
                            not selected.value and "Need 3 matching sales"
                            or not selected.margin and "Neutral market: cut unknown"
                            or "Includes 5% cut, excludes lost deposits"
                        ) .. (base and "    TSM base: " .. W.money(base) or "")
                    )
                else
                    evidence:SetText(
                        "Quantity: " .. selected.quantity .. "     Prices cover the whole listing."
                    )
                end
            end
        end
        f:ScanStatus()
        local labels = sales and { "Item", "Source", "Gross sale", "Age" }
            or { "Item", "Buyout", "Profit", "ROI" }
        for i, label in ipairs(labels) do
            headings[i]:SetText(label)
        end
        for i, row in ipairs(rows) do
            local index = (state.page - 1) * state.pageSize + i
            local item = state.items[index]
            row:SetShown(item ~= nil)
            row.item = item
            if item then
                row.name:SetText(item.link)
                row.price:SetText(sales and (item.manual and "Manual" or "Auto") or W.money(item.cost))
                row.profit:SetText(sales and W.money(item.value) or W.gain(item.margin))
                row.roi:SetText(
                    sales and (item.age .. "d") or item.roi and ("%.0f%%"):format(item.roi) or "—"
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
        local context = sales and "My sales" or addon.scan.show and "Scan results" or "Latest item search"
        status:SetText(
            context
                .. "    •    "
                .. #state.items
                .. " rows"
                .. (suffix and "    •    " .. state.matches .. " match filters" or "")
                .. (state.missing > 0 and "    •    " .. state.missing .. " incomplete" or "")
        )
    end
    function f:Refresh(mode)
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
        addon.scan:check(state.selected)
    end)
    W.button(f, 587, 18, 95, "Refresh", function()
        f:Refresh()
    end)
    W.button(filters, 10, 214, 110, "Apply", function()
        for key, box in pairs(fields) do
            state[key] = tonumber(box:GetText()) or 0
            box:ClearFocus()
        end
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
    local editor = W.box(f, 0, 0, 730, 457, false)
    f.editor = editor
    editor:SetFrameLevel(f:GetFrameLevel() + 12)
    local surface = editor:CreateTexture(nil, "BORDER")
    surface:SetPoint("TOPLEFT", 5, -5)
    surface:SetPoint("BOTTOMRIGHT", -5, 5)
    surface:SetColorTexture(0.055, 0.045, 0.04, 1)
    editor:EnableMouse(true)
    editor:Hide()
    W.text(editor, 48, 70, 620, "GameFontNormalLarge"):SetText("Record a missing sale")
    local target = W.text(editor, 48, 113, 620, "GameFontHighlightLarge")
    W.text(editor, 48, 157, 620)
        :SetText(
            "Only enter a completed sale that is missing from My sales. Enter the gross price before fees."
        )
    W.text(editor, 48, 200, 120, "GameFontNormal"):SetText("Gold")
    W.text(editor, 200, 200, 90, "GameFontNormal"):SetText("Silver")
    W.text(editor, 320, 200, 90, "GameFontNormal"):SetText("Copper")
    local gold = W.number(editor, 48, 224, 120, 7)
    local silver = W.number(editor, 200, 224, 90, 2)
    local copper = W.number(editor, 320, 224, 90, 2)
    local hint = W.text(editor, 48, 269, 620)
    local pending
    record = W.button(f, 471, 419, 136, "Record sale", function()
        pending = state.selected
        if not pending then
            return
        end
        target:SetText(pending.link)
        for _, box in ipairs({ gold, silver, copper }) do
            box:SetText("")
        end
        hint:SetText("Record in " .. addon.market().house .. " for today.")
        editor:Show()
        gold:SetFocus()
    end)
    W.button(editor, 48, 308, 100, "Save", function()
        local amount = (tonumber(gold:GetText()) or 0) * 10000
            + (tonumber(silver:GetText()) or 0) * 100
            + (tonumber(copper:GetText()) or 0)
        if amount <= 0 or amount > 100000000000 then
            hint:SetText("Enter a positive sale price up to 10,000,000 gold.")
            return
        end
        if not pending then
            return
        end
        addon.manualSale(addon.market(), pending.key, amount, pending.link)
        pending = nil
        editor:Hide()
        f:Refresh("sales")
    end)
    W.button(editor, 158, 308, 100, "Cancel", function()
        pending = nil
        editor:Hide()
        f:Refresh()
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
    f:SetScript("OnHide", function()
        pending = nil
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
local watched, auctionOpen
function addon.auctionFrame()
    return AuctionHouseFrame
end

local function placeLauncher()
    if not auctionOpen then
        return
    end
    local host = addon.auctionFrame()
    if host and host ~= watched then
        watched = host
        host:HookScript("OnShow", placeLauncher)
        host:HookScript("OnHide", placeLauncher)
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
    if panel and panel:IsShown() and not panel.editor:IsShown() then
        if refresh then
            panel:Refresh(#addon.scan.data.vendor > 0 and "vendor" or "suffix")
        else
            panel:ScanStatus()
        end
    end
end

function addon.invalidatePanel()
    if addon.scan.show and state.mode ~= "sales" then
        return
    end
    if panel and panel:IsShown() and not panel.editor:IsShown() then
        panel:SetScript("OnUpdate", function(self)
            self:SetScript("OnUpdate", nil)
            if not self.editor:IsShown() then
                self:Refresh()
            end
        end)
    end
end

function addon.refreshScope()
    if panel and panel:IsShown() and not panel.editor:IsShown() then
        panel:Refresh()
    end
end
