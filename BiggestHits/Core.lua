-- Saved settings, start-up and slash commands.
local ADDON, ns = ...

function ns.Say(text)
    DEFAULT_CHAT_FRAME:AddMessage("|cff4fc3f7BiggestHits|r " .. text)
end

---------------------------------------------------------------- saved data

local function initDB()
    if type(BiggestHitsDB) ~= "table" then BiggestHitsDB = {} end
    if type(BiggestHitsUIState) ~= "table" then BiggestHitsUIState = {} end
    local state = BiggestHitsUIState
    for _, field in ipairs({ "collapsedChars", "collapsedCats", "expanded", "learned", "settings", "pos" }) do
        if type(state[field]) ~= "table" then state[field] = {} end
    end
    -- Take over saved dimensions from version 1.
    if type(state.width) == "number" and state.settings.width == nil then state.settings.width = state.width end
    if type(state.height) == "number" and state.settings.height == nil then state.settings.height = state.height end
    state.width, state.height = nil, nil
    state.settings.mergeRanks = nil

    for k, v in pairs(ns.DEFAULTS) do
        if type(state.settings[k]) ~= type(v) then state.settings[k] = v end
    end
    for k, range in pairs(ns.RANGES) do
        state.settings[k] = math.max(range[1], math.min(range[2], state.settings[k]))
    end
    ns.state, ns.set = state, state.settings
end

---------------------------------------------------------------- events

local scanQueued = false
local function queueScan()
    if scanQueued then return end
    scanQueued = true
    C_Timer.After(1, function() scanQueued = false ns.ScanSpellbook() end)
end

local frame = CreateFrame("Frame")
frame:RegisterEvent("ADDON_LOADED")
frame:RegisterEvent("PLAYER_ENTERING_WORLD")
frame:RegisterEvent("GROUP_ROSTER_UPDATE")
frame:RegisterEvent("UNIT_PET")
frame:RegisterEvent("COMBAT_LOG_EVENT_UNFILTERED")
frame:RegisterEvent("SPELLS_CHANGED")
frame:RegisterEvent("PLAYER_TARGET_CHANGED")
frame:RegisterEvent("UPDATE_MOUSEOVER_UNIT")
for _, event in ipairs({ "PLAYER_FOCUS_CHANGED", "NAME_PLATE_UNIT_ADDED", "SPELL_DATA_LOAD_RESULT" }) do
    pcall(frame.RegisterEvent, frame, event)
end
pcall(frame.RegisterEvent, frame, "ENCOUNTER_START")
pcall(frame.RegisterEvent, frame, "ENCOUNTER_END")
frame:SetScript("OnEvent", function(_, event, ...)
    if event == "ADDON_LOADED" then
        if ... ~= ADDON then return end
        frame:UnregisterEvent("ADDON_LOADED")
        initDB()
        ns.CreateWindow()
        ns.CreateMinimapButton()
    elseif event == "PLAYER_ENTERING_WORLD" then
        ns.RefreshPlayer()
        ns.ForgetLevels()
        queueScan()
    elseif event == "SPELLS_CHANGED" then
        queueScan()
    elseif event == "PLAYER_TARGET_CHANGED" then
        ns.NoteLevel("target")
    elseif event == "PLAYER_FOCUS_CHANGED" then
        ns.NoteLevel("focus")
    elseif event == "UPDATE_MOUSEOVER_UNIT" then
        ns.NoteLevel("mouseover")
    elseif event == "NAME_PLATE_UNIT_ADDED" then
        ns.NoteLevel((...))
    elseif event == "SPELL_DATA_LOAD_RESULT" then
        ns.Redraw()
    elseif event == "GROUP_ROSTER_UPDATE" or event == "UNIT_PET" then
        ns.ReadUnits()
    elseif event == "ENCOUNTER_START" then
        ns.SetBoss(true)
    elseif event == "ENCOUNTER_END" then
        ns.SetBoss(false)
    elseif event == "COMBAT_LOG_EVENT_UNFILTERED" then
        ns.OnCombatLog()
    end
end)

---------------------------------------------------------------- commands

local function options() ns.ToggleOptions() end
local clearAsked, clearAt = nil, 0
local commands = {
    [""] = function() ns.ToggleWindow() end,
    show = function() ns.ToggleWindow() end,
    options = options, config = options, settings = options,
    lock = function()
        ns.set.locked = not ns.set.locked
        ns.RefreshWindow()
        ns.RefreshOptions()
        ns.Say(ns.set.locked and "Window locked." or "Window unlocked.")
    end,
    test = function()
        ns.testMode = not ns.testMode
        if ns.testMode and not BiggestHitsFrame:IsShown() then ns.ToggleWindow() end
        ns.RefreshWindow()
        ns.Say(ns.testMode and "Test mode on: showing sample records." or "Test mode off.")
    end,
    clear = function(arg)
        if arg ~= "" and arg ~= "all" then ns.Say("Use /bh clear or /bh clear all.") return end
        if clearAsked ~= arg or GetTime() - clearAt > 10 then
            clearAsked, clearAt = arg, GetTime()
            ns.Say(string.format("This deletes the records of %s. Type /bh clear%s again within 10 seconds to confirm.",
                arg == "all" and "ALL characters" or ns.PlayerKey(), arg == "all" and " all" or ""))
            return
        end
        clearAsked = nil
        ns.ClearRecords(arg == "all")
    end,
    reset = function()
        ns.state.settings, ns.state.pos = nil, nil
        ReloadUI()
    end,
    help = function() ns.Say("/bh - show or hide | options | lock | test | clear [all] | reset") end,
}

SLASH_BIGGESTHITS1 = "/bh"
SLASH_BIGGESTHITS2 = "/biggesthits"
SlashCmdList["BIGGESTHITS"] = function(msg)
    local cmd, arg = (msg or ""):lower():match("^%s*(%S*)%s*(.-)%s*$");
    (commands[cmd] or commands.help)(arg)
end
