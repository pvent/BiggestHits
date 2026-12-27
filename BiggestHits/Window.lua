-- Main records window and new-record toast banner, matching CrusaderRaidTools.
local _, ns = ...

local GetSpellTexture = GetSpellTexture or C_Spell and C_Spell.GetSpellTexture
local HEADER, SEARCH_H = 26, 26

local win, toast
local rows = {}
local entries = {}
local offset = 0
local dirty = true
local query = ""

function ns.Redraw() dirty = true end

---------------------------------------------------------------- toast banner

local toastAt = 0

function ns.ShowToast(icon, spellName, amount, isCrit, target)
    if not toast then
        toast = CreateFrame("Frame", "BiggestHitsToast", UIParent)
        toast:SetFrameStrata("DIALOG")
        toast:SetSize(280, 44)
        toast:SetPoint("TOP", UIParent, "TOP", 0, -110)
        ns.Fill(toast, "BACKGROUND", 0.06, 0.07, 0.09, 0.92):SetAllPoints()
        local accent = ns.Fill(toast, "ARTWORK", 0.31, 0.76, 0.97, 1)
        accent:SetPoint("TOPLEFT")
        accent:SetPoint("TOPRIGHT")
        accent:SetHeight(2)
        toast.icon = toast:CreateTexture(nil, "ARTWORK")
        toast.icon:SetSize(30, 30)
        toast.icon:SetPoint("LEFT", 8, -1)
        toast.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
        toast.head = ns.Text(toast, 11, "LEFT")
        toast.head:SetPoint("TOPLEFT", toast.icon, "TOPRIGHT", 8, -1)
        toast.head:SetPoint("RIGHT", -8, 0)
        toast.head:SetTextColor(0.31, 0.76, 0.97)
        toast.body = ns.Text(toast, 12, "LEFT")
        toast.body:SetPoint("BOTTOMLEFT", toast.icon, "BOTTOMRIGHT", 8, 1)
        toast.body:SetPoint("RIGHT", -8, 0)
        toast:SetScript("OnUpdate", function(self)
            local age = GetTime() - toastAt
            if age >= 3.2 then
                self:Hide()
            elseif age > 2.2 then
                self:SetAlpha(1 - (age - 2.2))
            else
                self:SetAlpha(1)
            end
        end)
    end
    toastAt = GetTime()
    toast.icon:SetTexture(icon or ns.ICONS.unknown)
    toast.head:SetText(isCrit and "New Crit Record!" or "New Hit Record!")
    local color = isCrit and ns.COLORS.crit or ns.COLORS.hit
    local val = isCrit and ("*" .. amount .. "*") or tostring(amount)
    toast.body:SetText(string.format("%s  |cff%s%s|r%s", spellName, color, val,
        target and target ~= "" and ("  |cff" .. ns.COLORS.muted .. target .. "|r") or ""))
    toast:SetAlpha(1)
    toast:Show()
    if ns.set.toastSound and PlaySound then pcall(PlaySound, 888) end
end

---------------------------------------------------------------- building the flat list

local function bestOf(rec) return math.max(rec.highestHit or 0, rec.highestCrit or 0) end

local function mergeByName(list)
    local byName, out = {}, {}
    for _, item in ipairs(list) do
        local rec = item.rec
        local name = (rec.name or "Unknown Spell") .. (rec.pet and (" (" .. rec.pet .. ")") or "")
        local merged = byName[name]
        if not merged then
            merged = {
                recKey = item.recKey,
                rec = {
                    spellId = rec.spellId, name = rec.name or "Unknown Spell", pet = rec.pet,
                    category = rec.category, icon = rec.icon,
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

local function matchesQuery(rec)
    if query == "" then return true end
    local name = (rec.name or ""):lower()
    local pet = (rec.pet or ""):lower()
    return name:find(query, 1, true) ~= nil or pet:find(query, 1, true) ~= nil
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
        local grouped = {}
        local totalMatches = 0
        for recKey, rec in pairs(source[charName]) do
            if type(rec) == "table" and matchesQuery(rec) then
                local cat = rec.category or "DIRECT_DMG"
                grouped[cat] = grouped[cat] or {}
                grouped[cat][#grouped[cat] + 1] = { recKey = recKey, rec = rec }
                totalMatches = totalMatches + 1
            end
        end
        if totalMatches > 0 then
            local collapsed = query == "" and ns.state.collapsedChars[charName] or false
            entries[#entries + 1] = { kind = "char", char = charName, collapsed = collapsed }
            if not collapsed then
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
                        local catCollapsed = query == "" and ns.state.collapsedCats[catKey] or false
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
end

---------------------------------------------------------------- tooltips and clicks

local function displayName(rec)
    local name = rec.name or "Unknown Spell"
    return rec.pet and (name .. " (" .. rec.pet .. ")") or name
end

local function formatRecord(e)
    local rec = e.rec
    if e.cat.showCrit then
        local parts = {}
        if (rec.highestHit or 0) > 0 then parts[#parts + 1] = "Hit " .. rec.highestHit end
        if (rec.highestCrit or 0) > 0 then parts[#parts + 1] = "Crit *" .. rec.highestCrit .. "*" end
        return string.format("%s (%s): %s", displayName(rec), e.char, table.concat(parts, ", "))
    end
    return string.format("%s (%s): %d", displayName(rec), e.char, rec.highestHit or 0)
end

local function onEnter(row)
    local e = row.entry
    if not e or e.kind ~= "spell" then return end
    local rec = e.rec
    GameTooltip:SetOwner(row, "ANCHOR_RIGHT")
    GameTooltip:AddLine(displayName(rec))
    local function add(label, value) GameTooltip:AddDoubleLine(label, tostring(value), 0.7, 0.76, 0.82, 1, 1, 1) end
    add("Category", e.cat.name)
    if rec.pet then add("Done by", rec.pet) end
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
    return math.max(1, math.floor((win:GetHeight() - HEADER - SEARCH_H - 8) / step))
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
    local y = HEADER + SEARCH_H + 4 + (i - 1) * (s.rowHeight + 1)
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
        row.left:SetText(displayName(rec))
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
    win.empty:SetText(query ~= "" and ("No spells match \"" .. query .. "\".") or "No damage or healing records saved yet.")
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

    -- Search bar
    local clearBtn = ns.TextButton(win, "Clear", 42, function()
        win.search:SetText("")
        win.search:ClearFocus()
    end)
    clearBtn:SetPoint("TOPRIGHT", -6, -(HEADER + 3))
    local search = ns.EditBox(win, 200, 20)
    search:SetPoint("TOPLEFT", 6, -(HEADER + 3))
    search:SetPoint("RIGHT", clearBtn, "LEFT", -4, 0)
    local placeholder = ns.Text(search, 11)
    placeholder:SetPoint("LEFT", 6, 0)
    placeholder:SetTextColor(0.45, 0.5, 0.56)
    placeholder:SetText("Filter spells...")
    search:SetScript("OnTextChanged", function(self)
        local text = self:GetText() or ""
        placeholder:SetShown(text == "")
        query = text:lower():match("^%s*(.-)%s*$")
        offset = 0
        dirty = true
    end)
    search:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
    search:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
    win.search = search

    win.empty = ns.Text(win, 12, "CENTER")
    win.empty:SetPoint("CENTER", 0, -18)
    win.empty:SetTextColor(0.6, 0.66, 0.72)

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
