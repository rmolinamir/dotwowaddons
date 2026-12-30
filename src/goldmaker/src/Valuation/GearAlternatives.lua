local _, addon = ...

local tankLabels = {
    ["Bear Druid"] = "Druid Tank",
    ["Protection Warrior"] = "Warrior Tank",
    ["Protection Paladin"] = "Paladin Tank",
}

-- Some lists name a class or tank role. Expand these only when checking
-- guide eligibility. Both point totals must still use the exact same spec.
local function guideLabel(spec)
    return tankLabels[spec] or spec:match(" (Warlock)$") or spec:match(" (Hunter)$") or spec
end

local function includes(names, spec)
    return names and (" / " .. names .. " / "):find(" / " .. spec .. " / ", 1, true)
end

local function competingPick(builds, picks)
    if picks and builds then
        for spec in builds:gmatch("[^/]+") do
            spec = spec:match("^%s*(.-)%s*$")
            if includes(picks, spec) then
                return spec
            end
        end
    end
end

function addon.competingBuild(item, other)
    local guide, rival = item.gear, other.gear
    if guide and rival and guide.level == rival.level then
        local spec = competingPick(guide.alternate, rival.pick)
            or competingPick(guide.raidAlternate, rival.raidPick)
        if spec then
            return spec, "pick"
        end
    end

    local fit, alternative = item.fit, other.fit
    if not fit or not alternative or fit.level ~= alternative.level or fit.slot ~= alternative.slot then
        return
    end
    -- Never compare points across different specs, or let an unrelated
    -- stat fit overrule a guide pick for a different buyer.
    local match
    for spec, points in pairs(fit.scores) do
        local competing = alternative.scores[spec]
        if competing and competing >= points and (not match or spec < match) then
            local label = guideLabel(spec)
            if
                not guide
                or guide.fit
                or includes(guide.pick, label)
                or includes(guide.alternate, label)
                or includes(guide.raidPick, label)
                or includes(guide.raidAlternate, label)
            then
                match = spec
            end
        end
    end
    return match, "fit"
end

-- Compare the full market, even when filters hide a competing seller.
-- A newer partial search can supply a lower price than the original scan.
function addon.gearAlternative(item, comparisons)
    if not comparisons or not item.target or not (item.gear or item.fit) then
        return
    end
    local id = item.key:match("^(%d+):")
    local best
    for _, other in pairs(comparisons:buyers(id)) do
        if item.key ~= other.key then
            local price = comparisons:alternativeAsk(other.key)
            if
                price
                and price < item.target
                and (not best or price < best.price or price == best.price and other.key < best.key)
            then
                local spec, reason = addon.competingBuild(item, other)
                if spec then
                    best = { key = other.key, price = price, link = other.link, spec = spec, reason = reason }
                end
            end
        end
    end
    return best
end
