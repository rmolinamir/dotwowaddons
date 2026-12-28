local _, addon = ...

-- The only adapter allowed to submit auction actions. The UI calls it from a confirmation click.
function addon.blizzardTrading()
    local function slotInfo(bag, slot)
        local info = C_Container.GetContainerItemInfo(bag, slot)
        if not info or info.isLocked or info.isBound or info.stackCount < 1 or not info.hyperlink then
            return
        end
        local loc = ItemLocation:CreateFromBagAndSlot(bag, slot)
        if not C_AuctionHouse.IsSellItemValid(loc, false) then
            return
        end
        local _, _, _, equip = C_Item.GetItemInfoInstant(info.hyperlink)
        local status = C_AuctionHouse.GetItemCommodityStatus(loc)
        local commodity = status == Enum.ItemCommodityStatus.Commodity and info.itemID or nil
        if
            not commodity
            and (
                status ~= Enum.ItemCommodityStatus.Item
                or info.stackCount ~= 1
                or not equip
                or equip == ""
                or equip == "INVTYPE_NON_EQUIP_IGNORE"
            )
        then
            return
        end
        local guid = C_Item.GetItemGUID(loc)
        if guid then
            return {
                commodity = commodity,
                quantity = info.stackCount,
                bag = bag,
                slot = slot,
                guid = guid,
                link = info.hyperlink,
                location = loc,
            }
        end
    end
    return {
        vendor = addon.vendorPrice,
        clock = function()
            return GetServerTime()
        end,
        cash = function()
            return GetMoney()
        end,
        character = function()
            return UnitGUID("player")
        end,
        ready = function()
            return not C_AuctionHouse.IsThrottledMessageSystemReady
                or C_AuctionHouse.IsThrottledMessageSystemReady()
        end,
        requestQuote = function(id, n)
            C_AuctionHouse.StartCommoditiesPurchase(id, n)
        end,
        cancelQuote = function()
            C_AuctionHouse.CancelCommoditiesPurchase()
        end,
        quoteTime = function()
            return C_AuctionHouse.GetQuoteDurationRemaining()
        end,
        buyCommodity = function(id, n)
            C_AuctionHouse.ConfirmCommoditiesPurchase(id, n)
        end,
        buy = function(id, price)
            C_AuctionHouse.PlaceBid(id, price)
        end,
        bags = function()
            local items = {}
            for bag = 0, NUM_BAG_SLOTS do
                for slot = 1, C_Container.GetContainerNumSlots(bag) do
                    local item = slotInfo(bag, slot)
                    if item then
                        items[#items + 1] = item
                    end
                end
            end
            return items
        end,
        slot = slotInfo,
        deposit = function(item, duration)
            if item.commodity then
                return C_AuctionHouse.CalculateCommodityDeposit(item.commodity, duration, item.quantity)
            end
            return C_AuctionHouse.CalculateItemDeposit(item.location, duration, 1)
        end,
        post = function(item, duration, price, warning)
            if item.commodity then
                if warning then
                    return C_AuctionHouse.ConfirmPostCommodity(item.location, duration, item.quantity, price)
                end
                return C_AuctionHouse.PostCommodity(item.location, duration, item.quantity, price)
            end
            if warning then
                C_AuctionHouse.ConfirmPostItem(item.location, duration, 1, nil, price)
            else
                return C_AuctionHouse.PostItem(item.location, duration, 1, nil, price)
            end
        end,
        dismiss = function()
            C_AuctionHouse.CancelSell()
        end,
        owned = function()
            return C_AuctionHouse.GetOwnedAuctions()
        end,
        query = function()
            C_AuctionHouse.QueryOwnedAuctions({})
        end,
        cancelCost = function(id)
            if C_AuctionHouse.CanCancelAuction(id) then
                return C_AuctionHouse.GetCancelCost(id)
            end
        end,
        cancel = function(id)
            C_AuctionHouse.CancelAuction(id)
        end,
    }
end
