local _, addon = ...

-- Maximum armor tier (cloth through plate) and default PvE setups. Only
-- request known setups. Unknown ones can silently return fallback weights.
local classes = {
    MAGE = { armor = 1, arcane = "twohand", fire = "twohand", frost = "twohand" },
    PRIEST = { armor = 1, discipline = "twohand", holy = "twohand", shadow = "twohand" },
    WARLOCK = { armor = 1, affliction = "twohand", demonology = "twohand", destruction = "twohand" },
    DRUID = { armor = 2, balance = "twohand", feral = "twohand", bear = "twohand", restoration = "twohand" },
    ROGUE = { armor = 2, assassination = "dualwield", combat = "dualwield", subtlety = "dualwield" },
    HUNTER = {
        armor = 3,
        beastmastery = "twohand",
        marksmanship = "twohand",
        survival = "twohand",
        survivalmelee = "twohand",
    },
    SHAMAN = { armor = 3, elemental = "held", enhancement = "twohand", restoration = "held" },
    WARRIOR = { armor = 4, arms = "twohand", fury = "dualwield", protection = "shield" },
    PALADIN = { armor = 4, holy = "held", protection = "shield", retribution = "twohand" },
}

local names = { beastmastery = "Beast Mastery", survivalmelee = "Melee Survival" }

-- GetSpecs also lists named builds. Their end-game weights are returned
-- even below the build's starting level. Use only eligible PvE setups.
local builds = {
    shockadin = { parent = "retribution", name = "Shockadin", level = 30 },
    survivalweave = { parent = "survival", name = "Melee Weave", level = 60 },
    combatvenom = { parent = "combat", name = "Combat Venom", level = 60 },
    hemosealfate = { parent = "subtlety", name = "Hemo Seal Fate", level = 60 },
    arcanefire = { parent = "arcane", name = "Arcane Fire", level = 60 },
    frostfire = { parent = "fire", name = "Frostfire", level = 60 },
    firebrand = { parent = "demonology", name = "Fire Brand", level = 60 },
}

local function title(key)
    return names[key] or key:lower():gsub("^%l", string.upper)
end

local function wearable(item, class, tier)
    if item.slot == "Wand" then
        return tier == 1
    elseif item.slot == "Shield" then
        return class == "WARRIOR" or class == "PALADIN" or class == "SHAMAN"
    elseif item.slot == "Off-hand" then
        return tier == 1 or class == "DRUID" or class == "PALADIN" or class == "SHAMAN"
    end
    if tier >= 3 and item.level < 40 then
        tier = tier - 1
    end
    return not item.armor or item.armor <= tier
end

local function weaponSetup(item, class, spec)
    local rules = classes[class]
    if not rules then
        return
    end
    local setup = rules[spec]
    if type(setup) ~= "string" then
        return
    end
    if item.slot == "Off-hand" or item.slot == "Shield" then
        if class == "SHAMAN" and spec == "enhancement" then
            return "shield"
        elseif item.slot == "Shield" then
            return (setup == "held" or setup == "shield") and setup or nil
        elseif rules.armor == 1 or class == "DRUID" or setup == "held" then
            return "held"
        end
        return
    end
    if spec == "fury" and item.level < 20 then
        return "twohand"
    end
    return setup
end

local function addBuild(ports, item, class, spec, models, buyers)
    local build = builds[spec]
    if build and item.level < build.level then
        return
    end
    local setup = weaponSetup(item, class, build and build.parent or spec)
    if not setup then
        return
    end
    local label = (build and build.name or title(spec)) .. " " .. title(class)
    local key = label .. setup
    if models[key] == nil then
        local weights = ports.weights(class, spec, item.level, setup)
        models[key] = weights and { label = label, weights = weights } or false
    end
    if models[key] then
        buyers[#buyers + 1] = models[key]
    end
end

-- A scan shares the eligible builds by level and equipment category. Even
-- unavailable profiles are cached, but a fresh search can retry them.
local function eligible(ports, item, cache)
    cache.gearModels = cache.gearModels or { specs = {} }
    local models = cache.gearModels
    models[item.level] = models[item.level] or { slots = {}, builds = {} }
    local level = models[item.level]
    local category = item.armor or item.slot
    if level.slots[category] then
        return level.slots[category]
    end

    local buyers = {}
    for class, rules in pairs(classes) do
        if wearable(item, class, rules.armor) then
            models.specs[class] = models.specs[class] or ports.specs(class) or {}
            for _, spec in ipairs(models.specs[class]) do
                addBuild(ports, item, class, spec, level.builds, buyers)
            end
        end
    end
    table.sort(buyers, function(a, b)
        return a.label < b.label
    end)
    level.slots[category] = buyers
    return buyers
end

local function score(stats, weights)
    local total, relevant = 0, false
    for key, amount in pairs(stats) do
        local weight = weights[key] or 0
        if type(weight) ~= "number" then
            return
        end
        total = total + amount * weight
        -- Stamina contributes to a build's score but cannot identify a buyer on its own.
        if key ~= "sta" and weight > 0 then
            relevant = true
        end
    end
    if relevant and total > 0 and total < math.huge then
        return total
    end
end

function addon.newGearFit(ports)
    return function(link, cache)
        local item = ports.item(link)
        if not item then
            return
        end
        local labels, scores = {}, {}
        local buyers = eligible(ports, item, cache or {})
        for _, buyer in ipairs(buyers) do
            local points = score(item.stats, buyer.weights)
            if points then
                labels[#labels + 1] = buyer.label
                scores[buyer.label] = points
            end
        end
        if #labels > 0 then
            return {
                level = item.level,
                slot = item.slot,
                stat = item.stat,
                fit = table.concat(labels, " / "),
                scores = scores,
            },
                true
        end
        return nil, #buyers > 0
    end
end
