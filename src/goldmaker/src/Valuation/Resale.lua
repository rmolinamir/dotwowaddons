local _, addon = ...

-- Compare one merchant bundle with one auction at the observed unit ask.
function addon.resaleEstimate(offer, ask)
    if not ask or ask <= 0 or offer.units < 1 or offer.cost <= 0 then
        return
    end
    local proceeds = math.floor(ask * offer.units * 95 / 100)
    return {
        link = offer.link,
        units = offer.units,
        ask = ask,
        margin = proceeds - offer.cost,
    }
end
