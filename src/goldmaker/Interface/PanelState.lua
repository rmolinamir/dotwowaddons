local _, addon = ...

-- View state stays independent of Blizzard widgets. Only refresh reads providers.
function addon.newPanelState()
    local state = {
        mode = "suffix",
        pageSize = 6,
        minSales = 3,
        minROI = 60,
        maxGold = 0,
        skipped = {},
        items = {},
        page = 1,
    }

    function state:filter()
        local matches, others = {}, {}
        for _, item in ipairs(self.source or {}) do
            if not self.skipped[item.key] then
                local passes = self.mode ~= "suffix"
                    or (
                        item.roi
                        and item.roi >= self.minROI
                        and item.sales
                        and item.sales >= self.minSales
                        and (self.maxGold == 0 or (item.cost and item.cost <= self.maxGold * 10000))
                    )
                local section = passes and matches or others
                section[#section + 1] = item
            end
        end
        self.matches = #matches
        for _, item in ipairs(others) do
            matches[#matches + 1] = item
        end
        self.items = matches
        self:select(1)
    end

    function state:select(index)
        self.selected = self.items[index]
        self.page = math.floor((index - 1) / self.pageSize) + 1
    end

    function state:refresh(mode)
        self.mode = mode or self.mode
        self.source, self.message, self.missing = {}, nil, 0
        if self.mode == "sales" then
            self.source = addon.saleHistory(addon.market())
        else
            local result, message = addon.results(self.mode)
            self.message = message
            if result then
                self.source = result.items
                self.missing = result.missing
                if result.count == 0 then
                    self.message = "No listings loaded."
                end
            end
        end
        self.skipped = {}
        self:filter()
    end

    function state:skip()
        if self.selected then
            self.skipped[self.selected.key] = true
            self:filter()
        end
    end

    function state:clear()
        self.source, self.items, self.skipped, self.selected = {}, {}, {}, nil
        self.page = 1
    end
    return state
end
