-- Combat log tracking and record storage.
local _, ns = ...

local CombatLogGetCurrentEventInfo = CombatLogGetCurrentEventInfo
local GetSpellTexture = GetSpellTexture or C_Spell and C_Spell.GetSpellTexture

local playerGUID, playerKey

function ns.PlayerKey()
    if not playerKey then
        local name, realm = UnitName("player"), GetRealmName()
        if name and realm and name ~= "" and realm ~= "" then playerKey = name .. " - " .. realm end
    end
    return playerKey or "Unknown Character"
end

function ns.RefreshPlayer()
    playerGUID = UnitGUID("player")
    ns.PlayerKey()
end

function ns.Chat(text)
    local where = IsInRaid() and "RAID" or IsInGroup() and "PARTY"
    if where then SendChatMessage(text, where) else ns.Say(text) end
end

local function announce(spellName, amount, isCrit, target)
    local mode = ns.set.announce
    if mode == "off" or amount < ns.set.announceMin then return end
    local text = string.format("New record: %s %s for %d%s", spellName, isCrit and "crit" or "hit", amount,
        target and target ~= "" and (" on " .. target) or "")
    if mode == "group" then ns.Chat(text) else ns.Say(text) end
end

function ns.ClearRecords(allCharacters)
    if allCharacters then
        wipe(BiggestHitsDB)
        ns.Say("Cleared records for all characters.")
    else
        local key = ns.PlayerKey()
        BiggestHitsDB[key] = nil
        ns.Say("Cleared records for " .. key .. ".")
    end
    ns.Redraw()
end

function ns.DeleteRecord(charName, recKey)
    local records = BiggestHitsDB[charName]
    if not records or not records[recKey] then return end
    local name = records[recKey].name or recKey
    records[recKey] = nil
    if not next(records) then BiggestHitsDB[charName] = nil end
    ns.Say("Removed " .. name .. " from " .. charName .. ".")
    ns.Redraw()
end

local function saveRecord(spellId, spellName, amount, isCrit, category, target)
    if not amount or amount <= 0 then return end
    local cat = ns.CAT_BY_KEY[category]
    if not cat or not ns.set[cat.setting] then return end

    local charKey = ns.PlayerKey()
    local records = BiggestHitsDB[charKey]
    if not records then
        records = {}
        BiggestHitsDB[charKey] = records
    end

    spellId = spellId or 6603
    spellName = spellName or "Melee"
    target = target and target:gsub("%-$", "") or nil
    local key = spellId .. "_" .. category
    local rec = records[key]
    if not rec then
        rec = {
            spellId = spellId, name = spellName, category = category,
            highestHit = 0, highestCrit = 0,
            icon = GetSpellTexture(spellId) or ns.ICONS.melee,
        }
        records[key] = rec
    end
    rec.category, rec.name = category, spellName

    local now = time()
    local zone = GetRealZoneText and GetRealZoneText() or ""
    local updated = false
    if not cat.showCrit or not isCrit then
        if amount > (rec.highestHit or 0) then
            rec.highestHit, rec.hitTarget, rec.hitZone, rec.hitAt = amount, target, zone, now
            updated = true
        end
    else
        if amount > (rec.highestCrit or 0) then
            rec.highestCrit, rec.critTarget, rec.critZone, rec.critAt = amount, target, zone, now
            updated = true
        end
    end

    if updated then
        announce(spellName, amount, cat.showCrit and isCrit, target)
        ns.Redraw()
    end
end

local function onCombatLog()
    if not playerGUID then return end
    local _, subEvent, _, srcGUID, _, _, _, dstGUID, dstName, _, _, arg12, arg13, _, arg15, _, _, arg18, _, _, arg21 = CombatLogGetCurrentEventInfo()
    if srcGUID ~= playerGUID then return end

    local spellId, spellName, amount, critical, category
    if subEvent == "SWING_DAMAGE" then
        spellId, spellName, amount, critical, category = 6603, "Melee", arg12, arg18, "DIRECT_DMG"
    elseif subEvent == "SPELL_DAMAGE" or subEvent == "RANGE_DAMAGE" then
        spellId, spellName, amount, critical, category = arg12, arg13, arg15, arg21, "DIRECT_DMG"
    elseif subEvent == "SPELL_PERIODIC_DAMAGE" then
        spellId, spellName, amount, critical, category = arg12, arg13, arg15, arg21, "DOT_DMG"
    elseif subEvent == "SPELL_HEAL" then
        spellId, spellName, amount, critical, category = arg12, arg13, arg15, arg18, "HEAL"
    elseif subEvent == "SPELL_PERIODIC_HEAL" then
        spellId, spellName, amount, critical, category = arg12, arg13, arg15, arg18, "HOT"
    else
        return
    end

    -- Self-inflicted damage (Shadow Word: Death, Hellfire) is not a record.
    if dstGUID == playerGUID and (category == "DIRECT_DMG" or category == "DOT_DMG") then return end
    saveRecord(spellId, spellName, amount, critical == true or critical == 1, category, dstName)
end

ns.OnCombatLog = onCombatLog
