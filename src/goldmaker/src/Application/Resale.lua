local _, addon = ...

function addon.newResale(readOffer, scan, faction, clock)
    return function(index)
        local snapshot = scan.latest
        if not snapshot or snapshot.house == "Neutral" or snapshot.house ~= faction() then
            return
        end
        local minutes = addon.scanAge(snapshot, clock())
        if not minutes then
            return
        end
        local offer = readOffer(index)
        if not offer then
            return
        end
        local quote = addon.resaleEstimate(offer, snapshot.asks[addon.tradeKey(offer.link)])
        if quote then
            quote.minutes = minutes
            return quote
        end
    end
end
