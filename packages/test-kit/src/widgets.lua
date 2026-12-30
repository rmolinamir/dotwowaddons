-- Script and lifecycle harness. Does not simulate native rendering or hit testing.
local objects, fields = {}, {}
local widget = {}
local function noop() end
for name in
    ("SetSize SetPoint SetBackdrop SetBackdropColor SetBackdropBorderColor SetAllPoints SetWidth SetJustifyH SetWordWrap SetFrameStrata SetClampedToScreen SetMovable EnableMouse RegisterForDrag SetColorTexture SetTexture SetFontObject SetTextInsets SetAutoFocus SetNumeric SetMaxLetters ClearFocus SetFocus SetFrameLevel ClearAllPoints"):gmatch(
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
function widget:SetHeight(height)
    self.height = height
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
    local changed = not self.shown
    self.shown = true
    if changed and self.scripts.OnShow then
        self.scripts.OnShow(self)
    end
end
function widget:IsVisible()
    return self.shown and (not self.parent or self.parent:IsVisible())
end
function widget:Hide()
    self.shown = false
    if self.scripts.OnHide then
        self.scripts.OnHide(self)
    end
end
local function find(text)
    local hidden
    for _, obj in ipairs(objects) do
        if obj.text == text then
            if obj:IsVisible() then
                return obj
            end
            hidden = hidden or obj
        end
    end
    if hidden then
        return hidden
    end
    error("Missing widget " .. text)
end
local function click(text)
    local obj = find(text)
    assert(obj.enabled ~= false and obj:IsVisible(), text)
    obj.scripts.OnClick(obj)
end
UIParent = CreateFrame("Frame")
C_CurrencyInfo = {
    GetCoinTextureString = function(n)
        return n .. "c"
    end,
}

return { objects = objects, fields = fields, find = find, click = click }
