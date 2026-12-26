local _, addon = ...

-- The replication feed uses zero-based indices and only exposes owners on our own auctions.
function addon.replication()
    local ah = C_AuctionHouse
    if
        not (
            ah
            and ah.ReplicateItems
            and ah.GetNumReplicateItems
            and ah.GetReplicateItemInfo
            and ah.GetReplicateItemLink
            and C_Item
            and C_Item.GetItemInfoInstant
            and C_Item.GetItemInfo
        )
    then
        return
    end
    local function read(index)
        local _, _, quantity, _, _, _, _, _, _, cost, _, _, _, owner, fullOwner, _, id =
            ah.GetReplicateItemInfo(index)
        if not id then
            return nil, true
        end
        if
            not quantity
            or quantity < 1
            or not cost
            or cost <= 0
            or (owner and owner ~= "")
            or (fullOwner and fullOwner ~= "")
        then
            return
        end
        local _, _, _, slot = C_Item.GetItemInfoInstant(id)
        if not slot then
            return nil, true
        end
        if slot == "" or slot == "INVTYPE_NON_EQUIP_IGNORE" or quantity > 1 then
            if not ah.GetItemKeyInfo or not ah.MakeItemKey then
                return
            end
            local info = ah.GetItemKeyInfo(ah.MakeItemKey(id))
            local _, link, _, _, _, _, _, stack, _, _, price = C_Item.GetItemInfo(id)
            if not link or not stack then
                return nil, true
            end
            -- Single recipes and other non-equippable items are resale evidence only.
            if info and info.isCommodity == false and quantity == 1 then
                local exact = ah.GetReplicateItemLink(index)
                if not exact then
                    return nil, true
                end
                return { itemLink = exact, buyoutAmount = cost, resaleOnly = true }, false
            end
            if (info and not info.isCommodity) or (not info and stack <= 1) or cost % quantity ~= 0 then
                return
            end
            return {
                itemLink = link,
                quantity = 1,
                available = quantity,
                buyoutAmount = cost / quantity,
                vendor = price,
                commodity = id,
            },
                false
        end
        local link = ah.GetReplicateItemLink(index)
        local price = addon.vendorPrice(link or id)
        if not link then
            return nil, true
        end
        return { itemLink = link, quantity = 1, buyoutAmount = cost, vendor = price }, price == nil
    end
    return {
        request = ah.ReplicateItems,
        count = ah.GetNumReplicateItems,
        read = read,
        ready = ah.IsThrottledMessageSystemReady,
        check = function(id)
            ah.SendSearchQuery(ah.MakeItemKey(id), {}, true)
        end,
        results = function(key)
            local rows = {}
            for i = 1, ah.GetNumItemSearchResults(key) do
                local row = ah.GetItemSearchResultInfo(key, i)
                if row then
                    rows[#rows + 1] = row
                end
            end
            return rows
        end,
    }
end
