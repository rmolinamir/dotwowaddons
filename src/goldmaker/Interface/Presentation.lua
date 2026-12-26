local _, addon = ...

-- Values shared across renderers. Only the renderer chooses fonts, coins or chat text.
addon.errors = {
    unavailable = "Item search unavailable on this client.",
    no_search = "Open an individual gear search at the auction house first.",
}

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

function addon.matchesMaterial(item, query)
    if query == "" or tonumber(query) == item.commodity then
        return true
    end
    local name = item.link:match("%[(.-)%]") or item.link
    return name:lower():find(query:lower(), 1, true) ~= nil
end

function addon.levelText(item, money, separator)
    local text = {}
    for i, level in ipairs(item.levels) do
        text[i] = level.units .. " at " .. money(level.price)
    end
    return table.concat(text, separator)
end

function addon.results(mode)
    local scan = addon.scan
    if scan and scan.show and scan.data then
        if mode == "suffix" then
            scan:revalue()
        end
        return { items = scan.data[mode] or {}, count = scan.data.count, missing = scan.data.missing }
    end
    if mode == "materials" or mode == "dip" or mode == "destroy" then
        return nil, "Run Full Scan or select Scan results."
    end
    local snapshot, reason = addon.opportunities.review(mode)
    if not snapshot then
        return nil, addon.errors[reason or "unavailable"]
    end
    local items = {}
    for i, offer in ipairs(snapshot.items) do
        items[i] = addon.present(offer)
    end
    return { items = items, count = snapshot.count, missing = snapshot.missing }
end
