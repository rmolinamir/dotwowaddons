local _, addon = ...

-- View state stays independent of Blizzard widgets. Only refresh reads providers.
function addon.newPanelState()
    local state = {
        mode = "suffix",
        window = 1,
        search = "",
        suffixQuery = "",
        origin = "all",
        pageSize = 6,
        duration = 3,
        undercut = 0,
        minSales = 0,
        minROI = 60,
        maxBuy = 0,
        maxPost = 0,
        skipped = {},
        items = {},
        page = 1,
    }

    function state:meetsFilters(item)
        return item.roi
            and item.roi > 0
            and item.roi >= self.minROI
            and item.sales
            and item.sales >= self.minSales
            and (self.maxPost == 0 or (item.target and item.target <= self.maxPost))
            and (self.maxBuy == 0 or (item.cost and item.cost <= self.maxBuy))
    end

    -- Keep both queues visible without forcing a player onto a different tab.
    function state:tabCounts()
        local scan = addon.scan
        if not scan.show or not (scan.preview or scan.data) then
            return "", ""
        end
        local vendor = scan.preview and scan.preview:rows("vendor") or scan.data.vendor
        local suffix = scan.preview and scan.preview:rows("suffix") or scan.data.suffix
        local count = 0
        if self.mode == "suffix" and not self.compareID then
            count = self.matches
        else
            for _, item in ipairs(suffix) do
                if self:meetsFilters(item) then
                    count = count + 1
                    if count > 99 then
                        break
                    end
                end
            end
        end
        local function badge(n)
            return n > 99 and " 99+" or " " .. n
        end
        return badge(self.mode == "vendor" and #self.items or #vendor), badge(count)
    end

    function state:includes(item)
        if item.purchased or self.skipped[item.key] then
            return false
        end
        if self.mode == "suffix" then
            if self.compareID then
                return item.link:match("item:(%d+)") == self.compareID
            end
            return self.suffixQuery == "" or addon.matchesName(item, self.suffixQuery)
        end
        if self.mode == "materials" then
            return addon.matchesName(item, self.search)
        end
        return self.mode ~= "post" or self.origin == "all" or (item.origin or "other") == self.origin
    end

    function state:filter(keep)
        local matches, others = {}, {}
        local showAll, total = self:showAll(), 0
        for _, item in ipairs(self.source or {}) do
            if self:includes(item) then
                total = total + 1
                if self.mode ~= "suffix" or self:meetsFilters(item) then
                    matches[#matches + 1] = item
                elseif showAll then
                    others[#others + 1] = item
                end
            end
        end
        self.matches, self.total = #matches, total
        for _, item in ipairs(others) do
            matches[#matches + 1] = item
        end
        self.items = matches
        if keep then
            for i, item in ipairs(matches) do
                if addon.sameOffer(item, keep) then
                    return self:select(i)
                end
            end
        end
        self:select(1, true)
    end

    function state:showAll()
        return self.mode ~= "suffix" or self.compareID or self.allRolls or not addon.scan.show
    end

    function state:toggleCompare()
        if self.compareID then
            self.compareID = nil
        elseif self.selected then
            self.compareID = self.selected.link:match("item:(%d+)")
        end
        self:filter(self.selected)
    end

    function state:select(index, automatic)
        self.pinned = not automatic
        self.selected = self.items[index]
        self.page = math.floor((index - 1) / self.pageSize) + 1
    end

    function state:refresh(mode, keep)
        if not keep or (mode and mode ~= self.mode) then
            self.skipped, self.compareID = {}, nil
        end
        self.mode = mode or self.mode
        self.source, self.message, self.missing = {}, nil, 0
        if self.mode == "post" then
            self.source = addon.trading:bags(self.duration)
            local prices = addon.scan.data and addon.scan.data.prices
            for _, item in ipairs(self.source) do
                addon.opportunities.prices.plan(item, addon.market(), prices, self.undercut)
            end
            self.message = "No eligible items in your bags."
        elseif self.mode == "cancel" then
            self.source = addon.trading:owned()
            self.message = "No active buyouts."
        elseif self.mode == "sales" then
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
        self:filter(keep and self.pinned and self.selected)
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
        self.pinned, self.compareID = false, nil
    end
    return state
end
