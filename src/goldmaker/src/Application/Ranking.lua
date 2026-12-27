local _, addon = ...

-- Merge a batch of new and changed offers into the previous ranking. This
-- keeps each paint proportional to the list length plus one small sort.
local Ranking = {}
Ranking.__index = Ranking

function addon.newRanking(before)
    return setmetatable({ before = before, items = {}, changed = {}, ordered = {} }, Ranking)
end

function Ranking:put(key, offer)
    if offer or self.items[key] then
        self.items[key] = offer
        self.changed[key] = true
    end
end

function Ranking:rows(order)
    -- A different order requires one fresh sort. Keep the old array intact
    -- because a panel may still be showing it when chat requests another order.
    if order and order ~= self.before then
        self.before, self.ordered = order, {}
        for key in pairs(self.items) do
            self.changed[key] = true
        end
    end
    if not next(self.changed) then
        return self.ordered
    end
    local batch = {}
    for key in pairs(self.changed) do
        local item = self.items[key]
        if item then
            batch[#batch + 1] = item
        end
    end
    local before = self.before
    table.sort(batch, before)
    local merged, cursor = {}, 1
    for _, item in ipairs(self.ordered) do
        if not self.changed[item.key] then
            while batch[cursor] and before(batch[cursor], item) do
                merged[#merged + 1] = batch[cursor]
                cursor = cursor + 1
            end
            merged[#merged + 1] = item
        end
    end
    for i = cursor, #batch do
        merged[#merged + 1] = batch[i]
    end
    self.ordered, self.changed = merged, {}
    return merged
end
