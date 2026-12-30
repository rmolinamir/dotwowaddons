local _, addon = ...
local anchor = addon.anchor
local height = 251
local inset = {
    bgFile = "Interface\\Buttons\\WHITE8X8",
    edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
    edgeSize = 11,
    insets = { top = 2, bottom = 2, left = 2, right = 2 },
}

local function label(parent, x, y, text, font)
    local region = parent:CreateFontString(nil, "OVERLAY", font or "GameFontNormal")
    region:SetPoint("TOPLEFT", x, -y)
    region:SetText(text)
    return region
end

local function grid(parent, left, selectPoint)
    local cells = {}
    for i, point in ipairs(anchor.points) do
        local button = CreateFrame("Button", nil, parent, "BackdropTemplate")
        button:SetSize(30, 26)
        button:SetPoint("TOPLEFT", left + ((i - 1) % 3) * 32, -62 - math.floor((i - 1) / 3) * 27)
        button:SetBackdrop(inset)
        button:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square")
        local dot = button:CreateTexture(nil, "ARTWORK")
        dot:SetSize(7, 7)
        dot:SetPoint("CENTER")
        button:SetScript("OnClick", function()
            selectPoint(point)
        end)
        cells[point] = function(active)
            if active then
                button:SetBackdropColor(0.55, 0.045, 0, 1)
                button:SetBackdropBorderColor(1, 0.72, 0.2)
                dot:SetColorTexture(1, 0.82, 0)
            else
                button:SetBackdropColor(0.11, 0.09, 0.08, 1)
                button:SetBackdropBorderColor(0.55, 0.48, 0.38)
                dot:SetColorTexture(0.66, 0.59, 0.49)
            end
        end
    end
    return function(selected)
        for point, paint in pairs(cells) do
            paint(point == selected)
        end
    end
end

local function input(parent, axis, y, update)
    label(parent, 264, y + 7, axis, "GameFontHighlight")
    local box = CreateFrame("EditBox", nil, parent, "BackdropTemplate")
    box:SetSize(76, 29)
    box:SetPoint("TOPLEFT", 283, -y)
    box:SetBackdrop(inset)
    box:SetBackdropColor(0, 0, 0, 1)
    box:SetFontObject(GameFontHighlight)
    box:SetTextInsets(6, 6, 0, 0)
    box:SetMaxLetters(10)
    box:SetAutoFocus(false)
    box:SetScript("OnEditFocusGained", function(self)
        self:HighlightText()
    end)
    box:SetScript("OnEscapePressed", function(self)
        self:ClearFocus()
    end)
    box:SetScript("OnEnterPressed", function(self)
        self:ClearFocus()
    end)
    box:SetScript("OnTextChanged", function(self, user)
        if user then
            update(self:GetText())
        end
    end)
    return box
end

local function button(parent, left, width, title, action)
    local control = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
    control:SetSize(width, 26)
    control:SetPoint("TOPLEFT", left, -206)
    control:SetText(title)
    control:SetScript("OnClick", action)
    return control
end

function addon.newPanel(dialog, root)
    local view = {}
    local panel = CreateFrame("Frame", nil, dialog, "BackdropTemplate")
    panel.ignoreInLayout = true
    panel:Hide()
    panel:SetSize(383, height)
    panel:SetClampedToScreen(true)
    panel:EnableMouse(true)
    panel:SetBackdrop({
        bgFile = "Interface\\Buttons\\WHITE8X8",
        edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border",
        edgeSize = 22,
        insets = { top = 6, bottom = 6, left = 6, right = 6 },
    })
    panel:SetBackdropColor(0.045, 0.032, 0.025, 1)
    label(panel, 22, 17, "Alignment", "GameFontNormalLarge")
    label(panel, 22, 43, "Frame point")
    label(panel, 145, 43, "Screen point")
    label(panel, 264, 43, "Offsets")
    local description = label(panel, 22, 151, "", "GameFontHighlight")
    local hint = label(panel, 22, 175, "", "GameFontHighlightSmall")
    local editor
    local function change(field)
        return function(value)
            editor:change(field, value)
        end
    end
    local from = grid(panel, 22, change("from"))
    local to = grid(panel, 145, change("to"))
    local x = input(panel, "X", 64, change("x"))
    local y = input(panel, "Y", 106, change("y"))
    x:SetScript("OnTabPressed", function()
        y:SetFocus()
    end)
    y:SetScript("OnTabPressed", function()
        x:SetFocus()
    end)
    local function blur()
        x:ClearFocus()
        y:ClearFocus()
    end
    button(panel, 21, 140, "Keep position", function()
        blur()
        editor:keep()
    end)
    button(panel, 166, 76, "Zero", function()
        blur()
        editor:zero()
    end)
    local apply = button(panel, 247, 113, "Apply", function()
        blur()
        editor:apply()
    end)

    function view:bind(controller)
        editor = controller
    end

    function view:dock()
        panel:ClearAllPoints()
        if (dialog:GetBottom() or 0) >= height then
            panel:SetPoint("TOP", dialog, "BOTTOM", 0, 1)
        elseif (dialog:GetTop() or 0) + height <= root:GetHeight() then
            panel:SetPoint("BOTTOM", dialog, "TOP", 0, -1)
        elseif (dialog:GetLeft() or 0) > root:GetWidth() / 2 then
            panel:SetPoint("RIGHT", dialog, "LEFT", 1, 0)
        else
            panel:SetPoint("LEFT", dialog, "RIGHT", -1, 0)
        end
    end

    function view:render(draft, enabled, message, problem)
        if not panel:IsShown() then
            self:dock()
            panel:Show()
        end
        from(draft.from)
        to(draft.to)
        if x:GetText() ~= draft.x then
            x:SetText(draft.x)
        end
        if y:GetText() ~= draft.y then
            y:SetText(draft.y)
        end
        description:SetText(
            anchor.names[draft.from] .. " to screen " .. string.lower(anchor.names[draft.to] or "")
        )
        hint:SetText(problem and ("|cffff9866" .. message .. "|r") or message)
        apply:SetEnabled(enabled)
    end

    function view:hide()
        blur()
        panel:Hide()
    end
    return view
end
