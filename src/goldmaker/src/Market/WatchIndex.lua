local _, addon = ...

-- Saved edits replace a rule. Keep the matches of the surviving rules even
-- when deleting or pausing one changes their position in the watch list.
local function activeRules(rules, previous)
    local byRule, ordered, added = {}, {}, {}
    for i, rule in ipairs(rules) do
        if not rule.paused then
            local set = previous[rule]
            if not set then
                set = { rule = rule, hits = {}, count = 0 }
                added[#added + 1] = set
            end
            set.index = i
            byRule[rule] = set
            ordered[#ordered + 1] = set
        end
    end
    return byRule, ordered, added
end

local function updateHits(sets, item, winners)
    for _, set in ipairs(sets) do
        local key = item.key
        local hit = addon.watchlists.matches(set.rule, item, winners) or nil
        if hit ~= set.hits[key] then
            set.hits[key] = hit
            set.count = set.count + (hit and 1 or -1)
        end
    end
end

local function removeHits(sets, key)
    for _, set in ipairs(sets) do
        if set.hits[key] then
            set.hits[key] = nil
            set.count = set.count - 1
        end
    end
end

local function firstMatch(sets, key)
    for _, set in ipairs(sets) do
        if set.hits[key] then
            return set.rule.name
        end
    end
end

local function sameOrder(previous, current)
    if #previous ~= #current then
        return false
    end
    for i = 1, #current do
        if previous[i] ~= current[i] then
            return false
        end
    end
    return true
end

function addon.newWatchIndex()
    local index = { matches = {}, counts = {}, count = 0 }
    local byRule, order, records, batch = {}, {}, {}, 0
    local function label(key, name)
        if name and not index.matches[key] then
            index.count = index.count + 1
        elseif not name and index.matches[key] then
            index.count = index.count - 1
        end
        index.matches[key] = name
    end

    function index:update(rules, items, winners)
        local active, ordered, added = activeRules(rules, byRule)
        local relabel = not sameOrder(order, ordered)
        byRule, order = active, ordered
        batch = batch + 1
        for i = 1, #items do
            local item = items[i]
            if not item.purchased then
                -- Repricing can change ROI in place. New sale estimates and
                -- guide data replace the offer object.
                local key = item.key
                local row = records[key]
                local changed = not row or row.item ~= item or row.roi ~= item.roi or row.won ~= winners[key]
                if changed then
                    row = { item = item, roi = item.roi, won = winners[key] }
                    records[key] = row
                    updateHits(ordered, item, winners)
                elseif #added > 0 then
                    updateHits(added, item, winners)
                end
                row.batch = batch
                if changed or relabel then
                    label(key, firstMatch(ordered, key))
                end
            end
        end
        for key, row in pairs(records) do
            if row.batch ~= batch then
                records[key] = nil
                removeHits(ordered, key)
                label(key, nil)
            end
        end
        self.counts = {}
        for _, set in ipairs(ordered) do
            self.counts[set.index] = set.count
        end
    end
    return index
end
