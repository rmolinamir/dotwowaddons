local _, addon = ...

---@return GMMarket
function addon.market()
    local today = math.floor(GetServerTime() / 86400)
    local house = addon.house or UnitFactionGroup("player") or "Neutral"
    local scope = table.concat({ GetCurrentRegion(), GetRealmName(), house }, "/")
    goldmakerDB = goldmakerDB or {}
    local db = goldmakerDB[scope] or { items = {} }
    goldmakerDB[scope] = db
    return addon.prepareMarket(db, today, house)
end
