local _, addon = ...

-- Explain the recommendation without treating a gear match as market evidence.
local function appeal(item, money)
    local gear = item.gear
    if gear and (gear.pick or gear.raidPick) then
        return "The gear guide recommends this exact roll. A player looking for "
            .. gear.stat
            .. " may choose it over a cheaper suffix."
    elseif gear and (gear.alternate or gear.raidAlternate) then
        return "The guide lists this roll as an alternative for its "
            .. gear.stat
            .. ". Check the price of the first choice."
    elseif gear or item.fit then
        return "These stats suit the build. Check the gear guide for a verified best-in-slot pick."
    elseif item.value then
        return "This exact roll has sold before. Its median sale was " .. money(item.value) .. "."
    elseif item.scenario then
        return addon.suffixReason(item)
    end
    return "No buyer or resale price identified yet. Compare the other suffixes on this item."
end

local risks = {
    cash = "This costs more than you have.",
    deposit = "You would have too little left for the last known posting deposit.",
    expired = "None of your recent 24h posts for this roll sold.",
    loss = "The estimated proceeds leave no profit after costs.",
    cut = "The auction cut is unknown. Profit cannot be calculated.",
    single = "Only one other copy sets this price. Its seller may never get that much.",
    model = "A stat match alone tells you little about how fast it will sell.",
    live = "The scan is incomplete. Cheaper listings could still appear.",
    buyer = "No buyer confirmed. Check comparable rolls and demand before spending.",
    returnLimit = "The asking price is too high for your minimum return.",
    buyCap = "This listing exceeds your buy cap.",
    postCap = "The resale estimate exceeds your resale cap.",
    minSales = "Too few recorded sales of this exact roll meet your filter.",
}

local function downside(item, advice, money)
    local reason = advice.reasonKey
    if reason == "price" then
        return advice.required or "No resale estimate yet. Check current listings before spending."
    end
    if advice.alternative and (reason == "magic" or reason == "fit" or reason == "pick") then
        return advice.alternative.ask
            .. "  •  "
            .. advice.alternative.summary
            .. ". Buyers may choose it instead."
    end
    if risks[reason] then
        return risks[reason]
    end
    if item.scenario then
        return addon.suffixReason(item)
    end
    if item.lastDeposit then
        return "Your last 24h deposit was "
            .. money(item.lastDeposit)
            .. ". You lose the deposit if the listing expires."
    end
    return "A sale is not guaranteed. Unsold listings cost you the deposit."
end

function addon.appraisalText(item, context, money)
    local advice = addon.gearAdvice(item, context, money)
    local sales = item.sales or 0
    local exact = ("%d exact sale%s in 30 days"):format(sales, sales == 1 and "" or "s")
    local history = item.posts and ("%d/%d of your 24h posts sold"):format(item.posts.sold, item.posts.total)
    local limit = advice.ceiling
        and ("Buy up to %s at %d%% return"):format(money(advice.ceiling), context.filters.minROI)
    local basis = addon.suffixEvidence(item)
    if item.scenario and item.scenario.samples then
        local n = item.scenario.samples
        basis = basis .. "  •  " .. n .. (n == 1 and " sample" or " samples")
    elseif item.value then
        basis = "Median of " .. sales .. (sales == 1 and " exact sale" or " exact sales")
    end
    local costs = item.exit and "with expiry risk" or "after 5% cut"
    local label = advice.decision == "buy" and "Buy candidate" or advice.label
    return {
        buyer = advice.buyers,
        basis = basis,
        returnText = item.roi and ("%.0f%% %s"):format(item.roi, costs) or "Return unknown",
        upside = appeal(item, money),
        downside = downside(item, advice, money),
        verdict = "|cff" .. advice.color .. label .. "|r   " .. advice.reason,
        history = (limit and limit .. "    •    " or "") .. (history or exact),
    }
end
