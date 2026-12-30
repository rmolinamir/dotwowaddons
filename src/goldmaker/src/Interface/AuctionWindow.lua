local _, addon = ...
local W = addon.widgets
local watched, auctionOpen, onOpen
local tab, launcher, window

function addon.auctionFrame()
    return AuctionHouseFrame
end

-- TSM can park the native frame far outside the screen while it remains
-- technically visible. Never move another add-on's window to get it back.
function addon.auctionFrameAvailable(host)
    if not host or not host:IsVisible() then
        return false
    end
    if not host.GetEffectiveScale then
        return true
    end
    local scale = host:GetEffectiveScale() / UIParent:GetEffectiveScale()
    if scale < 0.1 then
        return false
    end
    local x, y = host:GetCenter()
    if not x or not y then
        return true
    end
    local halfWidth, halfHeight = host:GetWidth() / 2, host:GetHeight() / 2
    return (x + halfWidth) * scale > 0
        and (x - halfWidth) * scale < UIParent:GetWidth()
        and (y + halfHeight) * scale > 0
        and (y - halfHeight) * scale < UIParent:GetHeight()
end

-- A standalone window is still available outside the AH or when another
-- add-on replaces the entire Blizzard frame.
local function standalone()
    local f = W.box(UIParent, nil, nil, 814, 544, true)
    f:Hide()
    f:SetPoint("RIGHT", UIParent, "RIGHT", -18, 0)
    f:SetFrameStrata("DIALOG")
    f:SetClampedToScreen(true)
    f:SetMovable(true)
    f:EnableMouse(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", function(self)
        self:StartMoving()
    end)
    f:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
    end)
    W.text(f, 24, 13, 142, "GameFontNormalLarge"):SetText("dottrader")
    local close = CreateFrame("Button", nil, f, "UIPanelCloseButton")
    close:SetPoint("TOPRIGHT", -6, -6)
    f:SetScript("OnHide", function()
        addon.hidePanel(true)
    end)
    return f
end

local function enterTab(page)
    if window and window:IsShown() then
        window:Hide()
    end
    addon.showPanel(page)
end

local function hideFallback()
    if launcher then
        launcher:Hide()
    end
    if window and window:IsShown() then
        window:Hide()
    end
end

function addon.leaveAuctionTab()
    if tab and tab.page:IsVisible() then
        watched:SetDisplayMode(AuctionHouseFrameDisplayMode.Buy)
        return not tab.page:IsVisible()
    end
    return true
end

function addon.togglePanel()
    if window and window:IsShown() then
        window:Hide()
    elseif tab and auctionOpen and addon.auctionFrameAvailable(watched) then
        if tab.page:IsShown() then
            addon.leaveAuctionTab()
        else
            tab.select()
        end
    else
        window = window or standalone()
        window:Show()
        addon.showPanel(window)
    end
end

local function fallback(host)
    launcher = launcher or W.button(UIParent, 0, 0, 128, "Open dottrader", addon.togglePanel)
    launcher:ClearAllPoints()
    if addon.auctionFrameAvailable(host) then
        launcher:SetParent(host)
        launcher:SetPoint("TOPRIGHT", host, "TOPRIGHT", -40, -2)
        launcher:SetFrameLevel(host:GetFrameLevel() + 5)
    else
        launcher:SetParent(UIParent)
        launcher:SetPoint("TOP", UIParent, "TOP", 0, -28)
        launcher:SetFrameLevel(UIParent:GetFrameLevel() + 5)
    end
    launcher:Show()
end

local function place()
    local host = addon.auctionFrame()
    if host and host ~= watched then
        watched = host
        tab = nil
        host:HookScript("OnShow", function()
            if auctionOpen then
                place()
            else
                onOpen()
            end
        end)
        host:HookScript("OnHide", place)
    end
    if not auctionOpen then
        return
    end
    -- Shared tabs must register even while TSM parks the native frame.
    -- Restoring it can switch to Buy without firing another OnShow.
    if host and not tab then
        tab = addon.createAuctionTab(host, enterTab)
        if tab then
            hooksecurefunc(host, "SetDisplayMode", place)
        end
    end
    if tab then
        tab.button:Show()
    end
    if tab and addon.auctionFrameAvailable(host) then
        hideFallback()
        return
    end
    fallback(host)
end

function addon.watchAuctionFrame(open)
    onOpen = open
    place()
    if watched and watched:IsShown() and not auctionOpen then
        open()
    end
end

function addon.auctionWindow(open)
    if not UIParent then
        return
    end
    auctionOpen = open
    if open then
        place()
        if C_Timer and not addon.auctionFrame() then
            C_Timer.After(0, place)
        end
        return
    end
    if launcher then
        launcher:Hide()
    end
    if tab then
        tab.page:Hide()
        PanelTemplates_DeselectTab(tab.button)
        tab.button:Hide()
    end
    if window then
        window:Hide()
    end
    addon.hidePanel(true)
end
