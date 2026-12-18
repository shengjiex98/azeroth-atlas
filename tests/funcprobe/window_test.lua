-- Run with lua5.1 from the repository root.
local ADDON = "!FuncProbe"
local PATH = "Interface/AddOns/!FuncProbe/FuncProbe.lua"

local clock = 1000000
local printed, disabled, frames
local function reset()
    printed, disabled, frames = {}, {}, {}
end

function CreateFrame()
    local f = { scripts = {} }
    function f:SetScript(name, fn) self.scripts[name] = fn end
    function f:RegisterEvent() end
    frames[#frames + 1] = f
    return f
end
function time() return clock end
function date(fmt) return os.date(fmt or "%c") end
function print(s) printed[#printed + 1] = s end
function debugprofilestop() return 0 end
function EnumerateFrames() return nil end
function GetTime() return 0 end
function wipe(t) for k in pairs(t) do t[k] = nil end return t end
function strtrim(s) return (s:gsub("^%s*(.-)%s*$", "%1")) end
StaticPopupDialogs, SlashCmdList = {}, {}
C_Timer = { NewTicker = function() end, After = function() end }
C_AddOns = {
    DisableAddOn = function(name, character) disabled[#disabled + 1] = { name, character } end,
    SaveAddOns = function() end,
    GetNumAddOns = function() return 0 end,
    IsAddOnLoaded = function() return false end,
}

-- One UI load: the files run, then the addon's ADDON_LOADED and PLAYER_LOGIN fire.
local function load()
    reset()
    assert(loadfile(PATH))(ADDON, {})
    local sampler, events = frames[1], frames[2]
    events.scripts.OnEvent(events, "ADDON_LOADED", ADDON)
    events.scripts.OnEvent(events, "PLAYER_LOGIN")
    return sampler
end

local function check(cond, message)
    if not cond then error(message, 2) end
end

-- First load opens a window and warns.
FuncProbeDB, FuncProbeControl = nil, nil
local sampler = load()
check(FuncProbeDB.activeUntil == clock + 2 * 3600, "first load opens a two-hour window")
check(#disabled == 0, "first load keeps the probe on")
check(sampler.scripts.OnUpdate, "first load keeps sampling")
check(printed[1]:find("until"), "first load warns in chat")

-- A reload inside the window keeps it on without moving the end.
local opened = FuncProbeDB.activeUntil
clock = clock + 3600
load()
check(FuncProbeDB.activeUntil == opened, "reload keeps the window's end")
check(#disabled == 0, "reload inside the window keeps the probe on")

-- The first load after the window switches the probe off for every character.
clock = opened + 1
sampler = load()
check(#disabled == 1 and disabled[1][1] == ADDON and disabled[1][2] == nil, "expired window switches off")
check(sampler.scripts.OnUpdate == nil, "expired window stops sampling")
check(FuncProbeDB.activeUntil == nil, "expired window is cleared")
check(printed[1]:find("switched itself off"), "expired window says so")
SlashCmdList.FUNCPROBE("")
check(printed[2]:find("is off"), "slash command reports the probe is off")

-- Switching it back on opens a new window.
load()
check(FuncProbeDB.activeUntil == clock + 2 * 3600 and #disabled == 0, "switching back on opens a new window")

-- A new run id opens a fresh window of the run's length, even inside an old window.
FuncProbeControl = { id = "run-2", hours = 5 }
clock = clock + 60
load()
check(FuncProbeDB.activeUntil == clock + 5 * 3600, "a new run opens its own window")
check(FuncProbeDB.windowId == "run-2", "the window remembers its run")

-- The same run id after its window ends still switches off.
clock = FuncProbeDB.activeUntil
load()
check(#disabled == 1, "a stale run id does not reopen the window")

print = function(s) io.write(s, "\n") end
print("funcprobe window tests passed")
