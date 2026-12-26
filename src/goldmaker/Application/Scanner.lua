local _, addon = ...

-- Build a new snapshot off-screen. Stopping or timing out retains the previous completed scan.
function addon.newScanner(provider, changed)
    local scan = {}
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
            lowest = {},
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

    local function collect(j, index, retrying)
        local row, cold = j.api.read(index)
        if cold and not retrying then
            j.retry[#j.retry + 1] = index
            return
        end
        if cold then
            j.missing = j.missing + 1
        end
        if not row then
            return
        end
        local link, cost = row.itemLink, row.buyoutAmount
        local id = tonumber(link:match("item:(%d+)"))
        if not id then
            return
        end
        local gain = addon.vendorProfit(row, row.vendor)
        if gain and not row.commodity then
            j.vendor[#j.vendor + 1] = addon.present({
                key = tostring(index),
                link = link,
                cost = cost,
                quantity = 1,
                value = row.vendor,
                margin = gain,
                discount = 0,
            })
        end
        local key = addon.tradeKey(link)
        j.counts[key] = (j.counts[key] or 0) + 1
        if row.commodity and j.lowest[key] and j.lowest[key].buyoutAmount == cost then
            j.lowest[key].available = j.lowest[key].available + row.available
            return
        end
        if key and (not j.lowest[key] or j.lowest[key].buyoutAmount > cost) then
            if not j.lowest[key] then
                j.keys[#j.keys + 1] = key
            end
            j.lowest[key] = row
        end
    end
    local function finish(j)
        addon.recordDips(addon.market(), j.dip, GetServerTime())
        for _, list in ipairs({ j.vendor, j.suffix, j.dip, j.destroy }) do
            table.sort(list, addon.rank)
        end
        scan.data = {
            dip = j.dip,
            destroy = j.destroy,
            prices = j.prices,
            counts = j.counts,
            vendor = j.vendor,
            suffix = j.suffix,
            missing = j.missing,
            count = j.count,
        }
        scan.show = true
        job, scan.busy = nil, nil
        notify(("Scanned %d listings. %d incomplete."):format(j.count, j.missing), true)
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

    function scan:tick()
        local j = job
        if pending and GetServerTime() - pending.start >= checkLimit then
            pending, self.busy = nil, nil
            notify("Check timed out. Retry.")
        end
        if not j then
            return
        end
        if not j.count then
            if GetServerTime() - j.start >= waitLimit then
                self:stop()
                notify("No response. Scan may be on cooldown.")
            end
            return
        end
        if j.index < j.count then
            local limit = math.min(j.index + 250, j.count)
            for index = j.index, limit - 1 do
                collect(j, index, false)
            end
            j.index = limit
            if limit == j.count then
                j.retryAt = GetServerTime() + 2
            end
            if limit == j.count or limit % 2500 == 0 then
                notify(("Read %d / %d"):format(limit, j.count))
            end
            return
        end
        if #j.retry > 0 then
            if GetServerTime() < j.retryAt then
                return
            end
            for _ = 1, math.min(100, #j.retry) do
                collect(j, table.remove(j.retry), true)
            end
            notify("Checking item data: " .. #j.retry .. " left")
            return
        end
        local db = addon.market()
        for _ = 1, 30 do
            local key = table.remove(j.keys)
            if not key then
                return finish(j)
            end
            local row = j.lowest[key]
            j.lowest[key] = nil
            j.prices[key] = row.buyoutAmount
            addon.opportunities.prices.watch(db, row, j.cache, j)
            if row.commodity then
                local gain = addon.vendorProfit(row, row.vendor)
                if gain then
                    j.vendor[#j.vendor + 1] = addon.present({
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
                j.suffix[#j.suffix + 1] = addon.present(
                    addon.opportunities.inspect(db, key, id, row.itemLink, row.buyoutAmount, j.cache)
                )
            end
        end
        notify("Valued " .. #j.suffix .. " variants")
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
        local p = pending
        if not p or not key or key.itemID ~= p.id then
            return
        end
        local variant = addon.variant(p.item.link)
        local function matches(row)
            return row.itemLink
                and not row.containsOwnerItem
                and not row.containsAccountItem
                and row.quantity == 1
                and row.buyoutAmount == p.item.cost
                and row.buyoutAmount > 0
                and addon.variant(row.itemLink) == variant
                and (variant ~= nil or row.itemLink == p.item.link)
        end
        local quote
        local rows = p.api.results(key)
        local result = "Price not confirmed. Check auctions."
        for _, row in ipairs(rows) do
            if matches(row) then
                result = "Price confirmed. Verify before buying."
                if
                    row.auctionID
                    and row.auctionID > 0
                    and row.containsOwnerItem == false
                    and row.containsAccountItem == false
                then
                    local id, link = row.auctionID, row.itemLink
                    quote = {
                        item = p.item,
                        id = id,
                        price = row.buyoutAmount,
                        link = link,
                        expires = GetServerTime() + 15,
                        valid = function()
                            for _, live in ipairs(p.api.results(key)) do
                                if
                                    live.auctionID == id
                                    and live.itemLink == link
                                    and live.containsOwnerItem == false
                                    and live.containsAccountItem == false
                                    and matches(live)
                                then
                                    return true
                                end
                            end
                            return false
                        end,
                    }
                    break
                end
            end
        end
        if quote then
            for _, other in ipairs(rows) do
                if
                    other.auctionID ~= quote.id
                    and not other.containsOwnerItem
                    and not other.containsAccountItem
                    and other.quantity == 1
                    and other.buyoutAmount
                    and other.buyoutAmount > 0
                    and other.itemLink
                    and addon.tradeKey(other.itemLink) == addon.tradeKey(quote.link)
                then
                    quote.competitor = math.min(quote.competitor or other.buyoutAmount, other.buyoutAmount)
                end
            end
        end
        if p.onQuote and not quote then
            result = "No verified buyout. Retry."
        end
        self.quote = quote
        pending, self.busy = nil, nil
        scan.checked = p.item
        scan.message = result
        changed(false)
        if quote and p.onQuote then
            p.onQuote(quote)
        end
    end
    function scan:purchased(q)
        local data = self.data
        self.quote, self.checked = nil, nil
        if not data then
            return
        end
        local key = addon.tradeKey(q.link)
        if data.prices[key] == q.quote.item.cost then
            data.prices[key] = q.quote.competitor
        end
        for _, list in ipairs({ data.suffix, data.dip, data.destroy, data.vendor }) do
            for i, row in ipairs(list) do
                if row.cost == q.quote.item.cost and addon.tradeKey(row.link) == key then
                    row.purchased = true
                    table.remove(list, i)
                    break
                end
            end
        end
    end
    return scan
end
