-- Default settings, categories, colours and sample records.
local _, ns = ...

ns.DEFAULTS = {
    locked = false, minimap = true, minimapAngle = 150, onlyCurrent = false,
    width = 420, height = 480, scale = 1, rowHeight = 22, iconSize = 18,
    font = "Friz Quadrata", fontSize = 12, outline = false, bgAlpha = 0.85, rowAlpha = 0.45,
    directDmg = true, dotDmg = true, heal = true, hot = true, petDmg = true,
    classGroup = "tree", lowLevel = true, lowGap = 9, effectiveHeal = false, where = "all",
    announce = "self", announceMin = 0, toast = true, toastSound = false,
}

ns.RANGES = {
    width = { 300, 800 }, height = { 240, 1000 }, scale = { 0.5, 2 },
    rowHeight = { 16, 36 }, iconSize = { 12, 32 }, fontSize = { 8, 20 },
    bgAlpha = { 0, 1 }, rowAlpha = { 0, 1 }, lowGap = { 3, 40 },
}

ns.CATEGORIES = {
    { key = "DIRECT_DMG", setting = "directDmg", name = "Direct Damage",       color = "f26666", showCrit = true },
    { key = "DOT_DMG",    setting = "dotDmg",    name = "DoT Damage",          color = "ffaa55", tag = "DoT", showCrit = false },
    { key = "PET_DMG",    setting = "petDmg",    name = "Pet & Totem Damage",  color = "9ccc9c", showCrit = true },
    { key = "HEAL",       setting = "heal",      name = "Direct Healing",      color = "66d973", tag = "Heal", showCrit = true },
    { key = "HOT",        setting = "hot",       name = "HoT Healing",         color = "4fc3f7", tag = "HoT", showCrit = false },
}

ns.CAT_BY_KEY = {}
for _, c in ipairs(ns.CATEGORIES) do ns.CAT_BY_KEY[c.key] = c end

ns.SECTIONS = {
    { key = "class",    name = "Class Spells",      color = "f0f4f8" },
    { key = "pet",      name = "Pets & Totems",     color = "9ccc9c" },
    { key = "other",    name = "Other",             color = "ffaa55" },
    { key = "unsorted", name = "Not sorted yet (log in to this character)", color = "88929e" },
    { key = "low",      name = "Low-level Targets", color = "88929e" },
}

ns.CLASS_GROUP = { { "tree", "Talent tree" }, { "type", "Damage and healing" } }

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
ns.TEST_LEARNED = {
    class = "WARLOCK", trees = { "Affliction", "Demonology", "Destruction" },
    spells = { ["Shadow Bolt"] = "Destruction", ["Immolate"] = "Destruction", ["Corruption"] = "Affliction", ["Drain Life"] = "Affliction" },
}

local BOSS, LAIR = "Gruul the Dragonkiller", "Gruul's Lair"
ns.TEST = {
    ["Pfent - Crusader"] = {
        a = { spellId = 27209, rank = 11, name = "Shadow Bolt", category = "DIRECT_DMG", highestHit = 2940, highestCrit = 6120,
            hitTarget = BOSS, critTarget = BOSS, critZone = LAIR, icon = ICONS .. "Spell_Shadow_ShadowBolt",
            topCrit = { { a = 6120, t = BOSS, z = LAIR }, { a = 5985, t = BOSS, z = LAIR }, { a = 5760, t = "Lair Brute", z = LAIR } } },
        b = { spellId = 25307, rank = 10, name = "Shadow Bolt", category = "DIRECT_DMG", highestHit = 2510, highestCrit = 5230,
            hitTarget = "Lair Brute", critTarget = "Lair Brute", icon = ICONS .. "Spell_Shadow_ShadowBolt" },
        c = { spellId = 27215, rank = 9, name = "Immolate", category = "DIRECT_DMG", highestHit = 1105, highestCrit = 2240,
            critTarget = BOSS, icon = ICONS .. "Spell_Fire_Immolation" },
        d = { spellId = 27215, rank = 9, name = "Immolate", category = "DOT_DMG", highestHit = 540, hitTarget = BOSS, icon = ICONS .. "Spell_Fire_Immolation" },
        e = { spellId = 27216, rank = 8, name = "Corruption", category = "DOT_DMG", highestHit = 645,
            hitTarget = "Hydross the Unstable", hitZone = "Serpentshrine Cavern", icon = ICONS .. "Spell_Shadow_AbominationExplosion" },
        f = { spellId = 6603, name = "Melee", category = "DIRECT_DMG", highestHit = 212, highestCrit = 430, icon = ns.ICONS.melee },
        g = { spellId = 27267, rank = 8, name = "Firebolt", pet = "Imp", category = "PET_DMG", highestHit = 410, highestCrit = 835,
            critTarget = BOSS, icon = ICONS .. "Spell_Fire_FireBolt" },
        h = { spellId = 30486, name = "Super Sapper Charge", category = "DIRECT_DMG", highestHit = 1490, highestCrit = 2210,
            critTarget = "Lair Brute", icon = ICONS .. "Spell_Fire_SelfDestruct" },
        i = { spellId = 27209, rank = 11, low = true, name = "Shadow Bolt", category = "DIRECT_DMG", highestHit = 3650, highestCrit = 7480,
            critTarget = "Defias Pillager", critZone = "Westfall", icon = ICONS .. "Spell_Shadow_ShadowBolt" },
    },
}
