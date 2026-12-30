function GoldmakerOpenAuctionHouse()
    C_AddOns.LoadAddOn("Blizzard_AuctionHouseUI")
    AuctionHouseFrame:ClearAllPoints()
    AuctionHouseFrame:SetPoint("CENTER")
    AuctionHouseFrame:Show()
    if GoldmakerSetMarket then
        GoldmakerSetMarket()
    end
    print("GM_BUILD", GetBuildInfo())
end

function GoldmakerRead(tag)
    local lines = {}
    local function visit(f)
        for _, r in ipairs({ f:GetRegions() }) do
            if r.GetText and r:GetText() and r:IsShown() then
                table.insert(lines, r:GetText())
            end
        end
        for _, c in ipairs({ f:GetChildren() }) do
            if c:IsShown() then
                visit(c)
            end
        end
    end
    local function inspect(parent)
        for _, child in ipairs({ parent:GetChildren() }) do
            if
                child:IsVisible()
                and math.abs(child:GetWidth() - 800) < 1
                and math.abs(child:GetHeight() - 500) < 1
            then
                table.insert(lines, "[open]")
                visit(child)
            end
        end
    end
    if AuctionHouseFrame and AuctionHouseFrame:IsVisible() then
        local search = AuctionHouseFrame.SearchBar.SearchBox
        if search:IsVisible() then
            table.insert(lines, "[Buy] " .. search:GetText())
        end
        for _, page in ipairs({ AuctionHouseFrame:GetChildren() }) do
            if page:IsVisible() then
                inspect(page)
            end
        end
    else
        inspect(UIParent)
    end
    if GameTooltip and GameTooltip:IsShown() then
        visit(GameTooltip)
    end
    print("GM_BEGIN" .. tag, table.concat(lines, " ~ "), "GM_END" .. tag)
end

function GoldmakerTabLayout(tag)
    local host = AuctionHouseFrame
    local function measure(tab, previous)
        return ("%.1f x %.1f, top %.1f, gap %.1f"):format(
            tab:GetWidth(),
            tab:GetHeight(),
            tab:GetTop(),
            tab:GetLeft() - previous:GetRight()
        )
    end
    local native = measure(host.AuctionsTab, host.SellTab)
    local custom = "missing"
    for _, parent in ipairs({ host:GetChildren() }) do
        for _, tab in ipairs({ parent:GetChildren() }) do
            if tab:IsVisible() and tab.GetText and tab:GetText() == "dottrader" then
                custom = measure(tab, host.AuctionsTab)
            end
        end
    end
    print("GM_BEGIN" .. tag, native .. " ~ " .. custom, "GM_END" .. tag)
end
