local _, addon = ...
local W = addon.widgets

local function metric(parent, label, x, width)
    local field = W.text(parent, x, 50, width)
    return function(value)
        field:SetText("|cffffd100" .. label .. "|r  " .. value)
    end
end

-- Keep the verdict and its reason together when the selection, balance
-- or competition changes. The list and the tooltip use this same advice.
function addon.buildSuffixReview(detail)
    local panel = CreateFrame("Frame", nil, detail)
    panel:SetAllPoints()
    local icon = panel:CreateTexture(nil, "ARTWORK")
    icon:SetPoint("TOPLEFT", 11, -6)
    icon:SetSize(22, 22)
    local verdict = W.text(panel, 12, 30, 51, "GameFontHighlight")
    local reason = W.text(panel, 65, 32, 182)
    local buyer = W.text(panel, 250, 32, 354, "GameFontNormalSmall")
    buyer:SetJustifyH("RIGHT")
    W.rule(panel, 11, 45, 592)
    local buyout = metric(panel, "Buyout", 12, 128)
    local limit = metric(panel, "Buy up to", 142, 147)
    local relist = metric(panel, "Relist", 291, 125)
    local gain = metric(panel, "Net gain", 417, 186)
    W.rule(panel, 11, 66, 592)
    local evidence = W.text(panel, 12, 72, 590)
    local note = W.text(panel, 12, 89, 590)

    return function(item, context)
        panel:SetShown(item ~= nil)
        if not item then
            return
        end
        local advice = addon.gearAdvice(item, context, W.money)
        icon:SetTexture(W.itemIcon(item))
        verdict:SetText("|cff" .. advice.color .. advice.label .. "|r")
        reason:SetText(advice.reason)
        buyer:SetText(advice.buyers)
        buyout(W.money(item.cost))
        limit(W.money(advice.ceiling))
        relist(W.money(item.target))
        local roi = item.roi and ("  (%.0f%%)"):format(item.roi) or ""
        gain(W.gain(item.margin) .. roi)

        local scan = addon.scan
        local snapshot = scan.show and (scan.preview or scan.data)
        local listed = snapshot and snapshot.counts[item.key]
        evidence:SetText(addon.suffixEvidenceLine(item, listed, W.money))
        note:SetText(addon.suffixNote(item, advice, W.money))
    end
end
