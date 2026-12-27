local _, addon = ...
local label = "Goldmaker"

-- A private parent keeps the XML template's parentArray out of Blizzard's Tabs.
local function nativeTab(host, page)
    local parent = CreateFrame("Frame", nil, host)
    parent:SetSize(1, 1)
    parent:SetPoint("BOTTOMLEFT", host, "BOTTOMLEFT")
    local button = CreateFrame("Button", nil, parent, "AuctionHouseFrameTabTemplate")
    button:SetText(label)
    button:SetPoint("LEFT", host.Tabs[#host.Tabs], "RIGHT", -14, 0)
    PanelTemplates_TabResize(button, 20, nil, 70)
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
        local id = "goldmaker"
        lib:CreateTab(id, page, label)
        return lib:GetButton(id), function()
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
