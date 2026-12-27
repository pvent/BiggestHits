-- Turns the saved records into the rows of the window: character, section, group, spell, rank.
local _, ns = ...

local TOP = 5

---------------------------------------------------------------- top lists

-- Best amounts first. Records from before 2.2 only have their single best.
function ns.TopOf(rec, crit)
    local list = crit and rec.topCrit or not crit and rec.topHit
    if list then return list end
    local best = crit and rec.highestCrit or not crit and rec.highestHit
    if not best or best <= 0 then return {} end
    if crit then return { { a = best, t = rec.critTarget, z = rec.critZone, at = rec.critAt } } end
    return { { a = best, t = rec.hitTarget, z = rec.hitZone, at = rec.hitAt } }
end

-- Equal amounts are kept once, or a DoT would fill the list with the same tick.
local function insert(list, entry)
    local at = #list + 1
    for i, e in ipairs(list) do
        if e.a == entry.a then return false end
        if entry.a > e.a then at = i break end
    end
    if at > TOP then return false end
    table.insert(list, at, entry)
    list[TOP + 1] = nil
    return true
end

function ns.AddTop(rec, crit, amount, target, zone, now)
    local list = ns.TopOf(rec, crit)
    if not insert(list, { a = amount, t = target, z = zone, at = now }) then return false end
    if crit then rec.topCrit = list else rec.topHit = list end
    return true
end

---------------------------------------------------------------- one row per spell

local function bestOf(rec) return math.max(rec.highestHit or 0, rec.highestCrit or 0) end

local function byBest(a, b)
    local x, y = bestOf(a.rec), bestOf(b.rec)
    if x ~= y then return x > y end
    return (a.rec.spellId or 0) < (b.rec.spellId or 0)
end

local function mergeTop(items, crit)
    local out = {}
    for _, item in ipairs(items) do
        local rank = ns.SpellRank(item.rec)
        for _, e in ipairs(ns.TopOf(item.rec, crit)) do
            insert(out, { a = e.a, t = e.t, z = e.z, at = e.at, rank = rank })
        end
    end
    return out
end

local function combine(spell)
    table.sort(spell.items, byBest)
    local best = spell.items[1].rec
    local hits, crits = mergeTop(spell.items, false), mergeTop(spell.items, true)
    spell.rec = {
        spellId = best.spellId, name = ns.BaseName(best.name), pet = best.pet, icon = best.icon,
        category = best.category, low = best.low, rank = ns.SpellRank(best), topHit = hits, topCrit = crits,
        highestHit = hits[1] and hits[1].a or 0, highestCrit = crits[1] and crits[1].a or 0,
    }
    if #spell.items == 1 then spell.recKey = spell.items[1].recKey end
end

---------------------------------------------------------------- rows

local function matches(rec, query)
    return query == "" or (rec.name or ""):lower():find(query, 1, true) ~= nil
        or (rec.pet or ""):lower():find(query, 1, true) ~= nil
end

local function characters(source)
    local current, out = ns.PlayerKey(), {}
    for name, records in pairs(source) do
        if type(records) == "table" and next(records) ~= nil and (ns.testMode or not ns.set.onlyCurrent or name == current) then
            out[#out + 1] = name
        end
    end
    table.sort(out, function(a, b)
        if (a == current) ~= (b == current) then return a == current end
        return a < b
    end)
    return out
end

local function groupsInOrder(known, spells)
    if ns.set.classGroup == "type" then
        local out = {}
        for _, c in ipairs(ns.CATEGORIES) do out[#out + 1] = { key = c.key, name = c.name, color = c.color } end
        return out, function(spell) return spell.rec.category end
    end
    local out, seen = {}, {}
    local function add(tree)
        if tree and not seen[tree] then
            seen[tree] = true
            out[#out + 1] = { key = tree, name = tree, color = ns.COLORS.accent }
        end
    end
    for i = 1, 3 do add(known and known.trees[i]) end
    for _, spell in ipairs(spells) do if spell.tree ~= ns.WEAPON_GROUP then add(spell.tree) end end
    add(ns.WEAPON_GROUP)
    return out, function(spell) return spell.tree end
end

function ns.BuildEntries(query)
    local entries = {}
    local function push(e) entries[#entries + 1] = e end
    local function folded(key) return query == "" and ns.state.collapsedCats[key] or false end

    local function pushSpells(char, spells, indent, tagged)
        table.sort(spells, byBest)
        for _, spell in ipairs(spells) do
            local cat = ns.CAT_BY_KEY[spell.rec.category] or ns.CATEGORIES[1]
            local many = #spell.items > 1
            local open = many and ns.state.expanded[spell.key] or false
            push({ kind = "spell", char = char, cat = cat, rec = spell.rec, recKey = spell.recKey, key = spell.key,
                ranks = many and #spell.items or nil, open = open, indent = indent, tag = tagged and cat.tag or nil })
            if open then
                for _, item in ipairs(spell.items) do
                    push({ kind = "rank", char = char, cat = cat, rec = item.rec, recKey = item.recKey, indent = indent + 24 })
                end
            end
        end
    end

    local source = ns.testMode and ns.TEST or BiggestHitsDB
    for _, char in ipairs(characters(source)) do
        local known = ns.testMode and ns.TEST_LEARNED or ns.state.learned[char]
        local sections, byKey, any = {}, {}, false
        for recKey, rec in pairs(source[char]) do
            if type(rec) == "table" and matches(rec, query) then
                any = true
                local section, tree = ns.Classify(rec, known)
                local key = table.concat({ char, section, ns.BaseName(rec.name), rec.category or "", rec.pet or "" }, "|")
                local spell = byKey[key]
                if not spell then
                    spell = { key = key, tree = tree, items = {} }
                    byKey[key] = spell
                    sections[section] = sections[section] or {}
                    table.insert(sections[section], spell)
                end
                table.insert(spell.items, { recKey = recKey, rec = rec })
            end
        end
        for _, spell in pairs(byKey) do combine(spell) end

        if any then
            local collapsed = query == "" and ns.state.collapsedChars[char] or false
            push({ kind = "char", char = char, collapsed = collapsed })
            for _, section in ipairs(collapsed and {} or ns.SECTIONS) do
                local spells = sections[section.key]
                if spells then
                    local key = char .. "|" .. section.key
                    local closed = folded(key)
                    push({ kind = "cat", name = section.name, color = section.color, catKey = key, count = #spells, collapsed = closed, indent = 14 })
                    if not closed and section.key == "class" then
                        local groups, groupOf = groupsInOrder(known, spells)
                        for _, group in ipairs(groups) do
                            local list = {}
                            for _, spell in ipairs(spells) do
                                if groupOf(spell) == group.key then list[#list + 1] = spell end
                            end
                            if #list > 0 then
                                local groupKey = key .. "|" .. group.key
                                local shut = folded(groupKey)
                                push({ kind = "cat", name = group.name, color = group.color, catKey = groupKey, count = #list, collapsed = shut, indent = 24, sub = true })
                                if not shut then pushSpells(char, list, 32, ns.set.classGroup ~= "type") end
                            end
                        end
                    elseif not closed then
                        pushSpells(char, spells, 22, true)
                    end
                end
            end
        end
    end
    return entries
end
