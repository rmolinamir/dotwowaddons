local _, addon = ...

---@return DottraderMarket
function addon.market()
    local today = math.floor(GetServerTime() / 86400)
    local house = addon.house or UnitFactionGroup("player") or "Neutral"
    local scope = table.concat({ GetCurrentRegion(), GetRealmName(), house }, "/")
    dottraderDB = dottraderDB or {}
    local db = dottraderDB[scope] or { items = {} }
    dottraderDB[scope] = db
    return addon.prepareMarket(db, today, house)
end
