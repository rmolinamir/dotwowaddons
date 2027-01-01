local _, addon = ...
local label = "dottrader"

-- Forever can render a different gap from the XML anchor offset.
-- Read the two native edges after Blizzard has laid out the row.
local function fitTab(host, button, previous)
    local function layout()
        local auctions = host.AuctionsTab or host.Tabs[#host.Tabs]
        local width = auctions:GetWidth()
        -- Allow room for the label when Auctions is shorter in this locale.
        PanelTemplates_TabResize(button, 0, nil, width)
        button:SetHeight(auctions:GetHeight())
        if previous then
            local left = auctions:GetLeft()
            local right = host.SellTab and host.SellTab:GetRight()
            local gap = left and right and left - right or 3
            button:ClearAllPoints()
            button:SetPoint("LEFT", previous, "RIGHT", gap, 0)
        end
    end
    -- The template resizes its label on every OnShow. LibAHTab owns its anchors.
    button:HookScript("OnShow", layout)
    layout()
end

-- A private parent keeps the XML template's parentArray out of Blizzard's Tabs.
local function nativeTab(host, page)
    local parent = CreateFrame("Frame", nil, host)
    parent:SetSize(1, 1)
    parent:SetPoint("BOTTOMLEFT", host, "BOTTOMLEFT")
    local button = CreateFrame("Button", nil, parent, "AuctionHouseFrameTabTemplate")
    button:SetText(label)
    fitTab(host, button, host.Tabs[#host.Tabs])
    PanelTemplates_DeselectTab(button)

    -- Forever hides its active subframes for an empty display mode. Do not
    -- modify the global mode table, or hijack a click on a native tab.
    local mode = {}
    hooksecurefunc(host, "SetDisplayMode", function(_, nextMode)
        if nextMode ~= mode and page:IsShown() then
            page:Hide()
            PanelTemplates_DeselectTab(button)
        end
    end)
    local function selectTab()
        host:SetDisplayMode(mode)
        for _, tab in ipairs(host.Tabs) do
            PanelTemplates_DeselectTab(tab)
        end
        PanelTemplates_SelectTab(button)
        host:SetTitle(label)
        page:Show()
    end
    button:SetScript("OnClick", selectTab)
    return button, selectTab
end

-- TSM and other auction add-ons can supply a common row of extra tabs.
local function attach(host, page)
    local lib = LibStub and LibStub.GetLibrary and LibStub:GetLibrary("LibAHTab-1-0", true)
    if lib and lib.CreateTab and lib.GetButton and lib.SetSelected then
        local id = "dottrader"
        lib:CreateTab(id, page, label)
        local button = lib:GetButton(id)
        fitTab(host, button)
        return button, function()
            lib:SetSelected(id)
        end
    end
    return nativeTab(host, page)
end

function addon.createAuctionTab(host, enterTab)
    if
        not (
            host.Tabs
            and host.Tabs[1]
            and host.SetDisplayMode
            and host.SetTitle
            and AuctionHouseFrameDisplayMode
            and AuctionHouseFrameDisplayMode.Buy
            and hooksecurefunc
        )
    then
        return
    end
    local page = CreateFrame("Frame", nil, host)
    page:SetAllPoints(host)
    page:Hide()
    local button, selectTab = attach(host, page)
    local cancelSearch = addon.watchBagLinks(host, page)
    page:SetScript("OnShow", function()
        enterTab(page)
    end)
    page:SetScript("OnHide", function()
        if cancelSearch then
            cancelSearch()
        end
        addon.hidePanel()
    end)
    return { page = page, button = button, select = selectTab }
end
