local _, addon = ...

-- Working set for one replication response. Keep it separate from the last
-- complete scan so stopping a scan cannot publish partial market history.
local Feed = {}
Feed.__index = Feed
local pricesPerFrame = 96

function addon.newScanFeed(api, now, house)
    local prices = {}
    return setmetatable({
        api = api,
        start = now,
        house = house,
        comparisons = addon.newComparisons(prices),
        lowest = {},
        levels = {},
        keys = {},
        base = {},
        prices = prices,
        cache = { coverage = {} },
        valued = {},
        rankings = {
            vendor = addon.newRanking(addon.rank),
            suffix = addon.newRanking(addon.rank),
            materials = addon.newRanking(addon.materialFirst),
            dip = addon.newRanking(addon.rank),
            destroy = addon.newRanking(addon.rank),
        },
        asks = {},
        counts = {},
        retry = {},
        partial = {},
        dirty = {},
        excluded = {},
        checkedCommodities = {},
        checkedGear = {},
        index = 0,
        missing = 0,
        priced = 0,
        cursor = 0,
        revisit = 0,
    }, Feed)
end

local function vendorOffer(row, key)
    local gain = addon.vendorProfit(row, row.vendor)
    if gain then
        return addon.present({
            key = key,
            link = row.itemLink,
            cost = row.buyoutAmount,
            commodity = row.commodity,
            available = row.available,
            quantity = 1,
            value = row.vendor,
            margin = gain,
            discount = 0,
        })
    end
end

function addon.commodityOffers(db, row, levels, cache)
    local prices = addon.opportunities.prices
    local key = tostring(row.commodity)
    row.available = levels[1].units
    local dip = addon.watchOffer("dip", db.house, prices.reference(key, cache), row)
    if dip then
        dip.levels = levels
    end
    return {
        materials = prices.material(db, row, levels, cache),
        vendor = vendorOffer(row, key),
        dip = dip,
    }
end

function Feed:vendorPrice(index, row)
    local listing = "listing:" .. index
    self.rankings.vendor:put(listing, vendorOffer(row, listing))
end

-- Each vendor row represents a separate listing. Keep only as many copies
-- as the latest complete item search found at each price.
local function confirmGearStock(data, key, stock)
    data.counts[key], data.prices[key] = stock.count, stock.low
    local remaining = {}
    for price, count in pairs(stock.prices) do
        remaining[price] = count
    end
    local function keep(item)
        if addon.tradeKey(item.link) ~= key then
            return true
        end
        if (remaining[item.cost] or 0) > 0 then
            remaining[item.cost] = remaining[item.cost] - 1
            return true
        end
        item.purchased = true
        return false
    end
    if data.rankings then
        data.checkedGear[key] = remaining
        data.asks[key] = stock.low
        local vendor = data.rankings.vendor
        for id, item in pairs(vendor.items) do
            if not keep(item) then
                vendor:put(id, nil)
            end
        end
    else
        for i = #data.vendor, 1, -1 do
            if not keep(data.vendor[i]) then
                table.remove(data.vendor, i)
            end
        end
    end
end

-- A partial page must not remove any vendor offers or suppress later
-- batches. Its observed competitors still affect the resale decision.
function addon.observeGearStock(data, key, stock)
    if stock.complete then
        confirmGearStock(data, key, stock)
    elseif stock.low and data.prices then
        data.prices[key] = math.min(data.prices[key] or stock.low, stock.low)
        if data.asks then
            data.asks[key] = math.min(data.asks[key] or stock.low, stock.low)
        end
    end
    local revised = data.comparisons:observeStock(key, stock)
    for sibling, price in pairs(stock.siblings) do
        local listed = data.comparisons:listedPrice(sibling)
        if listed and price < listed then
            addon.refreshCompetition(data, sibling, addon.house)
        end
    end
    if revised then
        addon.refreshCompetition(data, key, addon.house)
    end
    local suffix = data.rankings and data.rankings.suffix.items or data.suffix
    for _, item in pairs(suffix) do
        if item.key == key then
            item.unverified = not stock.complete or nil
        end
        local magic = item.gear and item.gear.magic
        if magic and (magic.key == key or stock.siblings[magic.key]) then
            item.magicAsk = data.comparisons:alternativeAsk(magic.key)
        end
    end
    return revised
end

function Feed:collect(index, retrying)
    local row, cold = self.api.read(index)
    if cold and not retrying then
        self.retry[#self.retry + 1] = index
        -- A gear link and buyout are enough for a suffix lead. A missing
        -- merchant price must not delay that comparison until the retry.
        self.partial[index] = row
    elseif cold then
        self.missing = self.missing + 1
    end
    if not row then
        return
    end
    local link, cost = row.itemLink, row.buyoutAmount
    local variant, id = addon.variant(link)
    local key = variant or link:match("item:(%d+)")
    if not key or self.checkedCommodities[key] or (self.excluded[key] and self.excluded[key][cost]) then
        return
    end
    local remaining = self.checkedGear[key]
    if remaining then
        -- Read late merchant values without reviving obsolete auction prices.
        if row.vendor and (remaining[cost] or 0) > 0 then
            self:vendorPrice(index, row)
            remaining[cost] = remaining[cost] - 1
        end
        return
    end
    if retrying and self.partial[index] then
        local prior = self.partial[index]
        if prior.itemLink == link and prior.buyoutAmount == cost then
            self:vendorPrice(index, row)
            self:clearPrice(key)
            self.dirty[key] = true
        end
        return
    end
    if not self.asks[key] or cost < self.asks[key] then
        self.asks[key] = cost
    end
    if row.resaleOnly then
        return
    end
    if variant then
        addon.opportunities.compare(self.comparisons, key, id, link, cost)
    elseif not row.commodity then
        self.comparisons:add(key, nil, link, cost)
    end
    self.counts[key] = (self.counts[key] or 0) + 1
    if row.commodity then
        local levels = self.levels[key] or {}
        self.levels[key] = levels
        addon.addLevel(levels, cost, row.available)
    else
        self:vendorPrice(index, row)
    end
    local prior = self.lowest[key]
    if self.base[key] == nil then
        self.base[key] = id or false
        self.keys[#self.keys + 1] = key
    end
    if not prior or prior.buyoutAmount > cost then
        self.lowest[key] = row
        -- A verified competing price can survive withdrawal of a cheaper
        -- listing. A later, higher row must not replace that cap.
        self.prices[key] = math.min(self.prices[key] or cost, cost)
    end
    -- A later competitor can invalidate an early spread, even at the same price.
    if self.valued[key] then
        self:clearPrice(key)
    end
    if prior or row.commodity or self.excluded[key] then
        self.dirty[key] = true
    end
end

function Feed:clearPrice(key)
    self.valued[key] = nil
    for _, ranking in pairs(self.rankings) do
        ranking:put(key, nil)
    end
end

function Feed:price(db, key)
    local row = self.lowest[key]
    if not row then
        return
    end
    local lists = self.rankings
    if self.valued[key] then
        local item = lists.suffix.items[key]
        if item and addon.reprice(item, self.comparisons, self.house) then
            lists.suffix:put(key, item)
        end
        return
    end
    self.valued[key] = true
    local prices = addon.opportunities.prices
    if row.commodity then
        local offers = addon.commodityOffers(db, row, self.levels[key], self.cache)
        lists.materials:put(key, offers.materials)
        lists.vendor:put(key, offers.vendor)
        lists.dip:put(key, offers.dip)
        return
    end
    local targets = { dip = {}, destroy = {} }
    prices.watch(db, row, self.cache, targets, self.comparisons:nextAsk(key))
    lists.dip:put(key, targets.dip[1])
    lists.destroy:put(key, targets.destroy[1])
    local id = self.base[key]
    if id then
        local offer = addon.opportunities.inspect(db, key, id, row.itemLink, row.buyoutAmount, self.cache)
        self.comparisons:apply(offer, self.house)
        lists.suffix:put(key, addon.present(offer))
    end
end

-- A sale or expiry can change a roll already visible in this scan.
-- Let the existing batch budget pay for that work. Keep the change marker
-- for the previous snapshot in case the player stops this scan.
function Feed:invalidateSales()
    for key in pairs(addon.changedSales) do
        if self.rankings.suffix.items[key] then
            self.dirty[key] = true
        end
    end
end

-- A later batch can supply the third comparison for an earlier roll. Cycle
-- through already priced keys without fetching external prices again.
function Feed:revisitComparisons()
    local suffix = self.rankings.suffix
    for _ = 1, math.min(self.cursor, pricesPerFrame) do
        self.revisit = self.revisit % self.cursor + 1
        local key = self.keys[self.revisit]
        local item = suffix.items[key]
        if item and addon.reprice(item, self.comparisons, self.house) then
            suffix:put(key, item)
        end
    end
end

-- Both reading and pricing have a frame budget. The final pass also accounts
-- for peers that appeared after a provisional offer was published.
function Feed:priceBatch(final)
    local db = addon.market()
    self.valuationDay = self.valuationDay or db.day
    if not final then
        self:revisitComparisons()
    end
    local remaining = pricesPerFrame
    while remaining > 0 and next(self.dirty) do
        local key = next(self.dirty)
        self.dirty[key], self.valued[key] = nil, nil
        self:price(db, key)
        remaining = remaining - 1
    end
    local cursor = final and "priced" or "cursor"
    local limit = math.min(self[cursor] + remaining, #self.keys)
    for i = self[cursor] + 1, limit do
        -- Start the final pass with as-yet unseen keys. Revisit earlier
        -- previews only after every key has had its first valuation.
        local index = final and (self.cursor + i - 1) % #self.keys + 1 or i
        self:price(db, self.keys[index])
    end
    self[cursor] = limit
    return limit == #self.keys
end

function Feed:rows(mode, order)
    return self.rankings[mode]:rows(order)
end

function Feed:complete()
    local db = addon.market()
    local suffixes = self:rows("suffix")
    for _, item in ipairs(suffixes) do
        addon.recordAsk(db, item.key, item.link, self.prices[item.key] or item.cost)
    end
    return {
        materials = self:rows("materials"),
        dip = self:rows("dip"),
        destroy = self:rows("destroy"),
        vendor = self:rows("vendor"),
        suffix = suffixes,
        suffixOrder = self.rankings.suffix.before,
        valuationDay = self.valuationDay or db.day,
        prices = self.prices,
        checkedCommodities = self.checkedCommodities,
        unverifiedCommodities = self.unverifiedCommodities,
        comparisons = self.comparisons,
        coverage = self.cache.coverage,
        counts = self.counts,
        count = self.count,
        missing = self.missing,
    }
end

function Feed:withdraw(key, cost, replacement)
    local affected = self.comparisons:withdraw(key, cost)
    self.excluded[key] = self.excluded[key] or {}
    self.excluded[key][cost] = true
    if self.asks[key] == cost then
        self.asks[key] = replacement
    end
    for listing, item in pairs(self.rankings.vendor.items) do
        if item.cost == cost and addon.tradeKey(item.link) == key then
            item.purchased = true
            self.rankings.vendor:put(listing, nil)
        end
    end
    if self.lowest[key] and self.lowest[key].buyoutAmount == cost then
        self:clearPrice(key)
        self.lowest[key], self.prices[key] = nil, replacement
        self.levels[key], self.counts[key] = nil, nil
    end
    if affected and affected(key) then
        addon.refreshCompetition(self, key, self.house)
        return
    end
    if affected then
        local suffix = self.rankings.suffix
        for id, item in pairs(suffix.items) do
            if affected(id) then
                addon.reprice(item, self.comparisons, self.house)
                suffix:put(id, item)
            end
        end
    end
end
