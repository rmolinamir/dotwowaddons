local _, addon = ...

local profiles = {}
addon.loadGearCatalog(function(key, level, equipLevel, slot, stat, profile)
    profile.level, profile.equipLevel = level, equipLevel
    profile.slot, profile.stat = slot, stat
    profiles[key] = profile
end)

-- Relative spell bonus on ten verified level 60 bases. Each weight is in
-- hundredths of a point of general spell power. See GEAR-DEMAND.md.
local weights = {
    [12761] = { Affliction = 99, ["Shadow Priest"] = 100 },
    [12758] = { ["Frost Mage"] = 100 },
    [12757] = { ["Fire Mage"] = 86 },
}

local function compareMagic(id, damage, power)
    local key = id .. ":12734"
    for bonus, specs in pairs(weights) do
        local school = profiles[id .. ":" .. bonus]
        school.magic = { key = key, power = power, damage = damage, weights = specs }
        -- Two general spell power rolls have no guide entry of their own.
        profiles[key] = profiles[key]
            or {
                level = school.level,
                equipLevel = school.equipLevel,
                slot = school.slot,
                stat = "+" .. power .. " spell power",
                fit = "Mage / Warlock / Shadow Priest",
            }
    end
end

compareMagic(15283, 13, 11)
compareMagic(10250, 40, 33)
compareMagic(10253, 30, 25)
compareMagic(10249, 21, 18)
compareMagic(10246, 41, 34)
compareMagic(10251, 30, 25)
compareMagic(10144, 29, 23)
compareMagic(10141, 40, 33)
compareMagic(10247, 30, 25)
compareMagic(15941, 23, 19)

function addon.gearProfile(key)
    return profiles[key]
end
