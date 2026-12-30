local _, addon = ...

local function summary(snapshot)
    return ("Scanned %d listings. %d incomplete."):format(snapshot.count, snapshot.missing)
end

-- Full replication and individual price checks share the server throttle.
-- Pause local work while a live query owns the selection.
function addon.newScanner(provider, changed, commodityProvider)
    local scan = { markets = {} }
    local scanInterval, waitLimit, checkLimit = 900, 120, 15
    local job, pending, nextRequest, nextCheck
    local function notify(message, refresh)
        scan.message = message
        scan.busy = job ~= nil or pending ~= nil
        scan.checking = pending ~= nil
        changed(refresh)
        return message
    end

    function scan:hasMarket()
        return self.preview ~= nil or self.data ~= nil
    end

    function scan:hasResults()
        return self:hasMarket() or self.stock ~= nil
    end

    local function unfinishedCheck(request)
        if not request or request.commodity or not request.item.resale then
            return
        end
        local item = request.item
        item.unverified = true
        if scan.show then
            local empty = addon.gearStock({}, item.link, false)
            if scan.data and scan.data.comparisons then
                addon.observeGearStock(scan.data, item.key, empty)
            end
            if job then
                addon.observeGearStock(job, item.key, empty)
            end
        end
        return "repriced"
    end

    function scan:stop()
        local refresh = unfinishedCheck(pending)
        if self.preview then
            refresh = "stopped"
        end
        if job and not self.stock then
            self.show = job.previousView
        end
        job, pending, self.preview, self.checked, self.quote = nil, nil, nil, nil, nil
        self.feedback = nil
        return notify("Stopped.", refresh)
    end

    function scan:close()
        self.lastCommodity, self.stock = nil, nil
        job, pending, self.preview = nil, nil, nil
        self.checked, self.quote, self.checking, self.feedback = nil, nil, nil, nil
        self.busy, self.data, self.message, self.show = nil, nil, nil, nil
    end

    function scan:start()
        if self.busy then
            return self.message
        end
        self.checked, self.quote, self.feedback = nil, nil, nil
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
        job = addon.newScanFeed(api, now, addon.house)
        job.previousView = self.show
        notify("Waiting for auction data...")
        if not pcall(api.request) then
            self:stop()
            return notify("Scan request failed.")
        end
        nextRequest = now + scanInterval
        return self.message
    end

    -- A server event can run before the next OnUpdate at the deadline.
    local function expireScan(request)
        if request.house == addon.house and GetServerTime() - request.start < waitLimit then
            return false
        end
        scan:stop()
        notify("No response. Scan may be on cooldown.")
        return true
    end

    function scan:received()
        if not job or job.count or expireScan(job) then
            return
        end
        job.count = job.api.count()
        self.preview, self.show = job, true
        notify("Reading " .. job.count .. " listings...")
    end

    function scan:status()
        return self.message or (self.data and summary(self.data)) or "No scan."
    end

    local function finish(snapshot)
        local data = snapshot:complete()
        addon.recordDips(addon.market(), data.dip, GetServerTime())
        scan.data, scan.stock = data, nil
        scan.latest = { asks = snapshot.asks, at = snapshot.start, house = snapshot.house }
        scan.markets[snapshot.house] = scan.latest
        job, scan.preview = nil, nil
        notify(summary(data), "complete")
    end

    function scan:revalue()
        local data = self.data
        if not data then
            return
        end
        local db = addon.market()
        -- An old low can expire and today's scan becomes a prior day at
        -- midnight. A row needs at least two earlier days to gain a median.
        local newDay = data.valuationDay and data.valuationDay ~= db.day
        data.valuationDay = db.day
        if not newDay and not next(addon.changedSales) then
            return
        end
        local list = data.suffix
        local updated, cache = false, { coverage = data.coverage }
        for i, item in ipairs(list) do
            local ageHistory = newDay
                and (item.posts or item.lastDeposit or (item.sales or 0) > 0 or (item.days or 0) >= 2)
            if ageHistory or addon.changedSales[item.key] then
                local _, id = addon.variant(item.link)
                -- Keep the snapshot's base reference when only the date changed.
                if ageHistory and id and not addon.changedSales[item.key] then
                    cache[id] = cache[id] or item.reference
                end
                local offer = addon.opportunities.inspect(db, item.key, id, item.link, item.cost, cache)
                if data.comparisons then
                    data.comparisons:apply(offer, db.house)
                end
                list[i] = addon.present(offer)
                updated = true
            elseif addon.opportunities.prices.refreshGroup(db, item) and data.comparisons then
                addon.reprice(item, data.comparisons, db.house)
                updated = true
            end
        end
        if updated then
            table.sort(list, data.suffixOrder or addon.rank)
        end
        addon.changedSales = {}
    end

    function scan:suffixRows(order)
        self:revalue()
        local data = self.data
        local rows = data.suffix or {}
        if order == (data.suffixOrder or addon.rank) then
            return rows
        end
        -- A chat query can request a different order while the panel is open.
        local sorted = {}
        for i, item in ipairs(rows) do
            sorted[i] = item
        end
        table.sort(sorted, order)
        data.suffixOrder, data.suffix = order, sorted
        return sorted
    end

    -- Publish the first batch immediately. Limit subsequent UI work on large scans.
    local function publish(snapshot, text)
        local now = GetTime and GetTime() or GetServerTime()
        if not snapshot.nextPaint or now >= snapshot.nextPaint then
            snapshot.nextPaint = now + 0.15
            notify(text, "batch")
        end
    end

    local function readBatch(snapshot)
        local limit = math.min(snapshot.index + 250, snapshot.count)
        for index = snapshot.index, limit - 1 do
            snapshot:collect(index, false)
        end
        snapshot.index = limit
        if limit == snapshot.count then
            snapshot.retryAt = GetServerTime() + 2
        end
        snapshot:priceBatch(false)
        publish(snapshot, ("Read %d / %d"):format(limit, snapshot.count))
    end

    local function retryBatch(snapshot)
        if GetServerTime() < snapshot.retryAt then
            if snapshot.cursor < #snapshot.keys then
                snapshot:priceBatch(false)
                publish(snapshot, ("Valued %d / %d"):format(snapshot.cursor, #snapshot.keys))
            end
            return
        end
        for _ = 1, math.min(100, #snapshot.retry) do
            snapshot:collect(table.remove(snapshot.retry), true)
        end
        snapshot:priceBatch(false)
        publish(snapshot, "Checking item data: " .. #snapshot.retry .. " left")
    end

    -- Keep a result on screen long enough to read while later batches arrive.
    local function checked(message, refresh)
        scan.feedback = { text = message, expires = GetServerTime() + 5 }
        return notify(message, refresh)
    end

    local function replaceStock(item, offers)
        -- Stop can restore the previous snapshot. Invalidate it too.
        if job then
            addon.replaceCommodity(job, item, offers)
        end
        -- A check can finish before the first scan, or after the player stops it.
        -- Retain only targeted results until a complete market replaces them.
        if not scan.data and not scan.stock then
            scan.stock = { materials = {}, vendor = {}, dip = {}, prices = {} }
        end
        addon.replaceCommodity(scan.data or scan.stock, item, offers)
        -- The last completed snapshot can belong to an earlier visit to this house.
        if scan.data and scan.latest and scan.latest.house == addon.house then
            scan.latest.asks[tostring(item.commodity)] = offers.materials and offers.materials.cost
        end
    end

    local function expireCheck(request)
        if request.house == addon.house and GetServerTime() - request.start < checkLimit then
            return false
        end
        pending = nil
        checked("Check timed out. Retry.", unfinishedCheck(request))
        return true
    end

    local function advanceStock(request, step)
        local ok, levels, message, waiting = pcall(step, request)
        if pending ~= request then
            return
        end
        if ok and waiting then
            if message then
                notify(message)
            end
            return
        end
        pending = nil
        if not ok or not levels then
            return checked(ok and message or "Stock unavailable. Retry.")
        end
        local item, low = request.item, levels[1]
        if not scan:hasResults() then
            -- The player can return from the merchant during a full-scan cooldown.
            scan.show = true
        end
        if not low then
            replaceStock(item, {})
            return checked(item.link .. " No stock available.", "stock")
        end
        local hasVendor, vendor = pcall(request.api.vendor)
        local row = {
            itemLink = item.link,
            commodity = item.commodity,
            quantity = 1,
            buyoutAmount = low.price,
            vendor = hasVendor and vendor or nil,
        }
        replaceStock(item, addon.commodityOffers(addon.market(), row, levels, {}))
        local prefix = item.cost and item.cost ~= low.price and "Price changed. " or ""
        return checked(item.link .. " " .. prefix .. low.units .. " at " .. low.price .. "c.", "stock")
    end

    function scan:commodityResults(id)
        if pending and pending.commodity and pending.id == id and not expireCheck(pending) then
            advanceStock(pending, pending.received)
        end
    end

    local function markUnverified(snapshot, key)
        if snapshot then
            snapshot.unverifiedCommodities = snapshot.unverifiedCommodities or {}
            snapshot.unverifiedCommodities[key] = true
        end
    end

    -- Stop can restore the previous snapshot. Both copies need fresh evidence.
    local function invalidateStock(id)
        local key = tostring(id)
        markUnverified(job, key)
        markUnverified(scan.data or scan.stock, key)
    end

    local function checkStock(item)
        local trade = addon.trading
        if trade and (trade.pending or trade.review) then
            return notify("Finish the current review.")
        end
        local now = GetServerTime()
        local ok, api = pcall(commodityProvider, item.commodity)
        if not ok or not api then
            return checked("Stock check unavailable.")
        end
        local available, ready = pcall(api.ready)
        if not available then
            return checked("Stock check unavailable.")
        end
        if (nextCheck and now < nextCheck) or not ready then
            return checked("Auction house busy. Retry shortly.")
        end
        local request = addon.newCommodityCheck(api, item, now)
        request.commodity, request.house = true, addon.house
        pending, nextCheck = request, now + 1
        invalidateStock(request.id)
        notify("Checking stock...")
        if not pcall(api.request) and request == pending then
            pending = nil
            return checked("Stock check unavailable.")
        end
        return scan.message
    end

    function scan:tick()
        if pending then
            if expireCheck(pending) then
                return
            end
            if pending.commodity then
                if pending.more or pending.levels then
                    advanceStock(pending, pending.tick)
                end
            elseif pending.api.tick then
                pending.api.tick()
            end
            return
        end
        if not job then
            return
        end
        if not job.count then
            expireScan(job)
        elseif job.index < job.count then
            readBatch(job)
        elseif #job.retry > 0 then
            retryBatch(job)
        elseif job:priceBatch(true) then
            finish(job)
        else
            publish(job, ("Valued %d / %d"):format(job.priced, #job.keys))
        end
    end

    -- A paint can be up to 150 ms behind the in-memory ranking. Never let
    -- the previous row replace a newer low while the user clicks Check or Buy.
    local function superseded(item, mode)
        local feed = scan.preview
        local queue = mode or item.resale
        if not feed or not scan.show or not queue then
            return false
        end
        local ranking = feed.rankings[queue]
        return not ranking or ranking.items[item.key] ~= item
    end

    function scan:refreshChangedStock(item, mode)
        if not superseded(item, mode) then
            return false
        end
        self.checked, self.quote = nil, nil
        checked("Stock changed. Review and click Buy again.", "repriced")
        return true
    end

    local function rivalLimits(item)
        local data = scan.show and (job or scan.data)
        return addon.rivalLimits(item, data and data.comparisons or item.searchComparisons)
    end

    -- The auction query may return a roll that was absent from the scan.
    -- Reuse weights for this check only. Never add a buyable row here.
    local function identifyRival(item)
        local id, target = item.key:match("^(%d+):"), item.target
        local cache = {}
        return function(key, link)
            if id and key and key:match("^(%d+):") == id then
                local profile = addon.opportunities.identify({ key = key, link = link }, cache)
                return addon.competingBuild(item, profile) and target, profile
            end
        end
    end

    local function identifyStock(search, stock)
        if not search.newRival then
            return
        end
        stock.profiles = {}
        for key, link in pairs(stock.links) do
            local limit, profile = search.newRival(key, link)
            stock.profiles[key] = profile
            if limit and search.rivals and not search.rivals[key] then
                search.rivals[key] = limit
            end
        end
    end

    local function cheaperRival(limits, prices, newLimit)
        if not limits or not prices then
            return false
        end
        for key, price in pairs(prices) do
            local limit = limits[key] or newLimit
            if limit and price < limit then
                return true
            end
        end
        return false
    end

    function scan:check(item, onQuote, previousQuote)
        if pending or (job and not job.count) then
            return self.message
        end
        self.checked, self.quote, self.feedback = nil, nil, nil
        if not item or not addon.house or item.purchased then
            return notify("Select a scan result first.")
        end
        if item.commodity then
            return checkStock(item)
        end
        if not previousQuote and superseded(item) then
            return checked("Offer changed. Check again.", "repriced")
        end
        local api = provider()
        local id = tonumber(item.link:match("item:(%d+)"))
        if not api or not id then
            return notify("Check unavailable.")
        end
        local now = GetServerTime()
        if not previousQuote and ((nextCheck and now < nextCheck) or (api.ready and not api.ready())) then
            return notify("Retry shortly.")
        end
        pending = {
            api = api,
            item = item,
            rivals = rivalLimits(item),
            newRival = item.resale == "suffix" and identifyRival(item) or nil,
            id = id,
            start = now,
            house = addon.house,
            onQuote = onQuote,
            recheck = previousQuote ~= nil,
        }
        nextCheck = now + 1
        notify("Checking listing...")
        if not pcall(api.check, id, item.link, previousQuote and previousQuote.key, item.cost) then
            local refresh = unfinishedCheck(pending)
            pending = nil
            return notify("Check unavailable.", refresh)
        end
        return self.message
    end

    function scan:browsed()
        if pending and pending.api.browsed and not expireCheck(pending) then
            pending.api.browsed()
        end
    end

    function scan:canReview(item)
        local quote = self.quote
        return quote ~= nil
            and item ~= nil
            and quote.expires > GetServerTime()
            and addon.sameOffer(quote.item, item)
            and not superseded(item)
            and quote.target == item.target
            and quote.nextAsk == item.nextAsk
            and not cheaperRival(quote.rivals, rivalLimits(item), item.target)
            and not item.purchased
    end

    function scan:takeQuote(item)
        local valid = self:canReview(item)
        local quote = self.quote
        self.quote = nil
        if quote and valid then
            quote.item = item
            return quote
        end
    end

    local function withdrawStored(key, cost, replacement)
        local data = scan.data
        if not data then
            return
        end
        if data.prices[key] == cost then
            data.prices[key] = replacement
        end
        local affected = data.comparisons and data.comparisons:withdraw(key, cost)
        if scan.latest and scan.latest.asks[key] == cost then
            scan.latest.asks[key] = replacement
        end
        for _, list in ipairs({ data.suffix, data.dip, data.destroy, data.vendor, data.materials }) do
            for i = #list, 1, -1 do
                local row = list[i]
                if row.cost == cost and addon.tradeKey(row.link) == key then
                    row.purchased = true
                    table.remove(list, i)
                end
            end
        end
        if affected and affected(key) then
            addon.refreshCompetition(data, key, addon.house)
            return
        end
        if affected then
            for _, sibling in ipairs(data.suffix) do
                if affected(sibling.key) then
                    addon.reprice(sibling, data.comparisons, addon.house)
                end
            end
            table.sort(data.suffix, data.suffixOrder or addon.rank)
        end
    end

    local function withdraw(item, replacement, link)
        local key, cost = addon.tradeKey(link or item.link), item.cost
        item.purchased = true
        if job then
            job:withdraw(key, cost, replacement)
        end
        withdrawStored(key, cost, replacement)
    end

    -- Stop may restore a different low. Retire it only if the complete
    -- result proves it gone, otherwise compare it with the other copies.
    local function retainStock(key, stock)
        local data = scan.data
        local revised = false
        if data and data.comparisons then
            local old = data.comparisons:listedPrice(key)
            if job and stock.complete and old and not stock.prices[old] then
                withdrawStored(key, old, stock.low)
            end
            revised = addon.observeGearStock(data, key, stock)
            if scan.latest and (stock.complete or stock.low) then
                scan.latest.asks[key] = data.prices[key]
            end
        end
        if job then
            revised = addon.observeGearStock(job, key, stock)
        end
        return revised
    end

    local function updateCompetition(search, stock)
        local item = search.item
        if not item.resale then
            return false
        end
        if superseded(item) then
            return true
        end
        local alternative = cheaperRival(search.rivals, stock.siblings)
        item.unverified = not stock.complete or nil
        local data = scan.show and (job or scan.data)
        if not data or not data.comparisons then
            -- Individual searches rebuild their comparison from live rows.
            local competitor = stock.low
            if competitor == item.cost then
                competitor = stock.nextAsk
            end
            return alternative or item.target and competitor and competitor < item.target
        end
        local previousMagic = item.magicAsk
        local revised = retainStock(item.key, stock)
        return revised or alternative or item.magicAsk ~= previousMagic
    end

    function scan:searched(key)
        local search = pending
        if not search or search.commodity or not key or key.itemID ~= search.id or expireCheck(search) then
            return
        end
        if search.api.accepts then
            local ready, state = search.api.accepts(key)
            if not ready then
                if state == "partial" and search.item.resale then
                    local page = addon.gearStock(search.api.results(key), search.item.link, false)
                    identifyStock(search, page)
                    search.revised = updateCompetition(search, page) or search.revised
                    notify("Checking more listings...", "repriced")
                end
                return
            end
        end
        local quote, matched, gone, stock = addon.findBuyout(search, key, GetServerTime())
        identifyStock(search, stock)
        pending = nil
        if gone then
            withdraw(search.item, stock.low)
            if search.item.resale and self.show then
                retainStock(search.item.key, stock)
            end
            return checked("Listing gone. Removed.", "removed")
        end
        local result = matched and "Price confirmed. Verify before buying."
            or "Price not confirmed. Check auctions."
        if search.onQuote and not quote then
            result = "No verified buyout. Retry."
        end
        local wasUnverified = search.item.unverified
        local revised = updateCompetition(search, stock) or search.revised
        if search.recheck then
            quote = nil
            result = matched and "Still listed. Check again." or "Purchase unverified."
        end
        if
            revised
            or (
                not stock.complete
                and search.item.resale
                and search.item.nextAsk
                and search.item.nextAsk < search.item.cost
            )
        then
            result = matched and "New competition. Check the estimate."
                or "Price not confirmed. New competition."
            quote = nil
        end
        if quote then
            quote.target, quote.nextAsk = search.item.target, search.item.nextAsk
            quote.rivals = search.rivals
        end
        self.quote = quote
        if not revised then
            self.checked = search.item
        end
        local refresh = revised or wasUnverified ~= search.item.unverified or next(stock.siblings) ~= nil
        checked(result, refresh and "repriced")
        if quote and search.onQuote then
            search.onQuote(quote)
        end
    end

    function scan:purchased(purchase)
        self.quote, self.checked, self.message, self.feedback = nil, nil, nil, nil
        local item = purchase.quote.item
        if item.commodity then
            self.lastCommodity = { link = item.link, commodity = item.commodity, cost = item.cost }
            item.purchased = true
            -- Buying any quantity invalidates the old offer. Only a complete
            -- stock check can establish that no competing units remain.
            replaceStock(self.lastCommodity, {})
            invalidateStock(item.commodity)
            return
        end
        withdraw(item, purchase.quote.competitor, purchase.link)
    end
    return scan
end
