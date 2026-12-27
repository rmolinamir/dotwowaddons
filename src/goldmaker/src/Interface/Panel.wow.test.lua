local objects, fields, find, click
beforeEach(function()
    -- Script and lifecycle harness. Does not simulate native rendering or hit testing.
    objects, fields = {}, {}
    local widget = {}
    local function noop() end
    for name in
        ("SetSize SetPoint SetBackdrop SetBackdropColor SetBackdropBorderColor SetAllPoints SetWidth SetJustifyH SetWordWrap SetFrameStrata SetClampedToScreen SetMovable EnableMouse RegisterForDrag SetColorTexture SetFontObject SetTextInsets SetAutoFocus SetNumeric SetMaxLetters ClearFocus SetFocus SetFrameLevel ClearAllPoints"):gmatch(
            "%S+"
        )
    do
        widget[name] = noop
    end
    function CreateFrame(kind, _, parent, template)
        local obj = setmetatable(
            { kind = kind, scripts = {}, parent = parent, template = template, shown = true },
            { __index = widget }
        )
        objects[#objects + 1] = obj
        if kind == "EditBox" then
            fields[#fields + 1] = obj
        end
        return obj
    end
    function widget:CreateFontString()
        return CreateFrame("FontString", nil, self)
    end
    function widget:CreateTexture()
        return CreateFrame("Texture", nil, self)
    end
    function widget:SetParent(parent)
        self.parent = parent
    end
    function widget:SetPoint(...)
        self.anchor = { ... }
    end
    function widget:HookScript(name, callback)
        expect(self.scripts[name]).toBeFalsy()
        self.scripts[name] = callback
    end
    function widget:SetText(text)
        self.text = text
    end
    function widget:GetText()
        return self.text
    end
    function widget:SetScript(event, callback)
        self.scripts[event] = callback
    end
    function widget:SetEnabled(enabled)
        self.enabled = enabled
    end
    function widget:GetFrameLevel()
        return 1
    end
    function widget:IsShown()
        return self.shown
    end
    function widget:SetShown(value)
        self.shown = value
    end
    function widget:Show()
        self.shown = true
    end
    function widget:Hide()
        self.shown = false
        if self.scripts.OnHide then
            self.scripts.OnHide(self)
        end
    end
    function find(text)
        for _, obj in ipairs(objects) do
            if obj.text == text then
                return obj
            end
        end
        error("Missing widget " .. text)
    end
    function click(text)
        local obj = find(text)
        assert(obj.enabled ~= false and obj.shown, text)
        obj.scripts.OnClick(obj)
    end
    UIParent = CreateFrame("Frame")
    C_CurrencyInfo = {
        GetCoinTextureString = function(n)
            return n .. "c"
        end,
    }
end)

it("keeps a sale tied to the original selection during a search update", function()
    frame:OnEvent("AUCTION_HOUSE_SHOW")
    click("goldmaker")
    local panel = find("Refresh").parent
    find("Click Full Scan to find gear across auctions.")
    rows = { auction(wolf, 1, 10), auction(bear, 1, 20) }
    frame:OnEvent("ITEM_SEARCH_RESULTS_UPDATED", key)
    panel.scripts.OnUpdate(panel)
    expect(panel.scripts.OnUpdate).toBeFalsy()
    click("Vendor")
    click("Suffix")
    click("Apply")
    click("Record sale")
    fields[9]:SetText("2")
    fields[10]:SetText("3")
    fields[11]:SetText("4")
    rows = { auction(bear, 1, 50) }
    frame:OnEvent("ITEM_SEARCH_RESULTS_UPDATED", key)
    click("Save")
    local sales = addon.saleHistory(addon.market())
    expect(#sales).toBe(1)
    expect(sales[1].link).toBe(wolf)
    expect(sales[1].value).toBe(20304)
    click("Undo manual sale")
    expect(#addon.saleHistory(addon.market())).toBe(0)
end)

it("pages results and reuses widgets after closing with a pending update", function()
    frame:OnEvent("AUCTION_HOUSE_SHOW")
    click("goldmaker")
    local panel = find("Refresh").parent
    local allocated = #objects
    rows = { auction(wolf, 1, 10), auction(bear, 1, 20) }
    frame:OnEvent("ITEM_SEARCH_RESULTS_UPDATED", key)
    panel.scripts.OnUpdate(panel)
    click("Skip")
    click("Refresh")
    rows = {}
    for i = 1, 9 do
        rows[i] = auction("item:123::::::::12:::3:1:" .. i, 1, 10)
    end
    click("Refresh")
    click("Next")
    find("Page 2 / 2")
    click("Previous")
    frame:OnEvent("ITEM_SEARCH_RESULTS_UPDATED", key)
    frame:OnEvent("AUCTION_HOUSE_CLOSED")
    expect(panel.shown).toBeFalsy()
    expect(panel.scripts.OnUpdate).toBeFalsy()
    expect(find("goldmaker").shown).toBeFalsy()
    frame:OnEvent("AUCTION_HOUSE_SHOW")
    click("goldmaker")
    expect(#objects).toBe(allocated)
    expect(find("goldmaker").parent).toBe(UIParent)
    frame:OnEvent("AUCTION_HOUSE_CLOSED")
end)

it("anchors to Blizzard when visible and falls back when hidden", function()
    AuctionHouseFrame = CreateFrame("Frame")
    frame:OnEvent("AUCTION_HOUSE_SHOW")
    local button = find("goldmaker")
    expect(button.parent).toBe(AuctionHouseFrame)
    expect(button.anchor[1]).toBe("TOPRIGHT")
    AuctionHouseFrame:Hide()
    expect(button.parent).toBe(UIParent)
    AuctionHouseFrame:Show()
    AuctionHouseFrame.scripts.OnShow()
    expect(button.parent).toBe(AuctionHouseFrame)
    frame:OnEvent("AUCTION_HOUSE_CLOSED")
    AuctionHouseFrame:Hide()
    expect(button.shown).toBeFalsy()
end)

it("clears the old tooltip when a search replaces a hovered item", function()
    frame:OnEvent("AUCTION_HOUSE_SHOW")
    click("goldmaker")
    local panel = find("Refresh").parent
    rows = { auction(wolf, 1, 10) }
    frame:OnEvent("ITEM_SEARCH_RESULTS_UPDATED", key)
    panel.scripts.OnUpdate(panel)

    local hovered
    for _, row in ipairs(objects) do
        if row.item and row.item.link == wolf then
            hovered = row
            break
        end
    end
    expect(hovered).toBeTruthy()
    GameTooltip = {
        IsOwned = function(_, row)
            return row == hovered
        end,
        Hide = function(self)
            self.hidden = true
        end,
    }

    rows = { auction(bear, 1, 20) }
    frame:OnEvent("ITEM_SEARCH_RESULTS_UPDATED", key)
    panel.scripts.OnUpdate(panel)

    expect(hovered.item.link).toBe(bear)
    expect(GameTooltip.hidden).toBeTruthy()
end)

it("attaches on an auctioneer interaction even when Blizzard loads the frame later", function()
    Enum = { PlayerInteractionType = { Auctioneer = 21 } }
    expect(registered.PLAYER_INTERACTION_MANAGER_FRAME_SHOW).toBeTruthy()
    frame:OnEvent("PLAYER_INTERACTION_MANAGER_FRAME_SHOW", 11)
    expect(addon.house).toBeNil()
    frame:OnEvent("PLAYER_INTERACTION_MANAGER_FRAME_SHOW", 21)
    local launcher = find("goldmaker")
    expect(launcher.parent).toBe(UIParent)

    AuctionHouseFrame = CreateFrame("Frame")
    frame:OnEvent("ADDON_LOADED", "Blizzard_AuctionHouseUI")
    expect(launcher.parent).toBe(AuctionHouseFrame)
    click("goldmaker")
    expect(find("Refresh").parent.shown).toBeTruthy()

    frame:OnEvent("PLAYER_INTERACTION_MANAGER_FRAME_HIDE", 11)
    expect(launcher.shown).toBeTruthy()
    frame:OnEvent("PLAYER_INTERACTION_MANAGER_FRAME_HIDE", 21)
    expect(launcher.shown).toBeFalsy()
    expect(addon.house).toBeNil()
end)

it("opens from the native frame when the auction show event is missing", function()
    AuctionHouseFrame = CreateFrame("Frame")
    AuctionHouseFrame:Hide()
    frame:OnEvent("ADDON_LOADED", "Blizzard_AuctionHouseUI")
    AuctionHouseFrame:Show()
    AuctionHouseFrame.scripts.OnShow()
    expect(find("goldmaker").parent).toBe(AuctionHouseFrame)
    expect(addon.house).toBe("Horde")
end)

it("sends the clicked row to auction search only while Shift is held", function()
    frame:OnEvent("AUCTION_HOUSE_SHOW")
    click("goldmaker")
    local panel = find("Refresh").parent
    rows = { auction(bear, 1, 5), auction(wolf, 1, 10) }
    frame:OnEvent("ITEM_SEARCH_RESULTS_UPDATED", key)
    panel.scripts.OnUpdate(panel)
    click("Vendor")

    local row = find(wolf).parent
    local held, searched = false, nil
    IsShiftKeyDown = function()
        return held
    end
    addon.browseLink = function(link)
        searched = link
    end

    row.scripts.OnClick(row)
    expect(searched).toBeNil()
    held = true
    row.scripts.OnClick(row)
    expect(searched).toBe(wolf)
end)
