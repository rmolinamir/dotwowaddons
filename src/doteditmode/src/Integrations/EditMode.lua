local _, addon = ...
local supported = {
    PlayerFrame = true,
    TargetFrame = true,
    FocusFrame = true,
    MinimapCluster = true,
    BuffFrame = true,
    DebuffFrame = true,
}

local function editable(frame, root)
    return frame
        and supported[frame:GetName()]
        and frame:GetParent() == root
        and not frame.isManagedFrame
        and not frame.isBottomManagedFrame
        and not frame.isRightManagedFrame
        and not frame.isPlayerFrameBottomManagedFrame
        and not frame.alwaysUseTopLeftAnchor
        and not frame.alwaysUseTopRightAnchor
        and not frame.breakSnappedFramesOnSave
        and frame:GetNumPoints() == 1
end

local function matches(info, target)
    return info
        and info.relativeTo == "UIParent"
        and info.point == target.from
        and info.relativePoint == target.to
        and math.abs(info.offsetX - target.x) < 0.1
        and math.abs(info.offsetY - target.y) < 0.1
end

function addon.newEditMode(manager, dialog, root, locked)
    local client = {}

    function client:read()
        if
            locked()
            or not dialog:IsVisible()
            or not manager:IsEditModeActive()
            or manager:IsEditModeLocked()
            or manager.overrideLayoutInfo
            or manager.layoutApplyInProgress
        then
            return
        end
        local frame = dialog.attachedToSystem
        if not editable(frame, root) then
            return
        end
        local layout = manager:GetActiveLayoutInfo()
        local record = manager:GetActiveLayoutSystemInfo(frame.system, frame.systemIndex)
        if
            not layout
            or not record
            or not record.anchorInfo
            or record.anchorInfo2
            or record ~= frame.systemInfo
            or manager:GetRegisteredSystemFrame(frame.system, frame.systemIndex) ~= frame
        then
            return
        end
        local from, relative, to, x, y = frame:GetPoint(1)
        if relative ~= root or not addon.anchor.names[from] or not addon.anchor.names[to] then
            return
        end
        local scale = frame:GetScale()
        local left, bottom = frame:GetLeft(), frame:GetBottom()
        if not left or not bottom or scale <= 0 or frame:GetWidth() <= 0 or frame:GetHeight() <= 0 then
            return
        end
        return {
            frame = frame,
            record = record,
            layout = layout,
            preset = manager:IsActiveLayoutPreset(),
            pending = frame:HasActiveChanges(),
            from = from,
            to = to,
            scale = scale,
            x = x * scale,
            y = y * scale,
            left = left * scale,
            bottom = bottom * scale,
            width = frame:GetWidth() * scale,
            height = frame:GetHeight() * scale,
            screenWidth = root:GetWidth(),
            screenHeight = root:GetHeight(),
        }
    end

    -- The manager converts the raw frame offsets back to UI units. It owns
    -- the pending edit, dirty flags and the player's Save and Revert actions.
    local function place(frame, scale, point)
        frame:ClearAllPoints()
        frame:SetPoint(point.from, root, point.to, point.x / scale, point.y / scale)
        manager:OnSystemPositionChange(frame)
    end

    function client:preview(selection, target)
        if locked() then
            return false, "Finish combat before editing."
        end
        local frame = selection.frame
        local ok = pcall(place, frame, selection.scale, target)
        if ok and matches(selection.record.anchorInfo, target) then
            return true
        end
        if not locked() and manager:GetActiveLayoutInfo() == selection.layout then
            pcall(place, frame, selection.scale, selection)
        end
        return false, "Position rejected. Check the frame before saving."
    end

    return client
end
