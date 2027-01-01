local _, addon = ...

function addon.showResale(tooltip, quote)
    if not quote then
        return
    end
    local widgets = addon.widgets
    tooltip:AddDoubleLine(("dottrader · ask each (%dm ago)"):format(quote.minutes), widgets.money(quote.ask))
    tooltip:AddDoubleLine(("If %d sell after 5%% cut"):format(quote.units), widgets.gain(quote.margin))
    tooltip:AddLine("Excludes lost deposits and travel.", 0.75, 0.75, 0.75)
    tooltip:Show()
end

function addon.installMerchantTooltip(review)
    if not (hooksecurefunc and GameTooltip and GameTooltip.SetMerchantItem) then
        return
    end
    hooksecurefunc(GameTooltip, "SetMerchantItem", function(tooltip, index)
        addon.showResale(tooltip, review(index))
    end)
end
