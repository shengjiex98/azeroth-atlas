local function addon(record)
    local ns = { record = record }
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
-- Exercise the actual paste, row click and button callbacks with lightweight widgets.
local buttons, rows, editor, window = {}, {}
local widget = {}
function widget:SetScript(name, fn) self.scripts[name] = fn end
function widget:SetText(value)
    self.text = value
    if self.kind == "Button" then buttons[value] = self.scripts end
end
function widget:GetText() return self.text end
function widget:GetName() return self.name end
function widget:Show() self.visible = true end
function widget:Hide() self.visible = false end
function widget:IsShown() return self.visible end
function widget:GetHeight() return 24 end
function widget:GetStringHeight() return 14 end
function widget:GetVerticalScrollRange() return 0 end
function widget:CreateFontString() return CreateFrame("FontString") end
local function noop() end
local methods = { __index = function(_, key) return widget[key] or noop end }
function CreateFrame(kind, name, parent, template)
    local w = setmetatable({ name = name, kind = kind, scripts = {} }, methods)
    if kind == "Button" and not template then rows[#rows + 1] = w end
    if kind == "EditBox" then editor = w end
    if name == "RosettaRouteFrame" then window = w end
    return w
end
RosettaDB, UISpecialFrames, SlashCmdList = {}, {}, {}
assert(loadfile("Interface/AddOns/Rosetta/Notes.lua"))("Rosetta", ns)
ns.routeCommand("clear")
ns.routeCommand("")
assert(window:IsShown())
editor:SetText("RSR1 Test\n- | First\n- | Second")
buttons.Load.OnClick()
buttons.Next.OnClick()
assert(record.route.current == 2 and record.route.skipped[1])
rows[1].scripts.OnClick()
assert(record.route.current == 1 and not record.route.skipped[1])
buttons.New.OnClick()
assert(editor:GetText() == "")
editor:SetText("oops")
buttons.Load.OnClick()
assert(record.route.title == "Test")
editor:SetText("RSR1 Replacement\n- || Third")
buttons.Load.OnClick()
assert(record.route.title == "Replacement")
buttons.Clear.OnClick()
assert(not record.route)
ns.routeCommand("")
assert(not window:IsShown())
print = output
print("route tests passed")
