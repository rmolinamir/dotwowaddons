local _, addon = ...
local W = addon.widgets
local durations = { "2h", "8h", "24h" }

function addon.tradeDialog(parent)
    local dialog = W.box(parent, 8, 10, 784, 478, true)
    dialog:SetFrameLevel(parent:GetFrameLevel() + 24)
    local background = dialog:CreateTexture(nil, "BORDER")
    background:SetPoint("TOPLEFT", 6, -6)
    background:SetPoint("BOTTOMRIGHT", -6, 6)
    background:SetColorTexture(0.045, 0.037, 0.032, 1)
    dialog:EnableMouse(true)
    dialog:Hide()
    local title = W.text(dialog, 48, 58, 688, "GameFontNormalLarge")
    local item = W.text(dialog, 48, 109, 688, "GameFontHighlightLarge")
    local amount = W.text(dialog, 48, 159, 688, "GameFontNormalLarge")
    local funds = W.text(dialog, 48, 202, 688, "GameFontHighlight")
    local note = W.text(dialog, 48, 248, 688, "GameFontNormal")
    note:SetWordWrap(true)
    local confirm = W.button(dialog, 48, 345, 178, "Confirm Buy", function()
        if dialog:IsShown() then
            addon.trading:confirm()
        end
    end)
    W.button(dialog, 240, 345, 124, "Back", function()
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
        confirm:SetPoint("TOPLEFT", dialog, "TOPLEFT", q.warning and 413 or 48, -345)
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
        if q.commodity then
            note:SetText(
                "Quantity "
                    .. q.quantity
                    .. " at "
                    .. W.money(q.charge / q.quantity)
                    .. " each. Confirm spends the total above."
            )
        elseif q.kind == "Buy" then
            note:SetText(
                "One item   •   Auction #"
                    .. q.id
                    .. (q.quote.competitor and "     Other listing   " .. W.money(q.quote.competitor) or "")
                    .. "\nConfirm spends the exact buyout above. Resale is not guaranteed."
            )
        elseif q.kind == "Post" then
            local n = q.item.quantity or 1
            local profit = q.item.cost
                    and q.market.house ~= "Neutral"
                    and (math.floor(q.price * n * 95 / 100) - q.item.cost * n)
                or nil
            note:SetText(
                "Quantity "
                    .. n
                    .. "   •   "
                    .. durations[q.duration]
                    .. "   •   Total "
                    .. W.money(n * q.price)
                    .. "   •   Est. profit "
                    .. W.gain(profit)
                    .. "\nIf the listing expires or you cancel, you lose the deposit."
            )
        else
            note:SetText(
                "Quantity "
                    .. q.quantity
                    .. "   •   Auction #"
                    .. q.id
                    .. "\nCanceling forfeits your deposit in addition to any fee above."
            )
        end
        confirm:SetText("Confirm " .. q.kind)
        self:Show()
    end
    return dialog
end

function addon.postControls(rail, state, refresh)
    local controls = CreateFrame("Frame", nil, rail)
    controls:SetAllPoints()
    local fields = {}
    for i, unit in ipairs({ "Gold", "Silver", "Copper" }) do
        local y = 38 + (i - 1) * 44
        W.text(controls, 10, y, 144):SetText(unit)
        fields[i] = W.number(controls, 10, y + 14, 144, i == 1 and 7 or 2)
    end
    local duration = W.button(controls, 10, 177, 144, "24h", function()
        state.duration = state.duration % 3 + 1
        refresh("post")
    end)
    local offset = W.button(controls, 10, 207, 144, "Match", function()
        state.undercut = (state.undercut + 1) % 3
        refresh("post")
    end)
    local last
    function controls:display(item)
        duration:SetText("List for " .. durations[state.duration])
        offset:SetText(state.undercut == 0 and "Match scan" or "Undercut " .. state.undercut .. "c")
        if last ~= item then
            last = item
            local price = item and item.value or 0
            fields[1]:SetText(tostring(math.floor(price / 10000)))
            fields[2]:SetText(tostring(math.floor(price / 100) % 100))
            fields[3]:SetText(tostring(price % 100))
        end
    end
    function controls:price()
        return (tonumber(fields[1]:GetText()) or 0) * 10000
            + (tonumber(fields[2]:GetText()) or 0) * 100
            + (tonumber(fields[3]:GetText()) or 0)
    end
    return controls
end
