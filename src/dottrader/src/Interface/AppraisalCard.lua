local _, addon = ...
local W = addon.widgets

local function metric(parent, x, label)
    local function center(y, font)
        local text = W.text(parent, x, y, 248, font)
        text:SetJustifyH("CENTER")
        return text
    end
    center(97, "GameFontNormal"):SetText(label)
    local price = center(119, "GameFontHighlightLarge")
    local detail = center(148, "GameFontHighlightSmall")
    return function(value, context)
        price:SetText(value)
        detail:SetText(context)
    end
end

local function rationale(parent, x, label)
    W.text(parent, x, 194, 349, "GameFontNormalLarge"):SetText(label)
    local body = W.text(parent, x, 222, 349, "GameFontHighlight")
    body:SetWordWrap(true)
    return body
end

local function identity(parent)
    local itemButton = W.itemButton(parent)
    itemButton:SetPoint("TOPLEFT", 20, -13)
    itemButton:SetSize(563, 60)
    local icon = itemButton:CreateTexture(nil, "ARTWORK")
    icon:SetPoint("TOPLEFT", 0, 0)
    icon:SetSize(60, 60)
    local name = W.text(itemButton, 76, 8, 487, "GameFontHighlightLarge")
    local buyer = W.text(itemButton, 76, 35, 487, "GameFontHighlight")
    return function(item, context, description)
        itemButton:ShowItem(item, "suffix", context)
        icon:SetTexture(W.itemIcon(item) or "Interface\\Icons\\INV_Misc_QuestionMark")
        name:SetText(item.link)
        buyer:SetText(description)
    end
end

function addon.buildAppraisalCard(parent, state, compare, pass, review)
    local card = W.box(parent, 8, 44, 784, 357)
    local showIdentity = identity(card)
    W.button(card, 610, 30, 151, "Compare rolls", compare)

    local band = card:CreateTexture(nil, "BACKGROUND")
    band:SetPoint("TOPLEFT", 19, -84)
    band:SetSize(746, 88)
    band:SetColorTexture(0.85, 0.54, 0.13, 0.12)
    W.rule(card, 19, 84, 746)
    W.rule(card, 19, 172, 746)
    W.rule(card, 268, 96, 1):SetHeight(64)
    W.rule(card, 516, 96, 1):SetHeight(64)
    local pay = metric(card, 20, "Pay now")
    local resell = metric(card, 268, "Resale estimate")
    local gain = metric(card, 516, "Possible gain")

    local appeal = rationale(card, 23, "Why pay more?")
    W.rule(card, 392, 194, 1):SetHeight(81)
    local risk = rationale(card, 414, "What could go wrong?")
    W.rule(card, 19, 296, 746)
    local verdict = W.text(card, 23, 308, 466, "GameFontNormal")
    local history = W.text(card, 23, 330, 474)
    W.button(card, 501, 314, 84, "Pass", pass)
    local action = W.button(card, 600, 310, 163, "Check price", review)
    action:SetHeight(32)

    function card:display()
        local item = state.selected
        local text = addon.appraisalText(item, state.guideContext, W.money)
        showIdentity(item, state.guideContext, text.buyer)
        local scan = addon.scan
        local snapshot = scan.show and (scan.preview or scan.data)
        local listed = snapshot and snapshot.counts[item.key]
        pay(W.money(item.cost, 15), listed and listed .. " listed" or "Current buyout")
        resell(item.target and W.money(item.target, 15) or "Unknown", text.basis)
        gain(W.gain(item.margin, 15), text.returnText)
        appeal:SetText(text.upside)
        risk:SetText(text.downside)
        verdict:SetText(text.verdict)
        history:SetText(text.history)
    end

    -- Only watch the label while a quote is live. The click validates it again.
    local function expireLabel()
        local quote = addon.scan.quote
        if not quote or quote.expires <= GetServerTime() then
            action:SetText("Check price")
            card:SetScript("OnUpdate", nil)
        end
    end

    function card:status(blocked)
        local ready = addon.scan:canReview(state.selected)
        action:SetText(ready and "Review buy" or "Check price")
        self:SetScript("OnUpdate", ready and expireLabel or nil)
        action:SetEnabled(not blocked and addon.house ~= nil and state.selected.quantity == 1)
    end
    return card
end
