local _, addon = ...

local function available()
    return addon.house and not addon.scan.checking and not addon.trading.pending and not addon.trading.review
end

local function chatActive()
    return ChatFrameUtil and ChatFrameUtil.GetActiveWindow and ChatFrameUtil.GetActiveWindow()
end

function addon.browseName(name)
    if not available() or chatActive() or not name or name == "" then
        return
    end
    local host = addon.auctionFrame()
    if not addon.auctionFrameAvailable(host) or not host.SetSearchText then
        return
    end
    local bar = host.SearchBar
    local focus = GetCurrentKeyBoardFocus and GetCurrentKeyBoardFocus()
    if focus and (not bar or focus ~= bar.SearchBox) then
        return
    end
    if not addon.leaveAuctionTab() or not host:SetSearchText(name) then
        return
    end
    -- Keep the search text even if Blizzard is not ready to send the query.
    local ready = C_AuctionHouse and C_AuctionHouse.IsThrottledMessageSystemReady
    if bar and bar.SearchButton and not bar.SearchButton:IsEnabled() then
        return
    end
    if bar and bar.StartSearch and ready and ready() then
        bar:StartSearch()
    end
end

-- Blizzard can open the stack splitter immediately after its search box
-- rejects a bag link. Only follow up if nothing else handled that click.
function addon.watchBagLinks(host, page)
    if not (host.SetSearchText and C_Timer and C_Timer.After) then
        return
    end
    local pending
    hooksecurefunc(host, "SetSearchText", function(_, name)
        if not page:IsVisible() or not IsShiftKeyDown() or not available() or chatActive() then
            return
        end
        local request = {}
        pending = request
        C_Timer.After(0, function()
            if pending ~= request or not page:IsVisible() then
                return
            end
            pending = nil
            if not (StackSplitFrame and StackSplitFrame:IsShown()) then
                addon.browseName(name)
            end
        end)
    end)
    return function()
        pending = nil
    end
end

function addon.browseLink(link)
    local id = link and tonumber(link:match("item:(%d+)"))
    if not id or not available() then
        return
    end
    if chatActive() then
        if IsShiftKeyDown and IsShiftKeyDown() then
            ChatFrameUtil.InsertLink(link)
        end
        return
    end
    local base = C_Item and C_Item.GetItemNameByID and C_Item.GetItemNameByID(id)
    addon.browseName(base or link:match("|h%[(.-)%]|h"))
end
