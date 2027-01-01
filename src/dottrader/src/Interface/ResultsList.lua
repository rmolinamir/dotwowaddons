local _, addon = ...
local W = addon.widgets

local function showRecommendation(row, item, context)
    local advice = addon.gearAdvice(item, context, W.money)
    row.price:SetText(W.money(item.cost))
    row.ceiling:SetText(W.money(advice.ceiling))
    row.relist:SetText(W.money(item.target))
    row.profit:SetText(W.gain(item.margin))
    row.basis:SetText("|cff" .. advice.color .. advice.label .. "|r")
end

local function layout(row, recommendations)
    if row.recommendations == recommendations then
        return
    end
    row.recommendations = recommendations
    row.name:SetWordWrap(recommendations)
    row.name:SetHeight(24)
    row.name:SetPoint("TOPLEFT", row, "TOPLEFT", 30, -1)
    row.name:SetWidth(recommendations and 150 or 205)
    local align = recommendations and "RIGHT" or "LEFT"
    row.price:SetJustifyH(align)
    row.profit:SetJustifyH(align)
    row.basis:SetJustifyH(align)
    row.basis:SetWidth(recommendations and 69 or 74)
    row.profit:SetWidth(recommendations and 96 or 88)
    row.price:SetPoint("TOPLEFT", row, "TOPLEFT", recommendations and 184 or 238, -7)
    row.profit:SetPoint("TOPLEFT", row, "TOPLEFT", recommendations and 436 or 324, -7)
    row.sales:SetShown(not recommendations)
    row.roi:SetShown(not recommendations)
    row.ceiling:SetShown(recommendations)
    row.relist:SetShown(recommendations)
end

local function showVendorRow(row, item, cash)
    local batch = addon.vendorBatch(item, cash)
    local affordable = batch and batch.units > 0
    row.price:SetText(W.money(item.cost))
    row.profit:SetText(affordable and W.gain(batch.gain) or "—")
    row.roi:SetText(batch and tostring(batch.units) or "—")
    row.sales:SetText(item.roi and ("%.0f%%"):format(item.roi) or "—")
    row.basis:SetText(affordable and W.money(batch.spend) or batch and "|cffff8070Low cash|r" or "—")
end

-- Some clients deliver two OnClick events instead of OnDoubleClick. Only
-- inspect a repeated selection if the same listing is still under the cursor.
local function rowSelection(state, render, inspectRoll)
    local lastItem, lastClick
    return function(position, doubleClick)
        local index = (state.page - 1) * state.pageSize + position
        local item = state.items[index]
        if not item or state:appraising() then
            return
        end
        local now = GetTime and GetTime()
        local repeated = item == lastItem and item == state.selected
        state:select(index)
        if
            repeated
            and state.mode == "suffix"
            and (doubleClick or (now and lastClick and now - lastClick <= 0.4))
        then
            lastItem, lastClick = nil, nil
            return inspectRoll()
        end
        lastItem, lastClick = item, now
        render()
    end
end

function addon.resultsList(list, state, render, inspectRoll)
    local rows = {}
    local headerBar = list:CreateTexture(nil, "ARTWORK")
    headerBar:SetPoint("TOPLEFT", 5, -4)
    headerBar:SetSize(604, 23)
    headerBar:SetColorTexture(0.47, 0.29, 0.12, 0.29)
    local underline = W.rule(list, 6, 27, 602)
    local headings = {}
    for i, x in ipairs({ 14, 246, 332, 422 }) do
        headings[i] = W.text(list, x, 10, i == 4 and 63 or 92, "GameFontNormal")
    end
    local sold = W.text(list, 478, 10, 57, "GameFontNormal")
    local source = W.text(list, 533, 10, 76, "GameFontNormal")
    local recommendationHeaders = {}
    for i, label in ipairs({ "Buyout", "Buy up to", "Relist", "Net gain" }) do
        local header = W.text(list, 192 + (i - 1) * 84, 10, i == 4 and 96 or 84, "GameFontNormal")
        header:SetText(label)
        header:SetJustifyH("RIGHT")
        recommendationHeaders[i] = header
    end
    local selectRow = rowSelection(state, render, inspectRoll)
    for i = 1, state.pageSize do
        local row = W.itemButton(list, function()
            selectRow(i)
        end)
        row:SetScript("OnDoubleClick", function(_, button)
            if button == "LeftButton" and not (IsShiftKeyDown and IsShiftKeyDown()) then
                selectRow(i, true)
            end
        end)
        row.canAppraise = true
        rows[i] = row
        row:SetSize(598, 25)
        row:SetPoint("TOPLEFT", 8, -28 - (i - 1) * 26)
        row.bg = row:CreateTexture(nil, "BACKGROUND")
        row.bg:SetAllPoints()
        row.bg:SetColorTexture(0.13, 0.42, 0.12, 0.55)
        if i % 2 == 0 then
            row.stripe = row:CreateTexture(nil, "BACKGROUND")
            row.stripe:SetAllPoints()
            row.stripe:SetColorTexture(0.53, 0.37, 0.19, 0.12)
        end
        row.mark = row:CreateTexture(nil, "ARTWORK")
        row.mark:SetSize(3, 21)
        row.mark:SetPoint("LEFT")
        row.mark:SetColorTexture(1, 0.78, 0.26, 1)
        row.icon = row:CreateTexture(nil, "ARTWORK")
        row.icon:SetSize(19, 19)
        row.icon:SetPoint("LEFT", 7, 0)
        row.name = W.text(row, 30, 7, 205)
        row.price = W.text(row, 238, 7, 84)
        row.ceiling = W.text(row, 268, 7, 84)
        row.relist = W.text(row, 352, 7, 84)
        row.ceiling:SetJustifyH("RIGHT")
        row.relist:SetJustifyH("RIGHT")
        row.profit = W.text(row, 324, 7, 88)
        row.sales = W.text(row, 470, 7, 53)
        row.basis = W.text(row, 525, 7, 74)
        row.roi = W.text(row, 414, 7, 57)
    end

    function rows:clear()
        for _, row in ipairs(self) do
            row:ShowItem(nil)
        end
    end

    function rows:display()
        local vendor = state.mode == "vendor"
        local dip = state.mode == "dip"
        local cash = vendor and addon.trading:cash()
        local materials = state.mode == "materials"
        local post = state.mode == "post"
        local cancel = state.mode == "cancel"
        local sales = state.mode == "sales"
        local suffix = state.mode == "suffix"
        local selected = state.selected
        local recommendations = state:recommendations()
        local showRate = state.byDemand
        headerBar:SetShown(recommendations)
        underline:SetShown(recommendations)
        for _, header in ipairs(recommendationHeaders) do
            header:SetShown(recommendations)
        end
        sold:SetText(vendor and "ROI" or showRate and "Rate" or "Sales")
        sold:SetShown((suffix and not recommendations) or vendor)
        source:SetText(
            vendor and "Spend"
                or recommendations and "Verdict"
                or suffix and state:showAll() and "Why"
                or "Based on"
        )
        source:SetShown(suffix or vendor or dip)
        source:SetWidth(recommendations and 69 or 76)
        source:SetJustifyH(recommendations and "RIGHT" or "LEFT")
        local labels = materials and { "Item", "Unit", "At low", "Sold 7d" }
            or post and { "Item", "Paid", "Ask each", "ROI" }
            or cancel and { "Item", "Buyout", "Cancel fee", "Bid" }
            or sales and { "Item", "Source", "Gross sale", "Age" }
            or (suffix or state.mode == "dip" or state.mode == "destroy") and {
                "Item",
                "Buyout",
                "Est. gain",
                "ROI",
            }
            or { "Item", "Buyout", "Max gain", "Units" }
        for i, label in ipairs(labels) do
            headings[i]:SetShown(i == 1 or not recommendations)
            headings[i]:SetText(label)
        end
        for i, row in ipairs(rows) do
            local index = (state.page - 1) * state.pageSize + i
            local item = state.items[index]
            row:ShowItem(item, state.mode, state.guideContext)
            row:SetShown(item ~= nil)
            if item then
                layout(row, recommendations)
                row.icon:SetTexture(W.itemIcon(item))
                row.name:SetText(recommendations and addon.rollName(item.link) or item.link)
                if row.stripe then
                    row.stripe:SetShown(recommendations and item ~= selected)
                end
                if vendor then
                    showVendorRow(row, item, cash)
                elseif recommendations then
                    showRecommendation(row, item, state.guideContext)
                else
                    row.sales:SetText(
                        suffix and (showRate and addon.demandText(item, true) or tostring(item.sales)) or ""
                    )
                    row.price:SetText(
                        sales and (item.manual and "Manual" or "Auto")
                            or cancel and W.money(item.value)
                            or W.money(post and item.paid or item.cost)
                    )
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
                    local reason = suffix and state:miss(item)
                    local basis = suffix and addon.suffixEvidence(item) or ""
                    if dip then
                        basis = item.target and item.target < item.value and "Next copy" or "TSM base"
                    end
                    row.basis:SetText(reason and "|cffff8070" .. reason .. "|r" or basis)
                end
                row.mark:SetShown(suffix and state:meetsFilters(item))
                row.bg:SetShown(item == selected)
            end
        end
    end
    return rows
end
