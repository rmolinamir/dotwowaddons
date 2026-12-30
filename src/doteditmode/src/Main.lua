local _, addon = ...
local events = CreateFrame("Frame")
local editor

local function connect()
    local dialog, manager = EditModeSystemSettingsDialog, EditModeManagerFrame
    if
        editor
        or not dialog
        or not manager
        or not dialog.UpdateDialog
        or not manager.OnSystemPositionChange
    then
        return
    end
    local view = addon.newPanel(dialog, UIParent)
    local client = addon.newEditMode(manager, dialog, UIParent, InCombatLockdown)
    editor = addon.newEditor(client, view)
    view:bind(editor)

    local function refresh()
        editor:refresh()
        if dialog:IsVisible() then
            view:dock()
        end
    end
    dialog:HookScript("OnShow", refresh)
    dialog:HookScript("OnHide", function()
        editor:close()
    end)
    dialog:HookScript("OnDragStop", function()
        view:dock()
    end)
    hooksecurefunc(dialog, "UpdateDialog", function(_, frame)
        if frame == dialog.attachedToSystem then
            refresh()
        end
    end)
    hooksecurefunc(manager, "UpdateLayoutInfo", refresh)
    hooksecurefunc(manager, "SaveLayouts", refresh)
    events:UnregisterEvent("ADDON_LOADED")
    events:UnregisterEvent("PLAYER_LOGIN")
    events:RegisterEvent("PLAYER_REGEN_DISABLED")
    events:RegisterEvent("PLAYER_REGEN_ENABLED")
    events:RegisterEvent("DISPLAY_SIZE_CHANGED")
    events:RegisterEvent("UI_SCALE_CHANGED")
    events:SetScript("OnEvent", function(_, event)
        if event == "PLAYER_REGEN_DISABLED" then
            editor:close()
        elseif dialog:IsVisible() then
            refresh()
        end
    end)
    refresh()
end

events:RegisterEvent("ADDON_LOADED")
events:RegisterEvent("PLAYER_LOGIN")
events:SetScript("OnEvent", connect)
connect()
