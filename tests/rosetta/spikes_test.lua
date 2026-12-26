-- Run with lua5.1 from the repository root.
local ADDON_PATH = "Interface/AddOns/Rosetta/"

local function uiObject(name)
    local o = { scripts = {}, shown = true, name = name }
    return setmetatable(o, { __index = function(_, k)
        if k == "SetScript" then return function(self, n, f) self.scripts[n] = f end end
        if k == "CreateFontString" then return function() return uiObject() end end
        if k == "SetText" then return function(self, v) self.text = v end end
        if k == "Show" then return function(self) self.shown = true end end
        if k == "Hide" then return function(self) self.shown = false end end
        if k == "IsShown" then return function(self) return self.shown end end
        if k == "SetShown" then return function(self, v) self.shown = v end end
        if k == "GetPoint" then return function() return "TOP", nil, "TOP", 0, -40 end end
        return function() end
    end })
end

local made = {}
function CreateFrame(kind, name)
    local o = uiObject(name)
    o.kind = kind
    made[#made + 1] = o
    if name then made[name] = o end
    return o
end
UIParent, UISpecialFrames, ChatFontNormal, SlashCmdList = uiObject(), {}, {}, {}
function wipe(t) for k in pairs(t) do t[k] = nil end return t end
function strtrim(s) return (s:gsub("^%s*(.-)%s*$", "%1")) end
function InCombatLockdown() return false end
local now = 1000
function GetTime() return now end
function date() return os.date("!%H:%M:%S", math.floor(now)) end
function debugprofilestop() return 0 end
local printed = {}
function print(s) printed[#printed + 1] = s end

local noLastTime = arg[1] == "nolast"
local addonNames = { "Rosetta", "GearQuestForever", "Details", "NotLoaded" }
C_AddOns = {
    GetNumAddOns = function() return #addonNames end,
    GetAddOnInfo = function(i) return addonNames[i] end,
    IsAddOnLoaded = function(name) return name ~= "NotLoaded" and name ~= "SpikeProbe" end,
}
Enum = { AddOnProfilerMetric = { LastTime = 1, PeakTime = 2, CountTimeOver5Ms = 3, CountTimeOver10Ms = 4,
    CountTimeOver50Ms = 5, CountTimeOver100Ms = 6, CountTimeOver500Ms = 7, CountTimeOver1000Ms = 8 } }
if noLastTime then Enum.AddOnProfilerMetric.LastTime = nil end
local lastTime = { Rosetta = 0.3, GearQuestForever = 0, Details = 0 }
local counts = {}
for _, n in ipairs(addonNames) do
    counts[n] = {}
    for id = 3, 8 do counts[n][id] = 0 end
end
local thresholds = { [3] = 5, [4] = 10, [5] = 50, [6] = 100, [7] = 500, [8] = 1000 }
local function work(name, ms)
    lastTime[name] = ms
    for id, th in pairs(thresholds) do
        if ms > th then counts[name][id] = counts[name][id] + 1 end
    end
end
C_AddOnProfiler = { GetAddOnMetric = function(name, id)
    if id == 1 then return lastTime[name] end
    if id == 2 then return 0.4 end
    return counts[name][id]
end }

local ns = {}
function ns.createTextWindow(name)
    local frame = CreateFrame("Frame", name)
    frame.shown = false
    return frame, function() end, frame:CreateFontString()
end
ns.addCommand = function() end
assert(loadfile(ADDON_PATH .. "Spikes.lua"))("Rosetta", ns)
local sampler, events = made[1], made[2]
events.scripts.OnEvent(events, "PLAYER_LOGIN")
local button = assert(made.RosettaSpikesButton, "button")
assert(sampler.scripts.OnUpdate, "sampler runs after login")
assert(#printed == 0, "no notice without the old addon")

for frame = 1, 30 * 60 do
    local elapsed = 1 / 60
    now = now + elapsed
    lastTime.GearQuestForever = 0
    if frame % 120 == 0 then work("Details", 6 + frame % 7 / 10) else lastTime.Details = 0 end
    if frame == 900 then work("GearQuestForever", 152.3); elapsed = 0.18 end
    if frame == 901 then lastTime.GearQuestForever = 152.3 end -- a stale repeat must not count twice
    if frame == 1500 then elapsed = 0.08 end                     -- engine hitch, no addon
    sampler.scripts.OnUpdate(sampler, elapsed)
end

button.scripts.OnClick(button)
local reports = RosettaDB.spikes.reports
local text = reports[1].text
assert(reports[1].seconds == 20, "default span")
assert(text:find("Watching 3 addons", 1, true), "skips unloaded addons, watches Rosetta:\n" .. text)
assert(made.RosettaSpikesFrame.shown, "window shown")
if noLastTime then
    assert(text:find("GearQuestForever: worst 100.0 ms", 1, true), "bucket lower bound:\n" .. text)
    assert(text:find("lower bounds", 1, true), "lower-bound note")
else
    assert(text:find("GearQuestForever: worst 152.3 ms at %S+, frames over 5 ms: 1,"), "counted once:\n" .. text)
    assert(text:find("Details: worst 6.6 ms", 1, true), "Details:\n" .. text)
end
assert(text:find("no addon; not addons 80", 1, true), "engine hitch:\n" .. text)
assert(text:find("Longest frame each second", 1, true), "timeline")

ns.showSpikes(120)
assert(reports[2].seconds == 120 and reports[2].text:find("Last 120 s", 1, true), "span button")
ns.spikesCommand("10")
assert(reports[3].seconds == 10, "slash span")
ns.spikesCommand("500")
assert(reports[4].seconds == 120, "span capped at the kept history")
for _ = 1, 30 do ns.showSpikes(20) end
assert(#reports == 20, "keeps 20 reports")

ns.spikesCommand("button")
assert(button.shown == false and RosettaDB.spikes.hideButton, "button hidden")
ns.spikesCommand("button")
assert(button.shown == true and not RosettaDB.spikes.hideButton, "button shown")

-- A second login on another computer reuses the saved settings and warns about the old addon.
C_AddOns.IsAddOnLoaded = function(name) return name ~= "NotLoaded" end
RosettaDB.spikes.hideButton = true
made = {}
assert(loadfile(ADDON_PATH .. "Spikes.lua"))("Rosetta", { addCommand = function() end })
made[2].scripts.OnEvent(made[2], "PLAYER_LOGIN")
assert(made.RosettaSpikesButton.shown == false, "hidden button stays hidden")
assert(printed[#printed]:find("Spike Probe is now part of Rosetta", 1, true), "old addon notice")
assert(#RosettaDB.spikes.reports == 20, "reports survive")

io.write("spikes_test OK" .. (noLastTime and " (no LastTime)" or "") .. "\n")
