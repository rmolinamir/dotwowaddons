local _, addon = ...
local floor = math.floor
-- AuctionDB is optional. Only read daily points for a matching variant.
-- Combine observations by UTC day so overlapping scans count once.
function addon.externalLows(db, key, link)
    local ahdb = AuctionDB
    if not (link and ahdb and ahdb.SuffixKey and ahdb.DailyHistory) then
        return {}
    end
    local ok, lows = pcall(function()
        local result = {}
        if ahdb:SuffixKey(link) ~= key then
            return result
        end
        for _, point in ipairs(ahdb:DailyHistory(key, db.house)) do
            local d = floor(point[1] / 86400)
            if d < db.day and db.day - d < 30 and point[2] > 0 then
                result[d] = point[2]
            end
        end
        return result
    end)
    if ok then
        return lows
    end
    return {}
end
