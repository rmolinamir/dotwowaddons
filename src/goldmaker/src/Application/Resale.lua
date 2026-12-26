local _, addon = ...

function addon.newResale(readOffer, scan, faction, clock)
    return function(index)
        local snapshot = scan.resale
        if not snapshot or snapshot.house == "Neutral" or snapshot.house ~= faction() then
            return
        end
        local age = clock() - snapshot.at
        if age < 0 or age >= 3600 then
            return
        end
        local offer = readOffer(index)
        if not offer then
            return
        end
        local quote = addon.resaleEstimate(offer, snapshot.asks[addon.tradeKey(offer.link)])
        if quote then
            quote.minutes = math.floor(age / 60)
            return quote
        end
    end
end
