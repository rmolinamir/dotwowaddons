local _, addon = ...

-- All-in result for the whole lot. The current deposit is refundable on
-- sale. Prior lost deposits and confirmed cancellation fees are spent.
function addon.postReturn(item, price, house)
    if house ~= "Horde" and house ~= "Alliance" or item.unknownFee then
        return
    end
    local units = item.quantity or 1
    local paid = item.paid or (item.cost and item.cost * units)
    if not paid or units < 1 then
        return
    end
    local spent = paid + (item.charges or 0)
    local minimum = math.ceil((spent + 1) * 100 / (95 * units))
    local gain = price and math.floor(price * units * 95 / 100) - spent
    local roi = gain and spent > 0 and gain * 100 / spent or nil
    return gain, minimum, roi
end

-- A checked offer can change as the scan continues. Save only the values
-- reviewed by the player. Never keep a reference to a live scan result.
function addon.resalePlan(quote, now)
    local item = quote.item
    local price = quote.target
    if not price or price <= 0 or (item.resale ~= "suffix" and item.resale ~= "dip") then
        return
    end
    local basis = item.scenario and item.scenario.kind or "Median sale"
    if item.resale == "dip" then
        basis = item.value and price < item.value and "Next ask" or "TSM base"
    end
    -- A partial search can verify the purchase without confirming the
    -- second copy that would support the player's resale price.
    if basis == "Next ask" and (not quote.complete or quote.competitor ~= price) then
        return
    end
    return {
        price = price,
        basis = basis,
        at = now,
        competitor = quote.competitor,
        deposit = item.lastDeposit,
    }
end

function addon.depositShortfall(plan, remaining)
    return math.max(0, plan.deposit - remaining)
end
