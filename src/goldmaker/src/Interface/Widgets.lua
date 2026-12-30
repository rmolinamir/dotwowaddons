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

function W.rule(parent, x, y, width)
    local line = parent:CreateTexture(nil, "ARTWORK")
    line:SetPoint("TOPLEFT", parent, "TOPLEFT", x, -y)
    line:SetSize(width, 1)
    line:SetColorTexture(0.78, 0.56, 0.26, 0.48)
    return line
end

function W.itemIcon(item)
    local id = tonumber(item.link:match("item:(%d+)"))
    return id and C_Item and C_Item.GetItemIconByID and C_Item.GetItemIconByID(id)
end

function W.text(parent, x, y, width, font)
    local label = parent:CreateFontString(nil, "OVERLAY", font or "GameFontHighlightSmall")
    label:SetPoint("TOPLEFT", parent, "TOPLEFT", x, -y)
    label:SetWidth(width)
    label:SetJustifyH("LEFT")
    label:SetWordWrap(false)
    return label
end

local function sourceLabel(parent, name, x, width)
    local region = CreateFrame("Frame", nil, parent)
    region:SetPoint("TOPLEFT", parent, "TOPLEFT", x, -481)
    region:SetSize(width, 18)
    region:EnableMouse(true)
    local label = W.text(region, 0, 3, width)
    local help
    local function explain()
        GameTooltip:SetOwner(region, "ANCHOR_TOP")
        GameTooltip:AddLine(name)
        GameTooltip:AddLine(help, 1, 1, 1, true)
        GameTooltip:Show()
    end
    local function hide()
        if GameTooltip and GameTooltip:IsOwned(region) then
            GameTooltip:Hide()
        end
    end
    region:SetScript("OnEnter", explain)
    region:SetScript("OnLeave", hide)
    region:SetScript("OnHide", hide)
    return function(status)
        local color = status.active and "|cff69e66b" or status.muted and "|cffaaaaaa" or "|cffffffff"
        label:SetText("|cffffd100" .. name .. "|r   " .. color .. status.text .. "|r")
        if help ~= status.tip then
            help = status.tip
            if GameTooltip and GameTooltip:IsOwned(region) then
                explain()
            end
        end
    end
end

function W.sourceStatus(parent)
    W.rule(parent, 184, 481, 604)
    local tsm = sourceLabel(parent, "TSM", 184, 255)
    local leveling = sourceLabel(parent, "Forever Leveling BiS", 444, 344)
    return function(state)
        local scope = addon.scan.show and "scan" or "search"
        local price, fit = addon.sourceStatus(state, addon.opportunities, scope, W.money)
        tsm(price)
        leveling(fit)
    end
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

function W.sheet(parent)
    local sheet = W.box(parent, 8, 10, 784, 473)
    sheet:SetFrameLevel(parent:GetFrameLevel() + 12)
    local surface = sheet:CreateTexture(nil, "BORDER")
    surface:SetPoint("TOPLEFT", 5, -5)
    surface:SetPoint("BOTTOMRIGHT", -5, 5)
    surface:SetColorTexture(0.055, 0.045, 0.04, 1)
    sheet:EnableMouse(true)
    sheet:Hide()
    return sheet
end

function W.page(parent)
    local page = CreateFrame("Frame", nil, parent)
    page:SetAllPoints()
    page:Hide()
    return page
end

function W.pager(parent, rows, display)
    local page = 1
    local back = W.button(parent, 26, 429, 92, "Previous", function()
        page = page - 1
        display()
    end)
    local label = W.text(parent, 120, 435, 98)
    label:SetJustifyH("CENTER")
    local forward = W.button(parent, 220, 429, 92, "Next", function()
        page = page + 1
        display()
    end)
    return function(count, reset)
        local pages = math.max(1, math.ceil(count / rows))
        page = reset and 1 or math.max(1, math.min(page, pages))
        label:SetText(("Page %d / %d"):format(page, pages))
        back:SetEnabled(page > 1)
        forward:SetEnabled(page < pages)
        return (page - 1) * rows
    end
end

function W.money(value, size)
    if not value then
        return "—"
    end
    local prefix = value < 0 and "-" or ""
    return prefix .. C_CurrencyInfo.GetCoinTextureString(math.abs(value), size or 11)
end

function W.gain(value, size)
    if not value then
        return "—"
    end
    return (value < 0 and "|cffff8070" or "|cff70ef65+") .. W.money(value, size) .. "|r"
end

-- Rows and the selected item heading use the same link and tooltip behavior.
function W.itemButton(parent, selectItem)
    local button = CreateFrame("Button", nil, parent)
    button:SetScript("OnClick", function(self)
        if self.item and IsShiftKeyDown and IsShiftKeyDown() then
            addon.browseLink(self.item.link)
        elseif selectItem then
            selectItem()
        end
    end)
    local function showTooltip(self)
        local item = self.item
        if not item or not item.link:find("item:", 1, true) then
            return
        end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetHyperlink(item.link)
        for _, line in ipairs(addon.marketLines(item.link, W.money) or {}) do
            GameTooltip:AddLine(line)
        end
        if self.mode == "suffix" then
            for _, line in ipairs(addon.suffixLines(item, W.money, self.guideContext)) do
                GameTooltip:AddLine(line, 1, 0.82, 0, true)
            end
            if self.canAppraise then
                GameTooltip:AddLine("Double-click to appraise this roll.", 1, 0.82, 0)
            end
        end
        GameTooltip:AddLine("Shift-click to search the auction house.", 1, 0.82, 0)
        GameTooltip:Show()
    end
    button:SetScript("OnEnter", showTooltip)
    local function hideTooltip(self)
        if GameTooltip and GameTooltip:IsOwned(self) then
            GameTooltip:Hide()
        end
    end
    button:SetScript("OnLeave", hideTooltip)
    button:SetScript("OnHide", hideTooltip)
    function button:ShowItem(item, mode, guideContext)
        self.guideContext = guideContext
        -- Scrolling or a new scan can replace an item while the cursor is still.
        if self.item ~= item or self.mode ~= mode then
            hideTooltip(self)
        elseif item and GameTooltip and GameTooltip:IsOwned(self) then
            -- A scan can reprice an existing row in place.
            showTooltip(self)
        end
        self.item, self.mode = item, mode
    end
    return button
end
