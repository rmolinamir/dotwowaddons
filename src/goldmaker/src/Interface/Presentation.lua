local _, addon = ...

-- Values shared across renderers. Only the renderer chooses fonts, coins or chat text.
addon.errors = {
    unavailable = "Item search unavailable on this client.",
    no_search = "Open an individual gear search at the auction house first.",
}

function addon.matchesName(item, query)
    if
        query == ""
        or query == item.link:match("item:(%d+)")
        or (item.commodity and tonumber(query) == item.commodity)
    then
        return true
    end
    local name = item.link:match("%[(.-)%]") or item.link
    return name:lower():find(query:lower(), 1, true) ~= nil
end

function addon.levelText(item, money, separator)
    local text = {}
    for i, level in ipairs(item.levels) do
        text[i] = level.units .. " at " .. money(level.price)
    end
    return table.concat(text, separator)
end

-- A live ranking merges changed rows while the comparator stays the same.
-- Capture a single balance per sort, even if the player spends gold mid-scan.
local lastCash, vendorOrder
local function resultOrder(mode, byDemand)
    if mode == "suffix" then
        return byDemand and addon.rankDemand or addon.rank
    end
    if mode == "vendor" then
        local cash = addon.trading:cash()
        if cash == nil then
            return addon.rank
        end
        if cash ~= lastCash then
            lastCash, vendorOrder = cash, addon.vendorOrder(cash)
        end
        return vendorOrder
    end
end

local function rankedRows(items, mode, order)
    if mode ~= "vendor" then
        return items
    end
    -- Checks can replace a completed row in place. Sort a fresh view so a
    -- chat command cannot change the list currently displayed by the panel.
    local ranked = {}
    for i, item in ipairs(items) do
        ranked[i] = item
    end
    table.sort(ranked, order)
    return ranked
end

function addon.lastMaterial()
    if addon.house then
        return addon.scan.lastCommodity or addon.trading:lastVendorMaterial()
    end
end

function addon.resultsLabel()
    local scan = addon.scan
    if not scan.preview and scan.stock then
        return "Checked stock"
    end
    return "Scan results"
end

function addon.results(mode, byDemand)
    local order = resultOrder(mode, byDemand)
    local scan = addon.scan
    if scan and scan.show and scan.preview then
        local feed = scan.preview
        return {
            items = feed:rows(mode, order),
            count = feed.count,
            missing = feed.missing,
            comparisons = feed.comparisons,
            coverage = feed.cache and feed.cache.coverage,
            live = true,
        }
    end
    if scan and scan.show and (scan.data or scan.stock) then
        local data = scan.data or scan.stock
        if scan.stock and not data[mode] then
            return nil, "Only checked stock remains. Run Full Scan for gear."
        end
        local items = mode == "suffix" and scan:suffixRows(order) or rankedRows(data[mode] or {}, mode, order)
        return {
            items = items,
            count = scan.stock and #data.materials or data.count,
            missing = data.missing or 0,
            comparisons = data.comparisons,
            coverage = data.coverage,
        }
    end
    if mode == "materials" or mode == "dip" or mode == "destroy" then
        return nil, "Run Full Scan or select Scan results."
    end
    local snapshot, reason = addon.opportunities.review(mode, order)
    if not snapshot then
        return nil, addon.errors[reason or "unavailable"]
    end
    local items = {}
    for i, offer in ipairs(snapshot.items) do
        items[i] = addon.present(offer)
        items[i].searchComparisons = snapshot.comparisons
    end
    if mode == "vendor" then
        table.sort(items, order)
    end
    return {
        items = items,
        count = snapshot.count,
        missing = snapshot.missing,
        partial = snapshot.partial,
        comparisons = snapshot.comparisons,
        coverage = snapshot.coverage,
    }
end

-- These units belong to other sellers. The player's bag stack has
-- already left the auction house and must not reduce the count again.
function addon.bagStockText(item, stock, money, separator)
    if not stock then
        return "Check current stock."
    end
    if stock.empty then
        return "No competing stock seen."
    end
    local lines = {
        stock.provisional and "Provisional stock" or "Competing stock",
        stock.units .. " at " .. money(stock.price),
    }
    if stock.below then
        lines[3] = (stock.lowerBound and "At least " or "") .. stock.below .. " below " .. money(item.minimum)
    end
    return table.concat(lines, separator)
end

-- A quote can outlive its scan. Only reviews need to look up the selected
-- offer again. Typing a quantity or listing chat results stays inexpensive.
function addon.materialTerms(item, count, money, gain, separator, reviewSource)
    local scan = addon.scan
    local snapshot = scan.preview or scan.data or scan.stock
    if not snapshot or (reviewSource and not addon.isCurrentCommodity(snapshot, reviewSource, item)) then
        return
    end
    local incomplete = addon.provisionalStock(snapshot, item.commodity)
    local resale = addon.materialResale(item, count, addon.house, incomplete)
    if not resale then
        return
    end
    local match = "No other ask seen"
    if resale.ask then
        match = resale.remaining .. " left at " .. money(resale.ask)
        if resale.gain then
            match = match .. "    If sold there " .. gain(resale.gain) .. " after cut"
        end
    end
    if incomplete then
        match = "Provisional   " .. match
    end
    if not resale.minimum then
        return match .. separator .. "Cut unknown"
    end
    local units = resale.below .. (resale.below == 1 and " unit" or " units")
    return match
        .. separator
        .. "Min for profit "
        .. money(resale.minimum)
        .. " each    "
        .. (resale.lowerBound and "at least " or "")
        .. units
        .. " below"
end

function addon.marketLines(link, money)
    local pair = addon.marketComparison(link)
    if not pair then
        return
    end
    local function line(side)
        return ("%s (%dm ago)  %s"):format(side.house, side.minutes, money(side.ask))
    end
    return { "Scanned asks per unit, before fees", line(pair.home), line(pair.neutral) }
end

function addon.suffixEvidence(item)
    local scenario = item.scenario
    if not scenario then
        return item.value and "Median sale" or "No target"
    end
    return scenario.kind
end

function addon.demandText(item, compact)
    local posts = item.posts
    if posts then
        local count = posts.sold .. "/" .. posts.total
        return compact and "You " .. count or "Your 24h posts for this roll: " .. count .. " sold in 30 days"
    end
    local rate = item.reference and item.reference.rate
    if rate then
        if compact then
            local percent = ("%.2f"):format(rate / 100):gsub("0+$", ""):gsub("%.$", "")
            return "R " .. percent .. "%"
        end
        return ("TSM base regional sale rate %.2f%% (all rolls)"):format(rate / 100)
    end
    return compact and "—" or "Sale rate unknown. Need 5 resolved 24h posts or a TSM base rate."
end

local function exitLine(item, money)
    local exit = item.exit
    local breakEven = item.scenario and item.scenario.breakEven or exit.breakEven
    return ("24h: %d/%d sold    Break-even %s    Deposit %s    Vendor if expired"):format(
        exit.sold,
        exit.total,
        money(breakEven),
        money(exit.deposit)
    )
end

function addon.suffixLines(item, money, context)
    local lines = { "Exact sales in 30 days: " .. item.sales, addon.demandText(item) }
    if item.gear or item.fit or context then
        for _, line in ipairs(addon.gearLines(item, context, money)) do
            lines[#lines + 1] = line
        end
    end
    if item.value then
        lines[#lines + 1] = "Median sale: " .. money(item.value)
    end
    if item.groupSales and item.groupSales > 0 then
        lines[#lines + 1] = "Same suffix and gear type, including this roll: " .. item.groupSales .. " sales"
    end
    if item.floor then
        lines[#lines + 1] = ("Median daily low (%d days): "):format(item.days) .. money(item.floor)
    end
    if item.reference and item.reference.price then
        lines[#lines + 1] = "TSM base item: " .. money(item.reference.price)
    end
    if item.multiple then
        lines[#lines + 1] = ("Same suffix on %d other items: %.2fx their usual ask"):format(
            item.support,
            item.multiple
        )
    end
    if item.exit then
        -- A cheaper alternative can take the warning line in the review.
        lines[#lines + 1] = exitLine(item, money)
    elseif item.scenario then
        lines[#lines + 1] = "Est. gain assumes a sale after the 5% cut. Deposits can be lost."
    end
    return lines
end

-- Only format the name shown in the list. Always inspect and search the
-- original link. Localized names without the English separator wrap normally.
function addon.rollName(link)
    local color, base, suffix, reset = link:match("^(.-)|Hitem:.-|h%[(.+) of (.-)%]|h(.-)$")
    if not base then
        return link
    end
    return color .. base .. "\nof " .. suffix .. reset
end

function addon.suffixEvidenceLine(item, listed, money)
    local parts = { addon.suffixEvidence(item), "Sales: " .. item.sales }
    if item.groupSales and item.groupSales > 0 then
        parts[#parts + 1] = "Group sales: " .. item.groupSales
    end
    if listed then
        parts[#parts + 1] = "Listed: " .. listed
    end
    if item.nextAsk then
        parts[#parts + 1] = "Next copy  " .. money(item.nextAsk)
    end
    if item.peers and item.peers > 0 then
        local rolls = item.peers == 1 and "roll" or "rolls"
        parts[#parts + 1] = ("Median of %d other %s  %s"):format(item.peers, rolls, money(item.peerPrice))
    end
    return table.concat(parts, "   •   ")
end

function addon.suffixReason(item)
    local scenario = item.scenario
    if not item.margin and addon.house == "Neutral" then
        return "Neutral market: cut unknown."
    end
    if not item.target then
        return "No reliable comparison yet. Compare rolls or Shift-click to search."
    end
    if not scenario then
        return "If sold at the median after the 5% cut. Excludes lost deposits."
    end
    if scenario.kind == "Peer asks" then
        return ("%d other items list this suffix at %.2fx their usual price. Demand unknown."):format(
            scenario.samples,
            item.multiple
        )
    elseif scenario.kind == "Group sales" then
        return ("%d sales of this suffix and gear type, scaled to the TSM base price."):format(
            scenario.samples
        )
    elseif scenario.kind == "Prior low" then
        return ("Median of %d prior listing days. Demand unknown."):format(scenario.samples)
    elseif item.margin <= 0 then
        return "Another copy leaves no gain after the cut. Skip this offer."
    end
    return "Based on the next listing. Check demand before buying."
end

function addon.suffixNote(item, advice, money)
    if advice.required then
        return advice.required
    end
    if advice.alternative then
        return advice.alternative.ask
            .. "   •   "
            .. advice.alternative.summary
            .. "   •   Compare rolls before buying."
    end
    if item.exit then
        return exitLine(item, money)
    end
    return addon.suffixReason(item)
end

function addon.planText(item, money)
    local plan, age = item.plan, item.planAge
    local text = {}
    if plan then
        local elapsed = "age unknown"
        if age and age >= 0 then
            if age >= 86400 then
                elapsed = math.floor(age / 86400) .. "d old, stale"
            elseif age >= 3600 then
                elapsed = math.floor(age / 3600) .. "h ago"
            else
                elapsed = age < 60 and "just now" or math.floor(age / 60) .. "m ago"
            end
        end
        text[1] = plan.basis .. " " .. money(plan.price) .. " (" .. elapsed .. ")"
    elseif item.origin then
        text[1] = "Matched " .. item.origin .. " cost"
    else
        text[1] = "Cost unknown"
    end
    if item.charges and item.charges > 0 then
        text[#text + 1] = "Lost so far " .. money(item.charges)
    end
    if item.unknownFee then
        text[#text + 1] = "Cancel fee unknown"
    end
    return table.concat(text, "   •   ")
end

---@param count number
---@param cash number?
function addon.orderText(item, count, cash, money, gain, sweep)
    if sweep then
        return ("Order %d   %s\nGain %s\n%d prices, up to %s"):format(
            count,
            money(sweep.spend),
            gain(sweep.gain),
            sweep.tiers,
            money(sweep.highest)
        )
    end
    if count < 1 or count > item.available then
        return "Choose 1 to " .. item.available .. " at this price."
    end
    local total = item.cost * count
    if cash and total > cash then
        return "Short by " .. money(total - cash)
    end
    if gain then
        return "Order " .. count .. "   " .. money(total) .. "\nGain " .. gain(item.margin * count)
    end
    return "Total " .. money(total) .. "\n" .. (item.available - count) .. " left at low"
end
