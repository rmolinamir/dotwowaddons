local _, addon = ...

-- A selection is stable across a repaint or a refresh of its price. Throttle
-- individual requests too, so scrolling cannot flood the auction house.
function addon.newLiveCheck()
    local previous, stable, cooldown, repeatIn = nil, 0, 0, 0
    local live = {}
    function live:due(item, elapsed, blocked)
        cooldown = math.max(0, cooldown - elapsed)
        repeatIn = math.max(0, repeatIn - elapsed)
        local key = item and (item.commodity or item.key)
        if not key or key ~= previous then
            previous, stable, repeatIn = key, 0, 0
            return false
        end
        if blocked or item.purchased then
            stable = 0
            return false
        end
        stable = stable + elapsed
        if stable < 0.75 or cooldown > 0 or repeatIn > 0 then
            return false
        end
        cooldown, repeatIn = 2, 15
        return true
    end
    return live
end
