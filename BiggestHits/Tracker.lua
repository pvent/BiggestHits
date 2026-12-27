-- Combat log tracking, pet/totem ownership, effective healing and record storage.
local _, ns = ...

local CombatLogGetCurrentEventInfo = CombatLogGetCurrentEventInfo
local GetSpellTexture = GetSpellTexture or C_Spell and C_Spell.GetSpellTexture
local MINE, GROUP, PLAYER_CONTROLLED = 0x1, 0x6, 0x100

local playerGUID, playerKey
local inBoss = false
local totemCast, totemMine, units = {}, {}, {}

function ns.PlayerKey()
    if not playerKey then
        local name, realm = UnitName("player"), GetRealmName()
        if name and realm and name ~= "" and realm ~= "" then playerKey = name .. " - " .. realm end
    end
    return playerKey or "Unknown Character"
end

function ns.ReadUnits()
    wipe(units)
    local function add(unit) local guid = UnitGUID(unit) if guid then units[guid] = unit end end
    if IsInRaid() then
        for i = 1, GetNumGroupMembers() do add("raid" .. i) add("raidpet" .. i) end
    else
        for i = 1, 4 do add("party" .. i) add("partypet" .. i) end
    end
    add("player")
    add("pet")
end

function ns.RefreshPlayer()
    playerGUID = UnitGUID("player")
    ns.PlayerKey()
    wipe(totemCast)
    wipe(totemMine)
    ns.ReadUnits()
end

function ns.SetBoss(on) inBoss = on and true or false end

function ns.Chat(text)
    local where = IsInRaid() and "RAID" or IsInGroup() and "PARTY"
    if where then SendChatMessage(text, where) else ns.Say(text) end
end

---------------------------------------------------------------- helpers

local function isMine(guid, name, flags)
    if type(flags) ~= "number" or not guid or guid:sub(1, 7) == "Player-" then return false end
    if bit.band(flags, MINE) > 0 then return true end
    if bit.band(flags, GROUP) > 0 or bit.band(flags, PLAYER_CONTROLLED) == 0 or not name or not name:find("Totem", 1, true) then return false end
    if totemMine[guid] == nil then
        local cast = totemCast[(name:gsub(" [IVX]+$", ""))]
        totemMine[guid] = cast ~= nil and cast.guid == playerGUID and GetTime() - cast.t < 60
    end
    return totemMine[guid]
end

local function isBossUnit(guid)
    if inBoss then return true end
    for _, u in ipairs({ "target", "focus" }) do
        if UnitGUID(u) == guid and (UnitLevel(u) == -1 or UnitClassification(u) == "worldboss") then return true end
    end
    return false
end

local function allowedWhere(dstGUID, isHeal)
    local w = ns.set.where
    if w == "all" then return true end
    local inside, kind = IsInInstance()
    if w == "instance" then return inside and (kind == "raid" or kind == "party") end
    if w == "raid" then return inside and kind == "raid" end
    if w == "boss" then return isHeal and inBoss or isBossUnit(dstGUID) end
    return true
end

-- The server always reports 0 overhealing, so estimate it from missing health before the heal.
local function effectiveAmount(guid, amount, saidOver)
    if not ns.set.effectiveHeal then return amount end
    if type(saidOver) == "number" and saidOver > 0 then return math.max(0, amount - saidOver) end
    local unit = units[guid]
    if not unit or UnitGUID(unit) ~= guid then unit = UnitGUID("target") == guid and "target" or nil end
    local max = unit and UnitHealthMax(unit) or 0
    if max <= 0 then return amount end
    return math.min(amount, math.max(0, max - (UnitHealth(unit) or 0)))
end

local function announce(spellName, amount, isCrit, target, icon, pet, gain)
    local label = pet and (spellName .. " (" .. pet .. ")") or spellName
    if ns.set.toast and amount >= ns.set.announceMin then
        ns.ShowToast(icon, label, amount, isCrit, target, gain)
    end
    local mode = ns.set.announce
    if mode == "off" or amount < ns.set.announceMin then return end
    local text = string.format("New record: %s %s for %d%s%s", label, isCrit and "crit" or "hit", amount,
        gain and string.format(" (+%d)", gain) or "",
        target and target ~= "" and (" on " .. target) or "")
    if mode == "group" then ns.Chat(text) else ns.Say(text) end
end

---------------------------------------------------------------- storage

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

local function saveRecord(spellId, spellName, amount, isCrit, category, target, pet, low)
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
    local key = (low and "low_" or "") .. spellId .. "_" .. category .. (pet and ("_" .. pet) or "")
    local rec = records[key]
    local icon = GetSpellTexture(spellId) or ns.ICONS.melee
    if not rec then
        rec = {
            spellId = spellId, name = spellName, category = category, pet = pet,
            highestHit = 0, highestCrit = 0, icon = icon,
        }
        records[key] = rec
    end
    rec.category, rec.name, rec.pet, rec.low = category, spellName, pet, low or nil

    local now = time()
    local zone = GetRealZoneText and GetRealZoneText() or ""
    local crit = cat.showCrit and isCrit or false
    local before = crit and rec.highestCrit or not crit and rec.highestHit or 0
    if not ns.AddTop(rec, crit, amount, target, zone, now) then return end
    if amount > before then
        if crit then
            rec.highestCrit, rec.critTarget, rec.critZone, rec.critAt = amount, target, zone, now
        else
            rec.highestHit, rec.hitTarget, rec.hitZone, rec.hitAt = amount, target, zone, now
        end
        -- Beating up low-level targets is kept, but not worth an alert.
        if not low then
            announce(ns.WithRank(ns.BaseName(spellName), ns.SpellRank(rec)), amount, crit, target, rec.icon or icon, pet,
                before > 0 and amount - before or nil)
        end
    end
    ns.Redraw()
end

local function onCombatLog()
    if not playerGUID then return end
    local _, subEvent, _, srcGUID, srcName, srcFlags, _, dstGUID, dstName, _, _, arg12, arg13, _, arg15, arg16, _, arg18, _, _, arg21 = CombatLogGetCurrentEventInfo()

    if subEvent == "SPELL_CAST_SUCCESS" and arg13 and arg13:find("Totem", 1, true) then
        totemCast[arg13] = { guid = srcGUID, t = GetTime() }
        return
    end

    local fromMe = srcGUID == playerGUID
    local pet = not fromMe and isMine(srcGUID, srcName, srcFlags) and (srcName and srcName:gsub("%-$", "") or "Pet") or nil
    if not fromMe and not pet then return end

    local spellId, spellName, amount, critical, category, isHeal
    if subEvent == "SWING_DAMAGE" then
        spellId, spellName, amount, critical, category = 6603, "Melee", arg12, arg18, pet and "PET_DMG" or "DIRECT_DMG"
    elseif subEvent == "SPELL_DAMAGE" or subEvent == "RANGE_DAMAGE" then
        spellId, spellName, amount, critical, category = arg12, arg13, arg15, arg21, pet and "PET_DMG" or "DIRECT_DMG"
    elseif subEvent == "SPELL_PERIODIC_DAMAGE" then
        spellId, spellName, amount, critical, category = arg12, arg13, arg15, arg21, pet and "PET_DMG" or "DOT_DMG"
    elseif subEvent == "SPELL_HEAL" and fromMe then
        spellId, spellName, amount, critical, category, isHeal = arg12, arg13, effectiveAmount(dstGUID, arg15 or 0, arg16), arg18, "HEAL", true
    elseif subEvent == "SPELL_PERIODIC_HEAL" and fromMe then
        spellId, spellName, amount, critical, category, isHeal = arg12, arg13, effectiveAmount(dstGUID, arg15 or 0, arg16), arg18, "HOT", true
    else
        return
    end

    -- Self-inflicted damage (Shadow Word: Death, Hellfire) is not a record.
    if not isHeal and dstGUID == playerGUID then return end
    if not allowedWhere(dstGUID, isHeal) then return end
    saveRecord(spellId, spellName, amount, critical == true or critical == 1, category, dstName, pet, not isHeal and ns.IsLowLevel(dstGUID))
end

ns.OnCombatLog = onCombatLog
