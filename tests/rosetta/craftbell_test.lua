-- Run with lua5.1 from the repository root.
local ADDON_PATH = "Interface/AddOns/Rosetta/"

local function eq(actual, expected, what)
    if actual ~= expected then
        error(("%s: expected %s, got %s"):format(what, tostring(expected), tostring(actual)), 2)
    end
end

-- Game stand-ins ------------------------------------------------------------

local now, timers = 0, {}
function GetTime() return now end
local function addTimer(delay, fn, count, every)
    local timer = { at = now + delay, fn = fn, count = count, every = every }
    function timer:Cancel() self.count = 0 end
    timers[#timers + 1] = timer
    return timer
end
C_Timer = {
    NewTimer = function(delay, fn) return addTimer(delay, fn, 1, delay) end,
}
local function advance(seconds)
    local target = now + seconds
    while true do
        local due
        for _, timer in ipairs(timers) do
            if timer.count > 0 and timer.at <= target and (not due or timer.at < due.at) then due = timer end
        end
        if not due then break end
        now, due.count = due.at, due.count - 1
        due.at = due.at + due.every
        due.fn()
    end
    now = target
end

local SECRET = {}
function issecretvalue(v) return v == SECRET end
local cast -- { name, isTradeSkill }
function UnitCastingInfo()
    if cast then return cast[1], nil, nil, nil, nil, cast[2] end
end

local frame
local noCamping = false
function CreateFrame()
    local events = {}
    frame = {
        SetScript = function(_, _, fn) frame.onEvent = fn end,
        RegisterEvent = function(_, event)
            if noCamping and event == "PLAYER_CAMPING" then error("unknown event") end
            events[event] = true
        end,
        RegisterUnitEvent = function(_, event, unit)
            eq(unit, "player", "unit")
            events[event] = true
        end,
        UnregisterAllEvents = function() events = {} end,
        fire = function(event, ...)
            if events[event] then frame.onEvent(frame, event, ...) end
        end,
    }
    return frame
end

local rings, flashes, said = 0, 0, {}
SOUNDKIT = { READY_CHECK = 8960 }
function PlaySound(sound, channel)
    eq(sound, 8960, "sound")
    eq(channel, "Master", "channel")
    rings = rings + 1
end
function FlashClientIcon() flashes = flashes + 1 end
function date() return "12:00" end
C_AddOns, SlashCmdList = {}, {}
local realPrint = print
function print(text) said[#said + 1] = text end

local ns, F, bell
local function newSession(on)
    now, timers, cast, rings, flashes, said = 0, {}, nil, 0, 0, {}
    ns = { Window = dofile("tests/rosetta/window_stub.lua") }
    for _, file in ipairs({ "Util.lua", "Commands.lua", "Features.lua", "Features/CraftBell.lua" }) do
        assert(loadfile(ADDON_PATH .. file))("Rosetta", ns)
    end
    F = ns.Features
    bell = F.get("craftBell")
    F.init({ features = { craftBell = on and { on = true } or nil } })
    eq(F.error(bell), nil, "no error")
end

local function spell(event, spellID) frame.fire("UNIT_SPELLCAST_" .. event, "player", "guid", spellID) end
local function start(name, spellID, isTradeSkill)
    cast = { name, isTradeSkill }
    spell("START", spellID)
end
local function finish(spellID)
    cast = nil
    spell("SUCCEEDED", spellID)
    spell("STOP", spellID)
end
local function craft(count)
    for i = 1, count do
        if i > 1 then advance(0.4) end
        start("Bolt", 1, true)
        advance(3)
        finish(1)
    end
end
local function quiet(what)
    eq(rings, 0, what .. ": rings")
    eq(flashes, 0, what .. ": flashes")
    eq(#said, 0, what .. ": messages")
end
local function rang(text, what)
    advance(20)
    eq(rings, 1, what .. ": rings")
    eq(flashes, 1, what .. ": flashes")
    eq(#said, 1, what .. ": messages")
    assert(said[1]:find(text, 1, true), what .. ": " .. said[1])
end

-- Runs ----------------------------------------------------------------------

newSession(true)
craft(5)
quiet("between crafts")
advance(2.4)
quiet("before the gap is over")
rang("5 x Bolt.", "batch finished")

newSession(true)
craft(4)
frame.fire("UI_ERROR_MESSAGE", 1, "Inventory is full.")
rang("4 x Bolt. The game said: Inventory is full.", "bags full")

newSession(true)
frame.fire("UI_ERROR_MESSAGE", 1, "Too far away.")
craft(4)
advance(3)
assert(not said[1]:find("Too far away", 1, true), "an old error is not repeated")

newSession(true)
craft(3)
advance(0.4)
start("Bolt", 1, true)
advance(1)
spell("FAILED", 1) -- pressing Create again
spell("FAILED", 9) -- pressing another spell
advance(4)
quiet("failed key presses during a craft")
finish(1)
rang("4 x Bolt.", "after failed key presses")

newSession(true)
craft(4)
for _ = 1, 4 do
    advance(1)
    spell("FAILED", 9)
end
eq(flashes, 1, "failed key presses afterwards do not delay the bell")

newSession(true)
craft(4)
advance(0.5)
start("Hearthstone", 9, false)
advance(3)
eq(flashes, 1, "casting something else does not hide the end of the run")

newSession(true)
craft(3)
advance(0.4)
start("Bolt", 1, true)
advance(1)
cast = nil
spell("INTERRUPTED", 1)
spell("STOP", 1)
rang("3 x Bolt.", "interrupted")

newSession(true)
craft(2)
start("Hearthstone", 9, false)
advance(10)
finish(9)
advance(20)
quiet("a short run, then a long spell")

newSession(true)
start("Hearthstone", 9, false)
advance(12)
finish(9)
advance(20)
quiet("a normal spell")

-- Hidden values -------------------------------------------------------------

newSession(true)
start(SECRET, SECRET, SECRET)
advance(12)
finish(SECRET)
advance(20)
quiet("everything hidden")

newSession(true)
start(SECRET, SECRET, true)
advance(12)
frame.fire("UI_ERROR_MESSAGE", 1, SECRET)
finish(SECRET)
rang("1 x craft.", "name, spell and error hidden")

-- Logout countdown ----------------------------------------------------------

newSession(true)
frame.fire("PLAYER_CAMPING")
quiet("logout while not crafting")
start("Bolt", 1, true)
frame.fire("PLAYER_CAMPING")
frame.fire("PLAYER_CAMPING")
rang("log you out", "logout mid-craft")

newSession(true)
craft(4)
advance(0.4)
start("Bolt", 1, true)
frame.fire("PLAYER_CAMPING")
advance(1)
cast = nil
spell("INTERRUPTED", 1)
spell("STOP", 1)
rang("log you out", "the end of a run after its logout warning")
craft(4)
advance(20)
eq(rings, 2, "the next run rings again")

noCamping = true
newSession(true)
craft(4)
rang("4 x Bolt.", "client without PLAYER_CAMPING")
noCamping = false

-- On, off and test ----------------------------------------------------------

newSession(false)
craft(5)
advance(20)
quiet("off by default")
F.set(bell, true)
eq(F.needsReload(bell), false, "on without a reload")
craft(4)
advance(1)
F.set(bell, false)
eq(F.needsReload(bell), false, "off without a reload")
advance(20)
quiet("turned off before the bell")

F.set(bell, true)
craft(4)
advance(3)
eq(rings, 1, "on again")

newSession(false)
SlashCmdList.ROSETTA("bell test")
rang("test", "sound test while off")

realPrint("craftbell tests passed")
