local _, addon = ...

-- Read the median as if one entry were removed, without copying the whole
-- sorted sample for every candidate. Equal observations are interchangeable.
local function medianWithout(sorted, excluded)
    local count = #sorted - (excluded and 1 or 0)
    if count < 1 then
        return
    end
    local function at(i)
        if excluded and sorted[i] >= excluded then
            return sorted[i + 1]
        end
        return sorted[i]
    end
    return math.floor((at(math.floor((count + 1) / 2)) + at(math.floor((count + 2) / 2))) / 2)
end

local function byCost(a, b)
    if a.cost == b.cost then
        return a.key < b.key
    end
    return a.cost < b.cost
end

-- One low per variant for sibling comparisons. The cheapest roll with a
-- given suffix contributes one ratio per base item to its gear group.
local function measureBase(rolls, groups)
    table.sort(rolls, byCost)
    local costs, measured = {}, {}
    for i, roll in ipairs(rolls) do
        costs[i] = roll.cost
    end
    for _, roll in ipairs(rolls) do
        roll.peerPrice = medianWithout(costs, roll.cost)
        local group = roll.group
        if group and roll.peerPrice and not measured[group] then
            local sample = groups[group] or { ratios = {} }
            groups[group] = sample
            sample.ratios[roll.id] = math.floor(roll.cost * 10000 / roll.peerPrice)
            sample.sorted = nil
            measured[group] = true
        end
    end
end

local function peerPremium(sample, id)
    if not sample then
        return nil, 0
    end
    if not sample.sorted then
        local sorted = {}
        for _, ratio in pairs(sample.ratios) do
            sorted[#sorted + 1] = ratio
        end
        table.sort(sorted)
        sample.sorted = sorted
    end
    local own = sample.ratios[id]
    local count = #sample.sorted - (own and 1 or 0)
    if count < 3 then
        return nil, count
    end
    return medianWithout(sample.sorted, own), count
end

local function target(offer, ratio)
    if offer.value then
        return offer.value
    end
    local base = offer.reference and offer.reference.price
    local premium = offer.premium
    if base and premium and premium.samples >= 3 then
        local price = math.floor(base * premium.ratio / 10000)
        if not offer.floor or price < offer.floor then
            return price, "Group sales", premium.samples
        end
    end
    if offer.floor then
        return offer.floor, "Prior low", offer.days
    end
    -- One expensive sibling can skew a two-price midpoint.
    if offer.peers >= 3 and ratio then
        return math.floor(offer.peerPrice * ratio / 10000), "Peer asks", offer.support
    end
end

local function scenario(offer, ratio)
    local price, kind, samples = target(offer, ratio)
    if offer.nextAsk and (not price or offer.nextAsk < price) then
        price, kind, samples = offer.nextAsk, "Next ask", 1
    end
    if not price or not kind then
        return
    end
    local proceeds = math.floor(price * 95 / 100)
    local breakEven
    if offer.exit and offer.value then
        -- A cheaper copy reduces the successful sale path only. Keep the
        -- observed fallback on expiry and round the new break-even down.
        local exit = offer.exit
        local drop = math.floor(offer.value * 95 / 100) - proceeds
        local revised = exit.breakEven - math.ceil(drop * exit.sold / exit.total)
        proceeds = math.min(proceeds, revised)
        breakEven = proceeds
    end
    return {
        price = price,
        margin = proceeds - offer.cost,
        kind = kind,
        samples = samples,
        breakEven = breakEven,
    }
end

function addon.newComparisons(prices)
    local comparisons = {}
    local variants, bases, groups, dirty = {}, {}, {}, {}
    local observed = {}

    -- A search for one roll can reveal a cheaper alternative. Only an
    -- exact check can replace that alternative's low or prove it gone.
    function comparisons:observeSiblings(key, siblings)
        observed[key] = nil
        for sibling, price in pairs(siblings) do
            observed[sibling] = math.min(observed[sibling] or price, price)
        end
    end

    function comparisons:alternativeAsk(key)
        local roll = variants[key]
        local price = roll and roll.cost
        if prices then
            price = prices[key]
        end
        local other = observed[key]
        return other and math.min(price or other, other) or price
    end

    function comparisons:add(key, id, link, cost, group)
        local roll = variants[key]
        if not roll then
            roll = { key = key, id = id, link = link, cost = cost, group = group }
            variants[key] = roll
            -- Plain gear can have competing copies but is never a sibling roll.
            if not id then
                return
            end
            local rolls = bases[id] or {}
            bases[id] = rolls
            rolls[#rolls + 1] = roll
            dirty[id] = rolls
            return
        end
        if group and not roll.group then
            roll.group = group
            dirty[id] = bases[id]
        end
        if cost < roll.cost then
            roll.nextAsk = roll.cost
            roll.live = nil
            roll.cost, roll.link = cost, link
            if id then
                dirty[id] = bases[id]
            end
        elseif not roll.live and (not roll.nextAsk or cost < roll.nextAsk) then
            roll.nextAsk = cost
        end
    end

    function comparisons:nextAsk(key)
        local roll = variants[key]
        return roll and roll.nextAsk
    end

    -- A complete lookup is newer than every row in this replication
    -- response. A partial lookup can only lower the price ceiling.
    function comparisons:confirm(key, cost, nextAsk, complete)
        local roll = variants[key]
        if not roll or roll.cost ~= cost then
            return
        end
        if complete then
            roll.nextAsk, roll.live = nextAsk, true
        elseif nextAsk and (not roll.nextAsk or nextAsk < roll.nextAsk) then
            roll.nextAsk = nextAsk
        end
    end

    -- Retire a proven miss without promoting a replacement from an old scan.
    -- Removing a sibling also changes every ratio that used it as a baseline.
    function comparisons:withdraw(key, cost)
        local roll = variants[key]
        if not roll then
            return
        end
        if roll.cost ~= cost then
            if roll.nextAsk == cost then
                roll.nextAsk = nil
                return function(candidate)
                    return candidate == key
                end
            end
            return
        end
        if not roll.id then
            variants[key] = nil
            return
        end
        local affectedGroups = {}
        local rolls = bases[roll.id]
        for i = #rolls, 1, -1 do
            local sibling = rolls[i]
            if sibling.group then
                affectedGroups[sibling.group] = true
            end
            local sample = groups[sibling.group]
            if sample then
                sample.ratios[roll.id] = nil
                sample.sorted = nil
            end
            if sibling == roll then
                table.remove(rolls, i)
            end
        end
        variants[key] = nil
        dirty[roll.id] = rolls
        -- Only the siblings and rolls whose premium used this base need
        -- a fresh comparison. The source listing itself stays withdrawn.
        return function(candidate)
            local other = variants[candidate]
            return other and (other.id == roll.id or affectedGroups[other.group])
        end
    end

    function comparisons:prepare()
        if not next(dirty) then
            return
        end
        for _, rolls in pairs(dirty) do
            measureBase(rolls, groups)
        end
        dirty = {}
    end

    function comparisons:siblings(id)
        self:prepare()
        return bases[id] or {}
    end

    function comparisons:apply(offer, house, competitor)
        local roll = variants[offer.key]
        if roll and not roll.group and offer.group then
            roll.group = offer.group
            dirty[roll.id] = bases[roll.id]
        end
        self:prepare()
        local nextAsk = roll and roll.nextAsk
        if competitor and (not nextAsk or competitor < nextAsk) then
            nextAsk = competitor
        end
        offer.nextAsk = nextAsk
        -- A roll that another player might prefer is context only.
        local magic = offer.gear and offer.gear.magic
        offer.magicAsk = magic and self:alternativeAsk(magic.key)
        offer.peers = roll and #bases[roll.id] - 1 or 0
        offer.peerPrice = roll and roll.peerPrice
        local ratio, count = peerPremium(roll and groups[roll.group], roll and roll.id)
        offer.multiple = ratio and ratio / 10000
        offer.support = count
        offer.scenario = nil
        if offer.cost and (house == "Horde" or house == "Alliance") then
            offer.scenario = scenario(offer, ratio)
        end
        return offer
    end
    return comparisons
end
