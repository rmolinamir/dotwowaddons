local _, addon = ...

-- Asking prices, realized sales and broad market estimates have separate ports.
function addon.newPricing(ports)
    local prices = {}
    function prices.reference(id, cache)
        cache = cache or {}
        cache[id] = cache[id] or ports.reference(id) or {}
        return cache[id]
    end
    local model
    function prices.record(sale, link)
        model = nil
        local group = ports.group and link and ports.group(link)
        if group then
            local ref = prices.reference(link:match("item:(%d+)"))
            if ref.price then
                sale.base, sale.group = ref.price, group
            end
        end
    end
    function prices.invalidate()
        model = nil
    end
    function prices.estimate(db, key, id, link, cost, cache)
        local externalLows = ports.lows(db, key, link)
        local sold, asks, external = (ports.samples or addon.samples)(db, key, externalLows)
        local result = addon.evaluate(sold, asks, cost, db.house)
        if result.value and result.margin and ports.outcomes then
            local sample = ports.outcomes(key, db.day)
            if sample then
                result.exit = addon.exitEstimate(result.value, ports.vendor(link), sample)
                if result.exit then
                    result.margin = result.exit.breakEven - cost
                end
            end
        end
        result.reference = prices.reference(id, cache)
        if result.reference.price and ports.group then
            local group = ports.group(link)
            if group then
                if not model or model.db ~= db or model.day ~= db.day then
                    model = { db = db, day = db.day, premiums = addon.premiums(db) }
                end
                result.premium = model and model.premiums[group]
            end
        end
        result.external = external
        result.link, result.key, result.cost = link, key, cost
        return result
    end
    function prices.material(db, row, levels, cache)
        local id = row.commodity
        local market = prices.reference(tostring(id), cache).price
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
            regional = ports.regionalVolume and ports.regionalVolume(tostring(id)),
        }
    end
    function prices.watch(db, row, cache, targets)
        local id = row.itemLink:match("item:(%d+)")
        local ref = prices.reference(id, cache)
        if not ref.destroyChecked then
            ref.destroy = ports.destroy and ports.destroy(id)
            ref.destroyChecked = true
        end
        local function add(mode, value)
            if not value or db.house == "Neutral" then
                return
            end
            local margin = math.floor(value * 95 / 100) - row.buyoutAmount
            if margin <= 0 then
                return
            end
            local list = targets[mode]
            list[#list + 1] = addon.present({
                link = row.itemLink,
                commodity = row.commodity,
                available = row.available,
                key = addon.tradeKey(row.itemLink),
                cost = row.buyoutAmount,
                value = value,
                margin = margin,
                discount = 1 - row.buyoutAmount / value,
                reference = ref,
            })
        end
        add("dip", ref.price)
        if not row.commodity then
            add("destroy", ref.destroy)
        end
    end
    function prices.plan(item, db, lowest, undercut)
        local key, id = addon.variant(item.link)
        local market = key and prices.estimate(db, key, id, item.link) or nil
        local reference = market and market.reference or prices.reference(item.link:match("item:(%d+)"))
        local ask = lowest and lowest[addon.tradeKey(item.link)]
        local target = market and market.value or reference.price
        item.reason = market and market.value and "Median sale"
            or reference.price and "TSM base"
            or "Set price"
        if ask and (not target or ask <= target) then
            target = math.max(1, ask - undercut)
            item.reason = undercut == 0 and "Match scan" or "Undercut scan"
        end
        if target and item.cost and db.house ~= "Neutral" and math.floor(target * 95 / 100) <= item.cost then
            target = math.ceil((item.cost + 1) * 100 / 95)
            item.reason = "Min. profitable"
        end
        item.value = target
        item.margin, item.roi = nil, nil
        if target and item.cost and db.house ~= "Neutral" then
            item.margin = math.floor(target * 95 / 100) - item.cost
            item.roi = item.margin * 100 / item.cost
        end
    end
    return prices
end
