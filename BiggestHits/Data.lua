-- Default settings, categories, colours and sample records.
local _, ns = ...

ns.DEFAULTS = {
    locked = false, minimap = true, minimapAngle = 150, onlyCurrent = false,
    width = 420, height = 480, scale = 1, rowHeight = 22, iconSize = 18,
    font = "Friz Quadrata", fontSize = 12, outline = false, bgAlpha = 0.85, rowAlpha = 0.45,
    directDmg = true, dotDmg = true, heal = true, hot = true, petDmg = true,
    mergeRanks = false, effectiveHeal = false, where = "all",
    announce = "self", announceMin = 0, toast = true, toastSound = false,
}

ns.RANGES = {
    width = { 300, 800 }, height = { 240, 1000 }, scale = { 0.5, 2 },
    rowHeight = { 16, 36 }, iconSize = { 12, 32 }, fontSize = { 8, 20 },
    bgAlpha = { 0, 1 }, rowAlpha = { 0, 1 },
}

ns.CATEGORIES = {
    { key = "DIRECT_DMG", setting = "directDmg", name = "Direct Damage",       color = "f26666", showCrit = true },
    { key = "DOT_DMG",    setting = "dotDmg",    name = "DoT Damage",          color = "ffaa55", showCrit = false },
    { key = "PET_DMG",    setting = "petDmg",    name = "Pet & Totem Damage",  color = "9ccc9c", showCrit = true },
    { key = "HEAL",       setting = "heal",      name = "Direct Healing",      color = "66d973", showCrit = true },
    { key = "HOT",        setting = "hot",       name = "HoT Healing",         color = "4fc3f7", showCrit = false },
}

ns.CAT_BY_KEY = {}
for _, c in ipairs(ns.CATEGORIES) do ns.CAT_BY_KEY[c.key] = c end

ns.FONTS = {
    { "Friz Quadrata", "Fonts\\FRIZQT__.TTF" },
    { "Arial Narrow", "Fonts\\ARIALN.TTF" },
    { "Morpheus", "Fonts\\MORPHEUS.TTF" },
    { "Skurri", "Fonts\\SKURRI.TTF" },
}

ns.ANNOUNCE = {
    { "off", "Off" }, { "self", "Only to me" }, { "group", "To the group" },
}

ns.WHERE = {
    { "all", "Anywhere" }, { "instance", "Raids and dungeons" },
    { "raid", "Inside raids" }, { "boss", "Bosses only" },
}

ns.COLORS = {
    accent = "4fc3f7", muted = "b0b8c0", gray = "88929e",
    hit = "66d973", crit = "f26666", char = "ffd133",
}

local ICONS = "Interface\\Icons\\"
ns.ICONS = {
    unknown = ICONS .. "INV_Misc_QuestionMark",
    melee = ICONS .. "INV_Sword_04",
    addon = ICONS .. "Spell_Holy_MagicalSentry",
}

-- Made-up records so the look can be set up without raiding first.
ns.TEST = {
    ["Pfent - Crusader"] = {
        ["38699_DIRECT_DMG"] = { spellId = 38699, name = "Shadow Bolt", category = "DIRECT_DMG", highestHit = 2940, highestCrit = 6120,
            hitTarget = "Gruul the Dragonkiller", critTarget = "Gruul the Dragonkiller", critZone = "Gruul's Lair", icon = ICONS .. "Spell_Shadow_ShadowBolt" },
        ["6603_DIRECT_DMG"] = { spellId = 6603, name = "Melee", category = "DIRECT_DMG", highestHit = 812, highestCrit = 1690,
            hitTarget = "Lair Brute", critTarget = "Lair Brute", icon = ns.ICONS.melee },
        ["25368_DOT_DMG"] = { spellId = 25368, name = "Shadow Word: Pain", category = "DOT_DMG", highestHit = 645,
            hitTarget = "Hydross the Unstable", hitZone = "Serpentshrine Cavern", icon = ICONS .. "Spell_Shadow_ShadowWordPain" },
        ["6603_PET_DMG"] = { spellId = 6603, name = "Melee", pet = "Shadowfiend", category = "PET_DMG", highestHit = 410, highestCrit = 835,
            critTarget = "Hydross the Unstable", icon = ns.ICONS.melee },
        ["25213_HEAL"] = { spellId = 25213, name = "Greater Heal", category = "HEAL", highestHit = 4810, highestCrit = 7235,
            critTarget = "Bulwark", critZone = "Tempest Keep", icon = ICONS .. "Spell_Holy_GreaterHeal" },
        ["25222_HOT"] = { spellId = 25222, name = "Renew", category = "HOT", highestHit = 980,
            hitTarget = "Bulwark", icon = ICONS .. "Spell_Holy_Renew" },
    },
}
