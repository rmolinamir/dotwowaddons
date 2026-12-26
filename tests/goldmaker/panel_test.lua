-- Script and lifecycle harness. Does not simulate native rendering or hit testing.
local objects, fields = {}, {}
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
    assert(not self.scripts[name])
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
local function find(text)
    for _, obj in ipairs(objects) do
        if obj.text == text then
            return obj
        end
    end
    error("Missing widget " .. text)
end
local function click(text)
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
frame:OnEvent("AUCTION_HOUSE_SHOW")
click("goldmaker")
local panel = find("Refresh").parent
local allocated = #objects
find("Click Full Scan to find gear across auctions.")
rows = { auction(wolf, 1, 10), auction(bear, 1, 20) }
frame:OnEvent("ITEM_SEARCH_RESULTS_UPDATED", key)
panel.scripts.OnUpdate(panel)
assert(not panel.scripts.OnUpdate)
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
assert(#sales == 1 and sales[1].link == wolf and sales[1].value == 20304)
click("Undo manual sale")
assert(#addon.saleHistory(addon.market()) == 0)
click("Suffix")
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
assert(not panel.shown and not panel.scripts.OnUpdate and not find("goldmaker").shown)
frame:OnEvent("AUCTION_HOUSE_SHOW")
click("goldmaker")
assert(#objects == allocated)
assert(find("goldmaker").parent == UIParent)
frame:OnEvent("AUCTION_HOUSE_CLOSED")
AuctionHouseFrame = CreateFrame("Frame")
frame:OnEvent("AUCTION_HOUSE_SHOW")
local button = find("goldmaker")
assert(button.parent == AuctionHouseFrame and button.anchor[1] == "TOPRIGHT")
AuctionHouseFrame:Hide()
assert(button.parent == UIParent)
AuctionHouseFrame:Show()
AuctionHouseFrame.scripts.OnShow()
assert(button.parent == AuctionHouseFrame)
frame:OnEvent("AUCTION_HOUSE_CLOSED")
AuctionHouseFrame:Hide()
assert(not button.shown)
