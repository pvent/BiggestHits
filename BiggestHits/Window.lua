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

function ns.ShowToast(icon, spellName, amount, isCrit, target, gain)
    if not toast then
        toast = CreateFrame("Frame", "BiggestHitsToast", UIParent)
        toast:SetFrameStrata("DIALOG")
        toast:SetSize(340, 44)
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
    toast.body:SetText(string.format("%s  |cff%s%s|r%s%s", spellName, color, val,
        gain and string.format(" |cff%s(+%d)|r", ns.COLORS.accent, gain) or "",
        target and target ~= "" and ("  |cff" .. ns.COLORS.muted .. target .. "|r") or ""))
    toast:SetAlpha(1)
    toast:Show()
    if ns.set.toastSound and PlaySound then pcall(PlaySound, 888) end
end

---------------------------------------------------------------- tooltips and clicks

local function displayName(rec, rank)
    local name = ns.WithRank(ns.BaseName(rec.name), rank)
    return rec.pet and (name .. " (" .. rec.pet .. ")") or name
end

local function formatRecord(e)
    local rec = e.rec
    local hit, crit = ns.TopOf(rec, false)[1], e.cat.showCrit and ns.TopOf(rec, true)[1] or nil
    -- The best hit and the best crit of a spell can come from different ranks.
    local mixed = hit and crit and hit.rank ~= crit.rank
    local function part(label, top, format)
        return label .. string.format(format, top.a) .. (mixed and top.rank and (" (Rank " .. top.rank .. ")") or "")
    end
    local parts = {}
    if hit then parts[#parts + 1] = part(e.cat.showCrit and "Hit " or "", hit, "%d") end
    if crit then parts[#parts + 1] = part("Crit ", crit, "*%d*") end
    local rank = not mixed and ns.SpellRank(rec) or nil
    return string.format("%s (%s): %s%s", displayName(rec, rank), e.char, table.concat(parts, ", "), rec.low and " on a low-level target" or "")
end

local function addTop(title, list, color)
    if #list == 0 then return end
    GameTooltip:AddLine(title, 0.31, 0.76, 0.97)
    for i, top in ipairs(list) do
        local about = {}
        if top.rank then about[#about + 1] = "Rank " .. top.rank end
        if top.t and top.t ~= "" then about[#about + 1] = top.t end
        if top.z and top.z ~= "" then about[#about + 1] = top.z end
        if top.at then about[#about + 1] = date("%Y-%m-%d", top.at) end
        GameTooltip:AddDoubleLine(string.format("%d.  |cff%s%d|r", i, color, top.a), table.concat(about, ", "), 0.7, 0.76, 0.82, 0.7, 0.76, 0.82)
    end
end

local function canDelete(e) return e.recKey ~= nil and not ns.testMode end

local function onEnter(row)
    local e = row.entry
    if not e or not e.rec then return end
    GameTooltip:SetOwner(row, "ANCHOR_RIGHT")
    GameTooltip:AddLine(displayName(e.rec, ns.SpellRank(e.rec)))
    GameTooltip:AddLine(e.cat.name, 0.6, 0.66, 0.72)
    addTop(e.cat.showCrit and "Best hits" or "Best ticks", ns.TopOf(e.rec, false), ns.COLORS.hit)
    if e.cat.showCrit then addTop("Best crits", ns.TopOf(e.rec, true), ns.COLORS.crit) end
    if e.ranks then GameTooltip:AddLine(e.open and "Click: hide ranks" or "Click: show each rank", 0.4, 0.75, 0.95) end
    GameTooltip:AddLine("Shift-click: post to group", 0.4, 0.75, 0.95)
    if canDelete(e) then GameTooltip:AddLine("Shift-right-click: remove record", 0.4, 0.75, 0.95) end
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
    elseif IsShiftKeyDown() then
        if button ~= "RightButton" then
            ns.Chat(formatRecord(e))
        elseif canDelete(e) then
            ns.DeleteRecord(e.char, e.recKey)
        end
    elseif e.ranks and button == "LeftButton" then
        ns.state.expanded[e.key] = not e.open or nil
        dirty = true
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
        row.bg:SetVertexColor(0.08, 0.09, 0.12, math.min(1, s.rowAlpha + (e.sub and 0.05 or 0.2)))
        row.left:SetPoint("LEFT", e.indent, 0)
        row.left:SetPoint("RIGHT", row.right, "LEFT", -6, 0)
        row.left:SetText("|cff" .. e.color .. (e.collapsed and "+ " or "- ") .. e.name .. "|r")
        row.right:SetText("|cff" .. C.gray .. e.count .. "|r")
    else
        local rec = e.rec
        local rank = ns.SpellRank(rec)
        row.bg:SetVertexColor(0, 0, 0, s.rowAlpha)
        row.left:SetPoint("RIGHT", row.right, "LEFT", -8, 0)
        if e.kind == "rank" then
            row.left:SetPoint("LEFT", e.indent + s.iconSize - 16, 0)
            row.left:SetText("|cff" .. C.muted .. (rank and ("Rank " .. rank) or ("Spell " .. (rec.spellId or "?"))) .. "|r")
        else
            row.icon:SetPoint("LEFT", e.indent, 0)
            row.icon:SetTexture(rec.icon or (rec.spellId and GetSpellTexture(rec.spellId)) or ns.ICONS.unknown)
            row.icon:Show()
            row.left:SetPoint("LEFT", row.icon, "RIGHT", 6, 0)
            local text = ns.BaseName(rec.name) .. (rec.pet and (" (" .. rec.pet .. ")") or "")
            if rank then text = text .. " |cff" .. C.muted .. "(Rank " .. rank .. ")|r" end
            if e.tag then text = text .. " |cff" .. e.cat.color .. e.tag .. "|r" end
            if e.ranks then text = text .. " |cff" .. C.accent .. (e.open and "-" or "+" .. (e.ranks - 1)) .. "|r" end
            row.left:SetText(text)
        end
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
    entries = ns.BuildEntries(query)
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
