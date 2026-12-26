local _, addon = ...

-- Session-only snapshots. Use the time the player requested each scan.
function addon.scanAge(snapshot, now)
    if snapshot then
        local seconds = now - snapshot.at
        if seconds >= 0 and seconds < 3600 then
            return math.floor(seconds / 60)
        end
    end
end

local function observation(snapshot, key, now)
    local minutes = addon.scanAge(snapshot, now)
    if snapshot and minutes and snapshot.asks[key] then
        return { house = snapshot.house, ask = snapshot.asks[key], minutes = minutes }
    end
end

function addon.compareAsks(markets, faction, key, now)
    if faction ~= "Horde" and faction ~= "Alliance" then
        return
    end
    local home = observation(markets[faction], key, now)
    local neutral = observation(markets.Neutral, key, now)
    if home and neutral then
        return { home = home, neutral = neutral }
    end
end
