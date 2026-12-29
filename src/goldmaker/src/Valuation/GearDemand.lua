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

-- The caller supplies a priced offer and a single wallet snapshot.
-- These labels never change the offer, market history or a transaction.
function addon.gearDecision(item, cash, provisional)
    if cash and item.cost then
        local remaining = cash - item.cost
        if remaining < 0 then
            return "pass", "cash"
        elseif item.lastDeposit and remaining < item.lastDeposit then
            return "pass", "deposit"
        end
    end
    if item.posts and item.posts.sold == 0 then
        return "pass", "expired"
    end
    if not item.target or not item.margin then
        return "watch", item.target and "cut" or "price"
    end
    if item.margin <= 0 then
        return "pass", "loss"
    end
    if not item.value and item.scenario and item.scenario.kind == "Next ask" then
        return "watch", "single"
    end
    if item.magicAsk and item.magicAsk < item.target then
        return "compare", "magic"
    end
    if
        item.gear
        and not item.gear.fit
        and item.exit
        and item.exit.sold * 2 >= item.exit.total
        and item.lastDeposit
        and cash
        and not provisional
    then
        return "strong", "history"
    end
    return "check", provisional and "live" or item.value and "sales" or "estimate"
end

local priority = { strong = 1, check = 2, compare = 3, watch = 4, pass = 5 }

function addon.guideRows(items, context)
    local rows, ranks = {}, {}
    for _, item in ipairs(items) do
        if item.gear and not item.purchased then
            rows[#rows + 1] = item
            ranks[item] = priority[addon.gearDecision(item, context.cash, context.provisional)]
        end
    end
    table.sort(rows, function(a, b)
        if ranks[a] ~= ranks[b] then
            return ranks[a] < ranks[b]
        end
        return addon.rankDemand(a, b)
    end)
    return rows
end
