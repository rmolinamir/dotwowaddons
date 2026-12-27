local _, addon = ...

-- Forever's ChatFrameUtil.InsertLink already handles bag links. This path is
-- only for Goldmaker's own buttons, which have no native item click handler.
function addon.browseLink(link)
    local id = link and tonumber(link:match("item:(%d+)"))
    if not id or not addon.house or addon.scan.checking or addon.trading.pending or addon.trading.review then
        return
    end
    if ChatFrameUtil and ChatFrameUtil.GetActiveWindow and ChatFrameUtil.GetActiveWindow() then
        ChatFrameUtil.InsertLink(link)
        return
    end

    local host = addon.auctionFrame()
    if not host or not host.SetSearchText or not host:IsVisible() then
        return
    end
    local bar = host.SearchBar
    local focus = GetCurrentKeyBoardFocus and GetCurrentKeyBoardFocus()
    if focus and (not bar or focus ~= bar.SearchBox) then
        return
    end

    -- Search the base name so the player can compare rolls. Forever's
    -- Blizzard_AuctionHouseFrame.lua rejects SetSearchText outside Buy.
    local base = C_Item and C_Item.GetItemNameByID and C_Item.GetItemNameByID(id)
    local name = base or link:match("|h%[(.-)%]|h")
    if not name or name == "" or not host:SetSearchText(name) then
        return
    end

    -- Blizzard_AuctionHouseSearchBar.lua uses StartSearch for both Enter
    -- and the Search button. Keep the player's existing browse filters.
    local ready = C_AuctionHouse and C_AuctionHouse.IsThrottledMessageSystemReady
    if bar and bar.SearchButton and not bar.SearchButton:IsEnabled() then
        return
    end
    if bar and bar.StartSearch and ready and ready() then
        bar:StartSearch()
    end
end
