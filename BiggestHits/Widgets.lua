-- Shared drawing helpers, with the same look as CrusaderRaidTools.
local _, ns = ...

local WHITE = "Interface\\Buttons\\WHITE8X8"

local function sharedMedia()
    return LibStub and LibStub("LibSharedMedia-3.0", true)
end

-- Built-in fonts plus anything LibSharedMedia offers when another addon loads it.
function ns.FontNames()
    local names, seen = {}, {}
    for _, item in ipairs(ns.FONTS) do names[#names + 1], seen[item[1]] = item[1], true end
    local lsm = sharedMedia()
    if lsm then
        for _, name in ipairs(lsm:List("font")) do
            if not seen[name] then names[#names + 1] = name end
        end
    end
    return names
end

function ns.FontPath(name)
    for _, item in ipairs(ns.FONTS) do
        if item[1] == name then return item[2] end
    end
    local lsm = sharedMedia()
    return lsm and lsm:Fetch("font", name, true) or ns.FONTS[1][2]
end

function ns.Fill(parent, layer, r, g, b, a)
    local t = parent:CreateTexture(nil, layer)
    t:SetTexture(WHITE)
    t:SetVertexColor(r, g, b, a)
    return t
end

function ns.Text(parent, size, justify)
    local fs = parent:CreateFontString(nil, "OVERLAY")
    fs:SetFont(STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF", size or 12, "")
    fs:SetShadowOffset(1, -1)
    fs:SetShadowColor(0, 0, 0, 0.9)
    fs:SetJustifyH(justify or "LEFT")
    fs:SetWordWrap(false)
    return fs
end

function ns.TextButton(parent, label, width, onClick)
    local b = CreateFrame("Button", nil, parent)
    b:SetSize(width, 20)
    b.bg = ns.Fill(b, "BACKGROUND", 0.16, 0.18, 0.22, 1)
    b.bg:SetAllPoints()
    b.text = ns.Text(b, 11, "CENTER")
    b.text:SetPoint("CENTER")
    b.text:SetText(label)
    b:SetScript("OnEnter", function() b.bg:SetVertexColor(0.24, 0.42, 0.55, 1) end)
    b:SetScript("OnLeave", function() b.bg:SetVertexColor(0.16, 0.18, 0.22, 1) end)
    b:SetScript("OnClick", onClick)
    return b
end

function ns.EditBox(parent, width, height)
    local e = CreateFrame("EditBox", nil, parent)
    e:SetSize(width, height or 20)
    e:SetFont(STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF", 12, "")
    e:SetAutoFocus(false)
    e:SetTextInsets(5, 5, 0, 0)
    e.bg = ns.Fill(e, "BACKGROUND", 0.02, 0.03, 0.04, 1)
    e.bg:SetAllPoints()
    return e
end

---------------------------------------------------------------- moving

function ns.PinCorner(frame, key)
    local left, top = frame:GetLeft(), frame:GetTop()
    if not left or not top then return end
    frame:ClearAllPoints()
    frame:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", left, top)
    frame:SetUserPlaced(false)
    ns.state.pos[key] = { "TOPLEFT", "BOTTOMLEFT", left, top }
end

function ns.MakeMovable(frame, handle, key, locked)
    frame:SetMovable(true)
    frame:SetClampedToScreen(true)
    handle:EnableMouse(true)
    handle:RegisterForDrag("LeftButton")
    handle:SetScript("OnDragStart", function()
        if not (locked and locked()) then frame:StartMoving() end
    end)
    handle:SetScript("OnDragStop", function()
        frame:StopMovingOrSizing()
        ns.PinCorner(frame, key)
    end)
end

function ns.RestorePosition(frame, key)
    local p = ns.state.pos[key]
    frame:ClearAllPoints()
    if p then frame:SetPoint(p[1], UIParent, p[2], p[3], p[4]) else frame:SetPoint("CENTER") end
end

---------------------------------------------------------------- window with a title bar

function ns.Window(name, title, width, height)
    local f = CreateFrame("Frame", name, UIParent)
    f:SetFrameStrata("HIGH")
    f:SetSize(width, height)
    f:EnableMouse(true)
    ns.Fill(f, "BACKGROUND", 0.06, 0.07, 0.09, 1):SetAllPoints()
    local bar = CreateFrame("Frame", nil, f)
    bar:SetPoint("TOPLEFT")
    bar:SetPoint("TOPRIGHT")
    bar:SetHeight(26)
    ns.Fill(bar, "BACKGROUND", 0.11, 0.13, 0.17, 1):SetAllPoints()
    local accent = ns.Fill(bar, "ARTWORK", 0.31, 0.76, 0.97, 1)
    accent:SetPoint("BOTTOMLEFT")
    accent:SetPoint("BOTTOMRIGHT")
    accent:SetHeight(1)
    local text = ns.Text(bar, 13)
    text:SetPoint("LEFT", 10, 0)
    text:SetText(title)
    ns.TextButton(bar, "X", 20, function() f:Hide() end):SetPoint("RIGHT", -3, 0)
    ns.MakeMovable(f, bar, name)
    ns.RestorePosition(f, name)
    f:Hide()
    if UISpecialFrames then UISpecialFrames[#UISpecialFrames + 1] = name end
    return f
end

---------------------------------------------------------------- minimap button

function ns.CreateMinimapButton()
    local b = CreateFrame("Button", "BiggestHitsMinimapButton", Minimap)
    ns.minimapButton = b
    b:SetSize(31, 31)
    b:SetFrameStrata("MEDIUM")
    b:SetFrameLevel(8)
    local icon = b:CreateTexture(nil, "BACKGROUND")
    icon:SetSize(20, 20)
    icon:SetPoint("CENTER", 0, 1)
    icon:SetTexture(ns.ICONS.addon)
    icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
    local border = b:CreateTexture(nil, "OVERLAY")
    border:SetSize(53, 53)
    border:SetPoint("TOPLEFT")
    border:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")

    local function place()
        b:SetShown(ns.set.minimap)
        local a = math.rad(ns.set.minimapAngle)
        b:ClearAllPoints()
        b:SetPoint("CENTER", Minimap, "CENTER", 80 * math.cos(a), 80 * math.sin(a))
    end
    b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    b:RegisterForDrag("LeftButton")
    b:SetScript("OnDragStart", function()
        b:SetScript("OnUpdate", function()
            local mx, my = Minimap:GetCenter()
            local x, y = GetCursorPosition()
            local scale = Minimap:GetEffectiveScale()
            ns.set.minimapAngle = math.deg(math.atan2(y / scale - my, x / scale - mx))
            place()
        end)
    end)
    b:SetScript("OnDragStop", function() b:SetScript("OnUpdate", nil) end)
    b:SetScript("OnClick", function(_, button)
        if button == "RightButton" then ns.ToggleOptions() else ns.ToggleWindow() end
    end)
    b:SetScript("OnEnter", function()
        GameTooltip:SetOwner(b, "ANCHOR_LEFT")
        GameTooltip:AddLine("BiggestHits")
        GameTooltip:AddLine("Click: show or hide records", 1, 1, 1)
        GameTooltip:AddLine("Right-click: options", 1, 1, 1)
        GameTooltip:Show()
    end)
    b:SetScript("OnLeave", function() GameTooltip:Hide() end)
    place()
    ns.RefreshMinimapButton = place
end
