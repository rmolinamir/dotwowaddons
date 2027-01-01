local _, addon = ...

local labels = {
    buy = "Buy",
    check = "Check",
    watch = "Watch",
    pass = "Pass",
}

local explanations = {
    cash = "Above your balance",
    deposit = "Short on deposit",
    expired = "No local sales in these posts",
    loss = "No gain after costs",
    price = "No resale estimate",
    cut = "Unknown auction cut",
    single = "Only one competing ask",
    magic = "Cheaper spell option",
    history = "Positive 24h return",
    live = "Provisional estimate",
    sales = "Past sales. Check supply.",
    estimate = "Check demand first",
    pick = "Cheaper guide pick",
    fit = "Comparable roll for less",
    model = "Stat fit only",
    buyer = "Verify buyer demand",
    returnLimit = "Below minimum return",
    buyCap = "Above buy cap",
    postCap = "Above resale cap",
    minSales = "Too few exact sales",
}

local function buyerLines(guide, fit)
    local lines = {}
    local function add(label, names)
        if names then
            lines[#lines + 1] = label .. "  " .. names
        end
    end
    if guide then
        local level = "L" .. guide.level .. " "
        add(level .. "BiS pick", guide.pick)
        add(level .. "Alt", guide.alternate)
        add("T1 BiS pick", guide.raidPick)
        add("T1 Alt", guide.raidAlternate)
        add(level .. "Stat fit", guide.fit)
    end
    if fit then
        add("L" .. fit.level .. " Stat fit", fit.fit)
    end
    return lines
end

local function stats(profile)
    local level = profile.equipLevel or profile.level
    return ("Equip L%d %s   %s"):format(level, profile.slot, profile.stat)
end

local function visibleBuyer(lines, query)
    local first = lines[1]
    if query and query ~= "" then
        for _, line in ipairs(lines) do
            if line:lower():find(query:lower(), 1, true) then
                return line
            end
        end
    end
    return first
end

-- Show the matching build even when it is near the end of a long list.
local function shortList(line, query)
    local label, names = line:match("^(.-)  (.+)$")
    local first = names:match("^(.-) / ") or names
    if query and query ~= "" then
        for name in names:gmatch("[^/]+") do
            if name:lower():find(query:lower(), 1, true) then
                first = name:match("^%s*(.-)%s*$")
                break
            end
        end
    end
    return label .. "  " .. first .. " + more"
end

function addon.buyerText(guide, fit, compact, query)
    local profile = guide or fit
    if not profile then
        return "No guide match"
    end
    local lines = buyerLines(guide, fit)
    if compact then
        local first = visibleBuyer(lines, query)
        if #first > 48 then
            return shortList(first, query)
        end
        if #lines > 1 then
            return first .. " + more"
        end
        local text = first .. "   •   " .. profile.stat
        return #text <= 61 and text or first
    end
    return stats(profile) .. "   •   " .. table.concat(lines, "   •   ")
end

local function magicComparison(item, money)
    if not item.magicAsk or not item.target or item.magicAsk >= item.target then
        return
    end
    local weights = {}
    local low, high
    for spec in pairs(item.gear.magic.weights) do
        local percent = addon.spellPercent(item.gear, spec)
        if percent then
            low = math.min(low or percent, percent)
            high = math.max(high or percent, percent)
            weights[#weights + 1] = ("%s %d%%"):format(spec, percent)
        end
    end
    if not low then
        return
    end
    table.sort(weights)
    local range = low == high and tostring(low) or ("%d–%d"):format(low, high)
    return {
        ask = ("Magic at %s"):format(money(item.magicAsk)),
        summary = range .. "% spell bonus",
        details = table.concat(weights, ", "),
    }
end

-- A tooltip and its row must use the same balance and scan completeness.
function addon.guideContext(view)
    return {
        cash = addon.trading:cash(),
        factionMarket = addon.house == "Horde" or addon.house == "Alliance",
        provisional = view.live or view.partial or (view.missing or 0) > 0,
        comparisons = view.comparisons,
        filters = addon.dealFilters(),
    }
end

local colors = { buy = "70ef65", check = "ffd342", watch = "ffbd67", pass = "ff8070" }

function addon.gearAdvice(item, context, money)
    local result = addon.gearRecommendation(item, context)
    local alternative = magicComparison(item, money)
    local rival = result.alternative
    if not alternative and rival then
        alternative = {
            ask = "Other roll " .. money(rival.price),
            summary = rival.spec,
            details = rival.spec .. "   " .. rival.link,
        }
    end
    return {
        label = labels[result.decision] or "Watch",
        decision = result.decision,
        reasonKey = result.reason,
        color = colors[result.decision] or colors.watch,
        ceiling = result.ceiling,
        reason = explanations[result.reason] or explanations.price,
        buyers = addon.buyerText(item.gear, item.fit, true, context.query),
        required = result.required and ("Needs a sale of %s for %d%% return on the first post."):format(
            money(result.required),
            context.filters.minROI
        ),
        alternative = alternative,
    }
end

function addon.gearLines(item, context, money)
    local lines = buyerLines(item.gear, item.fit)
    if item.gear or item.fit then
        table.insert(lines, 1, stats(item.gear or item.fit))
    end
    if not context or not item.cost then
        return lines
    end
    local guide = addon.gearAdvice(item, context, money)
    lines[#lines + 1] = ("%s  •  %s"):format(guide.label, guide.reason)
    if guide.ceiling then
        lines[#lines + 1] = ("Buy up to %s at %d%% return   •   Relist %s"):format(
            money(guide.ceiling),
            context.filters.minROI,
            money(item.target)
        )
    elseif guide.required then
        lines[#lines + 1] = guide.required
    end
    local alternative = guide.alternative
    if alternative then
        lines[#lines + 1] = alternative.ask .. "  •  " .. alternative.details
    end
    local cash = context.cash
    if cash and cash >= item.cost then
        local deposit = item.lastDeposit and money(item.lastDeposit) or "unknown"
        lines[#lines + 1] = ("After buy  %s   Last 24h deposit  %s"):format(money(cash - item.cost), deposit)
    end
    return lines
end
