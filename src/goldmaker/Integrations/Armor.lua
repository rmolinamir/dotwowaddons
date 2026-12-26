local _, addon = ...

-- Compare localized names, never assume a bonus ID means the same stat on two base items.
function addon.armorGroup(link)
    if not link or not C_Item or not C_Item.GetItemInfoInstant then
        return
    end
    local id, _, _, _, _, class, subclass = C_Item.GetItemInfoInstant(link)
    if class ~= 4 or not subclass or subclass < 1 or subclass > 4 then
        return
    end
    local base = C_Item.GetItemInfo(id)
    local name = link:match("|h%[(.-)%]|h")
    if not base or not name or name:sub(1, #base + 1) ~= base .. " " then
        return
    end
    return tostring(subclass) .. "/" .. name:sub(#base + 2)
end
