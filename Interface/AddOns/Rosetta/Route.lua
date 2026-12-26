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

local frame, title, editor, edit, errorText, viewer, scroll, content, prev, nextButton
local rows, drafting = {}, false
local grip, lockButton, detailsButton, finishDrag
local minW, minH, maxW, maxH = 260, 160, 1000, 900

local function validSize(w, h)
    return type(w) == "number" and w >= minW and w <= maxW
        and type(h) == "number" and h >= minH and h <= maxH
end

local function opacity()
    local value = RosettaDB.routeOpacity
    if type(value) == "number" and value >= 0 and value <= 100 then return value end
    return 95
end

local function setOpacity(value)
    value = math.max(0, math.min(100, value))
    local changed = value ~= opacity()
    RosettaDB.routeOpacity = value
    if frame then frame:SetBackdropColor(0.05, 0.05, 0.05, value / 100) end
    if changed then print("Rosetta route opacity: " .. value .. "%") end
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
    if locked then finishDrag(frame) end
    frame:SetMovable(not locked)
    frame:SetResizable(not locked)
    if locked then
        frame:RegisterForDrag()
        grip:Hide()
    else
        frame:RegisterForDrag("LeftButton")
        grip:Show()
    end
    lockButton:SetText(locked and "Unlock" or "Lock")
end

local function toggleLock()
    RosettaDB.routeLocked = RosettaDB.routeLocked ~= true
    if frame then applyLock() end
end

local function detailsMode()
    return RosettaDB.routeDetails == "all" and "all" or "current"
end

local function layoutDetails()
    local width = frame:GetWidth()
    local compact = width < 340
    local buttonWidth = compact and 84 or 110
    local mode = detailsMode()
    detailsButton:SetWidth(buttonWidth)
    detailsButton:SetText("Details: " .. (compact and mode == "current" and "1" or mode))
    title:SetWidth(width - buttonWidth - 116)
end

local function toggleDetails()
    RosettaDB.routeDetails = detailsMode() == "all" and "current" or "all"
    if detailsButton then
        layoutDetails()
        if saved and not drafting then refresh() end
    end
end

local function makeRow(index)
    local row = CreateFrame("Button", nil, content)
    row:SetHighlightTexture("Interface/QuestFrame/UI-QuestTitleHighlight", "ADD")
    local label = row:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
    label:SetPoint("TOPLEFT", 5, -4)
    label:SetJustifyH("LEFT")
    row.label = label
    local description = row:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    description:SetPoint("TOPLEFT", label, "BOTTOMLEFT", 0, -3)
    description:SetJustifyH("LEFT")
    description:SetWordWrap(true)
    description:SetTextColor(0.8, 0.8, 0.8)
    row.description = description
    row:SetScript("OnClick", function() route.select(index) end)
    rows[index] = row
    return row
end

refresh = function()
    if not frame or not frame:IsShown() then return end
    if not saved or drafting then
        title:SetText("Rosetta Route")
        viewer:Hide()
        editor:Show()
        edit:SetFocus()
        return
    end
    edit:ClearFocus()
    editor:Hide()
    viewer:Show()
    local current = saved.current
    local heading = saved.title ~= "" and saved.title:gsub("|", "||") or "Rosetta Route"
    title:SetText(("%s   step %d/%d"):format(heading, math.min(current, #steps), #steps))
    prev:SetEnabled(current > 1)
    nextButton:SetEnabled(current <= #steps)
    local width = content:GetWidth()
    local showAll = detailsMode() == "all"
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
            row:LockHighlight()
            row.label:SetTextColor(1, 0.82, 0)
        else
            row:UnlockHighlight()
            local shade = i < current and 0.55 or 1
            row.label:SetTextColor(shade, shade, shade)
        end
        row:SetAlpha(step.optional and 0.65 or 1)
        row:Show()
        offset = offset + row:GetHeight()
    end
    for i = #steps + 1, #rows do rows[i]:Hide() end
    content:SetHeight(offset)
    pcall(scroll.UpdateScrollChildRect, scroll)
    scroll:SetVerticalScroll(math.min(current > #steps and offset or target, scroll:GetVerticalScrollRange()))
end

local function button(parent, x, label, action)
    local b = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
    b:SetSize(52, 22)
    b:SetPoint(x < 0 and "BOTTOMRIGHT" or "BOTTOMLEFT", x, 12)
    b:SetText(label)
    b:SetScript("OnClick", action)
    return b
end

local function pane()
    local parent = CreateFrame("Frame", nil, frame)
    parent:SetAllPoints()
    return parent
end

local function makeScroll(parent, name)
    local area = CreateFrame("ScrollFrame", name, parent, "UIPanelScrollFrameTemplate")
    area:SetPoint("TOPLEFT", 12, -36)
    area:SetPoint("BOTTOMRIGHT", -32, 44)
    enableWheel(area)
    return area
end

local function layout()
    frame:SetScript("OnUpdate", nil)
    local width = frame:GetWidth()
    layoutDetails()
    errorText:SetWidth(width - 100)
    edit:SetWidth(width - 44)
    content:SetWidth(width - 44)
    if saved and not drafting then refresh() end
end

local function createWindow()
    local startSizing
    frame, finishDrag, title, startSizing = ns.createTextWindow("RosettaRouteFrame", "routePosition", "Rosetta Route")
    frame:SetResizable(true)
    if not pcall(frame.SetResizeBounds, frame, minW, minH, maxW, maxH) then
        pcall(frame.SetMinResize, frame, minW, minH)
        pcall(frame.SetMaxResize, frame, maxW, maxH)
    end
    local size = RosettaDB.routeSize
    if type(size) == "table" and validSize(size.w, size.h) then frame:SetSize(size.w, size.h) end
    grip = CreateFrame("Button", nil, frame)
    grip:SetSize(20, 20)
    grip:SetPoint("BOTTOMRIGHT")
    local texture = "Interface/ChatFrame/UI-ChatIM-SizeGrabber-"
    grip:SetNormalTexture(texture .. "Up")
    grip:SetPushedTexture(texture .. "Down")
    grip:SetHighlightTexture(texture .. "Highlight")
    grip:SetScript("OnMouseDown", function(_, mouse)
        if mouse == "LeftButton" and RosettaDB.routeLocked ~= true then startSizing() end
    end)
    grip:SetScript("OnMouseUp", function() finishDrag(frame) end)

    lockButton = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
    lockButton:SetSize(62, 22)
    lockButton:SetPoint("TOPRIGHT", -34, -7)
    lockButton:SetScript("OnClick", toggleLock)
    lockButton:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText("Lock or unlock moving and resizing")
        GameTooltip:AddLine("Ctrl + mouse wheel adjusts background opacity.")
        GameTooltip:Show()
    end)
    lockButton:SetScript("OnLeave", function() GameTooltip:Hide() end)
    detailsButton = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
    detailsButton:SetHeight(22)
    detailsButton:SetPoint("RIGHT", lockButton, "LEFT", -4, 0)
    detailsButton:SetScript("OnClick", toggleDetails)
    applyLock()
    setOpacity(opacity())
    enableWheel(frame)
    title:ClearAllPoints()
    title:SetPoint("TOPLEFT", 12, -12)
    title:SetMaxLines(1)
    editor = pane()
    local box = makeScroll(editor, "RosettaRouteEditorScrollFrame")
    box:EnableMouse(true)
    box:SetScript("OnMouseDown", function() edit:SetFocus() end)
    edit = CreateFrame("EditBox", nil, box)
    edit:SetMultiLine(true)
    edit:SetAutoFocus(false)
    edit:EnableMouse(true)
    edit:SetFontObject(ChatFontNormal)
    edit:SetMaxLetters(0)
    edit:EnableMouseWheel(true)
    edit:SetScript("OnMouseWheel", function(_, delta)
        box:GetScript("OnMouseWheel")(box, delta)
    end)
    edit:SetScript("OnEscapePressed", function() frame:Hide() end)
    edit:SetScript("OnCursorChanged", ns.scrollEditCursor)
    box:SetScrollChild(edit)
    errorText = editor:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    errorText:SetPoint("BOTTOMLEFT", 72, 16)
    errorText:SetJustifyH("LEFT")
    errorText:SetTextColor(1, 0.3, 0.3)
    button(editor, 12, "Load", function()
        -- Edit boxes can escape literal pipes on paste.
        local text = get(edit.GetText, edit) or ""
        local ok, err = route.load(text)
        if not ok and text:find("||", 1, true) then
            ok, err = route.load((text:gsub("||", "|")))
        end
        if not ok then
            errorText:SetText(err)
            return
        end
        edit:SetText("")
        errorText:SetText("")
        if drafting then
            drafting = false
            refresh()
        end
    end)

    viewer = pane()
    scroll = makeScroll(viewer, "RosettaRouteListScrollFrame")
    content = CreateFrame("Frame", nil, scroll)
    content:SetHeight(1)
    scroll:SetScrollChild(content)
    prev = button(viewer, 10, "Prev", prevStep)
    nextButton = button(viewer, 68, "Next", nextStep)
    button(viewer, -82, "New", function()
        drafting = true
        edit:SetText("")
        errorText:SetText("")
        refresh()
    end)
    button(viewer, -24, "Clear", clear)
    layout()
    frame:HookScript("OnSizeChanged", function(self, w, h)
        if not validSize(w, h) then return end
        RosettaDB.routeSize = { w = w, h = h }
        self:SetScript("OnUpdate", layout)
    end)
    frame:SetScript("OnHide", function(self)
        drafting = false
        edit:ClearFocus()
        finishDrag(self)
    end)
end

function ns.routeCommand(args)
    if not ns.record then return end
    local command = trim(args or ""):lower()
    if command == "next" then return nextStep() end
    if command == "prev" then return prevStep() end
    if command == "clear" then return clear() end
    if command == "lock" then return toggleLock() end
    if command == "details" then return toggleDetails() end
    local value = command:match("^opacity%s+(.+)$")
    if value or command == "opacity" then
        local n = tonumber(value)
        if n and n == n then return setOpacity(n) end
        return print("Usage: /rs route opacity 0-100")
    end
    if not frame then createWindow() end
    if frame:IsShown() then
        frame:Hide()
    else
        frame:Show()
        refresh()
    end
end

ns.addCommand("route", "[next | prev | clear | lock | details | opacity N]", "opens the route window or controls it.", ns.routeCommand)
