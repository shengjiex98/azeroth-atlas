local function addon(record)
    local ns = { record = record, addCommand = function() end }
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
-- Exercise the actual paste, row click and button callbacks with lightweight widgets.
local buttons, rows, editor, window = {}, {}
local grip, title, list, box, ctrl, legacy
local wheelCount, layouts = 0, 0
function IsControlKeyDown() return ctrl end
local widget = {}
function widget:GetScript(name) return self.scripts[name] end
function widget:HookScript(name, fn)
    local original = self:GetScript(name)
    self:SetScript(name, function(...)
        if original then original(...) end
        fn(...)
    end)
end
function widget:SetSize(w, h)
    self.width, self.height = w, h
    if self.scripts.OnSizeChanged then self.scripts.OnSizeChanged(self, w, h) end
end
function widget:SetWidth(w)
    self.width = w
    if self == editor then layouts = layouts + 1 end
end
function widget:GetWidth() return self.width end
function widget:SetResizeBounds(a, b, c, d)
    if legacy then error("unsupported") end
    self.bounds = { a, b, c, d }
end
function widget:SetMinResize(w, h) self.bounds = { w, h } end
function widget:SetMaxResize(w, h) self.bounds[3], self.bounds[4] = w, h end
function widget:SetMovable(value) self.movable = value end
function widget:SetResizable(value) self.resizable = value end
function widget:RegisterForDrag(mouse) self.drag = mouse or false end
function widget:StartSizing(edge) self.sizing = edge end
function widget:StopMovingOrSizing() self.sizing = false end
function widget:GetCenter() return 100, 100 end
function widget:SetBackdropColor(_, _, _, alpha) self.background = alpha end
function widget:SetAlpha(alpha) self.alpha = alpha end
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
function widget:SetHeight(value) self.height = value end
function widget:GetHeight() return self.height end
function widget:GetStringHeight() return 14 end
function widget:GetVerticalScrollRange() return 100 end
function widget:SetVerticalScroll(value) self.scroll = value end
function widget:CreateFontString()
    local font = CreateFrame("FontString")
    if self == window then title = font end
    return font
end
local function noop() end
local methods = { __index = function(_, key) return widget[key] or noop end }
function CreateFrame(kind, name, parent, template)
    local w = setmetatable({ name = name, kind = kind, scripts = {}, alpha = 1 }, methods)
    if kind == "ScrollFrame" then
        if name == "RosettaRouteListScrollFrame" then list = w else box = w end
        w:SetScript("OnMouseWheel", function(self, delta)
            assert(self == w)
            wheelCount = wheelCount + delta
        end)
    end
    if kind == "Button" and parent == window and not template then grip = w return w end
    if kind == "Button" and not template then rows[#rows + 1] = w end
    if kind == "EditBox" then editor = w end
    if name == "RosettaRouteFrame" then window = w end
    return w
end
RosettaDB, UISpecialFrames, SlashCmdList = {}, {}, {}
UIParent = CreateFrame("Frame")
local function loadWindow(namespace)
    namespace.collectors = {}
    for _, file in ipairs({ "Commands", "Core", "Notes" }) do
        assert(loadfile("Interface/AddOns/Rosetta/" .. file .. ".lua"))("Rosetta", namespace)
    end
    namespace.addCommand("route", "", "", namespace.routeCommand)
    return function(args) SlashCmdList.ROSETTA("route " .. args) end
end
local rr = loadWindow(ns)
rr("clear")
rr("")
assert(window.background == 0.95 and window.alpha == 1)
assert(table.concat(window.bounds, ",") == "260,160,1000,900")
assert(window.movable and window.resizable and grip.visible)
assert(window:IsShown())
local guide = "RSR1 Test\n- | First\n> First hint\n- | Second\n> Second hint"
editor:SetText(guide)
buttons.Load.OnClick()
assert(buttons["Details: current"] and rows[1].description.visible and not rows[2].description.visible)
assert(rows[1].description.text == "First hint" and rows[1].label.text == "1. First")
assert(rows[1].height > rows[2].height and chat[#chat] == "Rosetta route 1/2: First")
grip.scripts.OnMouseDown(grip, "LeftButton")
assert(window.sizing == "BOTTOMRIGHT")
local before = layouts
window:SetSize(1000, 900)
window:SetSize(260, 160)
assert(before == layouts)
window.scripts.OnUpdate(window)
assert(not window.scripts.OnUpdate and layouts == before + 1)
assert(editor.width == 216 and title.width == 60 and rows[1].description.width == 206)
assert(rows[1].width == 216 and rows[1].label.width == 206)
assert(RosettaDB.routeSize.w == 260 and RosettaDB.routeSize.h == 160)
grip.scripts.OnMouseUp(grip)
assert(not window.sizing and RosettaDB.routePosition.x == 0)
rr("lock")
assert(RosettaDB.routeLocked and not window.movable and not window.resizable)
assert(not window.drag and not grip.visible)
grip.scripts.OnMouseDown(grip, "LeftButton")
assert(not window.sizing)
list.scripts.OnMouseWheel(list, 1)
assert(wheelCount == 1 and window.background == 0.95)
ctrl = true
list.scripts.OnMouseWheel(list, 1)
assert(wheelCount == 1 and window.background == 1)
window.scripts.OnMouseWheel(window, -1)
assert(RosettaDB.routeOpacity == 90 and window.background == 0.9)
rr("opacity -5")
assert(window.background == 0 and window.alpha == 1 and rows[1].alpha == 1)
SlashCmdList.ROSETTA("route opacity 110")
assert(window.background == 1)
rr("next")
assert(record.route.current == 2)
assert(not rows[1].description.visible and rows[2].description.visible)
assert(rows[2].description.text == "Second hint" and list.scroll == 24)
rr("details")
assert(RosettaDB.routeDetails == "all" and rows[1].description.visible and rows[2].description.visible)
assert(list.scroll == rows[1].height and list.scroll > 24)
buttons["Details: all"].OnClick()
assert(RosettaDB.routeDetails == "current" and not rows[1].description.visible and list.scroll == 24)
buttons["Details: 1"].OnClick()
assert(RosettaDB.routeDetails == "all")
rr("prev")
assert(record.route.current == 1)
buttons.Next.OnClick()
assert(record.route.current == 2 and record.route.skipped[1])
rows[1].scripts.OnClick()
assert(record.route.current == 1 and not record.route.skipped[1])
buttons.Unlock.OnClick()
assert(not RosettaDB.routeLocked and grip.visible and window.drag == "LeftButton")
buttons.Lock.OnClick()
buttons.New.OnClick()
box.scripts.OnMouseWheel(box, -1)
assert(wheelCount == 1 and window.background == 0.9)
editor.scripts.OnMouseWheel(editor, -1)
assert(wheelCount == 1 and window.background == 0.8)
ctrl = false
editor.scripts.OnMouseWheel(editor, -1)
assert(wheelCount == 0 and window.background == 0.8)
assert(editor:GetText() == "")
editor:SetText("oops")
buttons.Load.OnClick()
assert(record.route.title == "Test")
editor:SetText("RSR1 Replacement\n- || Third")
buttons.Load.OnClick()
assert(record.route.title == "Replacement")
assert(not rows[1].description.visible)
buttons.Clear.OnClick()
assert(not record.route)
ns.routeCommand("")
assert(not window:IsShown())
-- Simulate a fresh session with the same account settings.
legacy = true
local restored = addon({})
rr = loadWindow(restored)
rows = {}
assert(restored.route.load(guide))
rr("")
assert(rows[1].description.visible and rows[2].description.visible)
RosettaDB.routeDetails = "invalid"
rr("next")
assert(not rows[1].description.visible and rows[2].description.visible)
assert(window.width == 260 and window.height == 160 and editor.width == 216)
assert(table.concat(window.bounds, ",") == "260,160,1000,900")
assert(not window.movable and not grip.visible and window.background == 0.8)
for _, size in ipairs({ {259, 160}, {260, 159}, {1001, 900}, {1000, 901},
    {0/0, 200}, {300, math.huge}, {"300", 200} }) do
    RosettaDB.routeSize = { w = size[1], h = size[2] }
    rr = loadWindow(addon({}))
    rr("")
    assert(window.width == 560 and window.height == 380)
end
print = output
print("route tests passed")
