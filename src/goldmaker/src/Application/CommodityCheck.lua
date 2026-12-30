local _, addon = ...

local function count(value)
    return type(value) == "number" and value >= 0 and value == math.floor(value)
end

-- Blizzard aggregates sellers at a price. Only the character's own count
-- is available. A mixed account row cannot prove the remaining supply.
local function available(row, id)
    if
        not row
        or row.itemID ~= id
        or not count(row.quantity)
        or row.quantity == 0
        or not count(row.unitPrice)
        or row.unitPrice == 0
        or not count(row.numOwnerItems)
        or row.numOwnerItems > row.quantity
        or row.containsOwnerItem ~= (row.numOwnerItems > 0)
    then
        return
    end
    if row.containsAccountItem == false then
        return row.quantity - row.numOwnerItems
    end
    if
        row.containsAccountItem == true
        and (row.totalNumberOfOwners == 1 or row.numOwnerItems == row.quantity)
    then
        return 0
    end
end

local incomplete = "Incomplete stock. Check again."
local rowsPerFrame = 250

function addon.newCommodityCheck(api, item, now)
    local check = { api = api, item = item, id = item.commodity, start = now, nextPage = now + 1 }

    -- Read only the latest complete response. ADDED describes the entire
    -- updated result set, so never append a page to an earlier read.
    function check:received()
        local total = api.count()
        if not count(total) then
            return nil, incomplete
        end
        if api.full() ~= true then
            self.levels, self.more = nil, nil
            -- Another page can add units to an existing price level.
            -- Ignore repeated events for the same set of rows and units.
            local units = api.quantity and api.quantity()
            local last = self.requested
            if api.more and total > 0 and (not last or total ~= last.rows or units ~= last.units) then
                self.more = { rows = total, units = units }
            end
            return nil, "Partial stock. Waiting...", true
        end
        -- A sale can change supply between frames without removing a price level.
        self.initialUnits = nil
        if total > rowsPerFrame and api.quantity then
            self.initialUnits = api.quantity()
            if not count(self.initialUnits) then
                return nil, incomplete
            end
        end
        self.more, self.levels, self.index, self.total = nil, {}, 1, total
        -- Keep the complete depth only for this targeted check. Ordinary
        -- resale estimates use the three cheapest prices.
        self.depth = {}
        return self:tick()
    end

    function check:tick()
        if self.more and GetServerTime() >= self.nextPage and api.ready() then
            self.requested, self.more = self.more, nil
            self.nextPage = GetServerTime() + 1
            if api.more() and api.full() then
                return self:received()
            end
        end
        if not self.levels then
            return nil, nil, true
        end
        local limit = math.min(self.total, self.index + rowsPerFrame - 1)
        for i = self.index, limit do
            local row = api.read(i)
            local units = available(row, self.id)
            if not units then
                return nil, incomplete
            end
            if units > 0 then
                addon.addLevel(self.levels, row.unitPrice, units)
                self.depth[row.unitPrice] = (self.depth[row.unitPrice] or 0) + units
            end
        end
        self.index = limit + 1
        if self.index <= self.total then
            return nil, nil, true
        end
        if
            api.full() ~= true
            or api.count() ~= self.total
            or (self.initialUnits and api.quantity() ~= self.initialUnits)
        then
            return nil, incomplete
        end
        return self.levels
    end

    return check
end
