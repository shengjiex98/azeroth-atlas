local function addon(record)
    local ns = { record = record, addCommand = function() end, Window = dofile("tests/rosetta/window_stub.lua") }
    for _, file in ipairs({ "Util", "Route" }) do
        assert(loadfile("Interface/AddOns/Rosetta/" .. file .. ".lua"))("Rosetta", ns)
    end
    return ns
end

local hidden = {}
function issecretvalue(value) return value == hidden end
local record = {}
local ns = addon(record)
local route = ns.route
local raw = [[
 # comment

 RSR1   Test route
 2548 60.7 81.5 | Fly
 - | Accept and finish | accept 1 | done 2 | turnin 3
 10 0 100 | Collect | optional | item 4 | item 5 2
 - | Wait
]]
local parsed = assert(route.parse(raw))
local steps = parsed.steps
assert(parsed.title == "Test route" and #steps == 4)
for _, step in ipairs(steps) do assert(step.description == nil) end
assert(steps[1].map == 2548 and steps[1].x == 60.7 and steps[1].y == 81.5)
assert(steps[1].travel and steps[1].text == "Fly")
assert(not steps[2].map and #steps[2].conditions == 3)
assert(steps[3].optional and not steps[3].travel)
assert(steps[3].conditions[1].count == 1 and steps[3].conditions[2].count == 2)
assert(route.parse("RSR1\r\n- | Test").title == "")
local function invalid(text, line, reason)
    local result, err = route.parse(text)
    assert(not result and err:find("Line " .. line .. ":", 1, true), err)
    if reason then assert(err:find(reason, 1, true)) end
end
invalid("# comment\n\nRSR12", 3, "Not a Rosetta route")
for _, bad in ipairs({ "1 101 0 | A", "1 0 -1 | A", "0 1 2 | A", "1 2 | A", "1 . 2 | A",
    "1 2 3.4.5 | A", "- |", "- | A | unknown 2", "- | A | accept", "- | A | turnin 0",
    "- | A | done 1 2", "- | A | item 1 0", "- | A | optional 1", "- | A |" }) do
    invalid("RSR1\r\n\r\n# note\r\n" .. bad, 4)
end
local full = "RSR1" .. ("\n- | Test"):rep(300)
assert(#route.parse(full).steps == 300)
invalid(full .. "\n- | Too many", 302)
local described = assert(route.parse([[RSR1
- | First | accept 1
>   Look here
# comment

>and there
>
> Next paragraph.
- | Second
> Separate description
]]))
assert(#described.steps == 2 and described.steps[1].text == "First")
assert(described.steps[1].description == "Look here and there\nNext paragraph.")
assert(described.steps[2].description == "Separate description")
invalid("> Orphan\nRSR1\n- | First", 1, "Description")
invalid("RSR1\n# comment\n\n>", 4, "Description")
local limit = "RSR1\n- | First\n> " .. ("é"):rep(2000)
assert(route.parse(limit .. "\n- | Second\n> More"))
invalid(limit .. "x", 3, "2000")
invalid(limit .. "\n> More", 4, "2000")
assert(#route.parse(full .. "\n> Details").steps == 300)

local log, complete, turned, items = {}, {}, {}, {}
local yards
local game = {
    accept = function(id) return log[id] end,
    done = function(id) return complete[id] end,
    turnin = function(id) return turned[id] end,
    item = function(id) return items[id] end,
    distance = function() return yards end,
}
local saved = { current = 1, skipped = {} }
local function current() return route.current(steps, saved, game) end
assert(current() == 1)
yards = 25.01
assert(current() == 1)
yards = 25
assert(current() == 2)
log[1], complete[2] = true, true
assert(current() == 2)
turned[3] = true
assert(current() == 3)
log[1], complete[2] = nil, nil
turned[1], turned[2] = true, true
assert(current() == 3)
items[4], items[5] = 1, 1
assert(current() == 3)
items[5] = 2
assert(current() == 4)
local optional = route.parse("RSR1\n- | A | optional\n- | B | optional\n- | C\n- | D | done 2").steps
assert(route.current(optional, saved, game) == 3)
turned[2] = nil
assert(route.current(optional, saved, game) == 1)
yards = 100
local travel = route.parse("RSR1\n1 10 10 | Go\n- | A | done 2\n1 20 20 | Last").steps
assert(route.current(travel, saved, game) == 1)
turned[2] = true
assert(route.current(travel, saved, game) == 3)
turned[2] = nil

-- Simulate the client, including separate event and travel timer callbacks.
local chat, events, tick, queued = {}, {}
local output = print
print = function(line) chat[#chat + 1] = line end
function CreateFrame()
    return {
        SetScript = function(self, _, fn) self.fire = fn end,
        RegisterEvent = function(self, event) events[event] = self.fire end,
    }
end
C_Timer = {
    NewTicker = function(seconds, fn)
        assert(seconds == 1 and not tick)
        tick = fn
        return { Cancel = function() tick = nil end }
    end,
    After = function(seconds, fn)
        assert(seconds == 0.25 and not queued)
        queued = fn
    end,
}
local function flush()
    local fn = queued
    queued = nil
    fn()
end
local function vector(x, y)
    return { GetXY = function() return x, y end }
end
CreateVector2D = vector
UiMapPoint = { CreateFromCoordinates = function(map, x, y)
    return { uiMapID = map, position = vector(x, y) }
end }
local pin, tracked, continent, playerX = nil, false, 2, 0
C_SuperTrack = { SetSuperTrackedUserWaypoint = function(value) tracked = value end }
C_Map = {
    CanSetUserWaypointOnMap = function(map) return map ~= 9 end,
    SetUserWaypoint = function(point) pin = point end,
    GetUserWaypoint = function() return pin end,
    ClearUserWaypoint = function() pin = nil end,
    GetBestMapForUnit = function(unit) return unit == "player" and 2 end,
    GetPlayerMapPosition = function(map, unit)
        if map == 2 and unit == "player" then return vector(playerX, 0.2) end
    end,
    GetWorldPosFromMapPos = function(map, pos)
        local x, y = pos:GetXY()
        return map == 2 and continent or 1, vector(x * 1000, y * 1000)
    end,
}
C_QuestLog = { IsOnQuest = game.accept, IsComplete = game.done, IsQuestFlaggedCompleted = game.turnin }
C_Item = { GetItemCount = function(id, bank) if bank == false then return items[id] end end }
ns.initRoute()
local text = [[RSR1 Guide
- | Already done | accept 1
1 50 20 | Travel
1 10 30 | Quest | accept 6
- | Instructions
9 20 30 | Supplies | item 7
]]
assert(route.load(text))
assert(record.route.current == 2 and tick and tracked and pin.uiMapID == 1)
local x, y = pin.position:GetXY()
assert(x == 0.5 and y == 0.2 and chat[1] == "Rosetta route 2/5: Travel")
playerX = 0.5
tick()
events.QUEST_LOG_UPDATE()
events.ZONE_CHANGED_NEW_AREA()
flush()
assert(#chat == 1 and tick)
continent, hidden = 1, 500
tick()
flush()
assert(record.route.current == 2)
hidden, playerX = {}, 0.474
tick()
flush()
assert(record.route.current == 2)
playerX = 0.475
tick()
flush()
assert(record.route.current == 3 and not tick and pin and #chat == 2)
local manual = UiMapPoint.CreateFromCoordinates(1, 0.1, 0.4)
pin = manual
log[6] = true
events.QUEST_ACCEPTED()
flush()
assert(record.route.current == 4 and pin == manual)
log[6] = false
events.QUEST_REMOVED()
flush()
assert(record.route.current == 4)
ns.routeCommand("prev")
assert(record.route.current == 3 and pin ~= manual)
ns.routeCommand("next")
assert(record.route.skipped[3] and record.route.current == 4 and not pin)
route.select(3) -- row click
assert(record.route.current == 3 and not record.route.skipped[3])
ns.routeCommand("next")
assert(not route.load("bad") and record.route.text == text)
assert(record.route.title == "Guide" and not record.route.steps)
ns = addon(record)
ns.initRoute()
assert(record.route.current == 4 and record.route.skipped[3])
ns.routeCommand("next")
assert(record.route.current == 5 and not pin and chat[#chat]:find("9 20 30"))
items[7] = hidden
events.BAG_UPDATE_DELAYED()
flush()
assert(record.route.current == 5)
items[7] = 1
events.BAG_UPDATE_DELAYED()
flush()
assert(record.route.current == 6 and chat[#chat] == "Route finished")
local lines = #chat
ns = addon(record)
ns.initRoute()
assert(#chat == lines and record.route.current == 6)
ns.routeCommand("clear")
assert(not record.route)
ns.route.load("RSR1\n1 1 1 | Quest | turnin 8")
assert(pin)
turned[8] = true
events.QUEST_TURNED_IN()
flush()
assert(not pin and record.route.current == 2)
C_Map.SetUserWaypoint = function() error("unavailable") end
pin = manual
ns.route.load("RSR1\n1 1 1 | Go")
assert(chat[#chat]:find("1 1 1") and tick)
ns.routeCommand("clear")
assert(pin == manual and not tick)
C_Map, C_QuestLog, C_Item = nil, nil, nil
ns.route.load("RSR1\n1 1 1 | Go\n- | Quest | accept 10\n- | Item | item 10")
ns.routeCommand("next")
assert(record.route.current == 2)
ns.routeCommand("next")
assert(record.route.current == 3)
-- The tracker and the Route tab.
local ui = dofile("tests/rosetta/wow_ui.lua")
local createFrame, legacy = CreateFrame, false
function CreateFrame(...)
    local frame = createFrame(...)
    if legacy then
        frame.SetResizeBounds = function() error("unsupported") end
        frame.SetMinResize = function(self, w, h) self.bounds = { w, h } end
        frame.SetMaxResize = function(self, w, h) self.bounds[3], self.bounds[4] = w, h end
    end
    return frame
end
local ctrl = false
function IsControlKeyDown() return ctrl end
local area
local function session(route)
    if RosettaRouteFrame then RosettaRouteFrame:Hide() end
    RosettaRouteFrame = nil
    ns = { record = route or {}, addCommand = function() end, Window = dofile("tests/rosetta/window_stub.lua") }
    for _, file in ipairs({ "Util", "UI", "Route" }) do
        assert(loadfile("Interface/AddOns/Rosetta/" .. file .. ".lua"))("Rosetta", ns)
    end
    local page, tab = CreateFrame("Frame", nil, UIParent), ns.Window.tabs.route
    page:SetSize(690, 480)
    page:SetPoint("TOPLEFT")
    tab.build(page)
    tab.refresh(page)
    ns.Window.refresh = function() tab.refresh(page) end
    area = page.area.edit
    return page
end
local function track() ns.routeCommand("track") ui.settle() end
local function rowsOf()
    local rows = {}
    ui.each(RosettaRouteFrame, function(r) if r.description then rows[#rows + 1] = r end end)
    return rows
end
local function command(text) ns.routeCommand(text) ui.settle() end

RosettaDB = {}
local page = session()
track()
assert(ns.Window.last() == "open route", "no route yet: opens the tab")
assert(not page.track.enabled and not page.next.enabled and page.status.text == "No route loaded")
area:SetText("oops")
ui.button("Load", page):Click()
assert(page.message.text:find("Not a Rosetta route", 1, true) and area.text == "oops")
local guide = "RSR1 Test\n- | First\n> First hint\n- | Second\n> Second hint"
area:SetText(guide)
ui.button("Load", page):Click()
ui.settle()
local window = RosettaRouteFrame
assert(window.shown and area.text == "" and page.message.text == "")
assert(window.movable and window.resizable and window.grip.shown)
assert(table.concat(window.bounds, ",") == "260,160,1000,900")
local rows = rowsOf()
assert(rows[1].description.shown and not rows[2].description.shown)
assert(rows[1].description.text == "First hint" and rows[1].label.text == "1. First")
assert(rows[1].h > rows[2].h and chat[#chat] == "Rosetta route 1/2: First")

window.grip.scripts.OnMouseDown(window.grip, "LeftButton")
assert(window.sizing == "BOTTOMRIGHT")
window:SetSize(260, 160)
ui.settle()
assert(math.abs(rows[1].w - (260 - 20 - ns.UI.BAR)) < 0.01, "rows follow the width")
window.grip.scripts.OnMouseUp(window.grip)
assert(not window.sizing and type(RosettaDB.routePosition.x) == "number")
assert(math.abs(RosettaDB.routeSize.w - 260) < 0.01 and math.abs(RosettaDB.routeSize.h - 160) < 0.01)
command("lock")
assert(RosettaDB.routeLocked and not window.movable and not window.resizable and not window.drag and not window.grip.shown)

local list = rows[1].parent.parent
list.scripts.OnMouseWheel(list, 1)
assert(RosettaDB.routeOpacity == 95, "the wheel alone scrolls")
ctrl = true
list.scripts.OnMouseWheel(list, 1)
assert(RosettaDB.routeOpacity == 100)
window.scripts.OnMouseWheel(window, -1)
assert(RosettaDB.routeOpacity == 90 and page.opacity.text == "Tracker background 90%")
ctrl = false
command("opacity -5")
assert(RosettaDB.routeOpacity == 0)
command("opacity 110")
assert(RosettaDB.routeOpacity == 100)
command("opacity x")
assert(chat[#chat]:find("Usage", 1, true) and RosettaDB.routeOpacity == 100)

command("next")
assert(ns.record.route.current == 2 and page.status.text:find("step 2/2", 1, true))
assert(not rows[1].description.shown and rows[2].description.shown and rows[2].chosen.shown)
command("details")
assert(RosettaDB.routeDetails == "all" and rows[1].description.shown and rows[2].description.shown)
ui.button("All details", window):Click()
assert(RosettaDB.routeDetails == "current" and not rows[1].description.shown)
command("prev")
assert(ns.record.route.current == 1)
ui.button("Next", window):Click()
assert(ns.record.route.current == 2 and ns.record.route.skipped[1])
rows[1]:Click()
assert(ns.record.route.current == 1 and not ns.record.route.skipped[1])
ui.button("Unlock", window):Click()
assert(not RosettaDB.routeLocked and window.grip.shown and window.drag == "LeftButton")
track()
assert(not window.shown)
track()
assert(window.shown)
area:SetText("RSR1 Replacement\n- || Third")
ui.button("Load", page):Click()
assert(ns.record.route.title == "Replacement")
ui.button("Clear", page):Click()
assert(not ns.record.route and not window.shown)
command("")
assert(ns.Window.last() == "toggle route")

-- A fresh session with the same account settings, on a client without SetResizeBounds.
legacy, RosettaDB.routeLocked, RosettaDB.routeDetails = true, true, "invalid"
page = session()
area:SetText(guide)
ui.button("Load", page):Click()
ui.settle()
window, rows = RosettaRouteFrame, rowsOf()
assert(rows[1].description.shown and not rows[2].description.shown, "bad saved value means current")
assert(window.w == 260 and window.h == 160 and not window.movable and not window.grip.shown)
assert(table.concat(window.bounds, ",") == "260,160,1000,900")
for _, size in ipairs({ {259, 160}, {260, 159}, {1001, 900}, {1000, 901},
    {0/0, 200}, {300, math.huge}, {"300", 200} }) do
    RosettaDB.routeSize = { w = size[1], h = size[2] }
    page = session()
    area:SetText(guide)
    ui.button("Load", page):Click()
    assert(RosettaRouteFrame.w == 360 and RosettaRouteFrame.h == 300)
end
print = output
print("route tests passed")
