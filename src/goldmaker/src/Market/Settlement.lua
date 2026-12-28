local _, addon = ...

local function positiveInteger(value)
    return type(value) == "number" and value > 0 and value == math.floor(value)
end

-- A commodity post takes a unit price. Owned auctions carry the stack total.
function addon.postedListing(trade, key)
    -- The client can reuse its result tables between owned updates.
    return {
        itemKey = key and {
            itemSuffix = key.itemSuffix,
            itemLevel = key.itemLevel,
            battlePetSpeciesID = key.battlePetSpeciesID,
        },
        link = trade.link,
        price = trade.price,
        quantity = trade.item.quantity or 1,
        commodity = trade.item.commodity,
        duration = trade.duration,
        deposit = trade.charge,
    }
end

local function itemID(link)
    return type(link) == "string" and tonumber(link:match("item:(%d+)"))
end

-- Blizzard's suffix key is independent of the bonus IDs in the item link.
local function consistentKeys(saved, current)
    if saved and current then
        for field, value in pairs(saved) do
            if current[field] ~= nil and current[field] ~= value then
                return false
            end
        end
    end
    return true
end

local function sameItem(row, listing, verified)
    local id = itemID(listing.link)
    if not id or (row.itemKey and row.itemKey.itemID ~= id) then
        return false
    end
    if not consistentKeys(listing.itemKey, row.itemKey) then
        return false
    end
    if listing.commodity then
        if row.itemLink then
            return id == listing.commodity and itemID(row.itemLink) == id
        end
        return id == listing.commodity and row.itemKey ~= nil
    end
    if row.itemLink then
        return itemID(row.itemLink) == id and addon.tradeKey(row.itemLink) == addon.tradeKey(listing.link)
    end
    -- Only a previously matched auction ID can supply a missing gear roll.
    return verified and row.itemKey ~= nil
end

local function paidInFull(row, total)
    return row.bidAmount == total and (row.buyoutAmount == nil or row.buyoutAmount == total)
end

function addon.matchesPost(row, listing, soldStatus, verified)
    if
        not positiveInteger(row.auctionID)
        or not positiveInteger(listing.price)
        or not positiveInteger(row.quantity)
        or row.quantity ~= listing.quantity
        or not sameItem(row, listing, verified)
    then
        return false
    end
    local total = listing.price * listing.quantity
    if row.status == 0 then
        return row.buyoutAmount == total
    end
    return soldStatus ~= nil and row.status == soldStatus and paidInFull(row, total)
end

-- An untracked sale has no saved price to fill in a missing buyout.
function addon.confirmedSale(row, soldStatus, listing)
    if not soldStatus or row.status ~= soldStatus or row.status == 0 then
        return false
    end
    if listing then
        return addon.matchesPost(row, listing, soldStatus, true)
    end
    return positiveInteger(row.auctionID)
        and row.quantity == 1
        and positiveInteger(row.bidAmount)
        and row.bidAmount == row.buyoutAmount
        and itemID(row.itemLink)
        and (not row.itemKey or row.itemKey.itemID == itemID(row.itemLink))
end
