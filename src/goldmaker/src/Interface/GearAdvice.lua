local _, addon = ...

local labels = {
    strong = "Strong",
    check = "Check",
    compare = "Compare",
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
}

function addon.buyerText(profile)
    if not profile then
        return "No guide match"
    end
    local buyers = {}
    if profile.pick then
        buyers[#buyers + 1] = "BiS pick  " .. profile.pick
    end
    if profile.alternate then
        buyers[#buyers + 1] = "Alt  " .. profile.alternate
    end
    if profile.fit then
        buyers[#buyers + 1] = "Stat fit  " .. profile.fit
    end
    return ("L%d %s   %s   •   %s"):format(
        profile.level,
        profile.slot,
        profile.stat,
        table.concat(buyers, "   •   ")
    )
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
        provisional = not view or view.live or view.partial or (view.missing or 0) > 0,
    }
end

function addon.gearLabel(item, context)
    local decision = addon.gearDecision(item, context.cash, context.provisional)
    return labels[decision]
end

function addon.gearAdvice(item, context, money)
    local decision, reason = addon.gearDecision(item, context.cash, context.provisional)
    return {
        label = labels[decision],
        reason = explanations[reason],
        buyers = addon.buyerText(item.gear),
        alternative = magicComparison(item, money),
    }
end

function addon.gearLines(item, context, money)
    if not context or not item.cost then
        return { addon.buyerText(item.gear) }
    end
    local guide = addon.gearAdvice(item, context, money)
    local lines = { guide.buyers, ("%s  •  %s"):format(guide.label, guide.reason) }
    local alternative = guide.alternative
    if alternative then
        lines[#lines + 1] = alternative.ask .. "  •  Relative spell bonus  " .. alternative.details
    end
    local cash = context.cash
    if cash and cash >= item.cost then
        local deposit = item.lastDeposit and money(item.lastDeposit) or "unknown"
        lines[#lines + 1] = ("After buy  %s   Last 24h deposit  %s"):format(money(cash - item.cost), deposit)
    end
    return lines
end
