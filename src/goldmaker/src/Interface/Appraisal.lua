local _, addon = ...
local W = addon.widgets

---@param showSelection fun()
local function startPage(parent, state, actions, showSelection)
    local start = W.box(parent, 8, 44, 784, 357)
    local title = W.text(start, 32, 51, 720, "GameFontNormalLarge")
    title:SetJustifyH("CENTER")
    local intro = W.text(start, 32, 92, 720, "GameFontHighlight")
    intro:SetJustifyH("CENTER")
    local gear = W.button(start, 292, 133, 200, "Scan for gear", function()
        if state.total > 0 and not state.selected then
            return actions.allRolls()
        end
        showSelection()
        if not addon.scan.busy then
            actions.scan()
        end
    end)
    W.button(start, 292, 176, 200, "Find vendor bargains", function()
        if addon.scan:hasMarket() then
            addon.scan.show = true
        end
        actions.mode("vendor")
        if not addon.scan:hasMarket() and not addon.scan.busy then
            actions.scan()
        end
    end)
    W.button(start, 292, 219, 200, "Manage sales", function()
        actions.mode("sales")
    end)
    local back = W.button(start, 292, 262, 200, "Resume appraisals", showSelection)
    function start:display()
        local filtered = not state.selected and state.total > 0
        title:SetText(filtered and "No deals match your filters" or "What would you like to find?")
        local line = "Scan for gear to resell, or look for immediate vendor profit."
        if filtered then
            line = "Browse the other rolls, or open the expert list to adjust your filters."
        elseif not state.selected and addon.scan.busy then
            line = "Scanning auctions. The first matching deal will appear here."
        elseif not state.selected and next(state.skipped) then
            line = "You passed on the remaining deals. Restore them below to review them again."
        elseif not state.selected and addon.scan.show and addon.scan:hasMarket() then
            line = "No matching gear found. Try another search or review the expert filters."
        end
        intro:SetText(line)
        gear:SetText(filtered and "Browse all rolls" or "Scan for gear")
        gear:SetEnabled(filtered or not addon.scan.busy and not addon.trading.pending)
        back:SetShown(state.selected ~= nil)
    end
    return start
end

local function navigation(frame, state, actions)
    local function move(step)
        state:select(state.index + step)
        actions.render()
    end
    local previous = W.button(frame, 10, 410, 99, "Previous deal", function()
        move(-1)
    end)
    local position = W.text(frame, 110, 416, 108)
    position:SetJustifyH("CENTER")
    local forward = W.button(frame, 218, 410, 92, "Next deal", function()
        move(1)
    end)
    local exit = W.button(frame, 322, 410, 109, "Back to deals", function()
        state:toggleCompare()
        actions.render()
    end)
    local browse = W.button(frame, 442, 410, 98, "View in Buy", function()
        addon.browseLink(state.selected.link)
    end)
    local scope = W.button(frame, 550, 410, 106, "Last search", actions.scope)
    local restore = W.button(frame, 666, 410, 123, "Restore passed", function()
        state.skipped = {}
        state:filter(state.selected)
        actions.render()
    end)
    return function(inspecting, comparing)
        previous:SetShown(inspecting)
        forward:SetShown(inspecting)
        position:SetShown(inspecting)
        browse:SetShown(inspecting and addon.house ~= nil)
        exit:SetShown(state.compareID ~= nil and not comparing)
        restore:SetEnabled(next(state.skipped) ~= nil)
        scope:SetShown(addon.scan:hasResults())
        scope:SetText(addon.scan.show and "Last search" or addon.resultsLabel())
        if inspecting then
            position:SetText(("%d / %d"):format(state.index, #state.items))
            previous:SetEnabled(state.index > 1)
            forward:SetEnabled(state.index < #state.items)
            previous:SetText(state.compareID and "Previous roll" or "Previous deal")
            forward:SetText(state.compareID and "Next roll" or "Next deal")
        end
    end
end

function addon.buildAppraisal(parent, state, actions)
    local frame = CreateFrame("Frame", nil, parent)
    frame:SetAllPoints()
    local progress = W.text(frame, 151, 13, 291, "GameFontNormalSmall")
    progress:SetHeight(24)
    progress:SetWordWrap(true)
    local home, comparing = false, false
    local function resume()
        home, comparing = false, false
        actions.render()
    end
    W.button(frame, 448, 13, 93, "Start here", function()
        home = true
        actions.render()
    end)
    W.button(frame, 546, 13, 96, "Gear guide", actions.guide)
    local list = W.button(frame, 647, 13, 143, "Expert list & tools", actions.expert)

    local start = startPage(frame, state, actions, resume)
    local chart = addon.buildRollComparison(frame, state, function(index)
        state:select(index)
        resume()
    end, function()
        state:toggleCompare()
        resume()
    end)
    local function compare()
        if not state.compareID then
            state:toggleCompare()
        end
        comparing = true
        actions.render()
    end
    local function review()
        if addon.scan:canReview(state.selected) then
            actions.buy()
        else
            actions.check()
        end
    end
    local card = addon.buildAppraisalCard(frame, state, compare, actions.pass, review)
    local navigate = navigation(frame, state, actions)

    function frame:reset()
        home, comparing = false, false
    end

    function frame:display()
        list:SetText(state.listOrigin and "Back to list" or "Expert list & tools")
        local inspecting = not home and state.selected ~= nil
        comparing = inspecting and comparing and state.compareID ~= nil
        self.inspecting = inspecting and not comparing
        navigate(inspecting, comparing)
        start:SetShown(not inspecting)
        chart:SetShown(comparing)
        card:SetShown(inspecting and not comparing)
        if not inspecting then
            start:display()
            return
        end
        if comparing then
            chart:display()
        else
            card:display()
        end
    end

    function frame:status(message, blocked)
        progress:SetText(message)
        if card:IsShown() then
            card:status(blocked)
        end
    end
    return frame
end
