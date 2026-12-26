local _, addon = ...
local W = {}
addon.widgets = W

function W.box(parent, x, y, width, height, outer)
    local f = CreateFrame("Frame", nil, parent, "BackdropTemplate")
    f:SetSize(width, height)
    if x then
        f:SetPoint("TOPLEFT", parent, "TOPLEFT", x, -y)
    end
    local inset = outer and 8 or 3
    f:SetBackdrop({
        bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background",
        edgeFile = outer and "Interface\\DialogFrame\\UI-DialogBox-Border"
            or "Interface\\Tooltips\\UI-Tooltip-Border",
        edgeSize = outer and 28 or 12,
        tile = true,
        tileSize = 32,
        insets = { left = inset, right = inset, top = inset, bottom = inset },
    })
    f:SetBackdropBorderColor(1, 0.84, 0.55)
    return f
end

function W.text(parent, x, y, width, font)
    local label = parent:CreateFontString(nil, "OVERLAY", font or "GameFontHighlightSmall")
    label:SetPoint("TOPLEFT", parent, "TOPLEFT", x, -y)
    label:SetWidth(width)
    label:SetJustifyH("LEFT")
    label:SetWordWrap(false)
    return label
end

function W.button(parent, x, y, width, title, click)
    local button = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
    button:SetSize(width, 24)
    button:SetPoint("TOPLEFT", parent, "TOPLEFT", x, -y)
    button:SetText(title)
    button:SetScript("OnClick", click)
    return button
end

function W.input(parent, x, y, width, digits, numeric)
    local field = CreateFrame("EditBox", nil, parent, "BackdropTemplate")
    field:SetSize(width, 24)
    field:SetPoint("TOPLEFT", parent, "TOPLEFT", x, -y)
    field:SetBackdrop({
        bgFile = "Interface\\Buttons\\WHITE8X8",
        edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
        edgeSize = 10,
    })
    field:SetBackdropColor(0, 0, 0, 0.9)
    field:SetFontObject(GameFontHighlight)
    field:SetTextInsets(6, 6, 0, 0)
    field:SetAutoFocus(false)
    field:SetNumeric(numeric)
    field:SetMaxLetters(digits)
    field:SetScript("OnEscapePressed", function(self)
        self:ClearFocus()
    end)
    field:SetScript("OnEnterPressed", function(self)
        self:ClearFocus()
    end)
    return field
end

function W.number(parent, x, y, width, digits)
    return W.input(parent, x, y, width, digits, true)
end

function W.money(value)
    if not value then
        return "—"
    end
    local prefix = value < 0 and "-" or ""
    return prefix .. C_CurrencyInfo.GetCoinTextureString(math.abs(value), 11)
end

function W.gain(value)
    if not value then
        return "—"
    end
    return (value < 0 and "|cffff8070" or "|cff70ef65+") .. W.money(value) .. "|r"
end
