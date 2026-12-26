local _, ns = ...
local route = {}
ns.route = route

local function trim(s)
    return s:match("^%s*(.-)%s*$")
end

local function positive(s)
    local n = s and s:match("^%d+$") and tonumber(s)
    if n and n > 0 and n < 2^53 then return n end
end

local function percent(s)
    local n = s and (s:match("^%d+$") or s:match("^%d*%.%d+$")) and tonumber(s)
    if n and n <= 100 then return n end
end

local function parseStep(line)
    local fields = {}
    for field in (line .. "|"):gmatch("([^|]*)|") do
        fields[#fields + 1] = trim(field)
    end
    local step = { text = fields[2], conditions = {} }
    if not step.text or step.text == "" then return nil, "Missing step text" end
    if fields[1] ~= "-" then
        local map, x, y = fields[1]:match("^(%S+)%s+(%S+)%s+(%S+)$")
        step.map, step.x, step.y = positive(map), percent(x), percent(y)
        if not (step.map and step.x and step.y) then return nil, "Invalid location" end
    end
    for i = 3, #fields do
        if fields[i] == "optional" then
            step.optional = true
        else
            local kind, id, count = fields[i]:match("^(%S+)%s+(%d+)%s*(.*)$")
            local quest = kind == "accept" or kind == "done" or kind == "turnin"
            id = positive(id)
            if kind == "item" then
                count = count == "" and 1 or positive(count)
                if not count then return nil, "Invalid item count" end
            elseif not quest or count ~= "" then
                return nil, "Invalid condition: " .. fields[i]
            else
                count = nil
            end
            if not id then return nil, "Invalid ID" end
            table.insert(step.conditions, { kind = kind, id = id, count = count })
        end
    end
    step.travel = step.map ~= nil and #step.conditions == 0
    return step
end

function route.parse(text)
    local title, steps, number = nil, {}, 0
    local descriptionLength = 0
    for raw in (text:gsub("\r\n", "\n"):gsub("\r", "\n") .. "\n"):gmatch("([^\n]*)\n") do
        number = number + 1
        local line = trim(raw)
        if line ~= "" and line:sub(1, 1) ~= "#" then
            local prefix = "Line " .. number .. ": "
            if line:sub(1, 1) == ">" then
                local step = steps[#steps]
                if not step then return nil, prefix .. "Description without a step" end
                local part = trim(line:sub(2))
                local previous = step.description or ""
                if part == "" then
                    part = "\n"
                elseif previous ~= "" and previous:sub(-1) ~= "\n" then
                    part = " " .. part
                end
                -- Count UTF-8 characters, including the space or paragraph break.
                local _, continuationBytes = part:gsub("[\128-\191]", "")
                descriptionLength = descriptionLength + #part - continuationBytes
                if descriptionLength > 2000 then
                    return nil, prefix .. "Description exceeds 2000 characters"
                end
                step.description = previous .. part
            elseif not title then
                title = line == "RSR1" and "" or line:match("^RSR1%s+(.+)$")
                if not title then return nil, prefix .. "Not a Rosetta route" end
            else
                if #steps >= 300 then return nil, prefix .. "Maximum 300 steps" end
                local step, err = parseStep(line)
                if not step then return nil, prefix .. err end
                steps[#steps + 1] = step
                descriptionLength = 0
            end
        end
    end
    if not title then return nil, "Line 1: Not a Rosetta route" end
    if #steps == 0 then return nil, "Line " .. number .. ": No steps" end
    return { title = title, steps = steps }
end

function route.done(step, game)
    if step.travel then
        local distance = game.distance(step)
        return distance ~= nil and distance <= 25
    end
    for _, c in ipairs(step.conditions) do
        if c.kind == "item" then
            if (game.item(c.id) or 0) < c.count then return false end
        elseif not game.turnin(c.id) then
            if c.kind == "turnin" or not game[c.kind](c.id) then return false end
        end
    end
    return #step.conditions > 0
end

function route.current(steps, saved, game)
    local lastDone = 0
    for i = saved.current, #steps do
        if not saved.skipped[i] and not route.done(steps[i], game) then
            -- A later done step means the player moved past this one by another way.
            if not (steps[i].optional or steps[i].travel) then return i end
            if lastDone == 0 then
                for j = #steps, i + 1, -1 do
                    if route.done(steps[j], game) then
                        lastDone = j
                        break
                    end
                end
            end
            if lastDone <= i then return i end
        end
    end
    return #steps + 1
end

local get = ns.U.get
local function secret(value)
    return issecretvalue and issecretvalue(value)
end

-- Called through U.get so vector construction, map lookups and arithmetic
-- are protected together even when a client lacks part of the map API.
local function distance(step)
    local map = C_Map.GetBestMapForUnit("player")
    if secret(map) or not map then return end
    local player = C_Map.GetPlayerMapPosition(map, "player")
    if secret(player) or not player then return end
    local point = CreateVector2D(step.x / 100, step.y / 100)
    local a, from = C_Map.GetWorldPosFromMapPos(map, player)
    local b, to = C_Map.GetWorldPosFromMapPos(step.map, point)
    if secret(a) or secret(b) or secret(from) or secret(to) or not a or a ~= b then return end
    local x, y = from:GetXY()
    local u, v = to:GetXY()
    if secret(x) or secret(y) or secret(u) or secret(v) then return end
    return math.sqrt((x - u)^2 + (y - v)^2)
end

local game = {
    distance = function(step) return get(distance, step) end,
    item = function(id) return get(C_Item and C_Item.GetItemCount, id, false) end,
    turnin = function(id) return get(C_QuestLog and C_QuestLog.IsQuestFlaggedCompleted, id) end,
    done = function(id) return get(C_QuestLog and C_QuestLog.IsComplete, id) end,
    accept = function(id)
        return get(C_QuestLog and C_QuestLog.IsOnQuest, id)
            or (get(C_QuestLog and C_QuestLog.GetLogIndexForQuestID, id) or 0) > 0
    end,
}

local owned
local function clearWaypoint()
    local step = owned
    owned = nil
    if not step then return end
    pcall(function()
        local pin = C_Map.GetUserWaypoint()
        if secret(pin) or not pin or secret(pin.uiMapID) or pin.uiMapID ~= step.map then return end
        local x, y = pin.position:GetXY()
        if secret(x) or secret(y) then return end
        -- Allow for the client's float round trip.
        if math.abs(x - step.x / 100) < 1e-6 and math.abs(y - step.y / 100) < 1e-6 then
            C_Map.ClearUserWaypoint()
        end
    end)
end

local function setWaypoint(step)
    if not get(C_Map.CanSetUserWaypointOnMap, step.map)
        or not C_SuperTrack or not C_SuperTrack.SetSuperTrackedUserWaypoint then return false end
    local pin = UiMapPoint.CreateFromCoordinates(step.map, step.x / 100, step.y / 100)
    if not pin or C_Map.SetUserWaypoint(pin) == false then return false end
    owned = step
    return C_SuperTrack.SetSuperTrackedUserWaypoint(true) ~= false
end

local saved, steps, ticker, pending
local refresh
local function evaluate()
    if not saved then return end
    local index = route.current(steps, saved, game)
    if index ~= saved.current then route.select(index) end
end

local function schedule()
    if pending or not saved or not steps[saved.current] then return end
    local active = saved
    pending = true
    if not pcall(C_Timer and C_Timer.After, 0.25, function()
        if saved ~= active then return end
        pending = false
        evaluate()
    end) then
        pending = false
        evaluate()
    end
end

local function stopTicker()
    if ticker then pcall(ticker.Cancel, ticker) end
    ticker = nil
end

-- Explicit navigation can revisit a completed step until the next evaluation.
function route.select(index)
    if not saved or index < 1 or index > #steps + 1 then return end
    saved.current, saved.skipped[index] = index, nil
    stopTicker()
    clearWaypoint()
    local step = steps[index]
    if step then
        local message = ("Rosetta route %d/%d: %s"):format(index, #steps, step.text)
        if step.map then
            local ok, placed = pcall(setWaypoint, step)
            if not ok or not placed then
                message = message .. (" (%d %s %s)"):format(step.map, step.x, step.y)
            end
        end
        print(message)
        if step.travel then
            local ok, timer = pcall(C_Timer and C_Timer.NewTicker, 1, schedule)
            if ok then ticker = timer end
        end
    else
        print("Route finished")
    end
    refresh()
end

function route.load(text, previous)
    local parsed, err = route.parse(text)
    if not parsed then return nil, err end
    steps = parsed.steps
    local index = previous and previous.current
    if type(index) ~= "number" or index % 1 ~= 0 or index < 1 or index > #steps + 1 then index = 1 end
    local skipped = previous and previous.skipped
    saved = { text = text, title = parsed.title, current = index,
        skipped = type(skipped) == "table" and skipped or {} }
    ns.record.route, pending = saved, false
    if saved.current <= #steps then route.select(route.current(steps, saved, game)) end
    return true
end

function ns.initRoute()
    local events = CreateFrame("Frame")
    events:SetScript("OnEvent", schedule)
    for _, event in ipairs({ "QUEST_ACCEPTED", "QUEST_TURNED_IN", "QUEST_REMOVED",
        "QUEST_LOG_UPDATE", "BAG_UPDATE_DELAYED", "ZONE_CHANGED_NEW_AREA" }) do
        pcall(events.RegisterEvent, events, event)
    end
    local previous = ns.record.route
    if type(previous) == "table" and type(previous.text) == "string" then
        local ok, err = route.load(previous.text, previous)
        if not ok then print("Rosetta route: " .. err) end
    end
end

local function nextStep()
    if not saved or not steps[saved.current] then return end
    saved.skipped[saved.current] = true
    evaluate()
end

local function prevStep()
    if saved then route.select(saved.current - 1) end
end

local function clear()
    stopTicker()
    clearWaypoint()
    saved, steps, ns.record.route, pending = nil, nil, nil, false
    refresh()
end

-- The tracker stays on the screen while playing; the Route tab of the Rosetta window loads and controls it.
local UI = ns.UI
local tracker, scroll, prev, nextButton, lockButton, detailsButton
local rows = {}

local function opacity()
    local value = RosettaDB.routeOpacity
    if type(value) == "number" and value >= 0 and value <= 100 then return value end
    return 95
end

local function setOpacity(value)
    value = math.max(0, math.min(100, value))
    local changed = value ~= opacity()
    RosettaDB.routeOpacity = value
    if tracker then tracker.setBackground(value / 100) end
    if changed then print("Rosetta route opacity: " .. value .. "%") end
    ns.Window.refresh("route")
end

local function enableWheel(area)
    local scrollWheel = area:GetScript("OnMouseWheel")
    area:EnableMouseWheel(true)
    area:SetScript("OnMouseWheel", function(self, delta)
        if IsControlKeyDown() then
            setOpacity(opacity() + delta * 10)
        elseif scrollWheel then
            scrollWheel(self, delta)
        end
    end)
end

local function applyLock()
    local locked = RosettaDB.routeLocked == true
    tracker.lock(locked)
    lockButton.setLabel(locked and "Unlock" or "Lock")
end

local function toggleLock()
    RosettaDB.routeLocked = RosettaDB.routeLocked ~= true
    if tracker then applyLock() end
    ns.Window.refresh("route")
end

local function detailsMode()
    return RosettaDB.routeDetails == "all" and "all" or "current"
end

local function toggleDetails()
    RosettaDB.routeDetails = detailsMode() == "all" and "current" or "all"
    refresh()
end

local function makeRow(index)
    local row = CreateFrame("Button", nil, scroll.child)
    UI.fill(row, "hover", "HIGHLIGHT")
    row.chosen = UI.fill(row, "chosen")
    row.label = UI.text(row, "normal")
    row.label:SetPoint("TOPLEFT", 6, -4)
    row.description = UI.text(row, "small")
    row.description:SetPoint("TOPLEFT", row.label, "BOTTOMLEFT", 0, -3)
    row:SetScript("OnClick", function() route.select(index) end)
    rows[index] = row
    return row
end

local function title()
    return saved.title ~= "" and saved.title:gsub("|", "||") or "Route"
end

local function drawTracker()
    if not tracker or not tracker:IsShown() then return end
    if not saved then return tracker:Hide() end
    if scroll:GetWidth() <= 0 then return end
    local current = saved.current
    tracker.title:SetText(("%s   %d/%d"):format(title(), math.min(current, #steps), #steps))
    prev:SetEnabled(current > 1)
    nextButton:SetEnabled(current <= #steps)
    local width = scroll:GetWidth()
    local showAll = detailsMode() == "all"
    detailsButton.setLabel(showAll and "All details" or "Details")
    detailsButton.choose(showAll)
    local offset, target = 0, 0
    for i, step in ipairs(steps) do
        local row = rows[i] or makeRow(i)
        row:SetWidth(width)
        row.label:SetWidth(width - 10)
        local prefix = saved.skipped[i] and "[–] " or i < current and "[x] " or ""
        row.label:SetText(prefix .. i .. ". " .. step.text)
        row:SetPoint("TOPLEFT", 0, -offset)
        local height = row.label:GetStringHeight() + 8
        if step.description and (showAll or i == current) then
            row.description:SetWidth(width - 10)
            row.description:SetText(step.description)
            row.description:Show()
            height = height + 3 + row.description:GetStringHeight()
        else
            row.description:Hide()
        end
        row:SetHeight(math.max(24, height))
        if i == current then
            target = offset
            row.label:SetTextColor(1, 1, 1)
        else
            local shade = i < current and 0.55 or 1
            row.label:SetTextColor(shade, shade, shade)
        end
        row.chosen:SetShown(i == current)
        row:SetAlpha(step.optional and 0.65 or 1)
        row:Show()
        offset = offset + row:GetHeight()
    end
    for i = #steps + 1, #rows do rows[i]:Hide() end
    scroll.child:SetHeight(math.max(1, offset))
    pcall(scroll.UpdateScrollChildRect, scroll)
    scroll:SetVerticalScroll(math.min(current > #steps and offset or target, scroll:GetVerticalScrollRange()))
end

refresh = function()
    drawTracker()
    ns.Window.refresh("route")
end

local function createTracker()
    tracker = UI.window({
        name = "RosettaRouteFrame", title = "Route", width = 360, height = 300, bounds = { 260, 160, 1000, 900 },
        x = 480, position = "routePosition", size = "routeSize",
    })
    scroll = UI.scroll(tracker)
    scroll.onWidth = drawTracker
    scroll:SetPoint("TOPLEFT", 10, -38)
    scroll:SetPoint("BOTTOMRIGHT", -10 - UI.BAR, 40)
    prev = UI.button(tracker, "Prev", prevStep)
    nextButton = UI.button(tracker, "Next", nextStep)
    detailsButton = UI.button(tracker, "Details", toggleDetails)
    lockButton = UI.button(tracker, "Lock", toggleLock)
    UI.row({ prev, nextButton, detailsButton, lockButton }, "BOTTOMLEFT", 10, 10)
    tracker.title:SetPoint("TOPRIGHT", -36, -13)
    tracker.title:SetWordWrap(false)
    enableWheel(scroll)
    enableWheel(tracker)
    tracker:HookScript("OnHide", function() ns.Window.refresh("route") end)
    applyLock()
    setOpacity(opacity())
end

local function showTracker()
    if not tracker then createTracker() end
    tracker:Show()
    refresh()
end

local function toggleTracker()
    if tracker and tracker:IsShown() then
        tracker:Hide()
    elseif saved then
        showTracker()
    else
        ns.Window.open("route")
    end
end

local function loadFrom(page)
    -- Edit boxes can escape literal pipes on paste.
    local text = get(page.area.edit.GetText, page.area.edit) or ""
    local ok, err = route.load(text)
    if not ok and text:find("||", 1, true) then
        ok, err = route.load((text:gsub("||", "|")))
    end
    page.message:SetText(ok and "" or err)
    if not ok then return end
    page.area.edit:SetText("")
    showTracker()
end

ns.Window.addTab({
    key = "route", name = "Route", icon = "INV_Misc_Map_01",
    settings = { "Route tracker window", "Route tracker lock", "Route tracker background", "Route step details" },
    build = function(page)
        page.track = UI.button(page, "", toggleTracker, 100)
        page.track:SetPoint("TOPRIGHT")
        page.track.choose(true)
        page.status = UI.text(page, "normal")
        UI.across(page.status, -42)
        page.status:SetWordWrap(false)
        page.step = UI.text(page, "small", "dim")
        UI.across(page.step, -62)
        page.step:SetWordWrap(false)

        page.prev, page.next = UI.button(page, "Prev", prevStep), UI.button(page, "Next", nextStep)
        page.clear = UI.button(page, "Clear", clear)
        page.lock = UI.button(page, "Lock tracker", toggleLock, 100)
        page.details = UI.button(page, "", toggleDetails, 170)
        page.less = UI.button(page, "-", function() setOpacity(opacity() - 10) end, UI.CONTROL)
        page.more = UI.button(page, "+", function() setOpacity(opacity() + 10) end, UI.CONTROL)
        UI.row({ page.prev, page.next, page.clear, page.lock, page.details, page.less, page.more }, "TOPLEFT", 0, -86)
        page.opacity = UI.text(page, "small", "dim")
        page.opacity:SetPoint("LEFT", page.more, "RIGHT", 8, 0)

        local hint = UI.text(page, "small", "dim")
        hint:SetPoint("TOPLEFT", 0, -124)
        hint:SetText("Paste a route here to load it for this character.")
        page.area = UI.textArea(page, ns.Window.close)
        page.area:SetPoint("TOPLEFT", 0, -142)
        page.area:SetPoint("BOTTOMRIGHT", 0, UI.CONTROL + UI.GAP)
        local load = UI.button(page, "Load", function() loadFrom(page) end)
        load:SetPoint("BOTTOMLEFT")
        page.message = UI.text(page, "small")
        page.message:SetPoint("BOTTOMLEFT", 70, 6)
        page.message:SetPoint("BOTTOMRIGHT", 0, 6)
        page.message:SetTextColor(1, 0.38, 0.38)
    end,
    refresh = function(page)
        local step = saved and steps[saved.current]
        page.status:SetText(not saved and "No route loaded"
            or ("%s   step %d/%d"):format(title(), math.min(saved.current, #steps), #steps))
        page.step:SetText(step and step.text or saved and "Route finished" or "")
        page.track.setLabel(tracker and tracker:IsShown() and "Hide tracker" or "Show tracker")
        page.track:SetEnabled(saved ~= nil)
        page.prev:SetEnabled(saved ~= nil and saved.current > 1)
        page.next:SetEnabled(step ~= nil)
        page.clear:SetEnabled(saved ~= nil)
        page.lock.choose(RosettaDB.routeLocked == true)
        page.details.setLabel(detailsMode() == "all" and "Details: every step" or "Details: current step")
        page.opacity:SetText(("Tracker background %d%%"):format(opacity()))
    end,
})

function ns.routeCommand(args)
    if not ns.record then return end
    local command = trim(args or ""):lower()
    if command == "" then return ns.Window.toggle("route") end
    if command == "track" then return toggleTracker() end
    if command == "next" then return nextStep() end
    if command == "prev" then return prevStep() end
    if command == "clear" then return clear() end
    if command == "lock" then return toggleLock() end
    if command == "details" then return toggleDetails() end
    local value = command:match("^opacity%s+(.+)$")
    local n = tonumber(value)
    if n and n == n then return setOpacity(n) end
    print("Usage: /rs route track, next, prev, clear, lock, details, or opacity 0-100")
end

ns.addCommand("route", "[track | next | prev | clear | lock | details | opacity N]",
    "opens the Route tab, shows or hides the tracker, or controls it.", ns.routeCommand)
