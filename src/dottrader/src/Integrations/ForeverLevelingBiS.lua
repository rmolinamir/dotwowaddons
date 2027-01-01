local _, addon = ...
local ports = {}
addon.levelingBiS = ports

-- https://github.com/thunder426/ForeverLevelingBiS-API
-- ScoreItem uses the seller's configured specs. Only request public model
-- weights for the named buyer, level and weapon setup.
local function provider()
    local api = _G.ForeverLevelingBiS_API
    if
        type(api) == "table"
        and type(api.version) == "number"
        and api.version >= 2
        and type(api.GetSpecs) == "function"
        and type(api.GetWeights) == "function"
    then
        return api
    end
end

function ports.ready()
    return provider() ~= nil
end

function ports.specs(class)
    local api = provider()
    if api then
        local ok, specs = pcall(api.GetSpecs, class)
        if ok and type(specs) == "table" then
            return specs
        end
    end
end

function ports.weights(class, spec, level, setup)
    local api = provider()
    if not api then
        return
    end
    local ok, weights, info = pcall(api.GetWeights, class, spec, level, setup)
    if not ok or type(weights) ~= "table" or type(info) ~= "table" then
        return
    end
    if info.profile or info.source ~= "model" then
        return
    end
    if info.fromLevel and not (type(info.fromLevel) == "number" and info.fromLevel <= level) then
        return
    end
    if info.toLevel and not (type(info.toLevel) == "number" and info.toLevel >= level) then
        return
    end
    for _, weight in pairs(weights) do
        if type(weight) == "number" and weight > 0 and weight < math.huge then
            return weights
        end
    end
end

local armorSlots = {
    INVTYPE_HEAD = "Head",
    INVTYPE_SHOULDER = "Shoulders",
    INVTYPE_CHEST = "Chest",
    INVTYPE_ROBE = "Chest",
    INVTYPE_WRIST = "Wrist",
    INVTYPE_HAND = "Hands",
    INVTYPE_WAIST = "Waist",
    INVTYPE_LEGS = "Legs",
    INVTYPE_FEET = "Feet",
}

local accessories = {
    INVTYPE_CLOAK = "Back",
    INVTYPE_FINGER = "Ring",
    INVTYPE_NECK = "Neck",
    INVTYPE_TRINKET = "Trinket",
    INVTYPE_HOLDABLE = "Off-hand",
}

-- Keep slot and armor proficiency separate. Cloaks can have the cloth
-- subclass. Wands share a ranged slot with weapons for other classes.
local function equipment(equip, class, subclass)
    if class == 2 and subclass == 19 and (equip == "INVTYPE_RANGEDRIGHT" or equip == "INVTYPE_RANGED") then
        return "Wand"
    end
    if class ~= 4 or not subclass then
        return
    end
    if equip == "INVTYPE_SHIELD" and subclass == 6 then
        return "Shield"
    end
    if accessories[equip] and (subclass == 0 or subclass == 1) then
        return accessories[equip]
    end
    if armorSlots[equip] and subclass >= 1 and subclass <= 4 then
        return armorSlots[equip], subclass
    end
end

-- Forever reports healing, damage, general spell power and school bonuses
-- separately. Raw ratings cannot substitute for the model's percent weights.
local statKeys = {
    ITEM_MOD_STRENGTH_SHORT = { "str", "Str" },
    ITEM_MOD_AGILITY_SHORT = { "agi", "Agi" },
    ITEM_MOD_STAMINA_SHORT = { "sta", "Sta" },
    ITEM_MOD_INTELLECT_SHORT = { "int", "Int" },
    ITEM_MOD_SPIRIT_SHORT = { "spi", "Spi" },
    ITEM_MOD_ATTACK_POWER_SHORT = { "atkpwr", "AP" },
    ITEM_MOD_RANGED_ATTACK_POWER_SHORT = { "rgdatkpwr", "ranged AP" },
    ITEM_MOD_FERAL_ATTACK_POWER_SHORT = { "feratkpwr", "feral AP" },
    ITEM_MOD_MANA_REGENERATION_SHORT = { "manargn", "MP5" },
    ITEM_MOD_SPELL_POWER_SHORT = { "splpwr", "spell power" },
    ITEM_MOD_SPELL_DAMAGE_DONE_SHORT = { "spldmg", "spell damage" },
    ITEM_MOD_SPELL_HEALING_DONE_SHORT = { "splheal", "healing" },
    ITEM_MOD_ARCANE_DAMAGE_DONE_SHORT = { "arcsplpwr", "Arcane" },
    ITEM_MOD_FIRE_DAMAGE_DONE_SHORT = { "firsplpwr", "Fire" },
    ITEM_MOD_FROST_DAMAGE_DONE_SHORT = { "frosplpwr", "Frost" },
    ITEM_MOD_HOLY_DAMAGE_DONE_SHORT = { "holsplpwr", "Holy" },
    ITEM_MOD_NATURE_DAMAGE_DONE_SHORT = { "natsplpwr", "Nature" },
    ITEM_MOD_SHADOW_DAMAGE_DONE_SHORT = { "shasplpwr", "Shadow" },
}

local function readItem(link)
    local _, _, _, _, level, _, _, _, equip, _, _, class, subclass = C_Item.GetItemInfo(link)
    local slot, armor = equipment(equip, class, subclass)
    if not slot or type(level) ~= "number" or level < 1 or level > 60 or level % 1 ~= 0 then
        return
    end
    local raw = C_Item.GetItemStats(link)
    if type(raw) ~= "table" then
        return
    end
    local stats, labels = {}, {}
    for key, value in pairs(raw) do
        -- Base armor and shield block cannot distinguish rolls on the same item.
        if key ~= "RESISTANCE0_NAME" and key ~= "ITEM_MOD_BLOCK_VALUE" then
            local stat = statKeys[key]
            if not stat or type(value) ~= "number" or not (value > 0 and value < math.huge) then
                return
            end
            stats[stat[1]] = value
            labels[#labels + 1] = "+" .. value .. " " .. stat[2]
        end
    end
    if #labels > 0 then
        table.sort(labels)
        return { level = level, slot = slot, armor = armor, stats = stats, stat = table.concat(labels, " / ") }
    end
end

function ports.item(link)
    if not (provider() and C_Item and C_Item.GetItemInfo and C_Item.GetItemStats) then
        return
    end
    local key = addon.variant(link)
    if key and key:match("^%d+:%d+$") then
        local ok, item = pcall(readItem, link)
        if ok then
            return item
        end
    end
end
