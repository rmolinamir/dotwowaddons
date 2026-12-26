local _, addon = ...

-- Build a new snapshot off-screen. Stopping or timing out retains the previous completed scan.
function addon.newScanner(provider, changed)
    local scan = { markets = {} }
    local scanInterval, waitLimit, checkLimit = 900, 120, 15
    local job, pending, nextRequest, nextCheck
    local function notify(message, refresh)
        scan.checked = nil
        scan.quote = nil
        scan.message = message
        changed(refresh)
        return message
    end
    function scan:stop()
        job, pending, self.busy = nil, nil, nil
        return notify("Stopped.", false)
    end
    function scan:close()
        self.checked = nil
        self.quote = nil
        job, pending, self.busy, self.data, self.message, self.show = nil, nil, nil, nil, nil, nil
    end
    function scan:start()
        if self.busy then
            return self.message
        end
        if not addon.house then
            return notify("Open the auction house first.")
        end
        local api = provider()
        if not api then
            return notify("Full scan unavailable.")
        end
        local now = GetServerTime()
        if nextRequest and now < nextRequest then
            return notify(("Scan cooldown: %ds"):format(nextRequest - now))
        end
        if api.ready and not api.ready() then
            return notify("Auction house busy. Retry shortly.")
        end
        job = {
            api = api,
            start = now,
            house = addon.house,
            asks = {},
            lowest = {},
            levels = {},
            materials = {},
            keys = {},
            retry = {},
            index = 0,
            missing = 0,
            vendor = {},
            dip = {},
            destroy = {},
            prices = {},
            counts = {},
            suffix = {},
            cache = {},
        }
        self.busy = true
        notify("Waiting for auction data...")
        if not pcall(api.request) then
            self:stop()
            return notify("Scan request failed.")
        end
        nextRequest = now + scanInterval
        return self.message
    end
    function scan:received()
        if not job or job.count then
            return
        end
        job.count = job.api.count()
        notify("Reading " .. job.count .. " listings...")
    end

    local function collect(snapshot, index, retrying)
        local row, cold = snapshot.api.read(index)
        if cold and not retrying then
            snapshot.retry[#snapshot.retry + 1] = index
            return
        end
        if cold then
            snapshot.missing = snapshot.missing + 1
        end
        if not row then
            return
        end
        local link, cost = row.itemLink, row.buyoutAmount
        local id = tonumber(link:match("item:(%d+)"))
        if not id then
            return
        end
        local key = addon.tradeKey(link)
        if not snapshot.asks[key] or cost < snapshot.asks[key] then
            snapshot.asks[key] = cost
        end
        if row.resaleOnly then
            return
        end
        local gain = addon.vendorProfit(row, row.vendor)
        if gain and not row.commodity then
            snapshot.vendor[#snapshot.vendor + 1] = addon.present({
                key = tostring(index),
                link = link,
                cost = cost,
                quantity = 1,
                value = row.vendor,
                margin = gain,
                discount = 0,
            })
        end
        snapshot.counts[key] = (snapshot.counts[key] or 0) + 1
        if row.commodity then
            local levels = snapshot.levels[key] or {}
            snapshot.levels[key] = levels
            addon.addLevel(levels, cost, row.available)
        end
        if key and (not snapshot.lowest[key] or snapshot.lowest[key].buyoutAmount > cost) then
            if not snapshot.lowest[key] then
                snapshot.keys[#snapshot.keys + 1] = key
            end
            snapshot.lowest[key] = row
        end
    end
    local function summary(snapshot)
        return ("Scanned %d listings. %d incomplete."):format(snapshot.count, snapshot.missing)
    end

    function scan:status()
        if self.message then
            return self.message
        end
        return self.data and summary(self.data) or "No scan."
    end

    local function finish(snapshot)
        addon.recordDips(addon.market(), snapshot.dip, GetServerTime())
        for _, list in ipairs({ snapshot.vendor, snapshot.suffix, snapshot.dip, snapshot.destroy }) do
            table.sort(list, addon.rank)
        end
        table.sort(snapshot.materials, addon.materialFirst)
        scan.data = {
            materials = snapshot.materials,
            dip = snapshot.dip,
            destroy = snapshot.destroy,
            prices = snapshot.prices,
            counts = snapshot.counts,
            vendor = snapshot.vendor,
            suffix = snapshot.suffix,
            missing = snapshot.missing,
            count = snapshot.count,
        }
        -- Keep one completed price index per house for this session.
        scan.latest = { asks = snapshot.asks, at = snapshot.start, house = snapshot.house }
        scan.markets[snapshot.house] = scan.latest
        scan.show = true
        job, scan.busy = nil, nil
        notify(summary(snapshot), true)
    end
    function scan:revalue()
        if not self.data or not next(addon.changedSales) then
            return
        end
        local list = self.data.suffix
        local db = addon.market()
        local updated = false
        for i, item in ipairs(list) do
            if addon.changedSales[item.key] then
                local _, id = addon.variant(item.link)
                list[i] = addon.present(addon.opportunities.inspect(db, item.key, id, item.link, item.cost))
                updated = true
            end
        end
        if updated then
            table.sort(list, addon.rank)
        end
        addon.changedSales = {}
    end

    local function readBatch(snapshot)
        local limit = math.min(snapshot.index + 250, snapshot.count)
        for index = snapshot.index, limit - 1 do
            collect(snapshot, index, false)
        end
        snapshot.index = limit
        if limit == snapshot.count then
            snapshot.retryAt = GetServerTime() + 2
        end
        if limit == snapshot.count or limit % 2500 == 0 then
            notify(("Read %d / %d"):format(limit, snapshot.count))
        end
    end

    local function retryBatch(snapshot)
        if GetServerTime() < snapshot.retryAt then
            return
        end
        for _ = 1, math.min(100, #snapshot.retry) do
            collect(snapshot, table.remove(snapshot.retry), true)
        end
        notify("Checking item data: " .. #snapshot.retry .. " left")
    end

    local function valueBatch(snapshot)
        local db = addon.market()
        for _ = 1, 30 do
            local key = table.remove(snapshot.keys)
            if not key then
                return finish(snapshot)
            end
            local row = snapshot.lowest[key]
            snapshot.lowest[key] = nil
            snapshot.prices[key] = row.buyoutAmount
            if row.commodity then
                local levels = snapshot.levels[key]
                row.available = levels[1].units
                snapshot.materials[#snapshot.materials + 1] =
                    addon.opportunities.prices.material(db, row, levels, snapshot.cache)
            end
            addon.opportunities.prices.watch(db, row, snapshot.cache, snapshot)
            if row.commodity then
                local gain = addon.vendorProfit(row, row.vendor)
                if gain then
                    snapshot.vendor[#snapshot.vendor + 1] = addon.present({
                        key = key,
                        link = row.itemLink,
                        commodity = row.commodity,
                        available = row.available,
                        cost = row.buyoutAmount,
                        value = row.vendor,
                        margin = gain,
                        discount = 0,
                    })
                end
            end
            local _, id = addon.observe(db, row)
            if id then
                snapshot.suffix[#snapshot.suffix + 1] = addon.present(
                    addon.opportunities.inspect(db, key, id, row.itemLink, row.buyoutAmount, snapshot.cache)
                )
            end
        end
        notify("Valued " .. #snapshot.suffix .. " variants")
    end

    function scan:tick()
        local snapshot = job
        if pending and GetServerTime() - pending.start >= checkLimit then
            pending, self.busy = nil, nil
            notify("Check timed out. Retry.")
        end
        if not snapshot then
            return
        end
        if not snapshot.count then
            if GetServerTime() - snapshot.start >= waitLimit then
                self:stop()
                notify("No response. Scan may be on cooldown.")
            end
            return
        end
        -- Spread reading, retrying and pricing across frames.
        if snapshot.index < snapshot.count then
            readBatch(snapshot)
        elseif #snapshot.retry > 0 then
            retryBatch(snapshot)
        else
            valueBatch(snapshot)
        end
    end

    function scan:check(item, onQuote)
        if self.busy then
            return self.message
        end
        if item and item.commodity then
            return notify("Use Buy for a live quote.")
        end
        if not item or not addon.house or item.purchased then
            return notify("Select a scan result first.")
        end
        local api = provider()
        local id = tonumber(item.link:match("item:(%d+)"))
        if not api or not id then
            return notify("Check unavailable.")
        end
        local now = GetServerTime()
        if (nextCheck and now < nextCheck) or (api.ready and not api.ready()) then
            return notify("Retry shortly.")
        end
        pending = { api = api, item = item, id = id, start = now, onQuote = onQuote }
        self.busy = true
        nextCheck = now + 1
        notify("Checking listing...")
        if not pcall(api.check, id) then
            self:stop()
            return notify("Check unavailable.")
        end
        return self.message
    end
    function scan:searched(key)
        local search = pending
        if not search or not key or key.itemID ~= search.id then
            return
        end
        local quote, matched = addon.findBuyout(search, key, GetServerTime())
        local result = matched and "Price confirmed. Verify before buying."
            or "Price not confirmed. Check auctions."
        if search.onQuote and not quote then
            result = "No verified buyout. Retry."
        end
        self.quote = quote
        pending, self.busy = nil, nil
        scan.checked = search.item
        scan.message = result
        changed(false)
        if quote and search.onQuote then
            search.onQuote(quote)
        end
    end
    function scan:purchased(purchase)
        local data = self.data
        self.quote, self.checked, self.message = nil, nil, nil
        if not data then
            return
        end
        local key = addon.tradeKey(purchase.link)
        if data.prices[key] == purchase.quote.item.cost then
            data.prices[key] = purchase.quote.competitor
        end
        for _, list in ipairs({ data.suffix, data.dip, data.destroy, data.vendor, data.materials }) do
            for i, row in ipairs(list) do
                if row.cost == purchase.quote.item.cost and addon.tradeKey(row.link) == key then
                    row.purchased = true
                    table.remove(list, i)
                    break
                end
            end
        end
    end
    return scan
end
