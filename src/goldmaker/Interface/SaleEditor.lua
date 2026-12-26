local _, addon = ...
local W = addon.widgets
function addon.saleEditor(f, state)
    local editor = W.box(f, 0, 0, 730, 500, false)
    f.editor = editor
    editor:SetFrameLevel(f:GetFrameLevel() + 12)
    local surface = editor:CreateTexture(nil, "BORDER")
    surface:SetPoint("TOPLEFT", 5, -5)
    surface:SetPoint("BOTTOMRIGHT", -5, 5)
    surface:SetColorTexture(0.055, 0.045, 0.04, 1)
    editor:EnableMouse(true)
    editor:Hide()
    W.text(editor, 48, 70, 620, "GameFontNormalLarge"):SetText("Record a missing sale")
    local target = W.text(editor, 48, 113, 620, "GameFontHighlightLarge")
    W.text(editor, 48, 157, 620)
        :SetText(
            "Only enter a completed sale that is missing from My sales. Enter the gross price before fees."
        )
    W.text(editor, 48, 200, 120, "GameFontNormal"):SetText("Gold")
    W.text(editor, 200, 200, 90, "GameFontNormal"):SetText("Silver")
    W.text(editor, 320, 200, 90, "GameFontNormal"):SetText("Copper")
    local gold = W.number(editor, 48, 224, 120, 7)
    local silver = W.number(editor, 200, 224, 90, 2)
    local copper = W.number(editor, 320, 224, 90, 2)
    local hint = W.text(editor, 48, 269, 620)
    local pending
    local record = W.button(f, 471, 419, 136, "Record sale", function()
        pending = state.selected
        if not pending then
            return
        end
        target:SetText(pending.link)
        for _, box in ipairs({ gold, silver, copper }) do
            box:SetText("")
        end
        hint:SetText("Record in " .. addon.market().house .. " for today.")
        editor:Show()
        gold:SetFocus()
    end)
    W.button(editor, 48, 308, 100, "Save", function()
        local amount = (tonumber(gold:GetText()) or 0) * 10000
            + (tonumber(silver:GetText()) or 0) * 100
            + (tonumber(copper:GetText()) or 0)
        if amount <= 0 or amount > 100000000000 then
            hint:SetText("Enter a positive sale price up to 10,000,000 gold.")
            return
        end
        if not pending then
            return
        end
        addon.manualSale(addon.market(), pending.key, amount, pending.link)
        pending = nil
        editor:Hide()
        f:Refresh("sales")
    end)
    W.button(editor, 158, 308, 100, "Cancel", function()
        pending = nil
        editor:Hide()
        f:Refresh()
    end)
    editor:SetScript("OnHide", function()
        pending = nil
    end)
    return editor, record
end
