local _, addon = ...
-- Forever stores the variant in bonus IDs after the field 13 count.
-- Keep context, level and per-copy modifiers out of the price key.
function addon.variant(link)
    if type(link) ~= "string" then
        return
    end
    local payload = link:match("item:([%d:%-]+)")
    if not payload then
        return
    end
    local fields = (payload .. ":"):gmatch("([^:]*):")
    local id = fields()
    if not id or not id:match("^%d+$") or tonumber(id) == 0 then
        return
    end
    local legacy
    for index = 2, 12 do
        local field = fields()
        if index == 7 then
            legacy = tonumber(field)
        end
    end
    local count = fields()
    if count and count ~= "" and not count:match("^%d+$") then
        return
    end
    local bonuses = {}
    for i = 1, tonumber(count) or 0 do
        local bonus = fields()
        if not bonus or not bonus:match("^%d+$") or tonumber(bonus) == 0 then
            return
        end
        if bonus ~= "3524" then
            bonuses[#bonuses + 1] = bonus
        end
    end
    if #bonuses > 0 then
        return id .. ":" .. table.concat(bonuses, ":"), id
    end
    if legacy and legacy ~= 0 then
        return id .. ":legacy:" .. legacy, id
    end
end

function addon.tradeKey(link)
    return addon.variant(link) or link:match("item:(%d+)")
end
