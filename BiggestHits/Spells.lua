-- What a spell is: its rank, whether it belongs to the class, and whether the target was low level.
local _, ns = ...

---------------------------------------------------------------- ranks

local GetSubtext = GetSpellSubtext or C_Spell and C_Spell.GetSpellSubtext
local ROMAN = { I = 1, V = 5, X = 10 }
local asked = {}

local function fromRoman(text)
    local total, last = 0, 0
    for i = #text, 1, -1 do
        local v = ROMAN[text:sub(i, i)]
        if v < last then total = total - v else total, last = total + v, v end
    end
    return total
end

-- Poisons carry their rank in the name ("Deadly Poison VII"), everything else in the subtext.
function ns.BaseName(name)
    local base = name and name:match("^(.+ Poison) [IVX]+$")
    return base or name or "Unknown Spell"
end

function ns.SpellRank(rec)
    if rec.rank then return rec.rank end
    local roman = rec.name and rec.name:match("^.+ Poison ([IVX]+)$")
    if roman then
        rec.rank = fromRoman(roman)
        return rec.rank
    end
    local id = rec.spellId
    if not id or not GetSubtext then return nil end
    local rank = tonumber((GetSubtext(id) or ""):match("%d+"))
    if rank then
        rec.rank = rank
    elseif not asked[id] then
        -- The client may not have loaded this spell yet; SPELL_DATA_LOAD_RESULT redraws the list.
        asked[id] = true
        if C_Spell and C_Spell.RequestLoadSpellData then C_Spell.RequestLoadSpellData(id) end
    end
    return rank
end

function ns.WithRank(name, rank)
    return rank and string.format("%s (Rank %d)", name, rank) or name
end

---------------------------------------------------------------- class spells

ns.WEAPON_GROUP = "Weapon Attacks"
local WEAPON = { [6603] = true, [75] = true, [5019] = true, [3018] = true, [2764] = true }

-- Effects of talents, seals, traps and enchants that never appear in the spellbook themselves.
local EXTRAS = {
    WARRIOR = { ["Deep Wounds"] = "Arms", ["Second Wind"] = "Arms", ["Blood Craze"] = "Fury" },
    PALADIN = {
        ["Judgement of Righteousness"] = "Holy", ["Judgement of Vengeance"] = "Holy", ["Holy Vengeance"] = "Holy",
        ["Judgement of Light"] = "Holy", ["Judgement of Command"] = "Retribution", ["Judgement of Blood"] = "Retribution",
        ["Judgement of the Martyr"] = "Retribution", ["Eye for an Eye"] = "Retribution",
    },
    HUNTER = { ["Explosive Trap Effect"] = "Survival", ["Immolation Trap Effect"] = "Survival" },
    ROGUE = { ["Instant Poison"] = "Assassination", ["Deadly Poison"] = "Assassination", ["Wound Poison"] = "Assassination" },
    PRIEST = { ["Lightwell Renew"] = "Holy", ["Blessed Recovery"] = "Holy", ["Reflective Shield"] = "Discipline" },
    SHAMAN = { ["Windfury Attack"] = "Enhancement", ["Flametongue Attack"] = "Enhancement", ["Frostbrand Attack"] = "Enhancement" },
    MAGE = { ["Ignite"] = "Fire" },
    WARLOCK = { ["Hellfire Effect"] = "Destruction", ["Soul Leech"] = "Destruction" },
    DRUID = { ["Improved Leader of the Pack"] = "Feral Combat" },
}

-- Names are only ever added, so spells lost to a respec still count as class spells.
function ns.ScanSpellbook()
    if not ns.state or not GetNumSpellTabs then return end
    local key = ns.PlayerKey()
    local _, class = UnitClass("player")
    if key == "Unknown Character" or not class then return end
    local known = ns.state.learned[key]
    if not known then
        known = { spells = {}, trees = {} }
        ns.state.learned[key] = known
    end
    known.class = class
    -- The first tab is General: racials, professions and basic attacks.
    for tab = 2, math.min(4, GetNumSpellTabs()) do
        local tree, _, first, count = GetSpellTabInfo(tab)
        if tree then
            known.trees[tab - 1] = tree
            for slot = first + 1, first + count do
                local name = GetSpellBookItemName(slot, BOOKTYPE_SPELL or "spell")
                if name then known.spells[name] = tree end
            end
        end
    end
    -- Not loaded yet: leave the character unsorted rather than calling every spell "Other".
    if not next(known.spells) then ns.state.learned[key] = nil end
    ns.Redraw()
end

-- Section ("class", "pet", "other", "low" or "unsorted") and, for class spells, the talent tree.
function ns.Classify(rec, known)
    if rec.low then return "low" end
    if rec.pet or rec.category == "PET_DMG" then return "pet" end
    if WEAPON[rec.spellId or 0] then return "class", ns.WEAPON_GROUP end
    if not known then return "unsorted" end
    local name = ns.BaseName(rec.name)
    local extras = EXTRAS[known.class] or {}
    local tree = known.spells[name] or extras[name] or known.spells[(name:gsub(" Effect$", ""))]
    if tree then return "class", tree end
    return "other"
end

---------------------------------------------------------------- target levels

local levels, npcLevels = {}, {}

local function npcId(guid) return guid:match("^Creature%-%d+%-%d+%-%d+%-%d+%-(%d+)") end

function ns.NoteLevel(unit)
    local guid, level = UnitGUID(unit), UnitLevel(unit)
    if not guid or not level or level == 0 then return end
    levels[guid] = level
    local id = npcId(guid)
    if id then npcLevels[id] = level end
end

function ns.ForgetLevels() wipe(levels) wipe(npcLevels) end

-- The combat log has no levels, so they come from units seen as target, focus, mouseover or nameplate.
function ns.IsLowLevel(guid)
    if not ns.set.lowLevel or not guid then return false end
    if not levels[guid] then
        for _, unit in ipairs({ "target", "focus", "mouseover" }) do
            if UnitGUID(unit) == guid then ns.NoteLevel(unit) end
        end
    end
    local level = levels[guid] or npcLevels[npcId(guid) or ""]
    if not level or level < 0 then return false end
    return level <= UnitLevel("player") - ns.set.lowGap
end
