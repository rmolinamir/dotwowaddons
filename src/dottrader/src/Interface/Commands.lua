local _, addon = ...
local function money(copper)
    if not copper then
        return "—"
    end
    if copper < 0 then
        return "-" .. money(-copper)
    end
    return ("%dg %ds %dc"):format(math.floor(copper / 10000), math.floor(copper / 100) % 100, copper % 100)
end

local function signedMoney(copper)
    return (copper < 0 and "" or "+") .. money(copper)
end

local function describe(e, byDemand, context)
    local cost, link = e.cost, e.link
    local parts = { link, e.sales .. (e.sales == 1 and " sale" or " sales"), e.days .. " prior ask days" }
    if e.gear or e.fit or context then
        for _, line in ipairs(addon.gearLines(e, context, money)) do
            parts[#parts + 1] = line
        end
    end
    if e.external then
        parts[#parts + 1] = "includes AHDB asks"
    end
    if cost then
        parts[#parts + 1] = "buyout " .. money(cost)
    end
    if e.floor then
        parts[#parts + 1] = "median daily low " .. money(e.floor)
    end
    local base = e.reference.price
    if e.posts or e.reference.rate or byDemand then
        parts[#parts + 1] = addon.demandText(e)
    end
    if base then
        parts[#parts + 1] = "TSM base " .. money(base)
    end
    if cost and e.floor then
        parts[#parts + 1] = ("%.0f%% of prior low median"):format(100 * cost / e.floor)
    end
    if e.premium and base then
        parts[#parts + 1] = ("gear group %.2fx (%d sales), indicative %s"):format(
            e.premium.ratio / 10000,
            e.premium.samples,
            money(math.floor(base * e.premium.ratio / 10000))
        )
    end
    if e.groupSales and e.groupSales > 0 then
        parts[#parts + 1] = e.groupSales .. " sales for this suffix and gear type (includes exact matches)"
    end
    if e.peerPrice then
        parts[#parts + 1] = ("%d other rolls, median ask %s"):format(e.peers, money(e.peerPrice))
    end
    if e.nextAsk then
        parts[#parts + 1] = "next copy " .. money(e.nextAsk)
    end
    local margin = e.margin
    if e.value and base then
        parts[#parts + 1] = ("%.2fx base"):format(e.value / base)
    end
    if e.scenario then
        parts[#parts + 1] = addon.suffixEvidence(e) .. " " .. money(e.target)
        parts[#parts + 1] = "est. after 5% " .. signedMoney(margin)
        if e.scenario.breakEven then
            parts[#parts + 1] = ("24h %d/%d sold, vendor on expiry, break-even %s"):format(
                e.exit.sold,
                e.exit.total,
                money(e.scenario.breakEven)
            )
        else
            parts[#parts + 1] = addon.suffixReason(e)
        end
        if e.value then
            parts[#parts + 1] = "median sold " .. money(e.value)
        end
    elseif e.value then
        parts[#parts + 1] = "median sold " .. money(e.value)
        if margin then
            local label = "if sold after 5% "
            if e.exit then
                label = ("24h %d/%d sold, vendor on expiry, break-even %s, expected "):format(
                    e.exit.sold,
                    e.exit.total,
                    money(e.exit.breakEven)
                )
            end
            parts[#parts + 1] = label .. signedMoney(margin)
        end
    else
        parts[#parts + 1] = "need 3 sales for a sale median. Use Full Scan for listing comparisons."
    end
    return table.concat(parts, " / ")
end

local function review(view, byDemand, guide)
    local results = view.items
    local context = addon.guideContext(view)
    if guide then
        results = addon.guideRows(results, context)
        if #results == 0 then
            return print("No guide matches. Try /dottrader suffix.")
        end
        if addon.scan.show then
            print("Gear guide. Check a scan position with /dottrader check guide 1.")
        else
            print("Gear guide. Latest item search. Use /dottrader scan to check the wider market.")
        end
    end
    print(
        ("dottrader: %d variant%s recorded, showing up to 5."):format(#results, #results == 1 and "" or "s")
    )
    if byDemand then
        print(
            "Sale rate within each price source. Check a scan result with /dottrader check suffix demand 1."
        )
    end
    for i = 1, math.min(5, #results) do
        print(describe(results[i], byDemand or guide, context))
    end
end

local function materialOrder(args)
    local id, units = args:match("^(%d+) +(%d+)$")
    local itemID, count = tonumber(id), tonumber(units)
    if not count or count < 1 or count > 999999 then
        return print("/dottrader resale ITEM_ID QUANTITY")
    end
    local result, reason = addon.results("materials")
    if not result then
        return print(reason)
    end
    for _, item in ipairs(result.items) do
        if item.commodity == itemID then
            if count > item.available then
                return print("Choose 1 to " .. item.available .. " at this price.")
            end
            local terms = addon.materialTerms(item, count, money, signedMoney, " / ")
            if not terms then
                return print("Stock changed. Check the material again.")
            end
            return print(
                item.link .. " x" .. count .. " / Spend " .. money(count * item.cost) .. " / " .. terms
            )
        end
    end
    print("No matching material. Check the item ID and scan results.")
end

local function listingLine(mode, index, state)
    local row = state.items[index]
    local parts = { index .. ". " .. row.link }
    if mode == "bags" then
        parts[2] = "Paid " .. money(row.paid)
        parts[3] = "Suggested each " .. money(row.value)
        parts[4] = row.reason
        parts[5] = "Deposit " .. money(row.deposit)
        parts[6] = addon.planText(row, money)
        parts[7] = "Gain if sold " .. money(row.margin)
        parts[8] = "Min each " .. money(row.minimum)
        if row.commodity then
            parts[9] = addon.bagStockText(row, state:bagStock(row), money, " / ")
        end
    elseif mode == "owned" then
        parts[2] = "Cancel fee " .. money(row.cost)
        parts[3] = "Listed " .. money(row.value)
    else
        parts[2] = "Cost " .. money(row.cost)
        parts[3] = (mode == "dip" and "DBMarket " or "Destroy ") .. money(row.value)
        if row.resale == "dip" then
            parts[4] = "Next copy " .. money(row.nextAsk)
            parts[5] = "Resale cap " .. money(row.target)
            parts[6] = "Est. gain " .. money(row.margin)
        end
    end
    return table.concat(parts, " / ")
end

local function command(msg)
    local cmd, rest = msg:match("^(%S+)%s*(.*)$")
    if cmd == "undo" then
        if not addon.undoSale(addon.market()) then
            return print("No manual sale to undo.")
        end
        addon.invalidatePanel()
        return print("Removed last manual sale.")
    end
    local amount, link = rest:match("^(%d+)%s+(.+)$")
    if cmd == "value" then
        link = rest
    end
    local key, id = addon.variant(link)
    local price = tonumber(amount)
    if key and (cmd == "value" or (cmd == "sold" and price and price > 0 and price <= 100000000000)) then
        local db = addon.market()
        if cmd == "sold" then
            addon.manualSale(db, key, price, link)
            addon.invalidatePanel()
            print("Recorded gross sale " .. money(price) .. ". /dottrader undo to remove.")
        end
        print(describe(addon.present(addon.opportunities.inspect(db, key, id, link))))
        return
    end
    print(
        "/dottrader [suffix] or /dottrader value [item link] or /dottrader sold COPPER [item link] or /dottrader undo or /dottrader resale ITEM_ID QUANTITY"
    )
end

local function handleCommand(msg)
    msg = (msg or ""):match("^%s*(.-)%s*$") or ""
    local link = msg:match("^markets (.+)$")
    if link then
        local lines = addon.marketLines(link, money)
        if lines then
            return print(link .. " / " .. table.concat(lines, " / "))
        end
        return print("Need a matching ask from both faction and neutral scans within the hour.")
    end
    local slot = msg:match("^merchant (%d+)$")
    if slot then
        local quote = addon.reviewMerchant(tonumber(slot))
        if not quote then
            return print("No merchant estimate. Check the slot and run a recent faction Full Scan.")
        end
        local sign = quote.margin < 0 and "-" or "+"
        return print(
            ("%s / ask each %s (%dm ago) / if %d sell after 5%% cut %s%s before lost deposits and travel"):format(
                quote.link,
                money(quote.ask),
                quote.minutes,
                quote.units,
                sign,
                money(math.abs(quote.margin))
            )
        )
    end
    local mode, index = msg:match("^check (%a+) (%d+)$")
    local demandIndex = msg:match("^check suffix demand (%d+)$")
    if demandIndex then
        mode, index = "suffix", demandIndex
    end
    local order = msg:match("^resale%s+(.*)$")
    if order or msg == "resale" then
        return materialOrder(order or "")
    end
    if msg == "materials" or msg:match("^materials%s") then
        local query = msg:match("^materials%s*(.*)")
        local result, reason = addon.results("materials")
        if not result or #result.items == 0 then
            return print(reason or "No materials in this scan.")
        end
        local count = 0
        for _, item in ipairs(result.items) do
            if addon.matchesName(item, query) then
                count = count + 1
                print(
                    ("%s / %s / Sold 7d %s / Region per AH/day %s / One day %s"):format(
                        item.link,
                        addon.levelText(item, money, ", "),
                        item.soldUnits or "—",
                        item.regional or "—",
                        addon.dayQuantity(item, addon.trading:cash()) or "—"
                    )
                )
                if count == 5 then
                    break
                end
            end
        end
        if count == 0 then
            print("No matching materials.")
        end
        return
    end
    if msg == "dip" or msg == "destroy" or msg == "bags" or msg == "owned" then
        local state = addon.newPanelState()
        state:refresh(msg == "bags" and "post" or msg == "owned" and "cancel" or msg)
        print(
            "dottrader: " .. (state.selected and (#state.items .. " rows") or state.message or "No matches.")
        )
        for i = 1, math.min(#state.items, 5) do
            print(listingLine(msg, i, state))
        end
        return
    end
    if msg == "flips" or msg == "flips 30" then
        local report =
            addon.flips.report(addon.trading:history(), GetServerTime(), msg == "flips" and 7 or 30)
        return print(
            ("dottrader: %d days / Sold %d / Estimated net %s / Open cost %s / Unresolved %d"):format(
                report.days,
                report.sold,
                report.known > 0 and signedMoney(report.gain) or "unknown",
                money(report.invested),
                report.unknown
            )
        )
    end
    if msg == "watches" then
        addon.watch:update()
        local book = addon.trading:history()
        for i, rule in ipairs(book and book.watches or {}) do
            print(
                rule.name .. " / " .. (rule.paused and "Paused" or (addon.watch.counts[i] or 0) .. " matches")
            )
        end
        return print("dottrader: " .. addon.watch.count .. " watched rolls")
    end
    if msg == "ledger" then
        local trade = addon.trading
        local book = trade:history() or {}
        return print(
            ("dottrader: Bought %d / Spent %s / Tracked posts %d / Estimated proceeds %s / Lost deposits %s / Cancel fees %s / Partial returns %d"):format(
                trade.bought,
                money(trade.spent),
                book.posted or 0,
                money(book.proceeds or 0),
                money(book.lost or 0),
                money(book.cancelFees or 0),
                book.partialReturns or 0
            )
        )
    end
    if mode == "bags" and index then
        local state = addon.newPanelState()
        state:refresh("post")
        local item = state.items[tonumber(index) or 0]
        if not item then
            return print("No bag item at that position.")
        end
        return print("dottrader: " .. item.link .. " " .. (state:checkBag(item) or "Checking..."))
    end
    if msg == "check again" then
        return print("dottrader: " .. (addon.scan:check(addon.lastMaterial()) or "Checking..."))
    end
    if
        (
            mode == "dip"
            or mode == "destroy"
            or mode == "vendor"
            or mode == "materials"
            or mode == "suffix"
            or mode == "guide"
        ) and index
    then
        if not addon.scan.show then
            return print("Select scan results first.")
        end
        local view =
            addon.results(mode == "guide" and "suffix" or mode, demandIndex ~= nil or mode == "guide")
        local items = view and view.items
        if items and mode == "guide" then
            items = addon.guideRows(items, addon.guideContext(view))
        end
        local item = items and items[tonumber(index) or 0]
        if not item then
            return print("No scan result at that position.")
        end
        return print("dottrader: " .. item.link .. " " .. (addon.scan:check(item) or "Checking..."))
    end
    if msg == "scan" then
        return print("dottrader: " .. (addon.scan:start() or "Waiting..."))
    end
    if msg == "stop" then
        return print("dottrader: " .. addon.scan:stop())
    end
    if msg == "status" then
        return print("dottrader: " .. addon.scan:status())
    end
    if msg == "search" or msg == "results" then
        if msg == "results" and not addon.scan:hasResults() then
            return print("No completed scan.")
        end
        addon.scan.show = msg == "results"
        addon.refreshScope()
        return print(addon.scan.show and addon.resultsLabel() or "Latest item search")
    end
    if msg == "ui" then
        return addon.togglePanel()
    end
    local byDemand = msg == "suffix demand"
    local suffix = msg == "suffix" or byDemand or msg == "guide"
    if msg ~= "" and not suffix then
        return command(msg)
    end
    local result, reason = addon.results(suffix and "suffix" or "vendor", byDemand or msg == "guide")
    if not result then
        return print("dottrader: " .. (reason or "No results."))
    end
    if suffix then
        return review(result, byDemand, msg == "guide")
    end
    local best, count, missing = result.items[1], result.count, result.missing
    if best then
        local batch = addon.vendorBatch(best, addon.trading:cash())
        if batch and batch.units == 0 then
            return print("dottrader: No vendor offer fits your cash.")
        end
        print(
            ("dottrader: %s x%d | Buyout %s | Vendor profit %s"):format(
                best.link,
                batch and batch.units or best.quantity,
                money(batch and batch.spend or best.cost),
                money(batch and batch.gain or best.margin)
            )
        )
    elseif count == 0 then
        print("dottrader: No item listings loaded.")
    else
        print("dottrader: No vendor profit found in available prices.")
    end
    if missing > 0 then
        print(("dottrader: %d incomplete listings. Try /dottrader again shortly."):format(missing))
    end
end

function addon.registerCommands()
    SLASH_DOTTRADER1 = "/dottrader"
    SLASH_DOTTRADER2 = "/goldmaker"
    SLASH_DOTTRADER3 = "/ahsniper"
    SlashCmdList.DOTTRADER = handleCommand
end
