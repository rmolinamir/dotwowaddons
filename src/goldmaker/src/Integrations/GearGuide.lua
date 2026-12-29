local _, addon = ...

-- Curated Forever 1.60.1 records. Sources and update checks live in
-- docs/goldmaker/GEAR-DEMAND.md. Level is the guide bracket, not the equip level.
local profiles = {}
local function register(id, bonus, level, slot, stat, pick, alternate)
    local key = id .. ":" .. bonus
    local profile = { level = level, slot = slot, stat = stat, pick = pick, alternate = alternate }
    profiles[key] = profile
    return profile
end

local frost, healing, power, tiger, gorilla = 12758, 12735, 12733, 12727, 12723
local shadow, fire, magic = 12761, 12757, 12734
local casters = "Warlock / Shadow Priest"

-- Each weight is in hundredths of a point of general spell power.
local shadowWeights = { Affliction = 99, ["Shadow Priest"] = 100 }
local frostWeights = { ["Frost Mage"] = 100 }
local fireWeights = { ["Fire Mage"] = 86 }

local function preference(spec, firstChoice)
    if firstChoice then
        return spec, nil
    end
    return nil, spec
end

local function casterItem(id, slot, damage, spellPower, frostPick, firePick, shadowPick, shadowAlt)
    local magicKey = id .. ":" .. magic
    local all = register(id, magic, 60, slot, "+" .. spellPower .. " spell power")
    all.fit = "Mage / Warlock / Shadow Priest"
    local function school(bonus, name, weights, pick, alt)
        local profile = register(id, bonus, 60, slot, "+" .. damage .. " " .. name, pick, alt)
        profile.magic = { key = magicKey, power = spellPower, damage = damage, weights = weights }
    end
    school(shadow, "Shadow", shadowWeights, shadowPick, shadowAlt)
    school(frost, "Frost", frostWeights, preference("Frost Mage", frostPick))
    school(fire, "Fire", fireWeights, preference("Fire Mage", firePick))
end

-- Base, slot, school damage, Magic power, Frost pick, Fire pick, Shadow picks and alternatives.
casterItem(15283, "Wand", 13, 11, true, false, nil, casters)
casterItem(10250, "Head", 40, 33, true, false, casters)
casterItem(10253, "Shoulders", 30, 25, false, false, casters)
casterItem(10249, "Back", 21, 18, true, false, "Warlock", "Shadow Priest")
casterItem(10246, "Chest", 41, 34, false, false, nil, casters)
casterItem(10251, "Hands", 30, 25, false, false, nil, casters)
casterItem(10144, "Waist", 29, 23, false, false, "Shadow Priest", "Warlock")
casterItem(10141, "Legs", 40, 33, true, true, casters)
casterItem(10247, "Feet", 30, 25, true, false, casters)
casterItem(15941, "Off-hand", 23, 19, false, false, nil, casters)

local function cloth(id, level, slot, frostPower, healPower, healingPick)
    register(id, frost, level, slot, "+" .. frostPower .. " Frost", "Frost Mage")
    register(id, healing, level, slot, "+" .. healPower .. " healing", preference("Holy Priest", healingPick))
end

cloth(10057, 50, "Chest", 34, 53)
cloth(10096, 50, "Wrist", 19, 29)
cloth(10175, 50, "Head", 34, 53)
cloth(10172, 50, "Shoulders", 26, 40)
cloth(10098, 50, "Back", 19, 29)
cloth(14304, 50, "Waist", 26, 40)
cloth(14295, 50, "Legs", 34, 53)
cloth(10179, 50, "Feet", 24, 37)
cloth(7525, 40, "Wrist", 14, 22, true)
cloth(7524, 40, "Back", 14, 22, true)
cloth(9912, 40, "Shoulders", 20, 31, true)
cloth(7332, 40, "Chest", 27, 42)
cloth(14257, 40, "Legs", 27, 42, true)
cloth(7522, 40, "Feet", 20, 31)
cloth(9906, 40, "Waist", 20, 31)
register(5216, healing, 40, "Wand", "+13 healing", "Holy Priest")
register(5216, frost, 40, "Wand", "+9 Frost", nil, "Frost Mage")
register(15279, frost, 50, "Wand", "+10 Frost", nil, "Frost Mage")

register(11980, tiger, 60, "Ring", "+11 Str / Agi", "Feral Druid")
register(15941, tiger, 60, "Off-hand", "+11 Str / Agi", "Feral Druid")
register(10151, tiger, 60, "Chest", "+19 Str / Agi", nil, "Feral Druid")
register(10147, tiger, 60, "Wrist", "+10 Str / Agi", nil, "Feral Druid")
register(10152, tiger, 60, "Legs", "+19 Str / Agi", nil, "Feral Druid")
register(15435, tiger, 60, "Feet", "+14 Str / Agi", nil, "Feral Druid")
register(10187, power, 50, "Head", "+48 attack power", "Combat Rogue")
register(10070, power, 50, "Chest", "+48 attack power", "Combat Rogue")
register(10110, power, 50, "Hands", "+36 attack power", "Combat Rogue")
register(15186, power, 50, "Legs", "+48 attack power", "Combat Rogue")
register(12023, tiger, 40, "Neck", "+7 Str / Agi", "Arms Warrior")
register(7524, tiger, 40, "Back", "+7 Str / Agi", "Arms Warrior")
register(9933, tiger, 40, "Legs", "+13 Str / Agi", nil, "Arms Warrior")
register(12023, gorilla, 40, "Neck", "+7 Str / Int", "Retribution Paladin")
register(11973, gorilla, 40, "Ring", "+7 Str / Int", "Retribution Paladin")

function addon.gearProfile(key)
    return profiles[key]
end
