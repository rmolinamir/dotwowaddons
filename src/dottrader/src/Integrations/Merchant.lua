local _, addon = ...

function addon.merchantOffer(index)
    if
        not (
            C_MerchantFrame
            and C_MerchantFrame.GetItemInfo
            and GetMerchantNumItems
            and GetMerchantItemLink
            and C_Item
            and C_Item.GetItemInfo
        )
    then
        return
    end
    if index < 1 or index > GetMerchantNumItems() then
        return
    end
    local item = C_MerchantFrame.GetItemInfo(index)
    if
        not item
        or not item.isPurchasable
        or item.hasExtendedCost
        or item.currencyID
        or item.numAvailable == 0
    then
        return
    end
    local link = GetMerchantItemLink(index)
    if not link then
        return
    end
    local binding = select(14, C_Item.GetItemInfo(link))
    -- ItemBind.None, OnEquip and OnUse can be sold before use.
    if binding == 0 or binding == 2 or binding == 3 then
        return { link = link, cost = item.price, units = item.stackCount }
    end
end
