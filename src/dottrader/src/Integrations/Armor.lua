local _, addon = ...

-- Forever ItemClass, ItemArmorSubclass and ItemWeaponSubclass. Keep numeric
-- armor prefixes compatible with saved sales and give wands a separate key.
local function prefix(class, subclass)
    if class == 4 and subclass and subclass >= 1 and subclass <= 4 then
        return tostring(subclass)
    end
    if class == 2 and subclass == 19 then
        return "weapon:19"
    end
end

-- Compare localized names, never assume a bonus ID means the same stat on two base items.
function addon.armorGroup(link)
    if not link or not C_Item or not C_Item.GetItemInfoInstant or not C_Item.GetItemInfo then
        return
    end
    local id, _, _, _, _, class, subclass = C_Item.GetItemInfoInstant(link)
    local group = prefix(class, subclass)
    if not id or not group then
        return
    end
    local base = C_Item.GetItemInfo(id)
    local name = link:match("|h%[(.-)%]|h")
    if not base or not name or #name <= #base + 1 or name:sub(1, #base + 1) ~= base .. " " then
        return
    end
    return group .. "/" .. name:sub(#base + 2)
end
