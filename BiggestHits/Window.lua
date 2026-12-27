-- Main records window: flat dark style matching CrusaderRaidTools.
local _, ns = ...

local GetSpellTexture = GetSpellTexture or C_Spell and C_Spell.GetSpellTexture
local HEADER = 26

local win
local rows = {}
local entries = {}
local offset = 0
local dirty = true

function ns.Redraw() dirty = true end

---------------------------------------------------------------- building the flat list

local function bestOf(rec) return math.max(rec.highestHit or 0, rec.highestCrit or 0) end

local function mergeByName(list)
    local byName, out = {}, {}
    for _, item in ipairs(list) do
        local rec = item.rec
        local name = rec.name or "Unknown Spell"
        local merged = byName[name]
        if not merged then
            merged = {
                recKey = item.recKey,
                rec = {
                    spellId = rec.spellId, name = name, category = rec.category, icon = rec.icon,
                    highestHit = rec.highestHit or 0, highestCrit = rec.highestCrit or 0,
                    hitTarget = rec.hitTarget, hitZone = rec.hitZone, hitAt = rec.hitAt,
                    critTarget = rec.critTarget, critZone = rec.critZone, critAt = rec.critAt,
                },
            }
            byName[name] = merged
            out[#out + 1] = merged
        else
            local m = merged.rec
            if (rec.highestHit or 0) > m.highestHit then
                m.highestHit, m.hitTarget, m.hitZone, m.hitAt = rec.highestHit, rec.hitTarget, rec.hitZone, rec.hitAt
            end
            if (rec.highestCrit or 0) > m.highestCrit then
                m.highestCrit, m.critTarget, m.critZone, m.critAt = rec.highestCrit, rec.critTarget, rec.critZone, rec.critAt
            end
        end
    end
    return out
end

local function buildEntries()
    wipe(entries)
    local source = ns.testMode and ns.TEST or BiggestHitsDB
    local current = ns.PlayerKey()
    local chars = {}
    for charName, records in pairs(source) do
        if type(records) == "table" and next(records) ~= nil then
            if ns.testMode or not ns.set.onlyCurrent or charName == current then
                chars[#chars + 1] = charName
            end
        end
    end
    table.sort(chars, function(a, b)
        if (a == current) ~= (b == current) then return a == current end
        return a < b
    end)

    for _, charName in ipairs(chars) do
        local collapsed = ns.state.collapsedChars[charName]
        entries[#entries + 1] = { kind = "char", char = charName, collapsed = collapsed }
        if not collapsed then
            local grouped = {}
            for recKey, rec in pairs(source[charName]) do
                if type(rec) == "table" then
                    local cat = rec.category or "DIRECT_DMG"
                    grouped[cat] = grouped[cat] or {}
                    grouped[cat][#grouped[cat] + 1] = { recKey = recKey, rec = rec }
                end
            end
            for _, cat in ipairs(ns.CATEGORIES) do
                local list = grouped[cat.key]
                if list and #list > 0 then
                    if ns.set.mergeRanks then list = mergeByName(list) end
                    table.sort(list, function(a, b)
                        local ba, bb = bestOf(a.rec), bestOf(b.rec)
                        if ba ~= bb then return ba > bb end
                        return (a.rec.spellId or 0) < (b.rec.spellId or 0)
                    end)
                    local catKey = charName .. "_" .. cat.key
                    local catCollapsed = ns.state.collapsedCats[catKey]
                    entries[#entries + 1] = { kind = "cat", cat = cat, catKey = catKey, count = #list, collapsed = catCollapsed }
                    if not catCollapsed then
                        for _, item in ipairs(list) do
                            entries[#entries + 1] = { kind = "spell", char = charName, cat = cat, recKey = item.recKey, rec = item.rec }
                        end
                    end
                end
            end
        end
    end
end

---------------------------------------------------------------- tooltips and clicks

local function formatRecord(e)
    local rec = e.rec
    if e.cat.showCrit then
        local parts = {}
        if (rec.highestHit or 0) > 0 then parts[#parts + 1] = "Hit " .. rec.highestHit end
        if (rec.highestCrit or 0) > 0 then parts[#parts + 1] = "Crit *" .. rec.highestCrit .. "*" end
        return string.format("%s (%s): %s", rec.name or "Spell", e.char, table.concat(parts, ", "))
    end
    return string.format("%s (%s): %d", rec.name or "Spell", e.char, rec.highestHit or 0)
end

local function onEnter(row)
    local e = row.entry
    if not e or e.kind ~= "spell" then return end
    local rec = e.rec
    GameTooltip:SetOwner(row, "ANCHOR_RIGHT")
    GameTooltip:AddLine(rec.name or "Unknown Spell")
    local function add(label, value) GameTooltip:AddDoubleLine(label, tostring(value), 0.7, 0.76, 0.82, 1, 1, 1) end
    add("Category", e.cat.name)
    if (rec.highestHit or 0) > 0 then
        add("Highest hit", rec.highestHit .. (rec.hitTarget and (" on " .. rec.hitTarget) or ""))
        if rec.hitZone and rec.hitZone ~= "" then add("Hit zone", rec.hitZone) end
        if rec.hitAt then add("Hit date", date("%Y-%m-%d %H:%M", rec.hitAt)) end
    end
    if e.cat.showCrit and (rec.highestCrit or 0) > 0 then
        add("Highest crit", rec.highestCrit .. (rec.critTarget and (" on " .. rec.critTarget) or ""))
        if rec.critZone and rec.critZone ~= "" then add("Crit zone", rec.critZone) end
        if rec.critAt then add("Crit date", date("%Y-%m-%d %H:%M", rec.critAt)) end
    end
    GameTooltip:AddLine("Shift-click: post to group", 0.4, 0.75, 0.95)
    if not ns.testMode and not ns.set.mergeRanks then
        GameTooltip:AddLine("Shift-right-click: remove record", 0.4, 0.75, 0.95)
    end
    GameTooltip:Show()
end

local function onClick(row, button)
    local e = row.entry
    if not e then return end
    if e.kind == "char" then
        ns.state.collapsedChars[e.char] = not e.collapsed
        dirty = true
    elseif e.kind == "cat" then
        ns.state.collapsedCats[e.catKey] = not e.collapsed
        dirty = true
    elseif e.kind == "spell" and IsShiftKeyDown() then
        if button == "RightButton" then
            if not ns.testMode and not ns.set.mergeRanks then ns.DeleteRecord(e.char, e.recKey) end
        else
            ns.Chat(formatRecord(e))
        end
    end
end

---------------------------------------------------------------- rows

local function visibleRows()
    local step = ns.set.rowHeight + 1
    return math.max(1, math.floor((win:GetHeight() - HEADER - 8) / step))
end

local function newRow()
    local row = CreateFrame("Button", nil, win)
    row:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    row:SetScript("OnEnter", onEnter)
    row:SetScript("OnLeave", function() GameTooltip:Hide() end)
    row:SetScript("OnClick", onClick)
    row.bg = ns.Fill(row, "BACKGROUND", 0, 0, 0, 0.45)
    row.bg:SetAllPoints()
    row.icon = row:CreateTexture(nil, "ARTWORK")
    row.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
    row.left = ns.Text(row, 12, "LEFT")
    row.right = ns.Text(row, 12, "RIGHT")
    return row
end

local function styleRow(row, i)
    local s = ns.set
    local y = HEADER + 4 + (i - 1) * (s.rowHeight + 1)
    row:ClearAllPoints()
    row:SetPoint("TOPLEFT", 6, -y)
    row:SetPoint("TOPRIGHT", -6, -y)
    row:SetHeight(s.rowHeight)
    row.icon:SetSize(s.iconSize, s.iconSize)
    local font, flags = ns.FontPath(s.font), s.outline and "OUTLINE" or ""
    row.left:SetFont(font, s.fontSize, flags)
    row.right:SetFont(font, s.fontSize, flags)
end

local function drawRow(row, e)
    row.entry = e
    local s, C = ns.set, ns.COLORS
    row.icon:Hide()
    row.left:ClearAllPoints()
    row.right:ClearAllPoints()
    row.right:SetPoint("RIGHT", -6, 0)

    if e.kind == "char" then
        row.bg:SetVertexColor(0.11, 0.13, 0.17, math.min(1, s.rowAlpha + 0.35))
        row.left:SetPoint("LEFT", 6, 0)
        row.left:SetPoint("RIGHT", -6, 0)
        row.left:SetText("|cff" .. C.char .. (e.collapsed and "+ " or "- ") .. e.char .. "|r")
        row.right:SetText("")
    elseif e.kind == "cat" then
        row.bg:SetVertexColor(0.08, 0.09, 0.12, math.min(1, s.rowAlpha + 0.15))
        row.left:SetPoint("LEFT", 14, 0)
        row.left:SetPoint("RIGHT", row.right, "LEFT", -6, 0)
        row.left:SetText("|cff" .. e.cat.color .. (e.collapsed and "+ " or "- ") .. e.cat.name .. "|r")
        row.right:SetText("|cff" .. C.gray .. e.count .. "|r")
    else
        local rec = e.rec
        row.bg:SetVertexColor(0, 0, 0, s.rowAlpha)
        row.icon:SetPoint("LEFT", 22, 0)
        row.icon:SetTexture(rec.icon or (rec.spellId and GetSpellTexture(rec.spellId)) or ns.ICONS.unknown)
        row.icon:Show()
        row.left:SetPoint("LEFT", row.icon, "RIGHT", 6, 0)
        row.left:SetPoint("RIGHT", row.right, "LEFT", -8, 0)
        row.left:SetText(rec.name or "Unknown Spell")
        local hit = (rec.highestHit and rec.highestHit > 0) and tostring(rec.highestHit) or "-"
        if e.cat.showCrit then
            local crit = (rec.highestCrit and rec.highestCrit > 0) and ("*" .. rec.highestCrit .. "*") or "-"
            row.right:SetText("|cff" .. C.hit .. hit .. "|r   |cff" .. C.crit .. crit .. "|r")
        else
            row.right:SetText("|cff" .. C.hit .. hit .. "|r")
        end
    end
    row:Show()
end

local function draw()
    dirty = false
    buildEntries()
    local n = visibleRows()
    offset = math.max(0, math.min(offset, math.max(0, #entries - n)))
    local title = "Biggest Hits"
    if ns.testMode then
        title = title .. "  TEST"
    elseif #entries > n then
        title = string.format("%s  |cff%s%d-%d / %d|r", title, ns.COLORS.gray, offset + 1, math.min(#entries, offset + n), #entries)
    end
    win.title:SetText(title)
    win.empty:SetShown(#entries == 0)

    for i = 1, math.max(n, #rows) do
        local e = i <= n and entries[i + offset]
        if e then
            if not rows[i] then
                rows[i] = newRow()
                styleRow(rows[i], i)
            end
            drawRow(rows[i], e)
        elseif rows[i] then
            rows[i].entry = nil
            rows[i]:Hide()
        end
    end
end

---------------------------------------------------------------- window

function ns.RefreshWindow()
    if not win then return end
    local s = ns.set
    win:SetScale(s.scale)
    win:SetSize(s.width, s.height)
    win.bg:SetVertexColor(0.06, 0.07, 0.09, s.bgAlpha)
    win.grip:SetShown(not s.locked)
    for i, row in ipairs(rows) do styleRow(row, i) end
    dirty = true
end

local function onWheel(_, delta)
    local furthest = math.max(0, #entries - visibleRows())
    local step = IsShiftKeyDown() and visibleRows() or 3
    offset = math.max(0, math.min(offset - delta * step, furthest))
    dirty = true
end

local function createGrip()
    local grip = CreateFrame("Button", nil, win)
    grip:SetSize(14, 14)
    grip:SetPoint("BOTTOMRIGHT")
    grip:SetFrameLevel(win:GetFrameLevel() + 10)
    local strokes = {}
    for i, size in ipairs({ { 10, 2 }, { 2, 10 } }) do
        strokes[i] = ns.Fill(grip, "OVERLAY", 0.45, 0.5, 0.56, 1)
        strokes[i]:SetSize(size[1], size[2])
        strokes[i]:SetPoint("BOTTOMRIGHT", -2, 2)
    end
    local function color(r, g, b) for _, t in ipairs(strokes) do t:SetVertexColor(r, g, b, 1) end end
    grip:SetScript("OnEnter", function() color(0.31, 0.76, 0.97) end)
    grip:SetScript("OnLeave", function() color(0.45, 0.5, 0.56) end)
    grip:SetScript("OnMouseDown", function(_, button)
        if button == "LeftButton" then win:StartSizing("BOTTOMRIGHT") end
    end)
    grip:SetScript("OnMouseUp", function(_, button)
        if button ~= "LeftButton" then return end
        win:StopMovingOrSizing()
        ns.set.width, ns.set.height = math.floor(win:GetWidth() + 0.5), math.floor(win:GetHeight() + 0.5)
        ns.PinCorner(win, "main")
        ns.RefreshWindow()
        ns.RefreshOptions()
    end)
    return grip
end

function ns.CreateWindow()
    win = CreateFrame("Frame", "BiggestHitsFrame", UIParent)
    win:SetFrameStrata("HIGH")
    win:SetResizable(true)
    local w, h = ns.RANGES.width, ns.RANGES.height
    if win.SetResizeBounds then
        win:SetResizeBounds(w[1], h[1], w[2], h[2])
    else
        win:SetMinResize(w[1], h[1])
        win:SetMaxResize(w[2], h[2])
    end
    win:EnableMouse(true)
    win:EnableMouseWheel(true)
    win.bg = ns.Fill(win, "BACKGROUND", 0.06, 0.07, 0.09, 0.85)
    win.bg:SetAllPoints()

    local bar = CreateFrame("Frame", nil, win)
    bar:SetPoint("TOPLEFT")
    bar:SetPoint("TOPRIGHT")
    bar:SetHeight(HEADER)
    ns.Fill(bar, "BACKGROUND", 0.11, 0.13, 0.17, 1):SetAllPoints()
    local accent = ns.Fill(bar, "ARTWORK", 0.31, 0.76, 0.97, 1)
    accent:SetPoint("BOTTOMLEFT")
    accent:SetPoint("BOTTOMRIGHT")
    accent:SetHeight(1)

    local close = ns.TextButton(bar, "X", 20, function() win:Hide() end)
    close:SetPoint("RIGHT", -3, 0)
    local opts = ns.TextButton(bar, "Options", 52, function() ns.ToggleOptions() end)
    opts:SetPoint("RIGHT", close, "LEFT", -3, 0)
    win.title = ns.Text(bar, 13)
    win.title:SetPoint("LEFT", 10, 0)
    win.title:SetPoint("RIGHT", opts, "LEFT", -6, 0)

    win.empty = ns.Text(win, 12, "CENTER")
    win.empty:SetPoint("CENTER", 0, -10)
    win.empty:SetTextColor(0.6, 0.66, 0.72)
    win.empty:SetText("No damage or healing records saved yet.")

    win.grip = createGrip()
    ns.MakeMovable(win, bar, "main", function() return ns.set.locked end)
    win:SetScript("OnMouseWheel", onWheel)
    win:SetScript("OnSizeChanged", function() dirty = true end)
    win:SetScript("OnUpdate", function() if dirty then draw() end end)
    ns.RestorePosition(win, "main")
    win:Hide()
    if UISpecialFrames then UISpecialFrames[#UISpecialFrames + 1] = "BiggestHitsFrame" end
    ns.RefreshWindow()
end

function ns.ToggleWindow()
    if not win then ns.CreateWindow() end
    if win:IsShown() then
        win:Hide()
    else
        dirty = true
        win:Show()
    end
end
