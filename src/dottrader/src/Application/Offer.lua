local _, addon = ...

function addon.sameOffer(a, b)
    return a == b
        or (a and b and a.key == b.key and a.resale == b.resale and a.link == b.link and a.cost == b.cost)
end

-- A new competitor or missing sibling changes the comparison. Reuse the
-- original sale estimate without querying all price providers a second time.
function addon.reprice(item, comparisons, house)
    local target = item.target
    local magicAsk = item.magicAsk
    local basis = item.scenario and item.scenario.kind
    comparisons:apply(item, house)
    local scenario = item.scenario
    item.margin = scenario and scenario.margin or item.saleMargin
    item.target = scenario and scenario.price or item.value
    item.roi = item.margin and item.margin * 100 / item.cost
    -- A peer estimate can equal a competing ask while carrying more weight
    -- in the ranking. Publish the change even when the copper amount ties.
    return item.target ~= target or basis ~= (scenario and scenario.kind) or item.magicAsk ~= magicAsk
end

---@param offer DottraderOpportunity
function addon.present(offer)
    local scenario = offer.scenario
    local margin = scenario and scenario.margin or offer.margin
    local roi
    if margin and offer.cost and offer.cost > 0 then
        roi = margin * 100 / offer.cost
    end
    return {
        key = offer.key,
        resale = offer.resale,
        gear = offer.gear,
        fit = offer.fit,
        hasWeights = offer.hasWeights,
        magicAsk = offer.magicAsk,
        unverified = offer.unverified,
        exit = offer.exit,
        posts = offer.posts,
        lastDeposit = offer.lastDeposit,
        premium = offer.premium,
        group = offer.group,
        groupSales = offer.groupSales,
        saleMargin = offer.margin,
        commodity = offer.commodity,
        available = offer.available,
        discount = offer.discount,
        link = offer.link,
        cost = offer.cost,
        quantity = offer.quantity or 1,
        value = offer.value,
        margin = margin,
        target = scenario and scenario.price or offer.target or offer.value,
        scenario = scenario,
        nextAsk = offer.nextAsk,
        peers = offer.peers,
        peerPrice = offer.peerPrice,
        multiple = offer.multiple,
        support = offer.support,
        roi = roi,
        sales = offer.sales,
        days = offer.days,
        floor = offer.floor,
        external = offer.external,
        reference = offer.reference,
    }
end
