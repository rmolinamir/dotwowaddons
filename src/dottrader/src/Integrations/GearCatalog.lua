local _, addon = ...

-- Forever 1.60.1.71619. See docs/dottrader/GEAR-SOURCES.md for scope and updates.
-- Each row names the exact item and bonus, guide level, required level, slot,
-- rolled stats and the builds that select or list this variant.
function addon.loadGearCatalog(add)
    -- Level 20 • Back
    add("9794:12728", 20, 20, "Back", "+5 Agi", { alternate = "Hunter" })
    add("9794:12756", 20, 20, "Back", "+7 Arcane", { pick = "Arcane Mage / Balance Druid" })
    add("9794:12757", 20, 20, "Back", "+7 Fire", { pick = "Fire Mage" })
    add("9794:12758", 20, 20, "Back", "+7 Frost", { pick = "Frost Mage" })
    add(
        "9794:12735",
        20,
        20,
        "Back",
        "+11 Healing · +4 Spell damage",
        { pick = "Holy Paladin / Holy Priest / Restoration Shaman" }
    )
    add("9794:12729", 20, 20, "Back", "+5 Int", { pick = "Restoration Druid" })
    add("9794:12734", 20, 20, "Back", "+6 Spell power", { pick = "Warlock / Elemental Shaman" })
    add(
        "9794:12733",
        20,
        20,
        "Back",
        "+10 Attack power",
        { alternate = "Assassination Rogue / Combat Rogue" }
    )
    add("9794:12761", 20, 20, "Back", "+7 Shadow", { pick = "Shadow Priest" })
    add("9794:12731", 20, 20, "Back", "+5 Stam", { alternate = "Druid Tank / Paladin Tank / Warrior Tank" })
    add("9794:12732", 20, 20, "Back", "+5 Str", { pick = "Arms Warrior / Fury Warrior" })
    add("6564:12727", 20, 16, "Back", "+3 Str · +3 Agi", { pick = "Feral Druid" })

    -- Level 20 • Chest
    add("9818:12731", 20, 20, "Chest", "+9 Stam", { alternate = "Warrior Tank" })
    add("6584:12731", 20, 20, "Chest", "+9 Stam", { alternate = "Druid Tank" })
    add("6567:12756", 20, 20, "Chest", "+13 Arcane", { pick = "Arcane Mage / Balance Druid" })
    add("6567:12757", 20, 20, "Chest", "+13 Fire", { alternate = "Fire Mage" })
    add("6567:12758", 20, 20, "Chest", "+13 Frost", { pick = "Frost Mage" })
    add(
        "6567:12735",
        20,
        20,
        "Chest",
        "+20 Healing · +7 Spell damage",
        { alternate = "Holy Paladin / Holy Priest / Restoration Shaman" }
    )
    add("6567:12729", 20, 20, "Chest", "+9 Int", { alternate = "Restoration Druid" })
    add("6567:12734", 20, 20, "Chest", "+11 Spell power", { alternate = "Warlock / Elemental Shaman" })
    add("6567:12761", 20, 20, "Chest", "+13 Shadow", { alternate = "Shadow Priest" })
    add("6569:12728", 20, 20, "Chest", "+9 Agi", { alternate = "Hunter" })
    add("6569:12733", 20, 20, "Chest", "+18 Attack power", { pick = "Assassination Rogue / Combat Rogue" })
    add("6569:12732", 20, 20, "Chest", "+9 Str", { alternate = "Arms Warrior / Fury Warrior" })
    add("6569:12727", 20, 20, "Chest", "+6 Str · +6 Agi", { alternate = "Feral Druid" })

    -- Level 20 • Feet
    add("6573:12735", 20, 18, "Feet", "+13 Healing · +4 Spell damage", { alternate = "Holy Paladin" })
    add("6573:12732", 20, 18, "Feet", "+6 Str", { alternate = "Arms Warrior / Fury Warrior" })
    add("9767:12756", 20, 18, "Feet", "+9 Arcane", { pick = "Arcane Mage / Balance Druid" })
    add("9767:12757", 20, 18, "Feet", "+9 Fire", { pick = "Fire Mage" })
    add("9767:12758", 20, 18, "Feet", "+9 Frost", { pick = "Frost Mage" })
    add(
        "9767:12735",
        20,
        18,
        "Feet",
        "+13 Healing · +4 Spell damage",
        { alternate = "Holy Priest / Restoration Shaman" }
    )
    add("9767:12734", 20, 18, "Feet", "+7 Spell power", { alternate = "Elemental Shaman" })
    add("9767:12761", 20, 18, "Feet", "+9 Shadow", { pick = "Shadow Priest", alternate = "Warlock" })
    add("15330:12728", 20, 20, "Feet", "+6 Agi", { alternate = "Hunter" })
    add(
        "15330:12733",
        20,
        20,
        "Feet",
        "+12 Attack power",
        { alternate = "Assassination Rogue / Combat Rogue" }
    )
    add("15330:12731", 20, 20, "Feet", "+6 Stam", { alternate = "Druid Tank" })
    add("15330:12727", 20, 20, "Feet", "+4 Str · +4 Agi", { alternate = "Feral Druid" })

    -- Level 20 • Hands
    add("6577:12735", 20, 18, "Hands", "+13 Healing · +4 Spell damage", { alternate = "Holy Paladin" })
    add("6577:12732", 20, 18, "Hands", "+6 Str", { alternate = "Arms Warrior / Fury Warrior" })
    add("9813:12731", 20, 20, "Hands", "+6 Stam", { alternate = "Paladin Tank / Warrior Tank" })
    add("9771:12756", 20, 20, "Hands", "+9 Arcane", { pick = "Arcane Mage" })
    add("9771:12757", 20, 20, "Hands", "+9 Fire", { alternate = "Fire Mage" })
    add("9771:12758", 20, 20, "Hands", "+9 Frost", { pick = "Frost Mage" })
    add("9771:12735", 20, 20, "Hands", "+13 Healing · +4 Spell damage", { alternate = "Holy Priest" })
    add("9771:12761", 20, 20, "Hands", "+9 Shadow", { pick = "Shadow Priest", alternate = "Warlock" })
    add("6586:12728", 20, 18, "Hands", "+6 Agi", { alternate = "Hunter" })
    add("6586:12756", 20, 18, "Hands", "+9 Arcane", { pick = "Balance Druid" })
    add("6586:12735", 20, 18, "Hands", "+13 Healing · +4 Spell damage", { alternate = "Restoration Shaman" })
    add("6586:12729", 20, 18, "Hands", "+6 Int", { alternate = "Restoration Druid" })
    add("6586:12734", 20, 18, "Hands", "+7 Spell power", { alternate = "Elemental Shaman" })
    add(
        "6586:12733",
        20,
        18,
        "Hands",
        "+12 Attack power",
        { alternate = "Assassination Rogue / Combat Rogue" }
    )
    add("6586:12731", 20, 18, "Hands", "+6 Stam", { alternate = "Druid Tank" })
    add("6586:12727", 20, 18, "Hands", "+4 Str · +4 Agi", { alternate = "Feral Druid" })

    -- Level 20 • Legs
    add("9815:12735", 20, 20, "Legs", "+20 Healing · +7 Spell damage", { alternate = "Holy Paladin" })
    add("9815:12731", 20, 20, "Legs", "+9 Stam", { alternate = "Paladin Tank" })
    add("14165:12756", 20, 20, "Legs", "+13 Arcane", { pick = "Arcane Mage / Balance Druid" })
    add("14165:12757", 20, 20, "Legs", "+13 Fire", { pick = "Fire Mage" })
    add("14165:12758", 20, 20, "Legs", "+13 Frost", { pick = "Frost Mage" })
    add(
        "14165:12735",
        20,
        20,
        "Legs",
        "+20 Healing · +7 Spell damage",
        { alternate = "Holy Priest / Restoration Shaman" }
    )
    add("14165:12729", 20, 20, "Legs", "+9 Int", { alternate = "Restoration Druid" })
    add(
        "14165:12734",
        20,
        20,
        "Legs",
        "+11 Spell power",
        { pick = "Warlock", alternate = "Elemental Shaman" }
    )
    add("14165:12761", 20, 20, "Legs", "+13 Shadow", { pick = "Shadow Priest" })
    add("6587:12728", 20, 19, "Legs", "+8 Agi", { alternate = "Hunter" })
    add(
        "6587:12733",
        20,
        19,
        "Legs",
        "+16 Attack power",
        { alternate = "Assassination Rogue / Combat Rogue" }
    )
    add("6587:12731", 20, 19, "Legs", "+8 Stam", { alternate = "Druid Tank" })
    add("6587:12727", 20, 19, "Legs", "+5 Str · +5 Agi", { alternate = "Feral Druid" })

    -- Level 20 • Off-hand
    add("9816:12735", 20, 20, "Off-hand", "+11 Healing · +4 Spell damage", { alternate = "Holy Paladin" })
    add("9816:12734", 20, 20, "Off-hand", "+6 Spell power", { pick = "Elemental Shaman" })
    add("9816:12753", 20, 20, "Off-hand", "+2 Str · +4 Stam · +1 Defense", { alternate = "Warrior Tank" })
    add(
        "9816:12748",
        20,
        20,
        "Off-hand",
        "+4 Stam · +2 Int · +4 Healing · +1 Spell damage",
        { alternate = "Paladin Tank" }
    )
    add(
        "9816:12749",
        20,
        20,
        "Off-hand",
        "+4 Int · +2 Spirit · +4 Healing · +1 Spell damage",
        { alternate = "Restoration Shaman" }
    )
    add("7558:12756", 20, 20, "Off-hand", "+7 Arcane", { pick = "Arcane Mage / Balance Druid" })
    add("7558:12757", 20, 20, "Off-hand", "+7 Fire", { pick = "Fire Mage" })
    add("7558:12758", 20, 20, "Off-hand", "+7 Frost", { pick = "Frost Mage" })
    add("7558:12735", 20, 20, "Off-hand", "+11 Healing · +4 Spell damage", { pick = "Holy Priest" })
    add("7558:12729", 20, 20, "Off-hand", "+5 Int", { alternate = "Restoration Druid" })
    add("7558:12734", 20, 20, "Off-hand", "+6 Spell power", { pick = "Warlock" })
    add("7558:12761", 20, 20, "Off-hand", "+7 Shadow", { pick = "Shadow Priest" })
    add("7558:12731", 20, 20, "Off-hand", "+5 Stam", { pick = "Druid Tank" })
    add("7558:12727", 20, 20, "Off-hand", "+3 Str · +3 Agi", { pick = "Feral Druid" })

    -- Level 20 • Ring
    add("11994:12728", 20, 20, "Ring", "+5 Agi", { pick = "Hunter" })
    add("11994:12729", 20, 20, "Ring", "+5 Int", {
        pick = "Holy Priest / Restoration Druid",
        alternate = "Warlock / Arcane Mage / Balance Druid / Elemental Shaman / Fire Mage / Frost Mage / Holy Paladin / Restoration Shaman / Shadow Priest",
    })
    add("11994:12733", 20, 20, "Ring", "+10 Attack power", { pick = "Assassination Rogue / Combat Rogue" })
    add("11994:12731", 20, 20, "Ring", "+5 Stam", { alternate = "Druid Tank / Paladin Tank / Warrior Tank" })
    add(
        "11994:12732",
        20,
        20,
        "Ring",
        "+5 Str",
        { pick = "Arms Warrior / Enhancement Shaman / Fury Warrior / Retribution Paladin" }
    )
    add("11967:12727", 20, 18, "Ring", "+3 Str · +3 Agi", { pick = "Feral Druid" })

    -- Level 20 • Shoulders
    add("15513:12735", 20, 20, "Shoulders", "+13 Healing · +4 Spell damage", { alternate = "Holy Paladin" })
    add("15513:12731", 20, 20, "Shoulders", "+6 Stam", { pick = "Paladin Tank", alternate = "Warrior Tank" })
    add("15513:12732", 20, 20, "Shoulders", "+6 Str", { pick = "Arms Warrior / Fury Warrior" })

    -- Level 20 • Thrown
    add(
        "285282:12733",
        20,
        13,
        "Thrown",
        "+4 Attack power",
        { alternate = "Assassination Rogue / Combat Rogue" }
    )
    add("285282:12731", 20, 13, "Thrown", "+2 Stam", { alternate = "Warrior Tank" })
    add("285282:12732", 20, 13, "Thrown", "+2 Str", { alternate = "Arms Warrior / Fury Warrior" })

    -- Level 20 • Two-Hand
    add("15259:12729", 20, 20, "Two-Hand", "+9 Int", { alternate = "Holy Paladin" })
    add("15259:12731", 20, 20, "Two-Hand", "+9 Stam", { alternate = "Druid Tank" })
    add("15269:12728", 20, 19, "Two-Hand", "+8 Agi", { alternate = "Hunter" })

    -- Level 20 • Waist
    add("6570:12756", 20, 17, "Waist", "+7 Arcane", { alternate = "Arcane Mage" })
    add("6570:12757", 20, 17, "Waist", "+7 Fire", { alternate = "Fire Mage" })
    add("6570:12758", 20, 17, "Waist", "+7 Frost", { alternate = "Frost Mage" })
    add("6570:12735", 20, 17, "Waist", "+11 Healing · +4 Spell damage", { alternate = "Holy Priest" })
    add("6570:12734", 20, 17, "Waist", "+6 Spell power", { alternate = "Warlock" })
    add("6570:12761", 20, 17, "Waist", "+7 Shadow", { alternate = "Shadow Priest" })
    add("9801:12728", 20, 20, "Waist", "+6 Agi", { alternate = "Hunter" })
    add("9801:12756", 20, 20, "Waist", "+9 Arcane", { pick = "Balance Druid" })
    add(
        "9801:12735",
        20,
        20,
        "Waist",
        "+13 Healing · +4 Spell damage",
        { alternate = "Holy Paladin / Restoration Shaman" }
    )
    add("9801:12729", 20, 20, "Waist", "+6 Int", { alternate = "Restoration Druid" })
    add("9801:12734", 20, 20, "Waist", "+7 Spell power", { pick = "Elemental Shaman" })
    add(
        "9801:12733",
        20,
        20,
        "Waist",
        "+12 Attack power",
        { alternate = "Assassination Rogue / Combat Rogue" }
    )
    add("9801:12731", 20, 20, "Waist", "+6 Stam", { alternate = "Druid Tank" })
    add("9801:12732", 20, 20, "Waist", "+6 Str", { alternate = "Arms Warrior / Fury Warrior" })
    add("9801:12727", 20, 20, "Waist", "+4 Str · +4 Agi", { alternate = "Feral Druid" })

    -- Level 20 • Wrist
    add("9811:12732", 20, 19, "Wrist", "+5 Str", { alternate = "Arms Warrior / Fury Warrior" })
    add("9793:12756", 20, 20, "Wrist", "+7 Arcane", { pick = "Arcane Mage / Balance Druid" })
    add("9793:12757", 20, 20, "Wrist", "+7 Fire", { pick = "Fire Mage" })
    add("9793:12758", 20, 20, "Wrist", "+7 Frost", { pick = "Frost Mage" })
    add(
        "9793:12735",
        20,
        20,
        "Wrist",
        "+11 Healing · +4 Spell damage",
        { alternate = "Holy Paladin / Holy Priest / Restoration Shaman" }
    )
    add("9793:12729", 20, 20, "Wrist", "+5 Int", { alternate = "Restoration Druid" })
    add("9793:12734", 20, 20, "Wrist", "+6 Spell power", { pick = "Warlock / Elemental Shaman" })
    add("9793:12761", 20, 20, "Wrist", "+7 Shadow", { pick = "Shadow Priest" })
    add("15122:12728", 20, 20, "Wrist", "+5 Agi", { alternate = "Hunter" })
    add("15122:12733", 20, 20, "Wrist", "+10 Attack power", { pick = "Assassination Rogue / Combat Rogue" })
    add("15122:12731", 20, 20, "Wrist", "+5 Stam", { pick = "Druid Tank" })
    add("6583:12727", 20, 16, "Wrist", "+3 Str · +3 Agi", { alternate = "Feral Druid" })
    add("15517:12731", 20, 20, "Wrist", "+5 Stam", { alternate = "Paladin Tank / Warrior Tank" })

    -- Level 30 • Back
    add("7436:12728", 30, 30, "Back", "+8 Agi", { alternate = "Hunter" })
    add("7436:12756", 30, 30, "Back", "+11 Arcane", { pick = "Arcane Mage" })
    add("7436:12757", 30, 30, "Back", "+11 Fire", { pick = "Fire Mage" })
    add("7436:12758", 30, 30, "Back", "+11 Frost", { alternate = "Frost Mage" })
    add("7436:12735", 30, 30, "Back", "+18 Healing · +6 Spell damage", { pick = "Holy Priest" })
    add("7436:12734", 30, 30, "Back", "+9 Spell power", { pick = "Warlock / Elemental Shaman" })
    add("7436:12760", 30, 30, "Back", "+11 Nature", { pick = "Balance Druid" })
    add("7436:12733", 30, 30, "Back", "+16 Attack power", { pick = "Assassination Rogue / Combat Rogue" })
    add("7436:12761", 30, 30, "Back", "+11 Shadow", { pick = "Shadow Priest" })
    add("7436:12731", 30, 30, "Back", "+8 Stam", { alternate = "Druid Tank" })
    add("7436:12732", 30, 30, "Back", "+8 Str", { pick = "Fury Warrior" })
    add("7436:12752", 30, 30, "Back", "+3 Str · +3 Agi · +6 Stam", { alternate = "Warrior Tank" })
    add("7436:12723", 30, 30, "Back", "+5 Str · +5 Int", { pick = "Enhancement Shaman" })
    add(
        "7436:12748",
        30,
        30,
        "Back",
        "+6 Stam · +3 Int · +6 Healing · +2 Spell damage",
        { alternate = "Paladin Tank" }
    )
    add(
        "7436:12749",
        30,
        30,
        "Back",
        "+6 Int · +3 Spirit · +6 Healing · +2 Spell damage",
        { pick = "Holy Paladin / Restoration Druid / Restoration Shaman" }
    )
    add("7436:12727", 30, 30, "Back", "+5 Str · +5 Agi", { alternate = "Arms Warrior / Feral Druid" })

    -- Level 30 • Chest
    add("7353:12756", 30, 30, "Chest", "+20 Arcane", { pick = "Arcane Mage" })
    add("7353:12757", 30, 30, "Chest", "+20 Fire", { pick = "Fire Mage" })
    add("7353:12758", 30, 30, "Chest", "+20 Frost", { pick = "Frost Mage" })
    add("7353:12735", 30, 30, "Chest", "+31 Healing · +10 Spell damage", { alternate = "Holy Priest" })
    add("7353:12734", 30, 30, "Chest", "+16 Spell power", { pick = "Elemental Shaman" })
    add("7353:12761", 30, 30, "Chest", "+20 Shadow", { pick = "Warlock / Shadow Priest" })
    add(
        "7353:12749",
        30,
        30,
        "Chest",
        "+10 Int · +6 Spirit · +10 Healing · +3 Spell damage",
        { alternate = "Restoration Druid" }
    )
    add("7407:12728", 30, 30, "Chest", "+14 Agi", { alternate = "Hunter" })
    add("7407:12760", 30, 30, "Chest", "+20 Nature", { pick = "Balance Druid" })
    add("7407:12733", 30, 30, "Chest", "+28 Attack power", { pick = "Assassination Rogue / Combat Rogue" })
    add("7407:12731", 30, 30, "Chest", "+14 Stam", { alternate = "Druid Tank" })
    add("7407:12732", 30, 30, "Chest", "+14 Str", { alternate = "Fury Warrior" })
    add("7407:12723", 30, 30, "Chest", "+9 Str · +9 Int", { alternate = "Enhancement Shaman" })
    add(
        "7407:12727",
        30,
        30,
        "Chest",
        "+9 Str · +9 Agi",
        { pick = "Feral Druid", alternate = "Arms Warrior" }
    )
    add(
        "7418:12748",
        30,
        30,
        "Chest",
        "+10 Stam · +6 Int · +10 Healing · +3 Spell damage",
        { alternate = "Paladin Tank" }
    )

    -- Level 30 • Feet
    add("9845:12756", 30, 30, "Feet", "+14 Arcane", { alternate = "Arcane Mage" })
    add("9845:12757", 30, 30, "Feet", "+14 Fire", { alternate = "Fire Mage" })
    add("9845:12758", 30, 30, "Feet", "+14 Frost", { alternate = "Frost Mage" })
    add("9845:12735", 30, 30, "Feet", "+22 Healing · +7 Spell damage", { alternate = "Holy Priest" })
    add(
        "9845:12734",
        30,
        30,
        "Feet",
        "+12 Spell power",
        { pick = "Balance Druid / Elemental Shaman", alternate = "Warlock" }
    )
    add("9845:12761", 30, 30, "Feet", "+14 Shadow", { alternate = "Shadow Priest" })
    add(
        "9845:12749",
        30,
        30,
        "Feet",
        "+7 Int · +4 Spirit · +7 Healing · +2 Spell damage",
        { alternate = "Restoration Druid / Restoration Shaman" }
    )
    add("15142:12728", 30, 30, "Feet", "+10 Agi", { pick = "Hunter" })
    add("15142:12733", 30, 30, "Feet", "+20 Attack power", { pick = "Assassination Rogue / Combat Rogue" })
    add("15142:12723", 30, 30, "Feet", "+7 Str · +7 Int", { pick = "Enhancement Shaman" })
    add("15142:12721", 30, 30, "Feet", "+7 Agi · +7 Stam", { alternate = "Druid Tank" })
    add("15142:12727", 30, 30, "Feet", "+7 Str · +7 Agi", { pick = "Feral Druid" })
    add("7417:12722", 30, 29, "Feet", "+7 Str · +7 Stam", { alternate = "Warrior Tank" })
    add(
        "7417:12749",
        30,
        29,
        "Feet",
        "+7 Int · +4 Spirit · +7 Healing · +2 Spell damage",
        { alternate = "Holy Paladin" }
    )
    add("7417:12727", 30, 29, "Feet", "+7 Str · +7 Agi", { alternate = "Arms Warrior / Fury Warrior" })

    -- Level 30 • Hands
    add("9861:12728", 30, 30, "Hands", "+10 Agi", { alternate = "Hunter" })
    add("9861:12734", 30, 30, "Hands", "+12 Spell power", { alternate = "Balance Druid / Elemental Shaman" })
    add(
        "9861:12733",
        30,
        30,
        "Hands",
        "+20 Attack power",
        { alternate = "Assassination Rogue / Combat Rogue" }
    )
    add("9861:12723", 30, 30, "Hands", "+7 Str · +7 Int", { alternate = "Enhancement Shaman" })
    add("9861:12721", 30, 30, "Hands", "+7 Agi · +7 Stam", { alternate = "Druid Tank" })
    add(
        "9861:12749",
        30,
        30,
        "Hands",
        "+7 Int · +4 Spirit · +7 Healing · +2 Spell damage",
        { alternate = "Holy Paladin / Restoration Druid / Restoration Shaman" }
    )
    add(
        "9861:12727",
        30,
        30,
        "Hands",
        "+7 Str · +7 Agi",
        { alternate = "Arms Warrior / Feral Druid / Fury Warrior" }
    )
    add("9868:12722", 30, 30, "Hands", "+7 Str · +7 Stam", { alternate = "Warrior Tank" })
    add("9868:12718", 30, 30, "Hands", "+7 Stam · +7 Int", { alternate = "Paladin Tank" })
    add("14211:12756", 30, 29, "Hands", "+14 Arcane", { pick = "Arcane Mage" })
    add("14211:12757", 30, 29, "Hands", "+14 Fire", { pick = "Fire Mage" })
    add("14211:12758", 30, 29, "Hands", "+14 Frost", { pick = "Frost Mage" })
    add("14211:12735", 30, 29, "Hands", "+22 Healing · +7 Spell damage", { pick = "Holy Priest" })
    add("14211:12734", 30, 29, "Hands", "+12 Spell power", { pick = "Warlock" })
    add("14211:12761", 30, 29, "Hands", "+14 Shadow", { pick = "Shadow Priest" })

    -- Level 30 • Head
    add("7413:12728", 30, 28, "Head", "+13 Agi", { pick = "Hunter" })
    add("7413:12733", 30, 28, "Head", "+26 Attack power", { pick = "Assassination Rogue / Combat Rogue" })
    add("7413:12723", 30, 28, "Head", "+9 Str · +9 Int", { pick = "Enhancement Shaman" })
    add("7413:12727", 30, 28, "Head", "+9 Str · +9 Agi", { pick = "Arms Warrior / Feral Druid" })
    add("15550:12732", 30, 30, "Head", "+14 Str", { alternate = "Fury Warrior" })
    add("15550:12753", 30, 30, "Head", "+6 Str · +10 Stam · +3 Defense", { alternate = "Warrior Tank" })
    add(
        "15550:12748",
        30,
        30,
        "Head",
        "+10 Stam · +6 Int · +10 Healing · +3 Spell damage",
        { alternate = "Paladin Tank" }
    )
    add("14200:12756", 30, 30, "Head", "+20 Arcane", { alternate = "Arcane Mage" })
    add("14200:12757", 30, 30, "Head", "+20 Fire", { alternate = "Fire Mage" })
    add("14200:12758", 30, 30, "Head", "+20 Frost", { alternate = "Frost Mage" })
    add("14200:12735", 30, 30, "Head", "+31 Healing · +10 Spell damage", { alternate = "Holy Priest" })
    add("14200:12734", 30, 30, "Head", "+16 Spell power", { alternate = "Balance Druid / Elemental Shaman" })
    add("14200:12761", 30, 30, "Head", "+20 Shadow", { alternate = "Warlock / Shadow Priest" })
    add(
        "14200:12749",
        30,
        30,
        "Head",
        "+10 Int · +6 Spirit · +10 Healing · +3 Spell damage",
        { alternate = "Holy Paladin / Restoration Druid / Restoration Shaman" }
    )

    -- Level 30 • Legs
    add("15358:12728", 30, 30, "Legs", "+14 Agi", { alternate = "Hunter" })
    add("15358:12760", 30, 30, "Legs", "+20 Nature", { pick = "Balance Druid" })
    add(
        "15358:12733",
        30,
        30,
        "Legs",
        "+28 Attack power",
        { alternate = "Assassination Rogue / Combat Rogue" }
    )
    add("15358:12731", 30, 30, "Legs", "+14 Stam", { alternate = "Druid Tank" })
    add("15358:12732", 30, 30, "Legs", "+14 Str", { alternate = "Fury Warrior" })
    add("7414:12723", 30, 29, "Legs", "+9 Str · +9 Int", { alternate = "Enhancement Shaman" })
    add("7414:12727", 30, 29, "Legs", "+9 Str · +9 Agi", { alternate = "Arms Warrior / Feral Druid" })
    add("15551:12753", 30, 30, "Legs", "+6 Str · +10 Stam · +3 Defense", { alternate = "Warrior Tank" })
    add(
        "15551:12748",
        30,
        30,
        "Legs",
        "+10 Stam · +6 Int · +10 Healing · +3 Spell damage",
        { alternate = "Paladin Tank" }
    )
    add("14203:12756", 30, 30, "Legs", "+20 Arcane", { pick = "Arcane Mage" })
    add("14203:12757", 30, 30, "Legs", "+20 Fire", { pick = "Fire Mage" })
    add("14203:12758", 30, 30, "Legs", "+20 Frost", { pick = "Frost Mage" })
    add("14203:12735", 30, 30, "Legs", "+31 Healing · +10 Spell damage", { alternate = "Holy Priest" })
    add("14203:12734", 30, 30, "Legs", "+16 Spell power", { pick = "Elemental Shaman" })
    add("14203:12761", 30, 30, "Legs", "+20 Shadow", { alternate = "Warlock / Shadow Priest" })
    add(
        "14203:12749",
        30,
        30,
        "Legs",
        "+10 Int · +6 Spirit · +10 Healing · +3 Spell damage",
        { alternate = "Holy Paladin / Restoration Druid / Restoration Shaman" }
    )

    -- Level 30 • Neck
    add("12019:12723", 30, 27, "Neck", "+5 Str · +5 Int", { alternate = "Enhancement Shaman" })
    add(
        "12019:12727",
        30,
        27,
        "Neck",
        "+5 Str · +5 Agi",
        { pick = "Feral Druid", alternate = "Arms Warrior" }
    )
    add("12029:12728", 30, 30, "Neck", "+8 Agi", { alternate = "Hunter" })
    add(
        "12029:12733",
        30,
        30,
        "Neck",
        "+16 Attack power",
        { alternate = "Assassination Rogue / Combat Rogue" }
    )
    add("12029:12731", 30, 30, "Neck", "+8 Stam", { alternate = "Druid Tank" })
    add("12029:12732", 30, 30, "Neck", "+8 Str", { alternate = "Fury Warrior / Retribution Paladin" })
    add("12029:12752", 30, 30, "Neck", "+3 Str · +3 Agi · +6 Stam", { alternate = "Warrior Tank" })
    add(
        "12029:12749",
        30,
        30,
        "Neck",
        "+6 Int · +3 Spirit · +6 Healing · +2 Spell damage",
        { pick = "Holy Paladin / Holy Priest / Restoration Druid / Restoration Shaman" }
    )
    add("12029:12745", 30, 30, "Neck", "+3 Stam · +6 Int · +3 Spell power", {
        alternate = "Warlock / Arcane Mage / Balance Druid / Elemental Shaman / Fire Mage / Frost Mage / Shadow Priest",
    })

    -- Level 30 • Off-hand
    add("7609:12756", 30, 30, "Off-hand", "+11 Arcane", { alternate = "Arcane Mage" })
    add("7609:12757", 30, 30, "Off-hand", "+11 Fire", { alternate = "Fire Mage" })
    add("7609:12758", 30, 30, "Off-hand", "+11 Frost", { pick = "Frost Mage" })
    add("7609:12735", 30, 30, "Off-hand", "+18 Healing · +6 Spell damage", { alternate = "Holy Priest" })
    add("7609:12734", 30, 30, "Off-hand", "+9 Spell power", { alternate = "Warlock" })
    add("7609:12760", 30, 30, "Off-hand", "+11 Nature", { pick = "Balance Druid" })
    add("7609:12761", 30, 30, "Off-hand", "+11 Shadow", { pick = "Shadow Priest" })
    add("7609:12731", 30, 30, "Off-hand", "+8 Stam", { pick = "Druid Tank" })
    add(
        "7609:12749",
        30,
        30,
        "Off-hand",
        "+6 Int · +3 Spirit · +6 Healing · +2 Spell damage",
        { alternate = "Restoration Druid" }
    )
    add("7609:12727", 30, 30, "Off-hand", "+5 Str · +5 Agi", { pick = "Feral Druid" })
    add("7330:12734", 30, 28, "Off-hand", "+8 Spell power", { pick = "Elemental Shaman" })
    add("7330:12723", 30, 28, "Off-hand", "+5 Str · +5 Int", { alternate = "Enhancement Shaman" })
    add(
        "7330:12749",
        30,
        28,
        "Off-hand",
        "+5 Int · +3 Spirit · +5 Healing · +2 Spell damage",
        { pick = "Holy Paladin / Restoration Shaman" }
    )

    -- Level 30 • Ring
    add("11985:12728", 30, 30, "Ring", "+8 Agi", { alternate = "Hunter" })
    add(
        "11985:12733",
        30,
        30,
        "Ring",
        "+16 Attack power",
        { alternate = "Assassination Rogue / Combat Rogue" }
    )
    add("11985:12732", 30, 30, "Ring", "+8 Str", { alternate = "Fury Warrior / Retribution Paladin" })
    add(
        "11985:12749",
        30,
        30,
        "Ring",
        "+6 Int · +3 Spirit · +6 Healing · +2 Spell damage",
        { pick = "Holy Paladin / Restoration Druid / Restoration Shaman", alternate = "Holy Priest" }
    )
    add("11970:12723", 30, 29, "Ring", "+5 Str · +5 Int", { alternate = "Enhancement Shaman" })
    add("11970:12727", 30, 29, "Ring", "+5 Str · +5 Agi", { alternate = "Arms Warrior / Feral Druid" })

    -- Level 30 • Shoulders
    add("15140:12728", 30, 29, "Shoulders", "+10 Agi", { alternate = "Hunter" })
    add(
        "15140:12733",
        30,
        29,
        "Shoulders",
        "+20 Attack power",
        { alternate = "Assassination Rogue / Combat Rogue" }
    )
    add("15140:12723", 30, 29, "Shoulders", "+7 Str · +7 Int", { alternate = "Enhancement Shaman" })
    add(
        "15140:12727",
        30,
        29,
        "Shoulders",
        "+7 Str · +7 Agi",
        { alternate = "Arms Warrior / Feral Druid / Fury Warrior" }
    )
    add("15357:12721", 30, 30, "Shoulders", "+7 Agi · +7 Stam", { alternate = "Druid Tank" })
    add("15553:12718", 30, 29, "Shoulders", "+7 Stam · +7 Int", { alternate = "Paladin Tank" })
    add("14201:12756", 30, 29, "Shoulders", "+14 Arcane", { pick = "Arcane Mage" })
    add("14201:12757", 30, 29, "Shoulders", "+14 Fire", { pick = "Fire Mage" })
    add("14201:12758", 30, 29, "Shoulders", "+14 Frost", { pick = "Frost Mage" })
    add("14201:12735", 30, 29, "Shoulders", "+22 Healing · +7 Spell damage", { alternate = "Holy Priest" })
    add(
        "14201:12734",
        30,
        29,
        "Shoulders",
        "+12 Spell power",
        { pick = "Warlock / Balance Druid / Elemental Shaman" }
    )
    add("14201:12761", 30, 29, "Shoulders", "+14 Shadow", { pick = "Shadow Priest" })
    add(
        "14201:12749",
        30,
        29,
        "Shoulders",
        "+7 Int · +4 Spirit · +7 Healing · +2 Spell damage",
        { alternate = "Holy Paladin / Restoration Druid / Restoration Shaman" }
    )

    -- Level 30 • Two-Hand
    add("3197:12728", 30, 30, "Two-Hand", "+14 Agi", { alternate = "Hunter" })
    add("3197:12729", 30, 30, "Two-Hand", "+14 Int", { alternate = "Holy Paladin" })

    -- Level 30 • Waist
    add("9855:12727", 30, 30, "Waist", "+7 Str · +7 Agi", { alternate = "Feral Druid" })

    -- Level 30 • Wrist
    add("9846:12756", 30, 30, "Wrist", "+11 Arcane", { pick = "Arcane Mage" })
    add("9846:12757", 30, 30, "Wrist", "+11 Fire", { pick = "Fire Mage" })
    add("9846:12758", 30, 30, "Wrist", "+11 Frost", { pick = "Frost Mage" })
    add("9846:12735", 30, 30, "Wrist", "+18 Healing · +6 Spell damage", { pick = "Holy Priest" })
    add("9846:12734", 30, 30, "Wrist", "+9 Spell power", { alternate = "Warlock" })
    add("9846:12761", 30, 30, "Wrist", "+11 Shadow", { pick = "Shadow Priest" })
    add("15566:12752", 30, 30, "Wrist", "+3 Str · +3 Agi · +6 Stam", { alternate = "Warrior Tank" })
    add(
        "15566:12748",
        30,
        30,
        "Wrist",
        "+6 Stam · +3 Int · +6 Healing · +2 Spell damage",
        { alternate = "Paladin Tank" }
    )

    -- Level 40 • Back
    add("7524:12728", 40, 39, "Back", "+10 Agi", { alternate = "Hunter" })
    add("7524:12756", 40, 39, "Back", "+14 Arcane", { pick = "Arcane Mage" })
    add("7524:12757", 40, 39, "Back", "+14 Fire", { pick = "Fire Mage" })
    add("7524:12758", 40, 39, "Back", "+14 Frost", { pick = "Frost Mage" })
    add(
        "7524:12735",
        40,
        39,
        "Back",
        "+22 Healing · +7 Spell damage",
        { pick = "Holy Paladin / Holy Priest" }
    )
    add("7524:12734", 40, 39, "Back", "+12 Spell power", { pick = "Balance Druid / Elemental Shaman" })
    add(
        "7524:12733",
        40,
        39,
        "Back",
        "+20 Attack power",
        { alternate = "Assassination Rogue / Combat Rogue" }
    )
    add("7524:12761", 40, 39, "Back", "+14 Shadow", { pick = "Warlock / Shadow Priest" })
    add("7524:12723", 40, 39, "Back", "+7 Str · +7 Int", { pick = "Enhancement Shaman" })
    add(
        "7524:12749",
        40,
        39,
        "Back",
        "+7 Int · +4 Spirit · +7 Healing · +2 Spell damage",
        { pick = "Restoration Druid / Restoration Shaman" }
    )
    add(
        "7524:12727",
        40,
        39,
        "Back",
        "+7 Str · +7 Agi",
        { pick = "Arms Warrior", alternate = "Feral Druid / Fury Warrior" }
    )
    add("9959:12722", 40, 40, "Back", "+7 Str · +7 Stam", { alternate = "Warrior Tank" })
    add(
        "9959:12754",
        40,
        40,
        "Back",
        "+7 Stam · +3 Defense · +4 Spell power",
        { alternate = "Paladin Tank" }
    )
    add("9959:12721", 40, 40, "Back", "+7 Agi · +7 Stam", { alternate = "Druid Tank" })

    -- Level 40 • Chest
    add("9966:12753", 40, 40, "Chest", "+8 Str · +14 Stam · +4 Defense", { alternate = "Warrior Tank" })
    add("9966:12754", 40, 40, "Chest", "+14 Stam · +5 Defense · +7 Spell power", { pick = "Paladin Tank" })
    add("7477:12728", 40, 40, "Chest", "+19 Agi", { alternate = "Hunter" })
    add(
        "7477:12733",
        40,
        40,
        "Chest",
        "+38 Attack power",
        { alternate = "Assassination Rogue / Combat Rogue" }
    )
    add("7477:12731", 40, 40, "Chest", "+19 Stam", { alternate = "Druid Tank" })
    add("7477:12723", 40, 40, "Chest", "+13 Str · +13 Int", { alternate = "Enhancement Shaman" })
    add(
        "7477:12727",
        40,
        40,
        "Chest",
        "+13 Str · +13 Agi",
        { alternate = "Arms Warrior / Feral Druid / Fury Warrior" }
    )
    add("7332:12756", 40, 40, "Chest", "+27 Arcane", { pick = "Arcane Mage" })
    add("7332:12757", 40, 40, "Chest", "+27 Fire", { alternate = "Fire Mage" })
    add("7332:12758", 40, 40, "Chest", "+27 Frost", { pick = "Frost Mage" })
    add(
        "7332:12735",
        40,
        40,
        "Chest",
        "+42 Healing · +14 Spell damage",
        { alternate = "Holy Paladin / Holy Priest" }
    )
    add("7332:12734", 40, 40, "Chest", "+22 Spell power", { alternate = "Balance Druid / Elemental Shaman" })
    add("7332:12761", 40, 40, "Chest", "+27 Shadow", { pick = "Warlock / Shadow Priest" })
    add(
        "7332:12749",
        40,
        40,
        "Chest",
        "+14 Int · +8 Spirit · +13 Healing · +4 Spell damage",
        { alternate = "Restoration Druid / Restoration Shaman" }
    )

    -- Level 40 • Feet
    add("7522:12756", 40, 40, "Feet", "+20 Arcane", { pick = "Arcane Mage" })
    add("7522:12757", 40, 40, "Feet", "+20 Fire", { pick = "Fire Mage" })
    add("7522:12758", 40, 40, "Feet", "+20 Frost", { pick = "Frost Mage" })
    add("7522:12735", 40, 40, "Feet", "+31 Healing · +10 Spell damage", { alternate = "Holy Priest" })
    add("7522:12734", 40, 40, "Feet", "+16 Spell power", { pick = "Balance Druid / Elemental Shaman" })
    add("7522:12761", 40, 40, "Feet", "+20 Shadow", { pick = "Warlock / Shadow Priest" })
    add(
        "7522:12749",
        40,
        40,
        "Feet",
        "+10 Int · +6 Spirit · +10 Healing · +3 Spell damage",
        { alternate = "Restoration Druid / Restoration Shaman" }
    )
    add("15162:12731", 40, 40, "Feet", "+14 Stam", { alternate = "Druid Tank" })
    add("7481:12723", 40, 37, "Feet", "+9 Str · +9 Int", { alternate = "Enhancement Shaman" })
    add("7481:12727", 40, 37, "Feet", "+9 Str · +9 Agi", { alternate = "Feral Druid" })
    add("9917:12728", 40, 39, "Feet", "+14 Agi", { alternate = "Hunter" })
    add(
        "9917:12733",
        40,
        39,
        "Feet",
        "+28 Attack power",
        { pick = "Combat Rogue", alternate = "Assassination Rogue" }
    )

    -- Level 40 • Hands
    add("14905:12753", 40, 40, "Hands", "+6 Str · +10 Stam · +3 Defense", { alternate = "Warrior Tank" })
    add(
        "14905:12754",
        40,
        40,
        "Hands",
        "+10 Stam · +4 Defense · +5 Spell power",
        { alternate = "Paladin Tank" }
    )
    add("9920:12728", 40, 39, "Hands", "+14 Agi", { alternate = "Hunter" })
    add(
        "9920:12733",
        40,
        39,
        "Hands",
        "+28 Attack power",
        { alternate = "Assassination Rogue / Combat Rogue" }
    )
    add("9920:12723", 40, 39, "Hands", "+9 Str · +9 Int", { alternate = "Enhancement Shaman" })
    add("9920:12727", 40, 39, "Hands", "+9 Str · +9 Agi", { alternate = "Feral Druid" })

    -- Level 40 • Legs
    add("9933:12728", 40, 40, "Legs", "+19 Agi", { alternate = "Hunter" })
    add("9933:12735", 40, 40, "Legs", "+42 Healing · +14 Spell damage", { pick = "Holy Paladin" })
    add("9933:12734", 40, 40, "Legs", "+22 Spell power", { pick = "Elemental Shaman" })
    add("9933:12723", 40, 40, "Legs", "+13 Str · +13 Int", { alternate = "Enhancement Shaman" })
    add(
        "9933:12749",
        40,
        40,
        "Legs",
        "+14 Int · +8 Spirit · +13 Healing · +4 Spell damage",
        { alternate = "Restoration Shaman" }
    )
    add("9933:12727", 40, 40, "Legs", "+13 Str · +13 Agi", { alternate = "Arms Warrior / Fury Warrior" })
    add(
        "15168:12733",
        40,
        40,
        "Legs",
        "+38 Attack power",
        { alternate = "Assassination Rogue / Combat Rogue" }
    )
    add("15168:12731", 40, 40, "Legs", "+19 Stam", { pick = "Druid Tank" })
    add("15168:12727", 40, 40, "Legs", "+13 Str · +13 Agi", { pick = "Feral Druid" })
    add("14257:12756", 40, 40, "Legs", "+27 Arcane", { pick = "Arcane Mage" })
    add("14257:12757", 40, 40, "Legs", "+27 Fire", { pick = "Fire Mage" })
    add("14257:12758", 40, 40, "Legs", "+27 Frost", { pick = "Frost Mage" })
    add("14257:12735", 40, 40, "Legs", "+42 Healing · +14 Spell damage", { pick = "Holy Priest" })
    add("14257:12734", 40, 40, "Legs", "+22 Spell power", { pick = "Balance Druid" })
    add("14257:12761", 40, 40, "Legs", "+27 Shadow", { pick = "Warlock / Shadow Priest" })
    add(
        "14257:12749",
        40,
        40,
        "Legs",
        "+14 Int · +8 Spirit · +13 Healing · +4 Spell damage",
        { pick = "Restoration Druid" }
    )
    add("14945:12753", 40, 40, "Legs", "+8 Str · +14 Stam · +4 Defense", { pick = "Warrior Tank" })
    add("14945:12754", 40, 40, "Legs", "+14 Stam · +5 Defense · +7 Spell power", { pick = "Paladin Tank" })

    -- Level 40 • Neck
    add("12023:12728", 40, 40, "Neck", "+10 Agi", { pick = "Hunter" })
    add(
        "12023:12733",
        40,
        40,
        "Neck",
        "+20 Attack power",
        { alternate = "Assassination Rogue / Combat Rogue" }
    )
    add(
        "12023:12723",
        40,
        40,
        "Neck",
        "+7 Str · +7 Int",
        { pick = "Enhancement Shaman / Retribution Paladin" }
    )
    add("12023:12721", 40, 40, "Neck", "+7 Agi · +7 Stam", { alternate = "Druid Tank" })
    add(
        "12023:12749",
        40,
        40,
        "Neck",
        "+7 Int · +4 Spirit · +7 Healing · +2 Spell damage",
        { alternate = "Holy Paladin / Holy Priest / Restoration Druid / Restoration Shaman" }
    )
    add(
        "12023:12745",
        40,
        40,
        "Neck",
        "+4 Stam · +7 Int · +4 Spell power",
        { alternate = "Arcane Mage / Elemental Shaman / Fire Mage" }
    )
    add(
        "12023:12727",
        40,
        40,
        "Neck",
        "+7 Str · +7 Agi",
        { pick = "Arms Warrior / Fury Warrior", alternate = "Feral Druid" }
    )

    -- Level 40 • Off-hand
    add("9918:12722", 40, 40, "Off-hand", "+7 Str · +7 Stam", { alternate = "Warrior Tank" })
    add(
        "9918:12754",
        40,
        40,
        "Off-hand",
        "+7 Stam · +3 Defense · +4 Spell power",
        { alternate = "Paladin Tank" }
    )
    add("7495:12735", 40, 39, "Off-hand", "+22 Healing · +7 Spell damage", { pick = "Holy Paladin" })
    add("7495:12734", 40, 39, "Off-hand", "+12 Spell power", { pick = "Elemental Shaman" })
    add("7495:12723", 40, 39, "Off-hand", "+7 Str · +7 Int", { pick = "Enhancement Shaman" })
    add(
        "7495:12749",
        40,
        39,
        "Off-hand",
        "+7 Int · +4 Spirit · +7 Healing · +2 Spell damage",
        { pick = "Restoration Shaman" }
    )
    add("7555:12756", 40, 40, "Off-hand", "+14 Arcane", { pick = "Arcane Mage" })
    add("7555:12757", 40, 40, "Off-hand", "+14 Fire", { alternate = "Fire Mage" })
    add("7555:12758", 40, 40, "Off-hand", "+14 Frost", { alternate = "Frost Mage" })
    add("7555:12735", 40, 40, "Off-hand", "+22 Healing · +7 Spell damage", { alternate = "Holy Priest" })
    add("7555:12734", 40, 40, "Off-hand", "+12 Spell power", { alternate = "Balance Druid" })
    add("7555:12761", 40, 40, "Off-hand", "+14 Shadow", { alternate = "Warlock / Shadow Priest" })
    add("7555:12721", 40, 40, "Off-hand", "+7 Agi · +7 Stam", { pick = "Druid Tank" })
    add(
        "7555:12749",
        40,
        40,
        "Off-hand",
        "+7 Int · +4 Spirit · +7 Healing · +2 Spell damage",
        { alternate = "Restoration Druid" }
    )
    add("7555:12727", 40, 40, "Off-hand", "+7 Str · +7 Agi", { pick = "Feral Druid" })

    -- Level 40 • One-Hand
    add("3187:12733", 40, 39, "One-Hand", "+16 Attack power", { alternate = "Assassination Rogue" })

    -- Level 40 • Ranged
    add("3430:12728", 40, 39, "Ranged", "+6 Agi", { alternate = "Hunter" })
    add(
        "3430:12733",
        40,
        39,
        "Ranged",
        "+12 Attack power",
        { alternate = "Assassination Rogue / Combat Rogue" }
    )
    add("3430:12722", 40, 39, "Ranged", "+4 Str · +4 Stam", { alternate = "Warrior Tank" })
    add("3430:12727", 40, 39, "Ranged", "+4 Str · +4 Agi", { alternate = "Arms Warrior / Fury Warrior" })
    add("5216:12756", 40, 40, "Wand", "+9 Arcane", { alternate = "Arcane Mage" })
    add("5216:12757", 40, 40, "Wand", "+9 Fire", { alternate = "Fire Mage" })
    add("5216:12758", 40, 40, "Wand", "+9 Frost", { alternate = "Frost Mage" })
    add("5216:12735", 40, 40, "Wand", "+13 Healing · +4 Spell damage", { pick = "Holy Priest" })
    add("5216:12761", 40, 40, "Wand", "+9 Shadow", { pick = "Warlock / Shadow Priest" })

    -- Level 40 • Ring
    add("11973:12728", 40, 38, "Ring", "+10 Agi", { alternate = "Hunter" })
    add(
        "11973:12733",
        40,
        38,
        "Ring",
        "+20 Attack power",
        { alternate = "Assassination Rogue / Combat Rogue" }
    )
    add("11973:12722", 40, 38, "Ring", "+7 Str · +7 Stam", { alternate = "Warrior Tank" })
    add(
        "11973:12754",
        40,
        38,
        "Ring",
        "+7 Stam · +3 Defense · +4 Spell power",
        { alternate = "Paladin Tank" }
    )
    add(
        "11973:12723",
        40,
        38,
        "Ring",
        "+7 Str · +7 Int",
        { pick = "Enhancement Shaman / Retribution Paladin" }
    )
    add(
        "11973:12749",
        40,
        38,
        "Ring",
        "+7 Int · +4 Spirit · +7 Healing · +2 Spell damage",
        { pick = "Restoration Druid", alternate = "Holy Paladin / Holy Priest / Restoration Shaman" }
    )
    add(
        "11973:12727",
        40,
        38,
        "Ring",
        "+7 Str · +7 Agi",
        { pick = "Feral Druid", alternate = "Arms Warrior / Fury Warrior" }
    )

    -- Level 40 • Shoulders
    add(
        "14909:12753",
        40,
        40,
        "Shoulders",
        "+6 Str · +10 Stam · +3 Defense",
        { alternate = "Warrior Tank" }
    )
    add(
        "14909:12754",
        40,
        40,
        "Shoulders",
        "+10 Stam · +4 Defense · +5 Spell power",
        { alternate = "Paladin Tank" }
    )
    add("9912:12756", 40, 40, "Shoulders", "+20 Arcane", { pick = "Arcane Mage" })
    add("9912:12757", 40, 40, "Shoulders", "+20 Fire", { pick = "Fire Mage" })
    add("9912:12758", 40, 40, "Shoulders", "+20 Frost", { pick = "Frost Mage" })
    add("9912:12735", 40, 40, "Shoulders", "+31 Healing · +10 Spell damage", { pick = "Holy Priest" })
    add("9912:12761", 40, 40, "Shoulders", "+20 Shadow", { pick = "Warlock / Shadow Priest" })

    -- Level 40 • Two-Hand
    add("15251:12728", 40, 38, "Two-Hand", "+18 Agi", { alternate = "Hunter" })

    -- Level 40 • Waist
    add("10088:12753", 40, 40, "Waist", "+6 Str · +10 Stam · +3 Defense", { pick = "Warrior Tank" })
    add(
        "10088:12754",
        40,
        40,
        "Waist",
        "+10 Stam · +4 Defense · +5 Spell power",
        { alternate = "Paladin Tank" }
    )
    add("9906:12756", 40, 39, "Waist", "+20 Arcane", { pick = "Arcane Mage" })
    add("9906:12757", 40, 39, "Waist", "+20 Fire", { pick = "Fire Mage" })
    add("9906:12758", 40, 39, "Waist", "+20 Frost", { pick = "Frost Mage" })
    add(
        "9906:12735",
        40,
        39,
        "Waist",
        "+31 Healing · +10 Spell damage",
        { alternate = "Holy Paladin / Holy Priest" }
    )
    add("9906:12734", 40, 39, "Waist", "+16 Spell power", { pick = "Balance Druid / Elemental Shaman" })
    add("9906:12761", 40, 39, "Waist", "+20 Shadow", { pick = "Warlock / Shadow Priest" })
    add(
        "9906:12749",
        40,
        39,
        "Waist",
        "+10 Int · +6 Spirit · +10 Healing · +3 Spell damage",
        { alternate = "Restoration Druid / Restoration Shaman" }
    )
    add("9916:12728", 40, 39, "Waist", "+14 Agi", { pick = "Hunter" })
    add("9916:12733", 40, 39, "Waist", "+28 Attack power", { pick = "Assassination Rogue / Combat Rogue" })
    add("9916:12731", 40, 39, "Waist", "+14 Stam", { alternate = "Druid Tank" })
    add("9916:12732", 40, 39, "Waist", "+14 Str", { alternate = "Arms Warrior / Fury Warrior" })
    add("9916:12723", 40, 39, "Waist", "+9 Str · +9 Int", { alternate = "Enhancement Shaman" })
    add("9916:12727", 40, 39, "Waist", "+9 Str · +9 Agi", { alternate = "Feral Druid" })

    -- Level 40 • Wrist
    add("7534:12721", 40, 40, "Wrist", "+7 Agi · +7 Stam", { alternate = "Druid Tank" })
    add("7525:12756", 40, 40, "Wrist", "+14 Arcane", { pick = "Arcane Mage", alternate = "Balance Druid" })
    add("7525:12757", 40, 40, "Wrist", "+14 Fire", { pick = "Fire Mage" })
    add("7525:12758", 40, 40, "Wrist", "+14 Frost", { pick = "Frost Mage" })
    add("7525:12735", 40, 40, "Wrist", "+22 Healing · +7 Spell damage", { pick = "Holy Priest" })
    add("7525:12734", 40, 40, "Wrist", "+12 Spell power", { pick = "Balance Druid" })
    add("7525:12761", 40, 40, "Wrist", "+14 Shadow", { pick = "Warlock / Shadow Priest" })
    add(
        "7525:12749",
        40,
        40,
        "Wrist",
        "+7 Int · +4 Spirit · +7 Healing · +2 Spell damage",
        { pick = "Restoration Druid" }
    )
    add("10094:12722", 40, 40, "Wrist", "+7 Str · +7 Stam", { alternate = "Warrior Tank" })
    add("10094:12754", 40, 40, "Wrist", "+7 Stam · +3 Defense · +4 Spell power", { pick = "Paladin Tank" })

    -- Level 50 • Back
    add("10098:12728", 50, 48, "Back", "+13 Agi", { alternate = "Hunter" })
    add("10098:12756", 50, 48, "Back", "+19 Arcane", { pick = "Arcane Mage", alternate = "Balance Druid" })
    add("10098:12757", 50, 48, "Back", "+19 Fire", { pick = "Fire Mage" })
    add("10098:12758", 50, 48, "Back", "+19 Frost", { pick = "Frost Mage" })
    add(
        "10098:12735",
        50,
        48,
        "Back",
        "+29 Healing · +10 Spell damage",
        { alternate = "Holy Paladin / Holy Priest" }
    )
    add("10098:12734", 50, 48, "Back", "+15 Spell power", { pick = "Balance Druid / Elemental Shaman" })
    add(
        "10098:12733",
        50,
        48,
        "Back",
        "+26 Attack power",
        { alternate = "Assassination Rogue / Combat Rogue" }
    )
    add("10098:12761", 50, 48, "Back", "+19 Shadow", { pick = "Warlock / Shadow Priest" })
    add("10098:12723", 50, 48, "Back", "+9 Str · +9 Int", { pick = "Enhancement Shaman" })
    add(
        "10098:12749",
        50,
        48,
        "Back",
        "+9 Int · +5 Spirit · +9 Healing · +3 Spell damage",
        { alternate = "Restoration Druid / Restoration Shaman" }
    )
    add(
        "10098:12727",
        50,
        48,
        "Back",
        "+9 Str · +9 Agi",
        { pick = "Arms Warrior / Fury Warrior", alternate = "Feral Druid" }
    )
    add("10231:12753", 50, 50, "Back", "+5 Str · +9 Stam · +3 Defense", { alternate = "Warrior Tank" })
    add(
        "10231:12754",
        50,
        50,
        "Back",
        "+9 Stam · +4 Defense · +5 Spell power",
        { alternate = "Paladin Tank" }
    )
    add("10231:12721", 50, 50, "Back", "+9 Agi · +9 Stam", { alternate = "Druid Tank" })

    -- Level 50 • Chest
    add("10057:12756", 50, 50, "Chest", "+34 Arcane", { pick = "Arcane Mage", alternate = "Balance Druid" })
    add("10057:12757", 50, 50, "Chest", "+34 Fire", { pick = "Fire Mage" })
    add("10057:12758", 50, 50, "Chest", "+34 Frost", { pick = "Frost Mage" })
    add(
        "10057:12735",
        50,
        50,
        "Chest",
        "+53 Healing · +18 Spell damage",
        { alternate = "Holy Paladin / Holy Priest" }
    )
    add("10057:12734", 50, 50, "Chest", "+28 Spell power", { pick = "Balance Druid / Elemental Shaman" })
    add("10057:12761", 50, 50, "Chest", "+34 Shadow", { pick = "Warlock / Shadow Priest" })
    add(
        "10057:12749",
        50,
        50,
        "Chest",
        "+17 Int · +10 Spirit · +17 Healing · +6 Spell damage",
        { alternate = "Restoration Druid / Restoration Shaman" }
    )
    add("10240:12753", 50, 50, "Chest", "+10 Str · +17 Stam · +5 Defense", { alternate = "Warrior Tank" })
    add(
        "10240:12754",
        50,
        50,
        "Chest",
        "+17 Stam · +7 Defense · +9 Spell power",
        { alternate = "Paladin Tank" }
    )
    add(
        "10070:12733",
        50,
        50,
        "Chest",
        "+48 Attack power",
        { pick = "Combat Rogue", alternate = "Assassination Rogue" }
    )
    add("10070:12731", 50, 50, "Chest", "+24 Stam", { alternate = "Druid Tank" })
    add("10070:12727", 50, 50, "Chest", "+16 Str · +16 Agi", { alternate = "Feral Druid" })

    -- Level 50 • Feet
    add("10179:12756", 50, 49, "Feet", "+24 Arcane", { alternate = "Arcane Mage" })
    add("10179:12757", 50, 49, "Feet", "+24 Fire", { alternate = "Fire Mage" })
    add("10179:12758", 50, 49, "Feet", "+24 Frost", { pick = "Frost Mage" })
    add("10179:12735", 50, 49, "Feet", "+37 Healing · +12 Spell damage", { alternate = "Holy Priest" })
    add("10179:12761", 50, 49, "Feet", "+24 Shadow", { pick = "Warlock / Shadow Priest" })
    add("15181:12728", 50, 50, "Feet", "+18 Agi", { alternate = "Hunter" })
    add("15181:12756", 50, 50, "Feet", "+26 Arcane", { alternate = "Balance Druid" })
    add(
        "15181:12734",
        50,
        50,
        "Feet",
        "+21 Spell power",
        { pick = "Balance Druid", alternate = "Elemental Shaman" }
    )
    add(
        "15181:12733",
        50,
        50,
        "Feet",
        "+36 Attack power",
        { alternate = "Assassination Rogue / Combat Rogue" }
    )
    add("15181:12731", 50, 50, "Feet", "+18 Stam", { alternate = "Druid Tank" })
    add("15181:12723", 50, 50, "Feet", "+12 Str · +12 Int", { alternate = "Enhancement Shaman" })
    add(
        "15181:12749",
        50,
        50,
        "Feet",
        "+13 Int · +7 Spirit · +13 Healing · +4 Spell damage",
        { alternate = "Restoration Druid / Restoration Shaman" }
    )
    add("15181:12727", 50, 50, "Feet", "+12 Str · +12 Agi", { alternate = "Feral Druid" })

    -- Level 50 • Hands
    add("10110:12728", 50, 50, "Hands", "+18 Agi", { alternate = "Hunter" })
    add(
        "10110:12733",
        50,
        50,
        "Hands",
        "+36 Attack power",
        { pick = "Combat Rogue", alternate = "Assassination Rogue" }
    )
    add("10110:12731", 50, 50, "Hands", "+18 Stam", { alternate = "Druid Tank" })
    add("10110:12723", 50, 50, "Hands", "+12 Str · +12 Int", { alternate = "Enhancement Shaman" })
    add("10110:12727", 50, 50, "Hands", "+12 Str · +12 Agi", { alternate = "Feral Druid" })

    -- Level 50 • Head
    add("14961:12753", 50, 50, "Head", "+10 Str · +17 Stam · +5 Defense", { pick = "Warrior Tank" })
    add(
        "14961:12754",
        50,
        50,
        "Head",
        "+17 Stam · +7 Defense · +9 Spell power",
        { alternate = "Paladin Tank" }
    )
    add("10175:12756", 50, 50, "Head", "+34 Arcane", { pick = "Arcane Mage" })
    add("10175:12757", 50, 50, "Head", "+34 Fire", { alternate = "Fire Mage" })
    add("10175:12758", 50, 50, "Head", "+34 Frost", { pick = "Frost Mage" })
    add(
        "10175:12735",
        50,
        50,
        "Head",
        "+53 Healing · +18 Spell damage",
        { alternate = "Holy Paladin / Holy Priest" }
    )
    add("10175:12734", 50, 50, "Head", "+28 Spell power", { alternate = "Balance Druid / Elemental Shaman" })
    add("10175:12761", 50, 50, "Head", "+34 Shadow", { pick = "Warlock / Shadow Priest" })
    add(
        "10175:12749",
        50,
        50,
        "Head",
        "+17 Int · +10 Spirit · +17 Healing · +6 Spell damage",
        { alternate = "Restoration Druid / Restoration Shaman" }
    )
    add("10187:12728", 50, 50, "Head", "+24 Agi", { alternate = "Hunter" })
    add(
        "10187:12733",
        50,
        50,
        "Head",
        "+48 Attack power",
        { pick = "Combat Rogue", alternate = "Assassination Rogue" }
    )
    add("10187:12731", 50, 50, "Head", "+24 Stam", { pick = "Druid Tank" })
    add("10187:12723", 50, 50, "Head", "+16 Str · +16 Int", { pick = "Enhancement Shaman" })
    add(
        "10187:12727",
        50,
        50,
        "Head",
        "+16 Str · +16 Agi",
        { pick = "Feral Druid", alternate = "Arms Warrior / Fury Warrior" }
    )

    -- Level 50 • Legs
    add("14295:12756", 50, 50, "Legs", "+34 Arcane", { pick = "Arcane Mage" })
    add("14295:12757", 50, 50, "Legs", "+34 Fire", { pick = "Fire Mage" })
    add("14295:12758", 50, 50, "Legs", "+34 Frost", { pick = "Frost Mage" })
    add(
        "14295:12735",
        50,
        50,
        "Legs",
        "+53 Healing · +18 Spell damage",
        { pick = "Holy Paladin", alternate = "Holy Priest" }
    )
    add("14295:12734", 50, 50, "Legs", "+28 Spell power", { pick = "Balance Druid / Elemental Shaman" })
    add("14295:12761", 50, 50, "Legs", "+34 Shadow", { pick = "Warlock / Shadow Priest" })
    add(
        "14295:12749",
        50,
        50,
        "Legs",
        "+17 Int · +10 Spirit · +17 Healing · +6 Spell damage",
        { alternate = "Restoration Druid / Restoration Shaman" }
    )
    add("14928:12753", 50, 50, "Legs", "+10 Str · +17 Stam · +5 Defense", { alternate = "Warrior Tank" })
    add(
        "14928:12754",
        50,
        50,
        "Legs",
        "+17 Stam · +7 Defense · +9 Spell power",
        { alternate = "Paladin Tank" }
    )
    add("14928:12727", 50, 50, "Legs", "+16 Str · +16 Agi", { pick = "Arms Warrior / Fury Warrior" })
    add("15186:12728", 50, 50, "Legs", "+24 Agi", { alternate = "Hunter" })
    add("15186:12733", 50, 50, "Legs", "+48 Attack power", { pick = "Assassination Rogue / Combat Rogue" })
    add("15186:12731", 50, 50, "Legs", "+24 Stam", { alternate = "Druid Tank" })
    add("15186:12723", 50, 50, "Legs", "+16 Str · +16 Int", { pick = "Enhancement Shaman" })
    add("15186:12727", 50, 50, "Legs", "+16 Str · +16 Agi", { alternate = "Feral Druid" })

    -- Level 50 • Main Hand
    add("12527:13022", 50, 48, "Main Hand", "+32 Attack power", { alternate = "Combat Rogue" })
    add(
        "12527:13021",
        50,
        48,
        "Main Hand",
        "+11 Str · +10 Attack power",
        { alternate = "Enhancement Shaman" }
    )
    add(
        "12527:13018",
        50,
        48,
        "Main Hand",
        "+7 Str · +7 Agi · +10 Attack power",
        { alternate = "Fury Warrior" }
    )

    -- Level 50 • Neck
    add("12025:12728", 50, 49, "Neck", "+13 Agi", { alternate = "Hunter" })
    add(
        "12025:12733",
        50,
        49,
        "Neck",
        "+26 Attack power",
        { alternate = "Assassination Rogue / Combat Rogue" }
    )
    add(
        "12025:12723",
        50,
        49,
        "Neck",
        "+9 Str · +9 Int",
        { pick = "Enhancement Shaman / Retribution Paladin" }
    )
    add("12025:12721", 50, 49, "Neck", "+9 Agi · +9 Stam", { alternate = "Druid Tank" })
    add(
        "12025:12749",
        50,
        49,
        "Neck",
        "+9 Int · +5 Spirit · +9 Healing · +3 Spell damage",
        { alternate = "Holy Paladin / Holy Priest / Restoration Druid / Restoration Shaman" }
    )
    add(
        "12025:12727",
        50,
        49,
        "Neck",
        "+9 Str · +9 Agi",
        { pick = "Arms Warrior", alternate = "Feral Druid / Fury Warrior" }
    )

    -- Level 50 • Off-hand
    add("9944:12727", 50, 48, "Off-hand", "+9 Str · +9 Agi", { pick = "Feral Druid" })
    add("10078:12735", 50, 48, "Off-hand", "+29 Healing · +10 Spell damage", { alternate = "Holy Paladin" })
    add("10078:12734", 50, 48, "Off-hand", "+15 Spell power", { pick = "Elemental Shaman" })
    add("10078:12723", 50, 48, "Off-hand", "+9 Str · +9 Int", { pick = "Enhancement Shaman" })
    add(
        "10078:12749",
        50,
        48,
        "Off-hand",
        "+9 Int · +5 Spirit · +9 Healing · +3 Spell damage",
        { alternate = "Restoration Shaman" }
    )

    -- Level 50 • One-Hand
    add("15237:12733", 50, 50, "One-Hand", "+20 Attack power", { alternate = "Combat Rogue" })
    add("15237:12727", 50, 50, "One-Hand", "+7 Str · +7 Agi", { alternate = "Fury Warrior" })

    -- Level 50 • Ranged
    add("15291:12722", 50, 46, "Ranged", "+5 Str · +5 Stam", { alternate = "Warrior Tank" })
    add("15291:12727", 50, 46, "Ranged", "+5 Str · +5 Agi", { alternate = "Arms Warrior" })
    add("15279:12756", 50, 46, "Wand", "+10 Arcane", { alternate = "Arcane Mage" })
    add("15279:12757", 50, 46, "Wand", "+10 Fire", { alternate = "Fire Mage" })
    add("15279:12758", 50, 46, "Wand", "+10 Frost", { alternate = "Frost Mage" })
    add("15279:12761", 50, 46, "Wand", "+10 Shadow", { pick = "Warlock", alternate = "Shadow Priest" })
    add(
        "15279:12749",
        50,
        46,
        "Wand",
        "+5 Int · +3 Spirit · +5 Healing · +2 Spell damage",
        { pick = "Holy Priest" }
    )

    -- Level 50 • Shoulders
    add("10172:12756", 50, 50, "Shoulders", "+26 Arcane", { pick = "Arcane Mage" })
    add("10172:12757", 50, 50, "Shoulders", "+26 Fire", { pick = "Fire Mage" })
    add("10172:12758", 50, 50, "Shoulders", "+26 Frost", { pick = "Frost Mage" })
    add("10172:12735", 50, 50, "Shoulders", "+40 Healing · +13 Spell damage", { alternate = "Holy Priest" })
    add("10172:12761", 50, 50, "Shoulders", "+26 Shadow", { pick = "Warlock / Shadow Priest" })

    -- Level 50 • Two-Hand
    add("15254:12728", 50, 49, "Two-Hand", "+23 Agi", { alternate = "Hunter" })
    add("15254:12729", 50, 49, "Two-Hand", "+23 Int", { alternate = "Holy Paladin" })
    add("15275:12731", 50, 49, "Two-Hand", "+23 Stam", { alternate = "Druid Tank" })

    -- Level 50 • Waist
    add("14304:12756", 50, 50, "Waist", "+26 Arcane", { alternate = "Arcane Mage / Balance Druid" })
    add("14304:12757", 50, 50, "Waist", "+26 Fire", { pick = "Fire Mage" })
    add("14304:12758", 50, 50, "Waist", "+26 Frost", { pick = "Frost Mage" })
    add("14304:12735", 50, 50, "Waist", "+40 Healing · +13 Spell damage", { alternate = "Holy Priest" })
    add("14304:12734", 50, 50, "Waist", "+21 Spell power", { pick = "Balance Druid" })
    add("14304:12761", 50, 50, "Waist", "+26 Shadow", { pick = "Warlock / Shadow Priest" })
    add(
        "14304:12749",
        50,
        50,
        "Waist",
        "+13 Int · +7 Spirit · +13 Healing · +4 Spell damage",
        { alternate = "Restoration Druid" }
    )
    add("10122:12728", 50, 50, "Waist", "+18 Agi", { alternate = "Hunter" })
    add("10122:12735", 50, 50, "Waist", "+40 Healing · +13 Spell damage", { alternate = "Holy Paladin" })
    add("10122:12734", 50, 50, "Waist", "+21 Spell power", { alternate = "Elemental Shaman" })
    add("10122:12723", 50, 50, "Waist", "+12 Str · +12 Int", { alternate = "Enhancement Shaman" })
    add(
        "10122:12749",
        50,
        50,
        "Waist",
        "+13 Int · +7 Spirit · +13 Healing · +4 Spell damage",
        { alternate = "Restoration Shaman" }
    )
    add("10122:12727", 50, 50, "Waist", "+12 Str · +12 Agi", { alternate = "Arms Warrior / Fury Warrior" })
    add(
        "10109:12733",
        50,
        49,
        "Waist",
        "+34 Attack power",
        { alternate = "Assassination Rogue / Combat Rogue" }
    )
    add("10109:12731", 50, 49, "Waist", "+17 Stam", { alternate = "Druid Tank" })
    add("10109:12727", 50, 49, "Waist", "+11 Str · +11 Agi", { alternate = "Feral Druid" })

    -- Level 50 • Wrist
    add("10096:12756", 50, 49, "Wrist", "+19 Arcane", { pick = "Arcane Mage" })
    add("10096:12757", 50, 49, "Wrist", "+19 Fire", { pick = "Fire Mage" })
    add("10096:12758", 50, 49, "Wrist", "+19 Frost", { pick = "Frost Mage" })
    add("10096:12735", 50, 49, "Wrist", "+29 Healing · +10 Spell damage", { alternate = "Holy Priest" })
    add("10096:12761", 50, 49, "Wrist", "+19 Shadow", { pick = "Warlock / Shadow Priest" })
    add("14974:12753", 50, 50, "Wrist", "+5 Str · +9 Stam · +3 Defense", { alternate = "Warrior Tank" })
    add(
        "14974:12754",
        50,
        50,
        "Wrist",
        "+9 Stam · +4 Defense · +5 Spell power",
        { alternate = "Paladin Tank" }
    )

    -- Level 60 • Back
    add("10249:12728", 60, 56, "Back", "+15 Agi", { alternate = "Hunter" })
    add(
        "10249:12756",
        60,
        56,
        "Back",
        "+21 Arcane",
        { pick = "Arcane Mage", alternate = "Balance Druid", raidAlternate = "Arcane Mage" }
    )
    add("10249:12757", 60, 56, "Back", "+21 Fire", { alternate = "Fire Mage", raidAlternate = "Fire Mage" })
    add("10249:12758", 60, 56, "Back", "+21 Frost", { pick = "Frost Mage", raidAlternate = "Frost Mage" })
    add(
        "10249:12734",
        60,
        56,
        "Back",
        "+18 Spell power",
        { pick = "Balance Druid / Elemental Shaman", raidAlternate = "Balance Druid / Elemental Shaman" }
    )
    add(
        "10249:12733",
        60,
        56,
        "Back",
        "+30 Attack power",
        { alternate = "Assassination Rogue / Combat Rogue" }
    )
    add("10249:12761", 60, 56, "Back", "+21 Shadow", {
        pick = "Warlock",
        alternate = "Shadow Priest",
        raidPick = "Warlock",
        raidAlternate = "Shadow Priest",
    })
    add(
        "10249:12723",
        60,
        56,
        "Back",
        "+10 Str · +10 Int",
        { alternate = "Enhancement Shaman", raidAlternate = "Enhancement Shaman" }
    )
    add(
        "10249:12727",
        60,
        56,
        "Back",
        "+10 Str · +10 Agi",
        { alternate = "Arms Warrior / Feral Druid / Fury Warrior" }
    )

    -- Level 60 • Chest
    add("10264:12733", 60, 60, "Chest", "+58 Attack power", { alternate = "Combat Rogue" })
    add("10264:12731", 60, 60, "Chest", "+29 Stam", { alternate = "Druid Tank" })
    add(
        "10246:12756",
        60,
        60,
        "Chest",
        "+41 Arcane",
        { alternate = "Arcane Mage", raidAlternate = "Arcane Mage" }
    )
    add("10246:12757", 60, 60, "Chest", "+41 Fire", { alternate = "Fire Mage", raidAlternate = "Fire Mage" })
    add(
        "10246:12758",
        60,
        60,
        "Chest",
        "+41 Frost",
        { alternate = "Frost Mage", raidAlternate = "Frost Mage" }
    )
    add(
        "10246:12734",
        60,
        60,
        "Chest",
        "+34 Spell power",
        { pick = "Balance Druid / Elemental Shaman", raidAlternate = "Balance Druid" }
    )
    add(
        "10246:12761",
        60,
        60,
        "Chest",
        "+41 Shadow",
        { alternate = "Warlock / Shadow Priest", raidAlternate = "Warlock / Shadow Priest" }
    )
    add("10151:12727", 60, 59, "Chest", "+19 Str · +19 Agi", { alternate = "Feral Druid" })

    -- Level 60 • Feet
    add(
        "10247:12756",
        60,
        58,
        "Feet",
        "+30 Arcane",
        { pick = "Arcane Mage", alternate = "Balance Druid", raidAlternate = "Arcane Mage" }
    )
    add("10247:12757", 60, 58, "Feet", "+30 Fire", { alternate = "Fire Mage", raidAlternate = "Fire Mage" })
    add("10247:12758", 60, 58, "Feet", "+30 Frost", { pick = "Frost Mage", raidAlternate = "Frost Mage" })
    add(
        "10247:12734",
        60,
        58,
        "Feet",
        "+25 Spell power",
        { alternate = "Balance Druid / Elemental Shaman", raidAlternate = "Balance Druid / Elemental Shaman" }
    )
    add(
        "10247:12761",
        60,
        58,
        "Feet",
        "+30 Shadow",
        { pick = "Warlock / Shadow Priest", raidAlternate = "Warlock / Shadow Priest" }
    )
    add("10270:12723", 60, 58, "Feet", "+14 Str · +14 Int", { alternate = "Enhancement Shaman" })
    add("10270:12727", 60, 58, "Feet", "+14 Str · +14 Agi", { alternate = "Arms Warrior / Fury Warrior" })
    add("15435:12733", 60, 58, "Feet", "+42 Attack power", { alternate = "Combat Rogue" })
    add(
        "15435:12727",
        60,
        58,
        "Feet",
        "+14 Str · +14 Agi",
        { alternate = "Feral Druid", raidAlternate = "Feral Druid" }
    )

    -- Level 60 • Hands
    add(
        "10251:12756",
        60,
        58,
        "Hands",
        "+30 Arcane",
        { alternate = "Arcane Mage", raidAlternate = "Arcane Mage" }
    )
    add("10251:12757", 60, 58, "Hands", "+30 Fire", { alternate = "Fire Mage", raidAlternate = "Fire Mage" })
    add(
        "10251:12758",
        60,
        58,
        "Hands",
        "+30 Frost",
        { alternate = "Frost Mage", raidAlternate = "Frost Mage" }
    )
    add(
        "10251:12761",
        60,
        58,
        "Hands",
        "+30 Shadow",
        { alternate = "Warlock / Shadow Priest", raidAlternate = "Warlock / Shadow Priest" }
    )
    add(
        "10251:12749",
        60,
        58,
        "Hands",
        "+15 Int · +9 Spirit · +15 Healing · +5 Spell damage",
        { alternate = "Holy Priest / Restoration Druid / Restoration Shaman" }
    )

    -- Level 60 • Head
    add(
        "10261:12733",
        60,
        58,
        "Head",
        "+56 Attack power",
        { alternate = "Combat Rogue", raidAlternate = "Combat Rogue" }
    )
    add("10261:12723", 60, 58, "Head", "+19 Str · +19 Int", { alternate = "Enhancement Shaman" })
    add(
        "10261:12727",
        60,
        58,
        "Head",
        "+19 Str · +19 Agi",
        { alternate = "Arms Warrior / Feral Druid / Fury Warrior", raidAlternate = "Feral Druid" }
    )
    add(
        "10250:12756",
        60,
        58,
        "Head",
        "+40 Arcane",
        { alternate = "Arcane Mage / Balance Druid", raidAlternate = "Arcane Mage" }
    )
    add("10250:12757", 60, 58, "Head", "+40 Fire", { alternate = "Fire Mage", raidAlternate = "Fire Mage" })
    add("10250:12758", 60, 58, "Head", "+40 Frost", { pick = "Frost Mage", raidAlternate = "Frost Mage" })
    add(
        "10250:12734",
        60,
        58,
        "Head",
        "+33 Spell power",
        { alternate = "Balance Druid / Elemental Shaman", raidAlternate = "Balance Druid / Elemental Shaman" }
    )
    add(
        "10250:12761",
        60,
        58,
        "Head",
        "+40 Shadow",
        { pick = "Warlock / Shadow Priest", raidAlternate = "Warlock / Shadow Priest" }
    )

    -- Level 60 • Legs
    add("10262:12721", 60, 59, "Legs", "+19 Agi · +19 Stam", { alternate = "Druid Tank" })
    add(
        "10141:12756",
        60,
        58,
        "Legs",
        "+40 Arcane",
        { pick = "Arcane Mage", alternate = "Balance Druid", raidAlternate = "Arcane Mage" }
    )
    add("10141:12757", 60, 58, "Legs", "+40 Fire", { pick = "Fire Mage", raidPick = "Fire Mage" })
    add("10141:12758", 60, 58, "Legs", "+40 Frost", { pick = "Frost Mage", raidPick = "Frost Mage" })
    add(
        "10141:12734",
        60,
        58,
        "Legs",
        "+33 Spell power",
        { alternate = "Balance Druid / Elemental Shaman", raidAlternate = "Balance Druid" }
    )
    add(
        "10141:12761",
        60,
        58,
        "Legs",
        "+40 Shadow",
        { pick = "Warlock / Shadow Priest", raidPick = "Warlock / Shadow Priest" }
    )
    add(
        "10141:12749",
        60,
        58,
        "Legs",
        "+20 Int · +11 Spirit · +20 Healing · +7 Spell damage",
        { alternate = "Holy Priest / Restoration Druid" }
    )
    add(
        "10152:12733",
        60,
        58,
        "Legs",
        "+56 Attack power",
        { alternate = "Assassination Rogue / Combat Rogue", raidAlternate = "Combat Rogue" }
    )
    add("10152:12723", 60, 58, "Legs", "+19 Str · +19 Int", { alternate = "Enhancement Shaman" })
    add(
        "10152:12727",
        60,
        58,
        "Legs",
        "+19 Str · +19 Agi",
        { alternate = "Arms Warrior / Feral Druid / Fury Warrior", raidAlternate = "Feral Druid" }
    )

    -- Level 60 • Neck
    add("12048:12728", 60, 60, "Neck", "+16 Agi", { alternate = "Hunter" })
    add(
        "12048:12733",
        60,
        60,
        "Neck",
        "+32 Attack power",
        { alternate = "Assassination Rogue / Combat Rogue" }
    )
    add("12048:12753", 60, 60, "Neck", "+7 Str · +12 Stam · +3 Defense", { alternate = "Warrior Tank" })
    add("12048:12723", 60, 60, "Neck", "+11 Str · +11 Int", {
        alternate = "Enhancement Shaman / Retribution Paladin",
        raidAlternate = "Enhancement Shaman / Retribution Paladin",
    })
    add("12048:12749", 60, 60, "Neck", "+12 Int · +7 Spirit · +11 Healing · +4 Spell damage", {
        alternate = "Holy Paladin / Holy Priest / Restoration Druid / Restoration Shaman",
        raidAlternate = "Holy Paladin / Holy Priest / Restoration Druid / Restoration Shaman",
    })
    add(
        "12048:12727",
        60,
        60,
        "Neck",
        "+11 Str · +11 Agi",
        { alternate = "Arms Warrior / Feral Druid / Fury Warrior" }
    )

    -- Level 60 • Off-hand
    add(
        "15941:12756",
        60,
        59,
        "Off-hand",
        "+23 Arcane",
        { alternate = "Arcane Mage", raidAlternate = "Arcane Mage" }
    )
    add(
        "15941:12757",
        60,
        59,
        "Off-hand",
        "+23 Fire",
        { alternate = "Fire Mage", raidAlternate = "Fire Mage" }
    )
    add(
        "15941:12758",
        60,
        59,
        "Off-hand",
        "+23 Frost",
        { alternate = "Frost Mage", raidAlternate = "Frost Mage" }
    )
    add(
        "15941:12734",
        60,
        59,
        "Off-hand",
        "+19 Spell power",
        { alternate = "Balance Druid", raidAlternate = "Balance Druid" }
    )
    add(
        "15941:12761",
        60,
        59,
        "Off-hand",
        "+23 Shadow",
        { alternate = "Warlock / Shadow Priest", raidAlternate = "Warlock / Shadow Priest" }
    )
    add(
        "15941:12721",
        60,
        59,
        "Off-hand",
        "+11 Agi · +11 Stam",
        { pick = "Druid Tank", raidAlternate = "Druid Tank" }
    )
    add(
        "15941:12749",
        60,
        59,
        "Off-hand",
        "+12 Int · +7 Spirit · +11 Healing · +4 Spell damage",
        { alternate = "Holy Priest / Restoration Druid", raidAlternate = "Holy Priest / Restoration Druid" }
    )
    add(
        "15941:12727",
        60,
        59,
        "Off-hand",
        "+11 Str · +11 Agi",
        { pick = "Feral Druid", raidPick = "Feral Druid" }
    )
    add(
        "10158:12734",
        60,
        59,
        "Off-hand",
        "+19 Spell power",
        { alternate = "Elemental Shaman", raidAlternate = "Elemental Shaman" }
    )
    add(
        "10158:12723",
        60,
        59,
        "Off-hand",
        "+11 Str · +11 Int",
        { pick = "Enhancement Shaman", raidPick = "Enhancement Shaman" }
    )
    add("10158:12749", 60, 59, "Off-hand", "+12 Int · +7 Spirit · +11 Healing · +4 Spell damage", {
        alternate = "Holy Paladin / Restoration Shaman",
        raidAlternate = "Holy Paladin / Restoration Shaman",
    })

    -- Level 60 • Ranged
    add("15289:12733", 60, 60, "Ranged", "+18 Attack power", { alternate = "Combat Rogue" })
    add(
        "15289:12753",
        60,
        60,
        "Ranged",
        "+4 Str · +7 Stam · +2 Defense",
        { alternate = "Warrior Tank", raidAlternate = "Warrior Tank" }
    )
    add("15289:12727", 60, 60, "Ranged", "+6 Str · +6 Agi", { alternate = "Arms Warrior" })
    add(
        "15283:12756",
        60,
        59,
        "Wand",
        "+13 Arcane",
        { alternate = "Arcane Mage", raidAlternate = "Arcane Mage" }
    )
    add("15283:12757", 60, 59, "Wand", "+13 Fire", { alternate = "Fire Mage", raidAlternate = "Fire Mage" })
    add("15283:12758", 60, 59, "Wand", "+13 Frost", { pick = "Frost Mage", raidAlternate = "Frost Mage" })
    add(
        "15283:12761",
        60,
        59,
        "Wand",
        "+13 Shadow",
        { alternate = "Warlock / Shadow Priest", raidAlternate = "Warlock / Shadow Priest" }
    )
    add(
        "15283:12749",
        60,
        59,
        "Wand",
        "+7 Int · +4 Spirit · +6 Healing · +2 Spell damage",
        { alternate = "Holy Priest", raidAlternate = "Holy Priest" }
    )

    -- Level 60 • Ring
    add("11980:12728", 60, 59, "Ring", "+16 Agi", { alternate = "Hunter" })
    add(
        "11980:12733",
        60,
        59,
        "Ring",
        "+32 Attack power",
        { alternate = "Assassination Rogue / Combat Rogue" }
    )
    add(
        "11980:12723",
        60,
        59,
        "Ring",
        "+11 Str · +11 Int",
        { alternate = "Enhancement Shaman / Retribution Paladin" }
    )
    add(
        "11980:12749",
        60,
        59,
        "Ring",
        "+12 Int · +7 Spirit · +11 Healing · +4 Spell damage",
        { alternate = "Restoration Druid / Restoration Shaman" }
    )
    add("11980:12727", 60, 59, "Ring", "+11 Str · +11 Agi", {
        pick = "Feral Druid",
        alternate = "Arms Warrior / Fury Warrior",
        raidAlternate = "Arms Warrior / Feral Druid / Fury Warrior",
    })

    -- Level 60 • Shoulders
    add(
        "10263:12733",
        60,
        58,
        "Shoulders",
        "+42 Attack power",
        { alternate = "Assassination Rogue / Combat Rogue", raidAlternate = "Combat Rogue" }
    )
    add("10263:12723", 60, 58, "Shoulders", "+14 Str · +14 Int", { alternate = "Enhancement Shaman" })
    add("10263:12727", 60, 58, "Shoulders", "+14 Str · +14 Agi", {
        alternate = "Arms Warrior / Feral Druid / Fury Warrior",
        raidAlternate = "Arms Warrior / Feral Druid / Fury Warrior",
    })
    add(
        "10253:12756",
        60,
        58,
        "Shoulders",
        "+30 Arcane",
        { alternate = "Arcane Mage", raidAlternate = "Arcane Mage" }
    )
    add(
        "10253:12757",
        60,
        58,
        "Shoulders",
        "+30 Fire",
        { alternate = "Fire Mage", raidAlternate = "Fire Mage" }
    )
    add(
        "10253:12758",
        60,
        58,
        "Shoulders",
        "+30 Frost",
        { alternate = "Frost Mage", raidAlternate = "Frost Mage" }
    )
    add(
        "10253:12734",
        60,
        58,
        "Shoulders",
        "+25 Spell power",
        { alternate = "Balance Druid / Elemental Shaman", raidAlternate = "Balance Druid / Elemental Shaman" }
    )
    add(
        "10253:12761",
        60,
        58,
        "Shoulders",
        "+30 Shadow",
        { pick = "Warlock / Shadow Priest", raidPick = "Warlock / Shadow Priest" }
    )
    add(
        "10253:12749",
        60,
        58,
        "Shoulders",
        "+15 Int · +9 Spirit · +15 Healing · +5 Spell damage",
        { alternate = "Holy Priest" }
    )

    -- Level 60 • Two-Hand
    add("15267:12721", 60, 58, "Two-Hand", "+19 Agi · +19 Stam", { alternate = "Druid Tank" })
    add("15258:12728", 60, 60, "Two-Hand", "+29 Agi", { alternate = "Hunter" })
    add(
        "15258:12729",
        60,
        60,
        "Two-Hand",
        "+29 Int",
        { alternate = "Holy Paladin", raidAlternate = "Holy Paladin" }
    )

    -- Level 60 • Waist
    add(
        "10259:12733",
        60,
        57,
        "Waist",
        "+40 Attack power",
        { alternate = "Assassination Rogue / Combat Rogue", raidAlternate = "Combat Rogue" }
    )
    add(
        "10144:12756",
        60,
        55,
        "Waist",
        "+29 Arcane",
        { alternate = "Arcane Mage / Balance Druid", raidAlternate = "Arcane Mage" }
    )
    add("10144:12757", 60, 55, "Waist", "+29 Fire", { alternate = "Fire Mage", raidAlternate = "Fire Mage" })
    add(
        "10144:12758",
        60,
        55,
        "Waist",
        "+29 Frost",
        { alternate = "Frost Mage", raidAlternate = "Frost Mage" }
    )
    add(
        "10144:12734",
        60,
        55,
        "Waist",
        "+23 Spell power",
        { alternate = "Balance Druid / Elemental Shaman", raidAlternate = "Balance Druid" }
    )
    add("10144:12761", 60, 55, "Waist", "+29 Shadow", {
        pick = "Shadow Priest",
        alternate = "Warlock",
        raidPick = "Shadow Priest",
        raidAlternate = "Warlock",
    })
    add("10154:12728", 60, 56, "Waist", "+20 Agi", { alternate = "Hunter" })
    add("10145:12727", 60, 54, "Waist", "+13 Str · +13 Agi", { alternate = "Feral Druid" })

    -- Level 60 • Wrist
    add("10136:12734", 60, 55, "Wrist", "+18 Spell power", {
        pick = "Balance Druid / Elemental Shaman",
        raidPick = "Balance Druid",
        raidAlternate = "Elemental Shaman",
    })
    add(
        "10136:12749",
        60,
        55,
        "Wrist",
        "+11 Int · +6 Spirit · +11 Healing · +4 Spell damage",
        { alternate = "Restoration Druid" }
    )
    add("10147:12728", 60, 55, "Wrist", "+15 Agi", { alternate = "Hunter" })
    add(
        "10147:12733",
        60,
        55,
        "Wrist",
        "+30 Attack power",
        { alternate = "Assassination Rogue / Combat Rogue" }
    )
    add("10147:12723", 60, 55, "Wrist", "+10 Str · +10 Int", { alternate = "Enhancement Shaman" })
    add(
        "10147:12727",
        60,
        55,
        "Wrist",
        "+10 Str · +10 Agi",
        { alternate = "Arms Warrior / Feral Druid / Fury Warrior", raidAlternate = "Feral Druid" }
    )
end
