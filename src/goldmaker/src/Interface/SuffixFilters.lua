local _, addon = ...
local W = addon.widgets

local function cap(parent, label, y)
    W.text(parent, 10, y, 144):SetText(label)
    local function amount(x, width, digits, coin)
        local field = W.number(parent, x, y + 15, width, digits)
        field:SetText("0")
        local icon = W.text(parent, x + width, y + 21, 14)
        icon:SetText("|TInterface\\MoneyFrame\\UI-" .. coin .. "Icon:11:11|t")
        return field
    end
    local gold = amount(10, 50, 5, "Gold")
    local silver = amount(74, 27, 2, "Silver")
    local copper = amount(115, 27, 2, "Copper")
    return function()
        gold:ClearFocus()
        silver:ClearFocus()
        copper:ClearFocus()
        return (tonumber(gold:GetText()) or 0) * 10000
            + (tonumber(silver:GetText()) or 0) * 100
            + (tonumber(copper:GetText()) or 0)
    end
end

local function limits(parent, state, render)
    local function minimum(label, y, value)
        W.text(parent, 10, y + 6, 77):SetText(label)
        local box = W.number(parent, 88, y, 66, 7)
        box:SetText(tostring(value))
        return box
    end
    W.text(parent, 10, 12, 79, "GameFontNormal"):SetText("Deal filters")
    W.text(parent, 92, 13, 66):SetText("0 = no cap")
    local buyCap = cap(parent, "Buy cap", 34)
    local resaleCap = cap(parent, "Resale cap", 78)
    local profit = minimum("Min profit (%)", 122, state.minROI)
    local sales = minimum("Min sales", 151, state.minSales)
    W.button(parent, 10, 180, 144, "Apply", function()
        profit:ClearFocus()
        sales:ClearFocus()
        state.minROI = tonumber(profit:GetText()) or 0
        state.minSales = tonumber(sales:GetText()) or 0
        state.maxBuy, state.maxPost = buyCap(), resaleCap()
        sales:SetText(tostring(state.minSales))
        state:filter()
        render()
    end)
end

function addon.buildSuffixFilters(rail, state, render, refresh)
    local filters = CreateFrame("Frame", nil, rail)
    filters:SetAllPoints()
    local criteria = W.page(filters)
    limits(criteria, state, render)
    local watched = W.text(filters, 10, 14, 144, "GameFontNormal")
    watched:SetWordWrap(true)
    W.rule(filters, 10, 222, 29)
    W.text(filters, 44, 216, 81, "GameFontNormal"):SetText("Suffix tools")
    W.rule(filters, 123, 222, 31)
    local hint = W.text(filters, 10, 243, 144, "GameFontNormalSmall")
    hint:SetWordWrap(true)
    local rolls = W.button(filters, 10, 242, 144, "All rolls", function()
        state.allRolls = not state.allRolls
        state:filter()
        render()
    end)
    local compare = W.button(filters, 10, 272, 144, "Compare", function()
        state:toggleCompare()
        render()
    end)
    local order = W.button(filters, 10, 302, 144, "Sort by sale rate", function()
        state.byDemand = not state.byDemand
        refresh()
    end)
    local deposit = W.text(filters, 10, 302, 144)
    deposit:SetWordWrap(true)

    return function()
        filters:SetShown(state.mode == "suffix")
        if state.mode ~= "suffix" then
            return
        end
        local guide = state:inGuide()
        criteria:SetShown(not state.watching)
        watched:SetShown(state.watching or false)
        if state.watching then
            local name = state.selected and addon.watch.matches[state.selected.key]
            watched:SetText(
                "Watch matches\n\n"
                    .. (name or "No matching roll")
                    .. "\n\nWatches use their own limits. Check the price before buying."
            )
        end
        local canToggle = not guide
            and not state.watching
            and not state.compareID
            and addon.scan.show
            and addon.scan:hasMarket()
        rolls:SetShown(canToggle or false)
        rolls:SetText(state.allRolls and "Deals only" or "All rolls")
        hint:SetShown(not canToggle)
        hint:SetText(
            guide and "Find a build, slot or level.\nTry Frost Mage or L40."
                or state.compareID and "Compare all rolls of this item."
                or state.watching and "Exit watches to see all deals."
                or "Gear guide shows buyers by build and level."
        )
        compare:SetEnabled(state.compareID ~= nil or state.selected ~= nil)
        compare:SetText(state.compareID and "Back to list" or "Compare")
        order:SetShown(not guide)
        order:SetText(state.byDemand and "Sort by gain" or "Sort by sale rate")
        deposit:SetShown(guide and state.selected ~= nil)
        if guide and state.selected then
            local last = state.selected.lastDeposit
            deposit:SetText("Last 24h deposit\n" .. (last and W.money(last) or "unknown"))
        end
    end
end
