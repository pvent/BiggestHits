-- Options window, matching CrusaderRaidTools.
local _, ns = ...

local win, pages, tabs = nil, {}, {}
local refreshers = {}

local function changed()
    ns.RefreshWindow()
    ns.RefreshMinimapButton()
end

local function onRefresh(fn)
    refreshers[#refreshers + 1] = fn
    fn()
end

function ns.RefreshOptions()
    for _, fn in ipairs(refreshers) do fn() end
end

---------------------------------------------------------------- controls

local function toggle(parent, x, y, label, key)
    local b = CreateFrame("Button", nil, parent)
    b:SetSize(210, 20)
    b:SetPoint("TOPLEFT", x, y)
    local box = ns.Fill(b, "ARTWORK", 0.16, 0.18, 0.22, 1)
    box:SetSize(14, 14)
    box:SetPoint("LEFT")
    local tick = ns.Fill(b, "OVERLAY", 0.31, 0.76, 0.97, 1)
    tick:SetSize(8, 8)
    tick:SetPoint("CENTER", box)
    local text = ns.Text(b, 12)
    text:SetPoint("LEFT", box, "RIGHT", 7, 0)
    text:SetText(label)
    b:SetScript("OnClick", function()
        ns.set[key] = not ns.set[key]
        tick:SetShown(ns.set[key])
        changed()
    end)
    onRefresh(function() tick:SetShown(ns.set[key]) end)
end

local function slider(parent, x, y, label, key, step, percent)
    local text = ns.Text(parent, 11)
    text:SetPoint("TOPLEFT", x, y)
    text:SetTextColor(0.7, 0.76, 0.82)
    local s = CreateFrame("Slider", nil, parent)
    s:SetOrientation("HORIZONTAL")
    s:SetSize(200, 14)
    s:SetPoint("TOPLEFT", x, y - 15)
    s:EnableMouse(true)
    local track = ns.Fill(s, "BACKGROUND", 0.16, 0.18, 0.22, 1)
    track:SetPoint("LEFT")
    track:SetPoint("RIGHT")
    track:SetHeight(4)
    s:SetThumbTexture("Interface\\Buttons\\WHITE8X8")
    local thumb = s:GetThumbTexture()
    thumb:SetSize(8, 14)
    thumb:SetVertexColor(0.31, 0.76, 0.97, 1)
    s:SetMinMaxValues(ns.RANGES[key][1], ns.RANGES[key][2])
    s:SetValueStep(step)
    s:SetObeyStepOnDrag(true)
    local function show(v)
        text:SetText(label .. ": |cffffffff" .. (percent and string.format("%d%%", v * 100 + 0.5) or tostring(v)) .. "|r")
    end
    s:SetScript("OnValueChanged", function(_, value)
        value = math.floor(value / step + 0.5) * step
        if math.abs(ns.set[key] - value) > 0.001 then
            ns.set[key] = value
            changed()
        end
        show(value)
    end)
    onRefresh(function() s:SetValue(ns.set[key]) show(ns.set[key]) end)
end

local function picker(parent, x, y, label, key, choices)
    local text = ns.Text(parent, 11)
    text:SetPoint("TOPLEFT", x, y)
    text:SetTextColor(0.7, 0.76, 0.82)
    text:SetText(label)
    local value = ns.Text(parent, 12, "CENTER")
    local function step(delta)
        local list, at = choices(), 1
        for i, c in ipairs(list) do if c[1] == ns.set[key] then at = i end end
        local c = list[(at - 1 + delta) % #list + 1]
        value:SetText(c[2])
        if delta == 0 then return end
        ns.set[key] = c[1]
        changed()
    end
    local left = ns.TextButton(parent, "<", 20, function() step(-1) end)
    left:SetPoint("TOPLEFT", x, y - 14)
    local right = ns.TextButton(parent, ">", 20, function() step(1) end)
    right:SetPoint("TOPLEFT", x + 180, y - 14)
    value:SetPoint("LEFT", left, "RIGHT", 4, 0)
    value:SetPoint("RIGHT", right, "LEFT", -4, 0)
    onRefresh(function() step(0) end)
end

local function number(parent, x, y, label, key)
    local text = ns.Text(parent, 11)
    text:SetPoint("TOPLEFT", x, y)
    text:SetTextColor(0.7, 0.76, 0.82)
    text:SetText(label)
    local e = ns.EditBox(parent, 130)
    e:SetPoint("TOPLEFT", x, y - 14)
    e:SetNumeric(true)
    e:SetMaxLetters(6)
    local function show() e:SetText(tostring(ns.set[key])) end
    e:SetScript("OnEnterPressed", function() e:ClearFocus() end)
    e:SetScript("OnEscapePressed", function() show() e:ClearFocus() end)
    e:SetScript("OnEditFocusLost", function()
        ns.set[key] = tonumber(e:GetText()) or 0
        show()
    end)
    onRefresh(show)
end

local function heading(p, y, text)
    local fs = ns.Text(p, 12)
    fs:SetPoint("TOPLEFT", 0, y)
    fs:SetTextColor(0.31, 0.76, 0.97)
    fs:SetText(text)
end

local function hint(p, y, text)
    local fs = ns.Text(p, 11)
    fs:SetPoint("TOPLEFT", 0, y)
    fs:SetWidth(430)
    fs:SetWordWrap(true)
    fs:SetTextColor(0.6, 0.66, 0.72)
    fs:SetText(text)
    return fs
end

local function flow(y, height, items, make)
    for i, item in ipairs(items) do make((i - 1) % 2 * 225, y - math.floor((i - 1) / 2) * height, item) end
end

local function confirmButton(parent, x, y, label, onConfirm)
    local sure = 0
    local btn
    btn = ns.TextButton(parent, label, 200, function()
        if GetTime() - sure > 5 then
            sure = GetTime()
            btn.text:SetText("Click again to confirm")
            C_Timer.After(5, function() btn.text:SetText(label) end)
            return
        end
        sure = 0
        btn.text:SetText(label)
        onConfirm()
    end)
    btn:SetPoint("TOPLEFT", x, y)
    return btn
end

---------------------------------------------------------------- pages

local function trackingPage(p)
    heading(p, 0, "Track these categories")
    flow(-20, 24, {
        { "Direct Damage", "directDmg" }, { "DoT Damage", "dotDmg" },
        { "Pet & Totem Damage", "petDmg" }, { "Direct Healing", "heal" },
        { "HoT Healing", "hot" },
    }, function(x, y, item) toggle(p, x, y, item[1], item[2]) end)
    toggle(p, 0, -96, "Separate low-level targets", "lowLevel")
    toggle(p, 225, -96, "Effective healing only (no overheal)", "effectiveHeal")
    picker(p, 0, -128, "Where to record", "where", function() return ns.WHERE end)
    picker(p, 225, -128, "Group class spells by", "classGroup", function() return ns.CLASS_GROUP end)
    slider(p, 0, -172, "Low level: levels below you", "lowGap", 1)

    heading(p, -220, "New record alerts")
    picker(p, 0, -240, "Chat announcement", "announce", function() return ns.ANNOUNCE end)
    number(p, 225, -240, "Minimum amount to alert", "announceMin")
    toggle(p, 0, -286, "Show on-screen banner", "toast")
    toggle(p, 225, -286, "Play sound on new record", "toastSound")
    hint(p, -314, "Low-level records give no alert. A target's level is known once it was your target, focus, mouseover or had a "
        .. "nameplate. Effective healing estimates overhealing from missing health before the heal.")
end

local function lookPage(p)
    picker(p, 0, 0, "Font", "font", function()
        local out = {}
        for i, name in ipairs(ns.FontNames()) do out[i] = { name, name } end
        return out
    end)
    flow(-48, 42, {
        { "Font size", "fontSize", 1 }, { "Overall scale", "scale", 0.05, true },
        { "Window width", "width", 1 }, { "Window height", "height", 1 },
        { "Row height", "rowHeight", 1 }, { "Icon size", "iconSize", 1 },
        { "Window background", "bgAlpha", 0.05, true }, { "Row background", "rowAlpha", 0.05, true },
    }, function(x, y, item) slider(p, x, y, item[1], item[2], item[3], item[4]) end)
    toggle(p, 0, -220, "Text outline", "outline")
end

local function behaviourPage(p)
    toggle(p, 0, 0, "Lock position and size", "locked")
    toggle(p, 0, -24, "Minimap button", "minimap")
    toggle(p, 0, -48, "Only show current character", "onlyCurrent")

    heading(p, -92, "Clear saved records")
    confirmButton(p, 0, -112, "Clear current character", function() ns.ClearRecords(false) end)
    confirmButton(p, 225, -112, "Clear all characters", function() ns.ClearRecords(true) end)
    hint(p, -150, "Drag the title bar to move the window and its lower right corner to resize it. "
        .. "Use the mouse wheel to scroll, click a spell to see its ranks, Shift-click to post it to the group, or Shift-right-click to remove a single record.")
end

---------------------------------------------------------------- window

local TABS = {
    { "Tracking", 68, trackingPage }, { "Look", 46, lookPage }, { "Behaviour", 72, behaviourPage },
}

local function selectTab(index)
    for i, page in ipairs(pages) do
        local on = i == index
        page:SetShown(on)
        tabs[i].text:SetTextColor(on and 0.31 or 0.8, on and 0.76 or 0.8, on and 0.97 or 0.8)
    end
end

local function create()
    win = ns.Window("BiggestHitsOptions", "BiggestHits options", 480, 446)
    local x = 20
    for i, def in ipairs(TABS) do
        tabs[i] = ns.TextButton(win, def[1], def[2], function() selectTab(i) end)
        tabs[i]:SetPoint("TOPLEFT", x, -34)
        x = x + def[2] + 4
        local page = CreateFrame("Frame", nil, win)
        page:SetPoint("TOPLEFT", 20, -68)
        page:SetPoint("BOTTOMRIGHT", -20, 10)
        pages[i] = page
        def[3](page)
    end
    ns.TextButton(win, "Test mode", 64, function() SlashCmdList["BIGGESTHITS"]("test") end):SetPoint("TOPRIGHT", -20, -34)
    selectTab(1)
end

function ns.ToggleOptions()
    if not win then create() elseif win:IsShown() then win:Hide() return end
    ns.RefreshOptions()
    win:Show()
end
