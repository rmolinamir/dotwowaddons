local _, addon = ...

---@param offer GMOpportunity
function addon.present(offer)
    local roi
    if offer.margin and offer.cost and offer.cost > 0 then
        roi = offer.margin * 100 / offer.cost
    end
    return {
        key = offer.key,
        exit = offer.exit,
        premium = offer.premium,
        commodity = offer.commodity,
        available = offer.available,
        discount = offer.discount,
        link = offer.link,
        cost = offer.cost,
        quantity = offer.quantity or 1,
        value = offer.value,
        margin = offer.margin,
        roi = roi,
        sales = offer.sales,
        days = offer.days,
        floor = offer.floor,
        external = offer.external,
        reference = offer.reference,
    }
end
