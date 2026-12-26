-- Spike tracker: reads the client's addon profiler every frame, keeps the last two minutes, and reports
-- the worst addon spikes and hitches on demand.
local _, ns = ...

local KEEP_SECONDS = 120
-- An addon's frame below this is not stored.
local KEEP_MS = 2
-- A frame is a hitch when it takes this many times the usual frame time, and at least HITCH_EXTRA_MS
-- longer, so the test works at 60 Hz and 120 Hz alike.
local HITCH_FACTOR, HITCH_EXTRA_MS = 2, 8
local WINDOWS = { 10, 20, 60, 120 }
local DEFAULT_WINDOW = 20
local MAX_REPORTS = 20
-- Used when LastTime is missing: the highest per-frame counter that moved is the frame's lower bound.
local BUCKETS = {
    { "CountTimeOver1000Ms", 1000 }, { "CountTimeOver500Ms", 500 }, { "CountTimeOver100Ms", 100 },
    { "CountTimeOver50Ms", 50 }, { "CountTimeOver10Ms", 10 }, { "CountTimeOver5Ms", 5 },
}
local PREFIX = "|cff33ff99Rosetta|r "

local P = C_AddOnProfiler
local M = Enum and Enum.AddOnProfilerMetric

local db
local names = {}
local lastCounts, lastTimes = {}, {}
local records, first = {}, 1
-- Longest frame and frame count per second, so the report shows every second, flagged or not.
local seconds = {}
local typicalMs, selfPeakMs = nil, 0
local anchor, anchorClock
local shown -- the report on the page: { text, span }
local button

local function metric(name, key)
    local id = M and M[key]
    if not id then return nil end
    local ok, value = pcall(P.GetAddOnMetric, name, id)
    if ok and type(value) == "number" then return value end
end

local function readCounts(name)
    local counts = {}
    for _, bucket in ipairs(BUCKETS) do counts[bucket[1]] = metric(name, bucket[1]) or 0 end
    return counts
end

local function refreshNames()
    wipe(names)
    for i = 1, C_AddOns.GetNumAddOns() do
        local name = C_AddOns.GetAddOnInfo(i)
        -- If the loaded check fails, watch the addon anyway; an unloaded addon reads as zero.
        local ok, loaded = pcall(C_AddOns.IsAddOnLoaded, name)
        if name and (loaded or not ok) then
            names[#names + 1] = name
            lastCounts[name] = lastCounts[name] or readCounts(name)
        end
    end
end

-- Lower bound of this frame's time from the counters that moved since the last frame.
local function bucketMs(name)
    local before, after = lastCounts[name], readCounts(name)
    lastCounts[name] = after
    for _, bucket in ipairs(BUCKETS) do
        if after[bucket[1]] > before[bucket[1]] then return bucket[2] end
    end
end

local function frameAddonMs(name)
    local count = metric(name, "CountTimeOver5Ms")
    local over = count and count > lastCounts[name].CountTimeOver5Ms
    local ms = metric(name, "LastTime")
    -- An unchanged nonzero reading is the same frame read again, not new work.
    if ms and ms > 0 and ms == lastTimes[name] then ms = nil else lastTimes[name] = ms end
    if over then
        local floor = bucketMs(name)
        if not ms or ms < floor then ms = floor end
    end
    return ms
end

local function trim(now)
    while records[first] and records[first].t < now - KEEP_SECONDS do
        records[first] = nil
        first = first + 1
    end
    if first > 2000 then
        local kept = {}
        for i = first, #records do kept[#kept + 1] = records[i] end
        records, first = kept, 1
    end
end

local function sample(elapsed)
    local frameMs = elapsed * 1000
    local now = GetTime()
    local sec = math.floor(now)
    local bucket = seconds[sec]
    if not bucket then
        bucket = { n = 0, max = 0 }
        seconds[sec] = bucket
        seconds[sec - KEEP_SECONDS] = nil
        -- The usual frame time is the average over the last five whole seconds, so a single
        -- stutter barely moves it.
        local frames, secs = 0, 0
        for back = 1, 5 do
            local b = seconds[sec - back]
            if b then frames, secs = frames + b.n, secs + 1 end
        end
        if frames > 0 then typicalMs = secs * 1000 / frames end
    end
    bucket.n = bucket.n + 1
    if frameMs > bucket.max then bucket.max = frameMs end
    local hitch = typicalMs and frameMs >= typicalMs * HITCH_FACTOR and frameMs >= typicalMs + HITCH_EXTRA_MS
    local rec
    for i = 1, #names do
        local ms = frameAddonMs(names[i])
        if ms and ms >= KEEP_MS then
            rec = rec or { addons = {} }
            rec.addons[names[i]] = ms
        end
    end
    if rec or hitch then
        rec = rec or { addons = {} }
        rec.t, rec.clock, rec.ms, rec.hitch = now, date("%H:%M:%S"), frameMs, hitch or nil
        rec.combat = InCombatLockdown() or nil
        records[#records + 1] = rec
    end
    trim(now)
end

local sampler = CreateFrame("Frame")
local function onUpdate(_, elapsed)
    local start = debugprofilestop()
    sample(elapsed)
    local cost = debugprofilestop() - start
    if cost > selfPeakMs then selfPeakMs = cost end
end

local function sortedAddons(rec)
    local list, sum = {}, 0
    for name, ms in pairs(rec.addons) do
        list[#list + 1] = { name = name, ms = ms }
        sum = sum + ms
    end
    table.sort(list, function(a, b) return a.ms > b.ms end)
    return list, sum
end

local function report(span)
    local cutoff = anchor - span
    local byAddon, slowest = {}, {}
    for i = first, #records do
        local rec = records[i]
        if rec.t > anchor then break end
        if rec.t >= cutoff then
            if rec.hitch then slowest[#slowest + 1] = rec end
            for name, ms in pairs(rec.addons) do
                local a = byAddon[name]
                if not a then
                    a = { name = name, worst = 0, total = 0, over5 = 0 }
                    byAddon[name] = a
                end
                a.total = a.total + ms
                if ms >= 5 then a.over5 = a.over5 + 1 end
                if ms > a.worst then a.worst, a.at = ms, rec.clock end
            end
        end
    end
    local addons = {}
    for _, a in pairs(byAddon) do addons[#addons + 1] = a end
    table.sort(addons, function(a, b) return a.worst > b.worst end)
    table.sort(slowest, function(a, b) return a.ms > b.ms end)

    local frames, timeline = 0, {}
    for sec = math.floor(cutoff), math.floor(anchor) do
        local bucket = seconds[sec]
        if bucket then
            frames = frames + bucket.n
            timeline[#timeline + 1] = ("%.0f"):format(bucket.max)
        else
            timeline[#timeline + 1] = "-"
        end
    end

    local lines = { ("Last %d s before %s"):format(span, anchorClock) }
    lines[#lines + 1] = ("Watching %d addons, %d frames sampled, usual frame %.1f ms (%.0f fps)."):format(
        #names, frames, typicalMs or 0, typicalMs and typicalMs > 0 and 1000 / typicalMs or 0)
    lines[#lines + 1] = ""
    lines[#lines + 1] = "Worst addon spikes:"
    if #addons == 0 then lines[#lines + 1] = ("  No addon took %d ms or more in one frame."):format(KEEP_MS) end
    for i = 1, math.min(#addons, 12) do
        local a = addons[i]
        lines[#lines + 1] = ("  %s: worst %.1f ms at %s, frames over 5 ms: %d, total %.0f ms"):format(
            a.name, a.worst, a.at, a.over5, a.total)
    end
    lines[#lines + 1] = ""
    lines[#lines + 1] = ("Hitches, frames at least %dx the usual frame time (\"not addons\" is the game itself; the split can be off by a frame):"):format(HITCH_FACTOR)
    if #slowest == 0 then lines[#lines + 1] = "  None." end
    for i = 1, math.min(#slowest, 10) do
        local rec = slowest[i]
        local list, sum = sortedAddons(rec)
        local parts = {}
        for j = 1, math.min(#list, 4) do parts[j] = ("%s %.1f"):format(list[j].name, list[j].ms) end
        local rest = math.max(rec.ms - sum, 0)
        lines[#lines + 1] = ("  %s %.0f ms%s: %s; not addons %.0f"):format(rec.clock, rec.ms,
            rec.combat and " (combat)" or "", #parts > 0 and table.concat(parts, ", ") or "no addon", rest)
    end
    lines[#lines + 1] = ""
    lines[#lines + 1] = "Longest frame each second in ms, oldest first:"
    lines[#lines + 1] = "  " .. table.concat(timeline, " ")
    lines[#lines + 1] = ""
    if not (M and M.LastTime) then
        lines[#lines + 1] = "This client has no per-frame addon time, so addon times are lower bounds (5, 10, 50, 100, 500 or 1000 ms)."
    end
    -- The tracker runs inside Rosetta, so Rosetta's own numbers above include this cost.
    lines[#lines + 1] = ("Spike tracker itself: peak %.1f ms per frame (counted in Rosetta's time)."):format(selfPeakMs)
    return table.concat(lines, "\n")
end

-- Rebuilds the report for the moment the capture was taken, so switching spans compares the same stretch.
function ns.showSpikes(span)
    shown = { text = report(span), span = span }
    local reports = db.reports
    if #reports >= MAX_REPORTS then table.remove(reports, 1) end
    reports[#reports + 1] = { at = date("%Y-%m-%d %H:%M:%S"), seconds = span, text = shown.text }
    ns.Window.open("spikes")
end

local function capture(span)
    if not db then return end
    anchor, anchorClock = GetTime(), date("%H:%M:%S")
    ns.showSpikes(math.min(span or DEFAULT_WINDOW, KEEP_SECONDS))
end

local function createButton()
    button = CreateFrame("Button", "RosettaSpikesButton", UIParent, "UIPanelButtonTemplate")
    button:SetSize(70, 22)
    button:SetText("Spikes")
    button:SetFrameStrata("HIGH")
    local pos = db.button
    if type(pos) == "table" and pos.point then
        button:SetPoint(pos.point, UIParent, pos.relPoint, pos.x, pos.y)
    else
        button:SetPoint("TOP", 0, -40)
    end
    button:SetMovable(true)
    button:SetClampedToScreen(true)
    button:RegisterForDrag("LeftButton")
    button:SetScript("OnDragStart", button.StartMoving)
    button:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        local point, _, relPoint, x, y = self:GetPoint()
        db.button = { point = point, relPoint = relPoint, x = x, y = y }
    end)
    button:SetScript("OnClick", function() capture() end)
    if db.hideButton then button:Hide() end
end

local function toggleButton()
    db.hideButton = button:IsShown() or nil
    button:SetShown(not db.hideButton)
    ns.Window.refresh("spikes")
end

function ns.spikesCommand(msg)
    if not db then return end
    msg = strtrim(msg or ""):lower()
    if msg == "button" then return toggleButton() end
    capture(tonumber(msg))
end

local events = CreateFrame("Frame")
events:RegisterEvent("PLAYER_LOGIN")
events:RegisterEvent("ADDON_LOADED")
events:SetScript("OnEvent", function(_, event)
    if event == "PLAYER_LOGIN" then
        RosettaDB = RosettaDB or {}
        RosettaDB.spikes = RosettaDB.spikes or {}
        db = RosettaDB.spikes
        db.reports = db.reports or {}
        createButton()
        sampler:SetScript("OnUpdate", onUpdate)
        if not (C_AddOns and P and P.GetAddOnMetric and M and M.CountTimeOver5Ms) then
            print(PREFIX .. "This client has no addon profiler; the spike tracker records frame times only.")
            return
        end
        local ok, old = pcall(C_AddOns.IsAddOnLoaded, "SpikeProbe")
        if ok and old then
            print(PREFIX .. "Spike Probe is now part of Rosetta. Delete Interface/AddOns/SpikeProbe to drop the second Spikes button.")
        end
        refreshNames()
    elseif #names > 0 then
        refreshNames()
    end
end)

ns.addCommand("spikes", "[seconds | button]", "reports the worst addon spikes of the last 20 s, or shows or hides the Spikes button.", ns.spikesCommand)

ns.Window.addTab({
    key = "spikes", name = "Spikes", icon = "INV_Misc_PocketWatch_01", settings = { "Show the Spikes button" },
    build = function(page)
        local UI = ns.UI
        local controls = { UI.button(page, "Capture now", function() capture() end) }
        controls[1].choose(true)
        page.spans = {}
        for i = #WINDOWS, 1, -1 do
            local span = WINDOWS[i]
            page.spans[span] = UI.button(page, span .. " s", function() ns.showSpikes(span) end)
            controls[#controls + 1] = page.spans[span]
        end
        UI.row(controls, "TOPRIGHT")
        page.check = UI.check(page, toggleButton)
        page.check:SetPoint("TOPLEFT", 0, -42)
        local label = UI.text(page, "small")
        label:SetPoint("LEFT", page.check, "RIGHT", 8, 0)
        label:SetText("Show the Spikes button on the screen")
        page.hint = UI.text(page, "small", "dim")
        page.hint:SetPoint("TOPRIGHT", 0, -44)
        page.report = UI.textArea(page, ns.Window.close)
        page.report:SetPoint("TOPLEFT", 0, -66)
        page.report:SetPoint("BOTTOMRIGHT")
    end,
    refresh = function(page)
        page.check:SetChecked(not db.hideButton)
        for span, choice in pairs(page.spans) do
            choice:SetEnabled(shown ~= nil)
            choice.choose(shown ~= nil and shown.span == span)
        end
        page.hint:SetText(shown and "Before " .. anchorClock .. ". Ctrl+A, Ctrl+C to copy." or "")
        page.report.edit:SetText(shown and shown.text
            or "After a stutter, click Capture now or the Spikes button to see what caused it.")
        page.report.edit:SetCursorPosition(0)
    end,
})
