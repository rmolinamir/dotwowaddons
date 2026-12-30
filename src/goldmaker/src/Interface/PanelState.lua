local _, addon = ...

-- View state stays independent of Blizzard widgets. Only refresh reads providers.
function addon.newPanelState()
    local state = {
        mode = "suffix",
        appraisal = true,
        window = 1,
        search = "",
        suffixQuery = "",
        origin = "all",
        pageSize = 8,
        duration = 3,
        undercut = 0,
        byDemand = false,
        guide = false,
        minSales = 0,
        minROI = 60,
        maxBuy = 0,
        maxPost = 0,
        skipped = {},
        items = {},
        page = 1,
    }

    -- Show the first reason a roll missed. The same checks control the queue.
    function state:miss(item)
        if not item.roi then
            return item.target and "Cut unknown" or "No target"
        end
        if item.roi <= 0 then
            return "No gain"
        end
        if self.maxBuy > 0 and (not item.cost or item.cost > self.maxBuy) then
            return "Buy cap"
        end
        if self.maxPost > 0 and (not item.target or item.target > self.maxPost) then
            return "Resale cap"
        end
        if item.roi < self.minROI then
            return "Min profit"
        end
        if not item.sales or item.sales < self.minSales then
            return "Min sales"
        end
    end

    function state:meetsFilters(item)
        return self:miss(item) == nil
    end

    -- Keep both queues visible without forcing a player onto a different tab.
    function state:tabCounts()
        local scan = addon.scan
        if not scan.show or not scan:hasMarket() then
            return "", ""
        end
        local vendor = scan.preview and scan.preview:rows("vendor") or scan.data.vendor
        local suffix = scan.preview and scan.preview:rows("suffix") or scan.data.suffix
        local count = 0
        if self.mode == "suffix" and not self.compareID and not self.watching then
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
            if self.watching then
                return addon.watch.matches[item.key] ~= nil
            end
            return self.suffixQuery == ""
                or addon.matchesName(item, self.suffixQuery)
                or (
                    self.guide
                    and (item.gear or item.fit)
                    and addon.buyerText(item.gear, item.fit):lower():find(self.suffixQuery:lower(), 1, true)
                )
        end
        if self.mode == "materials" then
            return addon.matchesName(item, self.search)
        end
        return self.mode ~= "post" or self.origin == "all" or (item.origin or "other") == self.origin
    end

    function state:showsCommodities()
        return self.mode == "materials" or self.mode == "vendor" or self.mode == "dip"
    end

    function state:appraising()
        return self.mode == "suffix" and self.appraisal
    end

    function state:openAppraisal()
        self.appraisal = true
        self.pinned = self.selected ~= nil
        self.listOrigin = { comparison = self.compareID, item = self.selected }
    end

    function state:openList()
        local origin = self.listOrigin
        self.appraisal, self.listOrigin = false, nil
        -- A comparison opened from the card can include otherwise filtered rolls.
        -- Return to the original search, including its page and selected listing.
        if origin and self.compareID and not origin.comparison then
            self.compareID = nil
            self:filter(origin.item)
        end
    end

    function state:inGuide()
        return self.mode == "suffix" and self.guide and not self.watching and not self.compareID
    end

    function state:recommendations()
        return self:inGuide()
            or (self.mode == "suffix" and not self.compareID and not self.allRolls and not self.byDemand)
    end

    function state:limits()
        return { minROI = self.minROI, minSales = self.minSales, maxBuy = self.maxBuy, maxPost = self.maxPost }
    end

    function state:filter(keep)
        local matches, others = {}, {}
        local showAll, total, count = self:showAll(), 0, 0
        local source = self.source or {}
        local guide = self:inGuide()
        if self.guideContext then
            self.guideContext.filters = self:limits()
            self.guideContext.query = guide and self.suffixQuery or nil
        end
        for _, item in ipairs(source) do
            if (not guide or item.gear or item.fit) and self:includes(item) then
                total = total + 1
                local eligible = self.mode ~= "suffix" or self:meetsFilters(item)
                if eligible then
                    count = count + 1
                end
                if eligible or guide or (self.watching and self.mode == "suffix" and not self.compareID) then
                    matches[#matches + 1] = item
                elseif showAll then
                    others[#others + 1] = item
                end
            end
        end
        self.matches, self.total = count, total
        for _, item in ipairs(others) do
            matches[#matches + 1] = item
        end
        if guide then
            matches = addon.guideRows(matches, self.guideContext)
        end
        self.items = matches
        if keep then
            -- A live stock check can change the price and the rank of a selected row.
            local id = self:showsCommodities() and keep.commodity
            for i, item in ipairs(matches) do
                if (id and item.commodity == id) or addon.sameOffer(item, keep) then
                    return self:select(i)
                end
            end
        end
        self:select(1, true)
    end

    function state:showAll()
        return self.mode ~= "suffix"
            or self.compareID
            or self.guide
            or self.watching
            or self.allRolls
            or not addon.scan.show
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
        self.recheck = nil
        self.pinned = not automatic
        self.selected, self.index = self.items[index], index
        self.page = math.floor((index - 1) / self.pageSize) + 1
    end

    -- A new scan may not have reached a material checked on this visit.
    -- A fresh price or a confirmed removal takes precedence immediately.
    local function postingSnapshot(item)
        local scan = addon.scan
        local latest, live = scan.data or scan.stock, scan.preview
        if live and latest and latest.checkedCommodities and item.commodity then
            local key = tostring(item.commodity)
            if
                latest.checkedCommodities[key]
                and not live.prices[key]
                and not live.checkedCommodities[key]
            then
                return latest
            end
        end
        return live or latest
    end

    function state:bagStock(item)
        return addon.postStock(postingSnapshot(item), item)
    end

    function state:checkBag(item)
        if not item or not item.commodity then
            return "Select a material stack in Post."
        end
        -- A bag's cost is the historical purchase price, not the last observed ask.
        return addon.scan:check({
            link = item.link,
            commodity = item.commodity,
            cost = item.competingAsk,
        })
    end

    function state:postChanged(item)
        return addon.opportunities.prices.postChanged(item, postingSnapshot(item))
    end

    -- Compare the bag prices before re-reading inventory and deposit costs.
    function state:postPricesChanged()
        for _, item in ipairs(self.source) do
            if self:postChanged(item) then
                return true
            end
        end
        return false
    end

    function state:refresh(mode, keep)
        if not keep or (mode and mode ~= self.mode) then
            self.skipped, self.compareID, self.recheck = {}, nil, nil
            self.listOrigin = nil
        end
        self.mode = mode or self.mode
        if self.mode ~= "suffix" then
            self.watching = nil
        end
        self.guideContext = nil
        self.coverage = nil
        self.source, self.message, self.missing = {}, nil, 0
        if self.mode == "post" then
            self.source = addon.trading:bags(self.duration)
            local db = addon.market()
            for _, item in ipairs(self.source) do
                addon.opportunities.prices.plan(item, db, postingSnapshot(item), self.undercut)
            end
            self.message = "No eligible items in your bags."
        elseif self.mode == "cancel" then
            self.source = addon.trading:owned()
            self.message = "No active buyouts."
        elseif self.mode == "sales" then
            self.source = addon.saleHistory(addon.market())
        else
            local result, message = addon.results(self.mode, self.byDemand or self:inGuide())
            if self.mode == "suffix" and result then
                self.guideContext = addon.guideContext(result)
            end
            self.message = message
            if result then
                self.source = result.items
                self.coverage = result.coverage
                self.missing = result.missing
                if result.count == 0 then
                    self.message = "No listings loaded."
                end
            end
        end
        if addon.watch then
            addon.watch:update(self.mode == "suffix" and self.source or nil)
        end
        -- A balance update can reorder cached offers before Check again returns.
        -- Keep the current row without treating the refresh as a player click.
        local recheck = self.recheck
        if recheck and addon.scan.checking then
            local pinned = self.pinned
            self:filter(self.selected)
            self.recheck, self.pinned = recheck, pinned and self.pinned
            return
        end

        -- A filtered or sold-out item must not displace a pinned selection.
        -- Keep the active card steady through live updates. An automatically
        -- displayed card must not pin the top row when the player sorts the list.
        local pinned = self.pinned
        self:filter(keep and (pinned or self:appraising()) and self.selected)
        self.pinned = pinned and self.pinned
        if recheck and self:showsCommodities() then
            for i, item in ipairs(self.items) do
                if item.commodity == recheck then
                    return self:select(i)
                end
            end
        end
    end

    function state:skip()
        if self.selected then
            self.skipped[self.selected.key] = true
            self:filter()
        end
    end

    function state:clear()
        self.watching = nil
        self.listOrigin = nil
        self.coverage = nil
        self.source, self.items, self.skipped, self.selected = {}, {}, {}, nil
        self.page, self.index = 1, nil
        self.pinned, self.compareID, self.recheck = false, nil, nil
    end
    return state
end
