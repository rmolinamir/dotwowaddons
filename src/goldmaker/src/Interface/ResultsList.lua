local _, addon = ...
local W = addon.widgets

function addon.resultsList(list, state, render)
    local rows = {}
    local headings = {}
    for i, x in ipairs({ 17, 224, 322, 490 }) do
        headings[i] = W.text(list, x, 10, i == 4 and 58 or 95, "GameFontNormal")
    end
    local source = W.text(list, 421, 10, 68, "GameFontNormal")
    source:SetText("Based on")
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
        row.name = W.text(row, 8, 8, 202)
        row.price = W.text(row, 215, 8, 96)
        row.profit = W.text(row, 313, 8, 97)
        row.basis = W.text(row, 412, 8, 68)
        row.roi = W.text(row, 481, 8, 58)
        row:SetScript("OnClick", function(self)
            if self.item and IsShiftKeyDown and IsShiftKeyDown() then
                return addon.browseLink(self.item.link)
            end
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
                if state.mode == "suffix" then
                    for _, line in ipairs(addon.suffixLines(self.item, W.money)) do
                        GameTooltip:AddLine(line)
                    end
                end
                GameTooltip:AddLine("Shift-click to search the auction house.", 1, 0.82, 0)
                GameTooltip:Show()
            end
        end)
        row:SetScript("OnLeave", function()
            GameTooltip:Hide()
        end)
    end

    function rows:clear()
        for _, row in ipairs(self) do
            row.item = nil
        end
    end

    function rows:display()
        local materials = state.mode == "materials"
        local post = state.mode == "post"
        local cancel = state.mode == "cancel"
        local sales = state.mode == "sales"
        local suffix = state.mode == "suffix"
        local selected = state.selected
        source:SetShown(suffix)
        local labels = materials and { "Item", "Unit", "At low", "Sold 7d" }
            or post and { "Item", "Cost", "Suggested", "ROI" }
            or cancel and { "Item", "Buyout", "Cancel fee", "Bid" }
            or sales and { "Item", "Source", "Gross sale", "Age" }
            or suffix and { "Item", "Buyout", "Est. gain", "ROI" }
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
                row.basis:SetText(suffix and addon.suffixEvidence(item) or "")
                row.mark:SetShown(index <= state.matches and suffix)
                row.bg:SetShown(item == selected)
            end
        end
    end
    return rows
end
