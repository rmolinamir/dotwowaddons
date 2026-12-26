local _, addon = ...

-- The buyout covers the listing. The vendor price covers one item.
function addon.vendorProfit(row, unitPrice)
    if row.containsOwnerItem or row.containsAccountItem then
        return
    end
    if not row.buyoutAmount or row.buyoutAmount <= 0 then
        return
    end
    if not unitPrice or not row.quantity or row.quantity < 1 then
        return
    end
    local profit = unitPrice * row.quantity - row.buyoutAmount
    if profit > 0 then
        return profit
    end
end
