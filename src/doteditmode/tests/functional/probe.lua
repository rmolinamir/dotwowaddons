local manager = EditModeManagerFrame
local dialog = EditModeSystemSettingsDialog

local function panel()
    for _, child in ipairs({ dialog:GetChildren() }) do
        for _, region in ipairs({ child:GetRegions() }) do
            if region.GetText and region:GetText() == "Alignment" then
                return child
            end
        end
    end
end

local function position(frame)
    local x, y = UIParent:GetCenter()
    local scale = frame:GetScale()
    return ("%.2f %.2f"):format(frame:GetLeft() * scale - x, frame:GetTop() * scale - y)
end

function DotAlignRead()
    local sheet = panel()
    local selected = dialog.attachedToSystem
    if not sheet or not sheet:IsVisible() or not selected then
        return "hidden"
    end
    local result = { selected:GetName() }
    for _, r in ipairs({ sheet:GetRegions() }) do
        if r.GetText and r:GetText() then
            table.insert(result, r:GetText())
        end
    end
    for _, control in ipairs({ sheet:GetChildren() }) do
        if control:GetObjectType() == "EditBox" then
            table.insert(result, control:GetText())
        elseif control.GetText and control:GetText() == "Apply" then
            table.insert(result, control:IsEnabled() and "ready" or "disabled")
        end
    end
    local a = selected.systemInfo.anchorInfo
    table.insert(result, ("anchor %s %s %.2f %.2f"):format(a.point, a.relativePoint, a.offsetX, a.offsetY))
    table.insert(result, "corner " .. position(selected))
    return table.concat(result, " ~ ")
end

function DotAlignSaved()
    local ratio = UIParent:GetWidth() / UIParent:GetHeight()
    local saved = manager:GetActiveLayoutInfo()
    local a = manager:GetActiveLayoutSystemInfo(PlayerFrame.system, PlayerFrame.systemIndex).anchorInfo
    return ("%.2f %s %s %s ~ corner %s"):format(
        ratio,
        saved.layoutName,
        a.point,
        a.relativePoint,
        position(PlayerFrame)
    )
end

function DotAlignBounds()
    local sheet = panel()
    local rx, ry = dialog.Buttons.RevertChangesButton:GetCenter()
    local sx, sy = manager.SaveChangesButton:GetCenter()
    return table.concat({
        UIParent:GetWidth(),
        UIParent:GetHeight(),
        sheet:GetLeft(),
        sheet:GetTop(),
        dialog:GetLeft(),
        dialog:GetTop(),
        dialog:GetWidth(),
        dialog:GetBottom(),
        rx,
        ry,
        sx,
        sy,
    }, " ")
end

function DotAlignProbe(id, read)
    print("DA_RESULT" .. id, read(), "DA_END" .. id)
end
