local _, addon = ...
local W = addon.widgets
local durations = { "2h", "8h", "24h" }
local function vendorNote(q)
    if not q.vendorPayout then
        return ""
    end
    return "\nVendor payout   "
        .. W.money(q.vendorPayout)
        .. "     Projected gain   "
        .. W.gain(q.vendorPayout - q.charge)
        .. "\nSell to a merchant to collect the payout."
end

local function buyNote(q)
    local plan = q.plan
    local lines = { "One item   •   Auction #" .. q.id }
    if q.quote.competitor then
        lines[1] = lines[1] .. "     Other listing   " .. W.money(q.quote.competitor)
    end
    if plan then
        local gain = addon.postReturn({ paid = q.charge }, plan.price, q.market.house)
        lines[2] = plan.basis .. "   " .. W.money(plan.price) .. "     Gain if sold   " .. W.gain(gain)
        if q.vendor and q.vendor > 0 then
            lines[2] = lines[2] .. "     Vendor gain   " .. W.gain(q.vendor - q.charge)
        end
        if plan.deposit then
            local short = addon.depositShortfall(plan, q.cash - q.charge)
            lines[3] = "Last 24h deposit   "
                .. W.money(plan.deposit)
                .. (short > 0 and "     Short by " .. W.money(short) or "")
        else
            lines[3] = "Leave cash for the posting deposit. Check the amount in Post."
        end
    end
    lines[#lines + 1] = "Confirm spends the exact buyout above. Resale is not guaranteed."
    return table.concat(lines, "\n") .. vendorNote(q)
end

local function postNote(q)
    local item = q.item
    local n = item.quantity or 1
    local gain, minimum = addon.postReturn(item, q.price, q.market.house)
    local lines = {
        "Quantity " .. n .. "   •   " .. durations[q.duration] .. "   •   Total " .. W.money(n * q.price),
        "Gain if sold   " .. W.gain(gain) .. "     Min for profit each   " .. W.money(minimum),
        addon.planText(item, W.money),
        "If the listing expires or you cancel, you lose the deposit.",
    }
    if item.vendor and item.vendor > 0 then
        lines[4] = lines[4] .. "   Vendor pays " .. W.money(item.vendor * n) .. "."
    end
    return table.concat(lines, "\n")
end

local function reviewNote(q)
    if q.commodity then
        local extra = vendorNote(q)
        if q.sweep then
            return ("Quantity %d   •   %d checked prices   •   %s to %s each"):format(
                q.quantity,
                q.sweep.tiers,
                W.money(q.quote.item.cost),
                W.money(q.sweep.highest)
            ) .. "\nConfirm spends the quoted total. Sellers can change." .. extra
        end
        if q.source == "materials" or q.source == "dip" then
            local terms = addon.materialTerms(q.quote.item, q.quantity, W.money, W.gain, "\n", q.source)
                or "Stock changed. Check again before reselling."
            extra = "\n" .. terms .. "\nUse Check for fresh stock. Leave cash for a deposit."
        end
        return "Quantity "
            .. q.quantity
            .. " at "
            .. W.money(q.charge / q.quantity)
            .. " each. Confirm spends the total above."
            .. extra
    elseif q.kind == "Buy" then
        return buyNote(q)
    elseif q.kind == "Post" then
        return postNote(q)
    end
    return "Quantity "
        .. q.quantity
        .. "   •   Auction #"
        .. q.id
        .. "\nCanceling forfeits your deposit in addition to any fee above."
end

function addon.tradeDialog(parent)
    local dialog = CreateFrame("Frame", nil, parent)
    dialog:SetAllPoints(parent)
    dialog:SetFrameLevel(parent:GetFrameLevel() + 24)
    local shade = dialog:CreateTexture(nil, "BACKGROUND")
    shade:SetAllPoints(dialog)
    shade:SetColorTexture(0, 0, 0, 0.6)
    local box = W.box(dialog, 75, 108, 650, 284, true)
    local background = box:CreateTexture(nil, "BORDER")
    background:SetPoint("TOPLEFT", 6, -6)
    background:SetPoint("BOTTOMRIGHT", -6, 6)
    background:SetColorTexture(0.045, 0.037, 0.032, 1)
    dialog:EnableMouse(true)
    dialog:Hide()
    local title = W.text(box, 30, 22, 590, "GameFontNormalLarge")
    local item = W.text(box, 30, 53, 590, "GameFontHighlightLarge")
    local amount = W.text(box, 30, 87, 590, "GameFontNormalLarge")
    local funds = W.text(box, 30, 115, 590, "GameFontHighlight")
    local note = W.text(box, 30, 147, 590, "GameFontNormal")
    note:SetWordWrap(true)
    local confirm = W.button(box, 30, 232, 178, "Confirm Buy", function()
        if dialog:IsShown() then
            addon.trading:confirm()
        end
    end)
    W.button(box, 222, 232, 124, "Back", function()
        addon.trading:fail("Review canceled.")
    end)
    function dialog:showReview(q)
        if not q then
            self:Hide()
            return
        end
        title:SetText(q.warning and "Blizzard requires another confirmation" or "Review " .. q.kind:lower())
        item:SetText(q.link)
        confirm:ClearAllPoints()
        confirm:SetPoint("TOPLEFT", box, "TOPLEFT", q.warning and 418 or 30, -232)
        local action = q.kind == "Buy" and "Buyout" or q.kind == "Post" and "Deposit" or "Cancellation fee"
        amount:SetText(
            action
                .. "   "
                .. W.money(q.charge)
                .. (
                    q.price
                        and (q.item and q.item.commodity and "      Per unit   " or "      Listing   ") .. W.money(
                            q.price
                        )
                    or ""
                )
        )
        funds:SetText(
            "Available   " .. W.money(q.cash) .. "      After payment   " .. W.money(q.cash - q.charge)
        )
        note:SetText(reviewNote(q))
        confirm:SetText("Confirm " .. q.kind)
        self:Show()
    end
    return dialog
end

function addon.postControls(rail, state, refresh)
    local controls = CreateFrame("Frame", nil, rail)
    controls:SetAllPoints()
    local fields = {}
    local edited, guid, quantity
    for i, unit in ipairs({ "Gold", "Silver", "Copper" }) do
        local y = 38 + (i - 1) * 44
        W.text(controls, 10, y, 144):SetText(unit)
        fields[i] = W.number(controls, 10, y + 14, 144, i == 1 and 7 or 2)
        fields[i]:SetScript("OnTextChanged", function(_, userInput)
            if userInput then
                edited, state.pinned = true, true
            end
        end)
    end
    local duration = W.button(controls, 10, 177, 144, "24h", function()
        state.duration = state.duration % 3 + 1
        refresh()
    end)
    local offset = W.button(controls, 10, 207, 144, "Match", function()
        state.undercut = (state.undercut + 1) % 3
        edited = false
        refresh()
    end)
    local stock = W.text(controls, 10, 270, 144)
    stock:SetWordWrap(true)
    function controls:showStock(item)
        if not item or not item.commodity then
            stock:SetText("")
            return
        end
        stock:SetText(addon.bagStockText(item, state:bagStock(item), W.money, "\n"))
    end
    function controls:display(item, keep)
        duration:SetText("List for " .. durations[state.duration])
        offset:SetText(state.undercut == 0 and "Match low" or "Undercut " .. state.undercut .. "c")
        if keep and edited and guid and item and guid == item.guid and quantity == item.quantity then
            return
        end
        edited, guid, quantity = false, item and item.guid, item and item.quantity
        local price = item and item.value or 0
        fields[1]:SetText(tostring(math.floor(price / 10000)))
        fields[2]:SetText(tostring(math.floor(price / 100) % 100))
        fields[3]:SetText(tostring(price % 100))
    end
    function controls:price()
        return (tonumber(fields[1]:GetText()) or 0) * 10000
            + (tonumber(fields[2]:GetText()) or 0) * 100
            + (tonumber(fields[3]:GetText()) or 0)
    end
    return controls
end
