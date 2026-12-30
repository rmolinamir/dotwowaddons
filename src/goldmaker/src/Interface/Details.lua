local _, addon = ...
local W = addon.widgets

local function affordableText(item)
    local batch = addon.vendorBatch(item, addon.trading:cash())
    if not batch then
        return "Cash unknown. Check funds before buying."
    end
    if batch.units == 0 then
        return "Not enough cash for this offer."
    end
    return "Max "
        .. batch.units
        .. (batch.units == 1 and " unit" or " units")
        .. "     Spend "
        .. W.money(batch.spend)
        .. "     Vendor payout "
        .. W.money(batch.payout)
        .. "     Gain "
        .. W.gain(batch.gain)
end

function addon.buildDetails(detail, rail)
    local heading = W.itemButton(detail)
    heading:SetPoint("TOPLEFT", detail, "TOPLEFT", 12, -6)
    heading:SetSize(470, 24)
    local title = W.text(heading, 0, 4, 590, "GameFontNormalLarge")
    local browse = W.button(detail, 490, 6, 114, "View in Buy", function()
        addon.browseLink(heading.item and heading.item.link)
    end)
    local summary = W.text(detail, 12, 37, 590, "GameFontHighlight")
    local evidence = W.text(detail, 12, 60, 590)
    local note = W.text(detail, 12, 82, 590)
    local buyer = W.text(detail, 12, 87, 590, "GameFontNormalSmall")
    local guidance = W.text(rail, 10, 248, 144, "GameFontNormalSmall")
    local alternative = W.text(rail, 10, 305, 144)
    guidance:SetWordWrap(true)
    alternative:SetWordWrap(true)
    local order = W.text(detail, 12, 77, 590)
    order:SetWordWrap(true)
    local action = W.text(rail, 10, 12, 144, "GameFontNormal")
    local help = W.text(rail, 10, 42, 144)
    help:SetWordWrap(true)
    local footer = W.text(rail, 10, 248, 144)
    footer:SetWordWrap(true)
    local function showOrder(item, quantity)
        local terms = addon.materialTerms(item, quantity, W.money, W.gain, "      ")
        order:SetText(terms or "Choose a quantity at the lowest price. Check stock if the price changed.")
    end

    local function show(state)
        local post = state.mode == "post"
        local cancel = state.mode == "cancel"
        local watch = state.mode == "dip" or state.mode == "destroy"
        local sales = state.mode == "sales"
        local vendor = state.mode == "vendor"
        local suffix = state.mode == "suffix"
        help:SetShown(not suffix and not post)
        help:SetText(
            sales and "Last 30 days in this market. Gross sale prices before fees."
                or "Verify that a merchant accepts the item before buying."
        )
        action:SetText(suffix and "Deal filters" or sales and "Sales history" or "Vendor returns")
        footer:SetShown(not suffix and not vendor)
        footer:ClearAllPoints()
        footer:SetPoint("TOPLEFT", rail, "TOPLEFT", 10, state.mode == "dip" and -214 or -248)
        footer:SetText(
            suffix and ""
                or sales and "Undo removes only the latest manual entry."
                or "Only profitable buyouts appear here."
        )
        if vendor then
            help:SetText("Ranked by the gain you can afford. Check the merchant price before buying.")
        elseif post then
            action:SetText("Post buyout")
            footer:SetText("")
        elseif cancel then
            action:SetText("My listings")
            help:SetText("Canceling loses the deposit. Check the cancellation fee.")
            footer:SetText("Refresh to query active auctions.")
        elseif watch then
            action:SetText(state.mode == "dip" and "Dip Watch" or "Disenchant")
            help:SetText(
                state.mode == "dip" and "Below TSM base market value after a 5% cut."
                    or "TSM average material value after a 5% cut. Verify your skill."
            )
            footer:SetText("Estimates only. Prices can change.")
        end
        local selected = state.selected
        local guide = state:inGuide()
        local gear = suffix and selected and (selected.gear or selected.fit or state:recommendations())
        local required
        buyer:SetShown(gear and true or false)
        guidance:SetShown(guide)
        alternative:SetShown(guide)
        summary:SetPoint("TOPLEFT", detail, "TOPLEFT", 12, gear and -31 or -37)
        evidence:SetPoint("TOPLEFT", detail, "TOPLEFT", 12, gear and -51 or -60)
        note:SetPoint("TOPLEFT", detail, "TOPLEFT", 12, gear and -69 or -82)
        if gear then
            local advice = addon.gearAdvice(selected, state.guideContext, W.money)
            required = advice.required
            local reason = guide and "" or advice.reason .. "   •   "
            buyer:SetText(
                ("|cff%s%s|r   •   %s%s"):format(advice.color, advice.label, reason, advice.buyers)
            )
            guidance:SetText(advice.reason)
            if advice.alternative then
                alternative:SetText(advice.alternative.ask .. "\n" .. advice.alternative.summary)
            else
                local deposit = selected.lastDeposit and W.money(selected.lastDeposit) or "unknown"
                alternative:SetText(("Last 24h deposit\n%s"):format(deposit))
            end
        else
            guidance:SetText("")
            alternative:SetText("")
        end
        heading:ShowItem(selected, state.mode, state.guideContext)
        local selectedLink = selected and selected.link
        local canBrowse = selectedLink
            and selectedLink:find("item:", 1, true)
            and addon.auctionFrameAvailable(addon.auctionFrame())
        browse:SetShown(canBrowse or false)
        title:SetWidth(canBrowse and 470 or 590)
        local empty = state.message
            or (
                next(state.skipped) and "Refresh to restore skipped rows."
                or sales and "No recorded sales."
                or vendor and "No vendor deals found."
                or watch and "No deals with available TSM estimates."
                or "No suffix variants loaded."
            )
        if not selected and vendor and not addon.scan:hasResults() and addon.lastMaterial() then
            empty = "Check your last Vendor purchase"
            summary:SetText("Click Check again for current stock and the new merchant gain.")
        elseif
            not selected
            and not sales
            and not addon.scan.show
            and state.message == addon.errors.no_search
        then
            empty = "Click Full Scan to find gear across auctions."
            summary:SetText("Or open an individual gear search in the auction house.")
        else
            summary:SetText("")
        end
        title:SetText(selected and selected.link or empty)
        evidence:SetText("")
        note:SetText("")
        order:SetText("")
        if guide and not selected and #(state.source or {}) > 0 then
            title:SetText("No guide matches. Try Exit guide.")
            summary:SetText("Clear Find or check other rolls. Try a build, L40 or T1.")
        elseif suffix and not selected and addon.scan.show and addon.scan:hasMarket() then
            if state.suffixQuery ~= "" and not state.compareID then
                title:SetText("No matches. Clear Find or try All rolls.")
            elseif not state:showAll() then
                title:SetText(
                    addon.scan.preview and "Looking for suffix deals..." or "No rolls meet your filters."
                )
                summary:SetText("Click All rolls to compare prices. Set Min sales to 0 to include estimates.")
                evidence:SetText("Check verifies availability. A listing alone cannot prove demand.")
            end
        end
        if state.mode == "materials" then
            action:SetText("Materials")
            help:SetText("At low shows units at the first price. Buy only quotes that price.")
            footer:SetText("")
            if not selected then
                title:SetText(state.message or "No matching materials.")
                return
            end
            summary:SetText(addon.levelText(selected, W.money, "     /     "))
            local regional = selected.regional and ("%.2f"):format(selected.regional) or "—"
            evidence:SetText(
                "Your sales in 7 days: "
                    .. (selected.soldUnits or "—")
                    .. " units     TSM region per AH/day: "
                    .. regional
                    .. "     TSM net each "
                    .. W.money(selected.net)
            )
            return
        end
        if selected then
            if post then
                action:SetText(selected.commodity and "Unit price" or "Post buyout")
                summary:SetText(
                    "Paid for "
                        .. (selected.quantity or 1)
                        .. "   "
                        .. W.money(selected.paid)
                        .. "     Suggested each   "
                        .. W.money(selected.value)
                        .. "     Deposit   "
                        .. W.money(selected.deposit)
                )
                evidence:SetText(
                    selected.reason
                        .. "     Gain if sold   "
                        .. W.gain(selected.margin)
                        .. "     Min for profit each   "
                        .. W.money(selected.minimum)
                )
                note:SetText(addon.planText(selected, W.money))
            elseif cancel then
                summary:SetText(
                    "Buyout   " .. W.money(selected.value) .. "     Cancel fee   " .. W.money(selected.cost)
                )
                evidence:SetText(
                    "Quantity "
                        .. selected.quantity
                        .. "     Auction #"
                        .. selected.id
                        .. "    Bid   "
                        .. W.money(selected.bid)
                )
            elseif sales then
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
                        .. (vendor and "     Vendor   " or watch and "     TSM estimate   " or "     Median sale   ")
                        .. W.money(selected.value)
                        .. "     Profit   "
                        .. W.gain(selected.margin)
                )
                if watch then
                    local rate = selected.reference.rate
                    local rateLabel = rate and ("    Regional sale rate %.2f%%"):format(rate / 100) or ""
                    if selected.resale == "dip" then
                        summary:SetText(
                            "Buy  "
                                .. W.money(selected.cost)
                                .. "    Resale cap  "
                                .. W.money(selected.target)
                                .. "    Est. gain  "
                                .. W.gain(selected.margin)
                        )
                        evidence:SetText(
                            "TSM DBMarket  "
                                .. W.money(selected.value)
                                .. "    Next copy  "
                                .. W.money(selected.nextAsk)
                                .. rateLabel
                        )
                        note:SetText(
                            selected.target < selected.value
                                    and "A cheaper copy limits resale. Estimate assumes a sale after the 5% cut."
                                or "TSM prices the base item. Check the exact roll before spending."
                        )
                    elseif selected.commodity then
                        summary:SetText(
                            "Buy "
                                .. W.money(selected.cost)
                                .. "     TSM DBMarket "
                                .. W.money(selected.value)
                                .. "     Gain at TSM price "
                                .. W.gain(selected.margin)
                                .. " each"
                                .. rateLabel
                        )
                        evidence:SetText(addon.levelText(selected, W.money, "     /     "))
                    else
                        evidence:SetText("TSM Destroy" .. rateLabel)
                        note:SetText("Base item estimate. Confirm the current price before spending.")
                    end
                elseif suffix then
                    local target = selected.target
                    summary:SetText(
                        "Buy  "
                            .. W.money(selected.cost)
                            .. "     "
                            .. addon.suffixEvidence(selected)
                            .. "  "
                            .. W.money(target)
                            .. "     Est. gain  "
                            .. W.gain(selected.margin)
                            .. (
                                state:recommendations()
                                    and selected.roi
                                    and ("    %.0f%%"):format(selected.roi)
                                or ""
                            )
                    )
                    local others = selected.peers or 0
                    local comparison = others > 0
                            and ("    Median of %d other roll%s  "):format(others, others == 1 and "" or "s") .. W.money(
                                selected.peerPrice
                            )
                        or ""
                    local more = selected.nextAsk and "    Next copy  " .. W.money(selected.nextAsk) or ""
                    local group = selected.groupSales
                            and selected.groupSales > 0
                            and "    Group sales: " .. selected.groupSales
                        or ""
                    evidence:SetText("Sales: " .. selected.sales .. group .. comparison .. more)
                    note:SetText(required or addon.suffixReason(selected))
                    if selected.exit then
                        local exit = selected.exit
                        local breakEven = selected.scenario and selected.scenario.breakEven or exit.breakEven
                        note:SetText(
                            ("24h: %d/%d sold    Break-even %s    Deposit %s    Vendor if expired"):format(
                                exit.sold,
                                exit.total,
                                W.money(breakEven),
                                W.money(exit.deposit)
                            )
                        )
                    end
                elseif vendor then
                    evidence:SetText(affordableText(selected))
                    note:SetText("Prices cover the whole listing. Sell to a merchant to collect the gain.")
                end
            end
        end
        local scan = addon.scan.preview or addon.scan.data
        if selected and suffix and addon.scan.show and scan then
            local listed = scan.counts[selected.key]
            if listed then
                evidence:SetText(evidence:GetText() .. "    Listed: " .. listed)
            end
        end
        if selected and selected.commodity and vendor then
            note:SetText(
                "Per unit   •   "
                    .. selected.available
                    .. " scanned at this price. Buy requests a fresh quote."
            )
        end
        if selected and state.mode == "dip" then
            local prev = selected.previousDay
            if state.window == 1 then
                prev = selected.previousHour
            end
            footer:SetText("Prior " .. state.window .. "h low: " .. W.money(prev))
        end
        if sales then
            local book = addon.trading:history()
            if book then
                help:SetText(
                    "Gross sales, 30 days.\n\nTracked posts: "
                        .. (book.posted or 0)
                        .. "\nLost deposits: "
                        .. W.money(book.lost)
                        .. "\nCancel fees: "
                        .. W.money(book.cancelFees or 0)
                        .. "\nSale proceeds: "
                        .. W.money(book.proceeds or 0)
                )
            end
        end
    end
    return show, showOrder
end
