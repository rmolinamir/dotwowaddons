local _, addon = ...

-- Asking prices, realized sales and broad market estimates have separate ports.
function addon.newPricing(ports)
    local prices = {}
    -- Keep only evidence from this scan or search. An empty lookup must
    -- never erase a successful one from an earlier batch.
    local function noteReference(cache, value)
        local coverage = cache and cache.coverage
        if coverage then
            coverage.tsm = coverage.tsm or value ~= nil
        end
    end

    function prices.reference(id, cache)
        cache = cache or {}
        if not cache[id] then
            local ref = (ports.reference and ports.reference(id)) or {}
            cache[id] = ref
            noteReference(cache, ref.price or ref.rate)
        end
        return cache[id]
    end
    local model
    local function groupHistory(db)
        if model and model.db == db and model.day == db.day then
            return model
        end
        local premiums, counts = addon.premiums(db)
        model = { db = db, day = db.day, premiums = premiums, counts = counts }
        return model
    end

    function prices.record(sale, link)
        model = nil
        local group = ports.group and link and ports.group(link)
        if group then
            sale.group = group
            local ref = prices.reference(link:match("item:(%d+)"))
            if ref.price and ref.price > 0 then
                sale.base = ref.price
            end
        end
    end
    function prices.invalidate()
        model = nil
    end

    function prices.refreshGroup(db, result)
        if not result.group then
            return false
        end
        local history = groupHistory(db)
        local prior = result.premium
        local base = result.reference and result.reference.price
        result.groupSales = history.counts[result.group] or 0
        result.premium = base and base > 0 and history.premiums[result.group] or nil
        return (prior and prior.ratio) ~= (result.premium and result.premium.ratio)
    end
    function prices.estimate(db, key, id, link, cost, cache)
        local externalLows = ports.lows(db, key, link)
        local sold, asks, external = (ports.samples or addon.samples)(db, key, externalLows)
        local result = addon.evaluate(sold, asks, cost, db.house)
        result.resale = "suffix"
        -- Expiries count even when there are too few sales for a median.
        local sample = ports.outcomes and ports.outcomes(key, db.day, cache)
        result.lastDeposit = sample and sample.deposit
        if addon.enoughPosts(sample) then
            result.posts = sample
        end
        if result.posts and result.value and result.margin and ports.vendor then
            result.exit = addon.exitEstimate(result.value, ports.vendor(link), result.posts)
            if result.exit then
                result.margin = result.exit.breakEven - cost
            end
        end
        result.reference = prices.reference(id, cache)
        result.group = ports.group and link and ports.group(link)
        prices.refreshGroup(db, result)
        result.external = external
        result.link, result.key, result.cost = link, key, cost
        return result
    end
    function prices.material(db, row, levels, cache)
        local id = row.commodity
        local reference = prices.reference(tostring(id), cache)
        local market = reference.price
        local regional = ports.regionalVolume and ports.regionalVolume(tostring(id))
        noteReference(cache, regional)
        local net = market and db.house ~= "Neutral" and math.floor(market * 95 / 100) or nil
        return {
            net = net,
            key = addon.tradeKey(row.itemLink),
            link = row.itemLink,
            commodity = id,
            cost = levels[1].price,
            available = levels[1].units,
            quantity = 1,
            levels = levels,
            soldUnits = ports.unitsSold and ports.unitsSold(id, db.day),
            reference = reference,
            regional = regional,
        }
    end
    function prices.watch(db, row, cache, targets, nextAsk)
        local id = row.itemLink:match("item:(%d+)")
        local ref = prices.reference(id, cache)
        if not ref.destroyChecked then
            ref.destroy = ports.destroy and ports.destroy(id)
            noteReference(cache, ref.destroy)
            ref.destroyChecked = true
        end
        local function add(mode)
            local list = targets[mode]
            list[#list + 1] = addon.watchOffer(mode, db.house, ref, row, nextAsk)
        end
        add("dip")
        if not row.commodity then
            add("destroy")
        end
    end
    local function competition(item, snapshot)
        if not snapshot or not snapshot.prices then
            return
        end
        local material = item.commodity and tostring(item.commodity)
        local ask = snapshot.prices[material or addon.tradeKey(item.link)]
        return ask, addon.commodityStatus(snapshot, material)
    end

    function prices.postChanged(item, snapshot)
        local ask, status = competition(item, snapshot)
        return ask ~= item.competingAsk or status ~= item.stockStatus
    end

    function prices.plan(item, db, snapshot, undercut)
        local key, id = addon.variant(item.link)
        local market = key and prices.estimate(db, key, id, item.link) or nil
        local reference = market and market.reference or prices.reference(item.link:match("item:(%d+)"))
        item.reference = reference
        local ask, status = competition(item, snapshot)
        item.competingAsk, item.stockStatus = ask, status
        local plan = item.plan
        local fresh = plan and item.planAge and item.planAge >= 0 and item.planAge < 86400
        local target = market and market.value or fresh and plan.price or reference.price
        item.reason = market and market.value and "Median sale"
            or fresh and "Buy plan"
            or reference.price and "TSM base"
            or "Set price"
        if ask and (not target or ask <= target) then
            target = math.max(1, ask - undercut)
            if status == "unverified" then
                item.reason = "Unverified stock"
            elseif status == "checked" then
                item.reason = target == ask and "Checked stock" or "Undercut checked stock"
            else
                item.reason = target == ask and "Match scan" or "Undercut scan"
            end
        end
        -- The profitable floor is a decision aid. Raising the estimate to
        -- that floor would hide a loss when the competition is cheaper.
        item.value = target
        item.margin, item.minimum, item.roi = addon.postReturn(item, target, db.house)
    end
    return prices
end
