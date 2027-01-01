local addonName, addon = ...

-- WoW reads the save named after the install folder before ADDON_LOADED.
-- A copied save still assigns the previous global.
function addon.importLegacyMarkets()
    if dottraderDB == nil and type(_G.goldmakerDB) == "table" then
        dottraderDB = _G.goldmakerDB
        return true
    end
    return false
end

-- OptionalDeps loads the previous install first when both are enabled.
-- Leave its commands and auction events in charge until the player exits WoW.
function addon.deferToLegacyInstall(events)
    if not (C_AddOns and C_AddOns.IsAddOnLoaded and C_AddOns.IsAddOnLoaded("goldmaker")) then
        return false
    end
    events:SetScript("OnEvent", function(_, _, name)
        if name ~= addonName then
            return
        end
        events:SetScript("OnEvent", nil)
        local message = "Both versions are enabled."
        if addon.importLegacyMarkets() then
            -- Share the table until logout so later activity is included in the new save.
            message = "Your previous history will transfer on logout."
        elseif dottraderDB ~= nil then
            message = "The new install already has data. The two histories will stay separate."
        end
        print("dottrader: " .. message .. " Exit WoW and move Interface/AddOns/goldmaker out of AddOns.")
    end)
    return true
end
