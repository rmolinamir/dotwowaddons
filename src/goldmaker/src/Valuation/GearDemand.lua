local _, addon = ...

-- Only the damage bonus changes between the two rolls. This ratio cannot
-- establish the value of an entire outfit or a buyer's willingness to pay.
function addon.spellPercent(gear, spec)
    local magic = gear.magic
    local weight = magic and magic.weights[spec]
    if weight then
        return math.floor(magic.power * 10000 / (magic.damage * weight) + 0.5)
    end
end

-- The margin already includes the cut and any modeled loss on expiry.
-- Reserve the deposit for posting without subtracting it a second time.
local function limit(item, cash, filters)
    if not item.cost or not item.target or not item.margin then
        return
    end
    local net = item.cost + item.margin
    local ceiling = math.min(net - 1, math.floor(net * 100 / (100 + (filters.minROI or 60))))
    if (filters.maxBuy or 0) > 0 then
        ceiling = math.min(ceiling, filters.maxBuy)
    end
    if cash then
        ceiling = math.min(ceiling, cash - (item.lastDeposit or 0))
    end
    return math.max(0, ceiling)
end

local function verdict(item, context, filters, ceiling, alternative)
    local cash = context.cash
    if cash and item.cost then
        if cash < item.cost then
            return "pass", "cash"
        elseif cash - item.cost < (item.lastDeposit or 0) then
            return "pass", "deposit"
        end
    end
    if item.posts and item.posts.total >= 5 and item.posts.sold == 0 then
        return "pass", "expired"
    end
    if (filters.maxBuy or 0) > 0 and item.cost and item.cost > filters.maxBuy then
        return "pass", "buyCap"
    end
    if (filters.maxPost or 0) > 0 and item.target and item.target > filters.maxPost then
        return "pass", "postCap"
    end
    if not ceiling then
        return "watch", item.target and "cut" or "price"
    end
    if item.margin <= 0 then
        return "pass", "loss"
    end
    if item.cost > ceiling then
        return "pass", "returnLimit"
    end
    if (item.sales or 0) < (filters.minSales or 0) then
        return "watch", "minSales"
    end
    if not item.value and item.scenario and item.scenario.kind == "Next ask" then
        return "watch", "single"
    end
    if item.magicAsk and item.magicAsk < item.target then
        return "watch", "magic"
    end
    if alternative then
        return "watch", alternative.reason
    end
    if context.provisional or item.unverified then
        return "check", "live"
    end
    if not item.gear or item.gear.fit then
        return "check", item.fit and "model" or "buyer"
    end
    if
        item.value
        and item.exit
        and item.exit.total >= 5
        and item.exit.sold * 2 >= item.exit.total
        and item.lastDeposit
        and cash
    then
        return "buy", "history"
    end
    return "check", item.value and "sales" or "estimate"
end

local function assess(item, context)
    local filters = context.filters or {}
    local ceiling = limit(item, context.cash, filters)
    local alternative = context.comparisons and addon.gearAlternative(item, context.comparisons)
    local decision, reason = verdict(item, context, filters, ceiling, alternative)
    return decision, reason, ceiling, alternative
end

function addon.gearRecommendation(item, context)
    local decision, reason, ceiling, alternative = assess(item, context)
    local filters = context.filters or {}
    local required
    if not item.target and item.cost and context.factionMarket then
        -- First-post success only. This threshold supplies no market evidence.
        local profit = math.max(1, math.ceil(item.cost * (filters.minROI or 60) / 100))
        required = math.ceil((item.cost + profit) * 100 / 95)
    end
    return {
        decision = decision,
        reason = reason,
        ceiling = ceiling,
        alternative = alternative,
        required = required,
    }
end

-- The live ranking already supplies demand order. Preserve it inside each
-- verdict without sorting the full guide again after every scan batch.
local priority = { "buy", "check", "watch", "pass" }

function addon.guideRows(items, context)
    local groups = { buy = {}, check = {}, watch = {}, pass = {} }
    for _, item in ipairs(items) do
        if (item.gear or item.fit) and not item.purchased then
            local group = groups[assess(item, context)] or groups.watch
            group[#group + 1] = item
        end
    end
    local rows = {}
    for _, decision in ipairs(priority) do
        for _, item in ipairs(groups[decision]) do
            rows[#rows + 1] = item
        end
    end
    return rows
end
