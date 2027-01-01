local _, addon = ...
local W = addon.widgets
local pageSize, trackX, trackWidth = 6, 205, 268

local function bar(parent, r, g, b, a)
    local fill = parent:CreateTexture(nil, "ARTWORK")
    fill:SetColorTexture(r, g, b, a)
    return fill
end

local function buildRow(parent, y, choose)
    local index
    local row = W.itemButton(parent, function()
        choose(index)
    end)
    row:SetSize(746, 37)
    row:SetPoint("TOPLEFT", 19, -y)
    local background = row:CreateTexture(nil, "BACKGROUND")
    background:SetAllPoints()
    local name = W.text(row, 9, 5, 186, "GameFontHighlight")
    name:SetWordWrap(true)
    name:SetHeight(28)
    local track = row:CreateTexture(nil, "BORDER")
    track:SetColorTexture(0, 0, 0, 0.8)
    track:SetPoint("TOPLEFT", trackX, -15)
    track:SetSize(trackWidth, 7)
    local price = bar(row, 0.95, 0.69, 0.23, 1)
    price:SetPoint("TOPLEFT", trackX, -15)
    local marker = bar(row, 0.41, 1, 0.35, 1)
    marker:SetSize(3, 19)
    local pay = W.text(row, 489, 12, 115, "GameFontHighlight")
    local target = W.text(row, 613, 5, 129, "GameFontHighlight")
    local evidence = W.text(row, 613, 21, 129, "GameFontNormalSmall")
    return function(item, position, maximum, state)
        index = position
        row:SetShown(item ~= nil)
        row:ShowItem(item, "suffix", state.guideContext)
        if not item then
            return
        end
        if item == state.selected then
            background:SetColorTexture(0.18, 0.46, 0.12, 0.52)
        else
            background:SetColorTexture(0.7, 0.52, 0.34, 0.14)
        end
        name:SetText(item.link:match("|h%[.+ (of .-)%]|h") or item.link)
        pay:SetText(W.money(item.cost))
        price:SetSize(math.max(1, trackWidth * item.cost / maximum), 7)
        target:SetText(item.target and W.money(item.target) or "Unknown")
        evidence:SetText(addon.suffixEvidence(item))
        marker:SetShown(item.target ~= nil)
        if item.target then
            marker:SetPoint("TOPLEFT", trackX + trackWidth * item.target / maximum - 1, -9)
        end
    end
end

function addon.buildRollComparison(parent, state, choose, back)
    local chart = W.box(parent, 8, 44, 784, 357)
    local title = W.text(chart, 21, 15, 554, "GameFontNormalLarge")
    W.button(chart, 599, 11, 166, "Back to appraisal", back)
    W.text(chart, 21, 48, 740, "GameFontHighlight"):SetText(
        "|cffffc347Gold bar|r = buyout     |cff70ef65Green mark|r = estimated resale     •     Click a roll to inspect it."
    )
    W.rule(chart, 19, 71, 746)
    local rows = {}
    for i = 1, pageSize do
        rows[i] = buildRow(chart, 79 + (i - 1) * 39, choose)
    end
    local note = W.text(chart, 21, 324, 741)
    function chart:display()
        local selected = state.selected
        title:SetText(selected.link:match("|h%[(.+) of .-%]|h") or selected.link)
        -- All visible bars and resale markers share one price scale.
        local first = math.floor((state.index - 1) / pageSize) * pageSize + 1
        local last = math.min(first + pageSize - 1, #state.items)
        local maximum = 1
        for i = first, last do
            local roll = state.items[i]
            maximum = math.max(maximum, roll.cost, roll.target or 0)
        end
        for i, show in ipairs(rows) do
            local position = first + i - 1
            show(state.items[position], position, maximum, state)
        end
        note:SetText(
            #state.items == 1 and "No other suffixes found on this item. Each suffix stays with its item."
                or ("Rolls %d–%d of %d    •    Each suffix stays with its item. Asking prices do not prove sales."):format(
                    first,
                    last,
                    #state.items
                )
        )
    end
    return chart
end
