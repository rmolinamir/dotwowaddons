local _, addon = ...

local function marketData(item, mode, money)
    local ref = item and item.reference
    if not ref then
        return
    end

    local lines = {}
    if ref.price then
        lines[#lines + 1] = "Base market price  " .. money(ref.price)
    end
    if ref.rate then
        lines[#lines + 1] = ("Regional sale rate  %.2f%%"):format(ref.rate / 100)
    end
    if item.regional then
        lines[#lines + 1] = ("Regional sales per day  %.2f"):format(item.regional)
    end
    if ref.destroy then
        lines[#lines + 1] = "Disenchant value  " .. money(ref.destroy)
    end
    if #lines == 0 then
        return
    end
    lines[#lines + 1] = "These values describe the base item. They cannot confirm a sale of this suffix."

    local label
    if mode == "destroy" and ref.destroy then
        label = "Disenchant value"
    elseif item.regional then
        label = ref.price and "Market + volume" or "Regional volume"
    elseif ref.price then
        label = ref.rate and "Market + sale rate" or "Market price"
    elseif ref.rate then
        label = "Regional sale rate"
    else
        label = "Disenchant value"
    end
    return { text = label, tip = table.concat(lines, "\n"), active = true }
end

local function levelingData(item)
    if item and item.fit then
        local fit = item.fit
        local tip = ("Level %d  %s\n%s\nA stat fit suggests a buyer. Check the guide for BiS picks."):format(
            fit.level,
            fit.stat,
            fit.fit
        )
        return { text = "Stat fit", tip = tip, active = true }
    elseif item and item.hasWeights then
        return {
            text = "Weights, no fit",
            tip = "Goldmaker received build weights. No build matched this roll.",
            active = true,
        }
    end
end

local marketHelp = {
    unavailable = "Goldmaker cannot reach TradeSkillMaster. It is optional. Enable it and reload to use its prices.",
    empty = "TSM returned no usable values. Check your realm and region data in TSM, then scan again.",
}
local levelingHelp = {
    unavailable = "Goldmaker cannot reach Forever Leveling BiS. Enable or update it for stat fits. Built-in picks still work.",
    empty = "No usable weights for these rolls. Try another armor piece with a single suffix. Built-in picks still work.",
}

-- Even if filters hide every row, keep the result of the current lookup.
-- An available API alone says nothing about data for a particular item.
local function fallback(supplied, ready, applies, scope, help)
    if supplied then
        return {
            text = "Data in " .. scope,
            tip = "This " .. scope .. " received data, but there is no value for the current selection.",
        }
    elseif not ready or not ready() then
        return { text = "Unavailable", tip = help.unavailable, muted = true }
    elseif not applies then
        return { text = "Not used here", tip = "This view does not need this add-on.", muted = true }
    elseif supplied == false then
        return { text = "No data", tip = help.empty }
    end
    return { text = "Ready to scan", tip = "The add-on is available. Run Full Scan to check for data." }
end

function addon.sourceStatus(state, service, scope, money)
    local selected, mode = state.selected, state.mode
    local coverage = state.coverage or {}
    local market = mode == "suffix"
        or mode == "materials"
        or mode == "dip"
        or mode == "destroy"
        or mode == "post"
    local tsm = coverage.tsm
    if mode == "post" and selected then
        tsm = false
    end
    local price = marketData(selected, mode, money)
        or fallback(tsm, service.tsmReady, market, scope, marketHelp)
    local fit = levelingData(selected)
        or fallback(coverage.leveling, service.levelingReady, mode == "suffix", scope, levelingHelp)
    return price, fit
end
