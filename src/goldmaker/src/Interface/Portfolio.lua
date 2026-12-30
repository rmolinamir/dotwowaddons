local _, addon = ...
local W = addon.widgets

local function liveChecks(parent, state, suspended)
    local timer = CreateFrame("Frame", nil, parent)
    timer:Hide()
    local check = addon.newLiveCheck()
    timer:SetScript("OnUpdate", function(_, elapsed)
        local scan, trade, item = addon.scan, addon.trading, state.selected
        local blocked = not addon.house
            or not scan.show
            or suspended()
            or trade.pending
            or trade.review
            or scan.checking
            or (scan.busy and not scan.preview)
            or scan:canReview(item)
        if check:due(item, elapsed, blocked) then
            state.pinned = true
            trade.message = nil
            scan:check(item)
        end
    end)
    return timer
end

function addon.buildPortfolio(parent, rail, state, appraisal)
    local views = {}
    local watches = addon.watchSheet(parent, function()
        state:openList()
        state.watching = true
        appraisal:reset()
        parent:Refresh("suffix")
    end)
    local flips = addon.flipSheet(parent)
    function views:active()
        return watches:IsShown() or flips:IsShown()
    end
    local function browse()
        watches:open()
    end
    local function history()
        flips:open()
    end
    local homeWatch = W.button(parent, 8, 454, 95, "Watches", browse)
    local railWatch = W.button(rail, 10, 330, 81, "Watches", browse)
    local homeFlips = W.button(parent, 105, 454, 72, "My Flips", history)
    local salesFlips = W.button(parent, 463, 454, 144, "My Flips", history)
    local exact = W.button(parent, 568, 454, 109, "Watch roll", function()
        watches:open(state.selected)
    end)

    local enabled = false
    local function suspended()
        return views:active() or parent.editor:IsShown() or parent.dialog:IsShown()
    end
    local timer = liveChecks(parent, state, suspended)
    local function toggle()
        enabled = not enabled
        views:display()
    end
    local live = W.button(parent, 463, 454, 101, "Live off", toggle)
    local railLive = W.button(rail, 92, 330, 62, "Live off", toggle)
    local stockLive = W.button(parent, 681, 454, 108, "Live off", toggle)
    function views:display()
        local focused = state:appraising()
        local suffix = state.mode == "suffix"
        local book = addon.trading:history()
        local count = addon.watch.count
        local name = "Watches " .. (count > 99 and "99+" or count)
        local free = book ~= nil and not addon.trading.pending and not addon.scan.checking
        homeWatch:SetShown(focused)
        homeWatch:SetText(name)
        homeWatch:SetEnabled(free)
        railWatch:SetShown(suffix)
        railWatch:SetText(name)
        railWatch:SetEnabled(free)
        homeFlips:SetShown(focused)
        homeFlips:SetEnabled(free)
        salesFlips:SetShown(state.mode == "sales")
        salesFlips:SetEnabled(free)
        exact:SetShown(focused and appraisal.inspecting)
        exact:SetEnabled(free)
        local saved = state.selected and addon.watchlists.exact(book, state.selected.key)
        exact:SetText(saved and "Edit watch" or "Watch roll")
        local label = enabled and "Live on" or "Live off"
        local available = addon.scan.show and addon.house ~= nil
        live:SetShown(focused)
        railLive:SetShown(suffix)
        stockLive:SetShown(state:showsCommodities())
        for _, button in ipairs({ live, railLive, stockLive }) do
            button:SetText(label)
            button:SetEnabled(available or enabled)
        end
        local visible = (focused and appraisal.inspecting)
            or (suffix and not focused)
            or state:showsCommodities()
        timer:SetShown(enabled and available and visible or false)
        watches:display()
    end
    function views:close()
        watches:Hide()
        flips:Hide()
        timer:Hide()
        enabled = false
    end
    return views
end
