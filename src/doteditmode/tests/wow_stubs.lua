-- Minimal native manager. The shared harness owns the actual panel widgets.
ui = assert(loadfile("packages/test-kit/src/widgets.lua"))()
local widget = getmetatable(UIParent).__index
function widget:SetHighlightTexture(texture)
    self.highlight = texture
end
function widget:RegisterEvent(event)
    eventFrame = self
    self.listening = self.listening or {}
    self.listening[event] = true
end
function widget:UnregisterEvent(event)
    self.listening[event] = nil
end

function send(event)
    if eventFrame.listening[event] then
        eventFrame.scripts.OnEvent(eventFrame, event)
    end
end

function hooksecurefunc(object, key, hook)
    local original = assert(object[key])
    object[key] = function(...)
        original(...)
        hook(...)
    end
end

combat = false
function InCombatLockdown()
    return combat
end

local function constant(n)
    return function()
        return n
    end
end

UIParent.GetWidth = constant(1000)
UIParent.GetHeight = constant(800)
dialog = CreateFrame("Frame", nil, UIParent)
dialog.GetBottom = constant(350)
dialog.GetTop = constant(580)
dialog.GetLeft = constant(250)
function dialog:UpdateDialog() end

frame = CreateFrame("Frame", nil, UIParent)
frame.system, frame.systemIndex = 3, 1
frame.name = "PlayerFrame"
frame.GetLeft = constant(40)
frame.GetBottom = constant(120)
frame.GetWidth = constant(160)
frame.GetHeight = constant(80)
frame.GetScale = constant(0.75)
frame.GetNumPoints = constant(1)
function frame:GetName()
    return self.name
end
function frame:GetParent()
    return self.parent
end
function frame:GetPoint()
    return unpack(self.anchor)
end
function frame:HasActiveChanges()
    return self.pending
end
function frame:ClearAllPoints()
    self.anchor = {}
end

frame:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", 40, 120)
frame.systemInfo = {
    anchorInfo = {
        point = "BOTTOMLEFT",
        relativePoint = "BOTTOMLEFT",
        relativeTo = "UIParent",
        offsetX = 30,
        offsetY = 90,
    },
}
dialog.attachedToSystem = frame
manager = {
    IsEditModeActive = constant(true),
    IsEditModeLocked = constant(false),
    IsActiveLayoutPreset = constant(false),
    GetActiveLayoutInfo = constant({}),
    GetActiveLayoutSystemInfo = constant(frame.systemInfo),
    GetRegisteredSystemFrame = constant(frame),
    changes = 0,
}
function manager:SaveLayouts()
    frame.pending = false
end
function manager:UpdateLayoutInfo() end
function manager:OnSystemPositionChange(f)
    self.changes = self.changes + 1
    local point, relative, to, x, y = f:GetPoint(1)
    assert(relative == UIParent)
    f.systemInfo.anchorInfo = {
        point = point,
        relativeTo = "UIParent",
        relativePoint = to,
        offsetX = x * f:GetScale(),
        offsetY = y * f:GetScale(),
    }
    f.pending = true
    dialog:UpdateDialog(f)
end

local loadAddon = dofile("packages/test-kit/src/manifest.lua")
addon = loadAddon("doteditmode", loadfile)
function loadEditMode()
    EditModeManagerFrame, EditModeSystemSettingsDialog = manager, dialog
    send("ADDON_LOADED")
end

function typeOffset(index, value)
    local box = ui.fields[index]
    box:SetText(value)
    box.scripts.OnTextChanged(box, true)
end
