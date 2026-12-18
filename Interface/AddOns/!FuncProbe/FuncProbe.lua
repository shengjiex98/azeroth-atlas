-- The folder name starts with "!" so this loads before the addons it watches. Everything a target
-- creates between the previous ADDON_LOADED and its own is taken to be the target's.
local ADDON = ...

local DEFAULT_TARGETS = { "GearQuestForever", "AccWideUILayoutSelection" }
local SLOW_MS = 5
-- Calls shorter than this are left out of a frame's record to keep it readable.
local KEEP_MS = 0.5
-- A frame this long is saved when a target ran in it or the frame before, however fast the
-- target's own Lua was: its calls can set off engine work (layout, chat, map) that lands later.
local LONG_FRAME_MS = 28
-- A long frame's record lists at most this many calls per window.
local MAX_LINES = 25
local MAX_RECORDS = 400
local SCRIPTS = { "OnEvent", "OnUpdate", "OnShow", "OnHide", "OnClick", "OnEnter", "OnValueChanged" }

local now = debugprofilestop
-- Lua memory in KB. A large drop during a call means the garbage collector ran inside it.
local function memKB()
    local ok, kb = pcall(collectgarbage, "count")
    return ok and kb or 0
end
local select, pcall, error, unpack, type, pairs = select, pcall, error, unpack, type, pairs
local P = C_AddOnProfiler
local M = Enum and Enum.AddOnProfilerMetric

local targets = {}       -- addon name -> { stats, window, previous, depth, current, lastSlow, frames, wrapped }
local knownGlobals, knownFrames, knownAce, knownMinors = {}, {}, {}, {}
local wrappedFns = setmetatable({}, { __mode = "k" })
local records
-- Function names to look inside: their calls are timed FOCUS_LEVELS deep and added up by name.
local focusNames = {}
local FOCUS_LEVELS = 3

local function pack(...)
    return { n = select("#", ...), ... }
end

local function stat(t, name, ms)
    local s = t.stats[name]
    if not s then
        s = { n = 0, slow = 0, max = 0, total = 0 }
        t.stats[name] = s
    end
    s.n = s.n + 1
    s.total = s.total + ms
    if ms > s.max then s.max = ms end
    if ms >= SLOW_MS then s.slow = s.slow + 1 end
end

local function focusSummary(focus)
    local rows = {}
    for key, a in pairs(focus.agg) do rows[#rows + 1] = { key = key, n = a.n, ms = a.ms } end
    table.sort(rows, function(a, b) return a.ms > b.ms end)
    local lines = {}
    for i = 1, math.min(#rows, 15) do
        lines[i] = ("%s x%d %.1f"):format(rows[i].key, rows[i].n, rows[i].ms)
    end
    return lines
end

-- Only the outermost call into a target and its direct children are timed. Deeper calls pass
-- straight through: addons call small helpers thousands of times, and timing each would inflate
-- the frames being measured. A focused function is the exception: everything it calls is timed a
-- few levels deep, which inflates that call, so focus one function at a time.
local function timed(t, name, orig)
    local wrapper = function(...)
        local d, focus = t.depth, t.focus
        local opensFocus = not focus and focusNames[name]
        if d >= 2 and not opensFocus and not (focus and d < focus.base + FOCUS_LEVELS) then
            return orig(...)
        end
        t.depth = d + 1
        if opensFocus then
            focus = { base = d + 1, agg = {} }
            t.focus = focus
        end
        local call
        if t.depth == 1 then
            local label = name
            -- An OnEvent script's first argument after the frame is the event.
            if name:sub(-8) == ":OnEvent" then label = name .. "(" .. tostring((select(2, ...))) .. ")" end
            call = { name = label, children = {} }
            t.current = call
        end
        local memBefore = (call or opensFocus) and memKB()
        local started = now()
        local results = pack(pcall(orig, ...))
        local ms = now() - started
        local memDelta = memBefore and memKB() - memBefore
        t.depth = d
        if opensFocus then
            t.focus = nil
            local target = call or t.current
            -- A focused helper can run dozens of times per frame; only its slow calls are worth a line.
            if target and ms >= 1 then
                target.focus = target.focus or {}
                local lines = target.focus
                lines[#lines + 1] = ("%s %.1f ms, memory %+.0f KB, inside (level: name x calls ms):"):format(
                    name, ms, memDelta)
                for _, line in ipairs(focusSummary(focus)) do lines[#lines + 1] = "  " .. line end
            end
        elseif focus and d >= focus.base then
            local key = (d - focus.base + 1) .. ": " .. name
            local a = focus.agg[key]
            if not a then
                a = { n = 0, ms = 0 }
                focus.agg[key] = a
            end
            a.n, a.ms = a.n + 1, a.ms + ms
        end
        if d >= 2 then
            -- Timed only for a focus; not a top-level call or a direct child.
        elseif t.depth == 0 then
            t.current = nil
            call.ms, call.mem = ms, memDelta
            t.window.calls[#t.window.calls + 1] = call
            stat(t, call.name, ms)
        else
            if t.current and ms >= KEEP_MS then
                t.current.children[#t.current.children + 1] = { name = name, ms = ms }
            end
            stat(t, name, ms)
        end
        if not results[1] then error(results[2], 0) end
        return unpack(results, 2, results.n)
    end
    wrappedFns[wrapper] = true
    return wrapper
end

local function isFrame(value)
    return type(value) == "table" and type(value.GetObjectType) == "function"
end

-- Wrapping a function that secure code set would taint it, so only addon-set values are touched.
local function insecure(tbl, key)
    return not (issecurevariable and issecurevariable(tbl, key))
end

-- The caller of the scheduler: level 1 is callSite, 2 the scheduler wrapper.
local function callSite()
    local line = debugstack(3, 1, 0) or ""
    local addon, file, num = line:match("AddOns[/\\]([^/\\]+)[/\\].-([^/\\]+%.lua)\"?%]?:(%d+)")
    if addon then return addon .. "/" .. file .. ":" .. num end
    file, num = line:match("([^/\\%[%]\"]+%.lua)\"?%]?:(%d+)")
    return file and (file .. ":" .. num) or "unknown"
end

-- AceTimer callbacks and AceHook handlers are anonymous closures that exist only once passed in,
-- so the function that takes them is wrapped instead, and each one is timed under the line that
-- passed it in. A string names a method that Ace looks up on the object when it runs.
local function timedCallback(t, label, object, callback)
    if type(callback) == "string" then
        local method = callback
        callback = function(...) return object[method](object, ...) end
    end
    if type(callback) ~= "function" then return callback end
    return timed(t, label, callback)
end

local function timerScheduler(t, orig)
    local wrapper = function(self, callback, ...)
        local label = "timer@" .. callSite() .. (type(callback) == "string" and ">" .. callback or "")
        return orig(self, timedCallback(t, label, self, callback), ...)
    end
    wrappedFns[wrapper] = true
    return wrapper
end

-- AceHook takes (object, method, handler) or, for a global function, (method, handler). A missing
-- handler means the method of the same name.
local function hookInstaller(t, orig)
    local wrapper = function(self, a, b, c, ...)
        if type(a) == "table" then
            c = timedCallback(t, "hook@" .. callSite() .. ">" .. tostring(b), self, c or b)
        else
            b = timedCallback(t, "hook@" .. callSite() .. ">" .. tostring(a), self, b or a)
        end
        return orig(self, a, b, c, ...)
    end
    wrappedFns[wrapper] = true
    return wrapper
end

local CALLBACK_TAKERS = {
    ScheduleTimer = timerScheduler, ScheduleRepeatingTimer = timerScheduler,
    Hook = hookInstaller, SecureHook = hookInstaller, RawHook = hookInstaller,
    HookScript = hookInstaller, SecureHookScript = hookInstaller, RawHookScript = hookInstaller,
}

local function wrapField(t, tbl, key, name)
    local fn = tbl[key]
    if type(fn) == "function" and not wrappedFns[fn] and insecure(tbl, key) then
        local make = CALLBACK_TAKERS[key]
        if make then
            tbl[key] = make(t, fn)
            t.takers[#t.takers + 1] = { tbl = tbl, key = key }
        else
            tbl[key] = timed(t, name, fn)
        end
        t.wrapped = t.wrapped + 1
    end
end

-- A newer library loaded by a later addon embeds itself again and replaces the wrapped function.
local function rewrapTakers(t)
    for _, s in ipairs(t.takers) do
        local fn = s.tbl[s.key]
        if type(fn) == "function" and not wrappedFns[fn] then s.tbl[s.key] = CALLBACK_TAKERS[s.key](t, fn) end
    end
end

local function libMinors()
    local stub = _G.LibStub
    return stub and stub.minors or {}
end

-- depth 1 also wraps the functions of tables inside, such as GearQuest.Data.
local function wrapTable(t, tbl, prefix, seen, depth)
    if seen[tbl] then return end
    seen[tbl] = true
    local keys, children = {}, {}
    for key, value in pairs(tbl) do
        if type(key) == "string" then
            if type(value) == "function" then
                keys[#keys + 1] = key
            elseif depth > 0 and type(value) == "table" and not isFrame(value) and insecure(tbl, key) then
                children[#children + 1] = key
            end
        end
    end
    for _, key in ipairs(keys) do wrapField(t, tbl, key, prefix .. ":" .. key) end
    for _, key in ipairs(children) do wrapTable(t, tbl[key], prefix .. "." .. key, seen, depth - 1) end
end

-- While the target's copy of a library is the one in use, every addon calling it runs the
-- target's code, and callbacks it hands to the client run as the target's: the profiler bills the
-- target for both. So the library's functions are timed, and so are the timers and hooks other
-- addons pass to their embedded AceTimer and AceHook.
local function wrapShared(t)
    local minors = libMinors()
    for name, minor in pairs(t.libs) do
        if minors[name] == minor then
            local lib = _G.LibStub(name)
            wrapTable(t, lib, name, {}, 1)
            for object in pairs(lib.embeds or lib.embeded or {}) do
                for key in pairs(CALLBACK_TAKERS) do
                    if type(object[key]) == "function" then wrapField(t, object, key, key) end
                end
            end
        end
    end
end

local function frameLabel(frame)
    local ok, name = pcall(frame.GetName, frame)
    return ok and name or ("frame" .. tostring(frame):match("%x+$"))
end

local function wrapScripts(t, frame)
    local okP, protected = pcall(frame.IsProtected, frame)
    local okF, forbidden = pcall(frame.IsForbidden, frame)
    if (okP and protected) or (okF and forbidden) then return end
    for _, script in ipairs(SCRIPTS) do
        local okH, has = pcall(frame.HasScript, frame, script)
        if okH and has then
            local okS, fn = pcall(frame.GetScript, frame, script)
            fn = okS and fn or nil
            if fn and not wrappedFns[fn] then
                frame:SetScript(script, timed(t, frameLabel(frame) .. ":" .. script, fn))
                t.wrapped = t.wrapped + 1
            end
        end
    end
end

local function aceRegistry()
    local stub = _G.LibStub
    local ace = stub and stub("AceAddon-3.0", true)
    return ace and ace.addons
end

local function snapshot()
    for key in pairs(_G) do knownGlobals[key] = true end
    local frame = EnumerateFrames()
    while frame do
        knownFrames[frame] = true
        frame = EnumerateFrames(frame)
    end
    for name in pairs(aceRegistry() or {}) do knownAce[name] = true end
    wipe(knownMinors)
    for name, minor in pairs(libMinors()) do knownMinors[name] = minor end
end

local function instrument(t)
    -- Libraries whose copy in use came from the target.
    for name, minor in pairs(libMinors()) do
        if knownMinors[name] ~= minor then t.libs[name] = minor end
    end
    local seen = {}
    for key, value in pairs(_G) do
        if not knownGlobals[key] and type(key) == "string" then
            if type(value) == "function" then
                wrapField(t, _G, key, key)
            elseif type(value) == "table" and not isFrame(value) and insecure(_G, key) then
                wrapTable(t, value, key, seen, 1)
            end
        end
    end
    for name, object in pairs(aceRegistry() or {}) do
        if not knownAce[name] then
            wrapTable(t, object, name, seen, 0)
            for moduleName, module in pairs(object.modules or {}) do
                wrapTable(t, module, name .. "." .. moduleName, seen, 0)
            end
        end
    end
    local frame = EnumerateFrames()
    while frame do
        if not knownFrames[frame] then t.frames[#t.frames + 1] = frame end
        frame = EnumerateFrames(frame)
    end
    for _, f in ipairs(t.frames) do wrapScripts(t, f) end
end

local function metric(addon, key)
    if not (P and P.GetAddOnMetric and M and M[key]) then return nil end
    local ok, value = pcall(P.GetAddOnMetric, addon, M[key])
    if ok and type(value) == "number" then return value end
end

-- keepAll lists fast calls too, up to MAX_LINES: in a long frame they are the suspects.
local function snapshotWindow(w, keepAll)
    local calls, wrapped, skipped, skippedMs = {}, 0, 0, 0
    for _, call in ipairs(w.calls) do
        wrapped = wrapped + call.ms
        if call.ms < KEEP_MS and not keepAll or #calls >= MAX_LINES then
            skipped, skippedMs = skipped + 1, skippedMs + call.ms
        else
            calls[#calls + 1] = call
        end
    end
    local lines = {}
    for i, call in ipairs(calls) do
        local line = ("%s %.1f (memory %+.0f KB)"):format(call.name, call.ms, call.mem or 0)
        local parts = {}
        table.sort(call.children, function(a, b) return a.ms > b.ms end)
        for j = 1, math.min(#call.children, 5) do
            parts[j] = ("%s %.1f"):format(call.children[j].name, call.children[j].ms)
        end
        if #parts > 0 then line = line .. " <- " .. table.concat(parts, ", ") end
        if call.focus then line = line .. "\n    " .. table.concat(call.focus, "\n    ") end
        lines[i] = line
    end
    if skipped > 0 and keepAll then
        lines[#lines + 1] = ("%d more calls, %.1f ms"):format(skipped, skippedMs)
    end
    return {
        at = w.at,
        frameMs = w.frameMs and math.floor(w.frameMs * 10 + 0.5) / 10,
        addonMs = w.addonMs,
        timedMs = math.floor(wrapped * 10 + 0.5) / 10,
        combat = w.combat,
        calls = lines,
    }
end

local function hasKeptCalls(w)
    for _, call in ipairs(w.calls) do
        if call.ms >= KEEP_MS then return true end
    end
    return false
end

-- keepAll saves every given window with all its calls; otherwise an empty window beside one with
-- calls is the neighbouring frame, not the slow one, and is left out.
local function save(addon, reason, keepAll, ...)
    if #records >= MAX_RECORDS then table.remove(records, 1) end
    local frames, anyCalls = {}, false
    for i = 1, select("#", ...) do
        local w = select(i, ...)
        if w and hasKeptCalls(w) then anyCalls = true end
    end
    for i = 1, select("#", ...) do
        local w = select(i, ...)
        if w and not w.saved and (keepAll or hasKeptCalls(w) or not anyCalls) then
            w.saved = true
            frames[#frames + 1] = snapshotWindow(w, keepAll)
        end
    end
    if #frames > 0 then records[#records + 1] = { addon = addon, reason = reason, frames = frames } end
end

-- Clock labels add seconds since login, to match against the delays the target schedules.
local loginAt = 0
-- Census: on a long frame, every loaded addon the profiler billed 2 ms or more, so a run without
-- the target still shows where the time went. Filled at login when Control.lua asks for it.
local censusNames
-- Long frames from the plan's stutter count: seconds after login and the most any addon not in
-- BILLED_FOR_OTHERS was billed. AccWide is billed for the unattributed work while it is loaded.
local censusFrames = {}
local BILLED_FOR_OTHERS = { AccWideUILayoutSelection = true }

local function census(frameMs, clock)
    local threshold = FuncProbeControl and FuncProbeControl.censusMs or LONG_FRAME_MS
    if not censusNames or frameMs < threshold then return end
    local billed, otherMs = {}, 0
    for _, name in ipairs(censusNames) do
        local ms = metric(name, "LastTime")
        if ms and ms >= 2 then billed[#billed + 1] = { name = name, ms = ms } end
        if ms and not BILLED_FOR_OTHERS[name] and ms > otherMs then otherMs = ms end
    end
    censusFrames[#censusFrames + 1] = { sec = GetTime() - loginAt, otherMs = otherMs }
    table.sort(billed, function(a, b) return a.ms > b.ms end)
    local lines = {}
    for i, b in ipairs(billed) do lines[i] = ("%s %.1f"):format(b.name, b.ms) end
    if #records >= MAX_RECORDS then table.remove(records, 1) end
    records[#records + 1] = {
        addon = "census", reason = "long frame",
        frames = { { at = clock, frameMs = math.floor(frameMs * 10 + 0.5) / 10, timedMs = 0, calls = lines } },
    }
end

local sampler = CreateFrame("Frame")
-- One window per OnUpdate, so a window covers about one frame. The profiler's counter can move a
-- frame after the work, so a counted frame saves the window before it as well.
sampler:SetScript("OnUpdate", function(_, elapsed)
    if not records then return end
    local clock = ("%s +%.1f s"):format(date("%H:%M:%S"), GetTime() - loginAt)
    local combat = InCombatLockdown() or nil
    local frameMs = elapsed * 1000
    census(frameMs, clock)
    for addon, t in pairs(targets) do
        local w = t.window
        w.at, w.combat, w.addonMs, w.frameMs = clock, combat, metric(addon, "LastTime"), frameMs
        local slow = metric(addon, "CountTimeOver5Ms")
        local timedMs = 0
        for _, call in ipairs(w.calls) do timedMs = timedMs + call.ms end
        if slow and t.lastSlow and slow > t.lastSlow then
            save(addon, "profiler", false, t.previous, w)
        elseif timedMs >= SLOW_MS then
            save(addon, "timed", false, w)
        elseif frameMs >= LONG_FRAME_MS and (#w.calls > 0 or (t.previous and #t.previous.calls > 0)) then
            save(addon, "long frame", true, t.previous, w)
        end
        t.lastSlow = slow or t.lastSlow
        t.previous = w
        t.window = { calls = {} }
    end
end)

-- Control.lua, written by the Pi, loads first. Its fields win over the slash commands.
local control = FuncProbeControl or {}

-- Timing slows the addons it watches, so the probe runs for a limited window. The first load after
-- the probe is switched on in the addon list opens the window, and reloads inside it keep the probe
-- running, so reload-heavy testing works. The first load after the window ends switches the probe
-- off for every character. A new run id from probe_run.py opens a fresh window, and Control.lua's
-- hours sets its length.
local WINDOW_HOURS = 2
-- nil until this addon's saved variables load, then whether the window is open.
local active

local function openWindow()
    local clock = time()
    local db = FuncProbeDB
    if not db.activeUntil or (control.id ~= nil and control.id ~= db.windowId) then
        db.activeUntil = clock + (control.hours or WINDOW_HOURS) * 3600
        db.windowId = control.id
        return true
    end
    if clock < db.activeUntil then return true end
    db.activeUntil, db.windowId = nil, nil
    return false
end

local function switchOff()
    sampler:SetScript("OnUpdate", nil)
    -- nil switches every character, so no character keeps it on.
    pcall(C_AddOns.DisableAddOn, ADDON)
    if C_AddOns.SaveAddOns then C_AddOns.SaveAddOns() end
end

-- In watch mode a run lasts reloadAfter seconds and is then marked complete. The client ignores
-- ReloadUI() from a timer but allows it from a click, so the run ends with a Reload button: the
-- reload saves the run and loads any new code or Control.lua the Pi has written.
local function watching()
    return control.watch and not FuncProbeDB.stopped
end

StaticPopupDialogs.FUNCPROBE_RELOAD = {
    text = "Func Probe: %s.",
    button1 = RELOADUI or "Reload",
    button2 = CANCEL,
    OnAccept = function() ReloadUI() end,
    timeout = 0,
    whileDead = true,
    hideOnEscape = true,
}

local function askReload(text)
    print(("|cff66ccffFunc Probe|r %s: click Reload or /reload."):format(text))
    StaticPopup_Show("FUNCPROBE_RELOAD", text)
end

-- A plan (Control.lua's sets) tests one addon set per session, for this character only. At the end
-- of each run the next set is switched on, so the reload that saves a run also starts the next one;
-- after the last set, restore is switched on. Only addons named in sets or restore are touched.
local function applySet(names)
    local wanted, touched = {}, {}
    for _, name in ipairs(names) do wanted[name] = true end
    for _, set in ipairs(control.sets) do
        for _, name in ipairs(set) do touched[name] = true end
    end
    for _, name in ipairs(control.restore or {}) do touched[name] = true end
    -- The client ignores a character name here, and nil would switch every character; the GUID
    -- switches this character only (found with the API test, 2026-11-26).
    local failed, guid = {}, UnitGUID("player")
    for name in pairs(touched) do
        local want = wanted[name] == true
        local ok, err = pcall(want and C_AddOns.EnableAddOn or C_AddOns.DisableAddOn, name, guid)
        local okState, state = pcall(C_AddOns.GetAddOnEnableState, name, guid)
        if not (ok and okState and (state ~= 0) == want) then
            failed[#failed + 1] = ("%s: %s, state %s"):format(name, ok and "ok" or tostring(err), tostring(state))
        end
    end
    if C_AddOns.SaveAddOns then C_AddOns.SaveAddOns() end
    FuncProbeDB.setErrors = failed
    if #failed > 0 then
        print(("|cffff6666Func Probe|r could not switch %d addons; see setErrors."):format(#failed))
    end
end

-- API test (Control.lua's apitest: one canary addon per form): which form of "this character"
-- C_AddOns.EnableAddOn and DisableAddOn act on, judged by what loads after each reload rather than
-- by GetAddOnEnableState. Phase 1 switches the canaries off, phase 2 back on, phase 3 records.
local API_FORMS = { "name", "guid", "none" }

local function characterArg(form)
    if form == "name" then return UnitName("player") end
    if form == "guid" then return UnitGUID("player") end
end

local function apiTest()
    local db = FuncProbeDB.apitest
    if not db or db.id ~= control.id then
        db = { id = control.id, phase = 1, calls = {} }
        FuncProbeDB.apitest = db
    end
    if db.phase > 3 then return end
    local loaded = {}
    for i, name in ipairs(control.apitest) do
        loaded[API_FORMS[i]] = C_AddOns.IsAddOnLoaded(name) and true or false
    end
    db[({ "before", "afterOff", "afterOn" })[db.phase]] = loaded
    if db.phase < 3 then
        local on = db.phase == 2
        for i, name in ipairs(control.apitest) do
            local form = API_FORMS[i]
            local ok, err = pcall(on and C_AddOns.EnableAddOn or C_AddOns.DisableAddOn, name, characterArg(form))
            local states = {}
            for _, readForm in ipairs(API_FORMS) do
                local okState, state = pcall(C_AddOns.GetAddOnEnableState, name, characterArg(readForm))
                states[#states + 1] = readForm .. "=" .. tostring(okState and state or "error")
            end
            db.calls[#db.calls + 1] = ("%s %s via %s: %s; reads %s"):format(on and "enable" or "disable", name,
                form, ok and "ok" or tostring(err), table.concat(states, " "))
        end
        if C_AddOns.SaveAddOns then C_AddOns.SaveAddOns() end
    end
    db.phase = db.phase + 1
    askReload(db.phase <= 3 and ("API test step %d of 3 done. Reload to continue"):format(db.phase - 1)
        or "API test finished. Reload to save it")
end

local function activePlan()
    local plan = FuncProbeDB.plan
    return control.sets and plan and plan.id == control.id and plan.step and plan
end

local function finishRun()
    if not watching() then return end
    FuncProbeDB.run.complete = true
    local plan = activePlan()
    if not plan then
        askReload(("run %s finished. Reload to save it"):format(tostring(control.id)))
        return
    end
    local done = plan.step
    local window, minBilled = control.window or { 5, 25 }, control.minBilled or 10
    -- slow counts every long frame in the window, whoever was billed; stutter only unbilled ones.
    local stutter, slow, lastSlow = 0, 0, 0
    for _, f in ipairs(censusFrames) do
        if f.sec >= window[1] and f.sec <= window[2] then
            slow = slow + 1
            lastSlow = math.max(lastSlow, f.sec)
            if f.otherMs < minBilled then stutter = stutter + 1 end
        end
    end
    plan.results = plan.results or {}
    plan.results[done] = {
        stutter = stutter, slow = slow, lastSlow = math.floor(lastSlow * 10 + 0.5) / 10,
        loaded = FuncProbeDB.run.loaded, setErrors = FuncProbeDB.setErrors,
    }
    if done < #control.sets then
        plan.step = done + 1
        applySet(control.sets[plan.step])
        askReload(("step %d of %d finished. Reload to save it and start step %d"):format(
            done, #control.sets, plan.step))
    else
        plan.step, plan.done = nil, true
        applySet(control.restore or {})
        askReload(("step %d of %d finished. Reload to save it and restore your addons"):format(
            done, #control.sets))
    end
end

local function scheduleReload()
    local seconds = control.reloadAfter or 40
    print(("|cff66ccffFunc Probe|r run %s for %d s; a Reload button appears when it ends. /funcprobe stop to stop."):format(
        tostring(control.id), seconds))
    C_Timer.After(seconds, finishRun)
end

-- Replaces "Global:method" entries from Control.lua's stub list with no-ops, to switch parts of a
-- target off for one run. Runs before the target initializes, since this addon loads first.
local stubbed = {}
local function applyStubs()
    local applied = {}
    for _, entry in ipairs(control.stub or {}) do
        local global, method = entry:match("^([%w_]+):([%w_]+)$")
        local tbl = global and _G[global]
        if type(tbl) == "table" and type(tbl[method]) == "function" then
            tbl[method] = function() end
            applied[#applied + 1] = entry
        end
    end
    return applied
end

local events = CreateFrame("Frame")
events:RegisterEvent("ADDON_LOADED")
events:RegisterEvent("PLAYER_LOGIN")
events:SetScript("OnEvent", function(_, event, name)
    if event == "ADDON_LOADED" and name == ADDON then
        FuncProbeDB = FuncProbeDB or {}
        active = openWindow()
        if not active then
            switchOff()
            return
        end
        -- Globals a plan step sets for the addons it tests (Control.lua's stepGlobals). This runs
        -- before those addons load, since this addon loads first.
        local plan = FuncProbeDB.plan
        if control.sets and control.stepGlobals and plan and plan.id == control.id and plan.step then
            for key, value in pairs(control.stepGlobals[plan.step] or {}) do _G[key] = value end
        end
        FuncProbeDB.targets = FuncProbeDB.targets or DEFAULT_TARGETS
        for _, name in ipairs(control.focus or FuncProbeDB.focus or {}) do focusNames[name] = true end
        for _, target in ipairs(control.targets or FuncProbeDB.targets) do
            targets[target] = {
                stats = {}, window = { calls = {} }, depth = 0, frames = {}, takers = {}, libs = {}, wrapped = 0,
            }
        end
        snapshot()
    elseif active == false then
        if event == "PLAYER_LOGIN" then
            print("|cff66ccffFunc Probe|r time window ended, so it timed nothing and switched itself off. Turn it on in the addon list to start a new window.")
        end
    elseif event == "ADDON_LOADED" then
        local t = targets[name]
        if t and not t.loaded then
            t.loaded = true
            for _, entry in ipairs(applyStubs()) do stubbed[#stubbed + 1] = entry end
            instrument(t)
        end
        for _, target in pairs(targets) do
            if target.loaded then wrapShared(target) end
        end
        snapshot()
    elseif event == "PLAYER_LOGIN" then
        local names = {}
        for target in pairs(targets) do names[#names + 1] = target end
        table.sort(names)
        print(("|cffff9933Func Probe|r is timing %s, which slows them, until %s. It switches itself off after that."):format(
            table.concat(names, ", "), date("%H:%M", FuncProbeDB.activeUntil)))
        records = {}
        loginAt = GetTime()
        FuncProbeDB.started = date("%Y-%m-%d %H:%M:%S")
        -- complete is set only by the timed reload, so a run cut short by a manual reload shows false.
        FuncProbeDB.run = { id = control.id, complete = false, stubbed = stubbed }
        FuncProbeDB.records = records
        FuncProbeDB.stats, FuncProbeDB.wrapped, FuncProbeDB.libs = {}, {}, {}
        for addon, t in pairs(targets) do
            wrapShared(t)
            local libs = {}
            for name, minor in pairs(t.libs) do libs[#libs + 1] = name .. " " .. minor end
            table.sort(libs)
            FuncProbeDB.libs[addon] = libs
            -- Scripts set after the addon loaded, such as an OnUpdate started at login.
            for _, f in ipairs(t.frames) do wrapScripts(t, f) end
            rewrapTakers(t)
            FuncProbeDB.stats[addon] = t.stats
            FuncProbeDB.wrapped[addon] = t.wrapped
            t.lastSlow = metric(addon, "CountTimeOver5Ms")
        end
        -- Scripts set later still, such as an OnUpdate started on the first event.
        C_Timer.NewTicker(5, function()
            for addon, t in pairs(targets) do
                for _, f in ipairs(t.frames) do wrapScripts(t, f) end
                rewrapTakers(t)
                wrapShared(t)
                FuncProbeDB.wrapped[addon] = t.wrapped
            end
        end)
        if control.census or control.sets then
            censusNames = {}
            for i = 1, C_AddOns.GetNumAddOns() do
                local addonName = C_AddOns.GetAddOnInfo(i)
                if addonName and addonName ~= ADDON and C_AddOns.IsAddOnLoaded(addonName) then
                    censusNames[#censusNames + 1] = addonName
                end
            end
        end
        if watching() and control.apitest then
            apiTest()
        elseif watching() and control.sets then
            local plan = FuncProbeDB.plan
            if not plan or plan.id ~= control.id then
                -- This session's addons are whatever was on before the plan, so it is not a step.
                FuncProbeDB.plan = { id = control.id, step = 1 }
                FuncProbeDB.run.step = 0
                applySet(control.sets[1])
                askReload(("addon test plan with %d steps ready. Reload to start step 1"):format(#control.sets))
            elseif plan.step then
                FuncProbeDB.run.step = plan.step
                FuncProbeDB.run.set = control.sets[plan.step]
                -- What actually loaded, so the Pi can tell a failed switch from a clean result.
                local loaded = {}
                for _, set in ipairs(control.sets) do
                    for _, name in ipairs(set) do
                        if not loaded[name] and C_AddOns.IsAddOnLoaded(name) then loaded[name] = true end
                    end
                end
                FuncProbeDB.run.loaded = {}
                for name in pairs(loaded) do table.insert(FuncProbeDB.run.loaded, name) end
                scheduleReload()
            end
        elseif watching() then
            scheduleReload()
        end
    end
end)

SLASH_FUNCPROBE1 = "/funcprobe"
SlashCmdList.FUNCPROBE = function(msg)
    if not active then
        print("|cff66ccffFunc Probe|r is off; turn it on in the addon list and reload.")
        return
    end
    msg = strtrim(msg or "")
    local focus = msg:match("^focus%s*(%S*)$")
    if focus then
        wipe(focusNames)
        FuncProbeDB.focus = {}
        if focus ~= "" then
            focusNames[focus] = true
            FuncProbeDB.focus[1] = focus
            print(("|cff66ccffFunc Probe|r timing everything inside %s."):format(focus))
        else
            print("|cff66ccffFunc Probe|r focus cleared.")
        end
        return
    end
    if msg == "stop" then
        FuncProbeDB.stopped = true
        print("|cff66ccffFunc Probe|r stopped reloading. /funcprobe watch to resume.")
        return
    elseif msg == "watch" then
        FuncProbeDB.stopped = nil
        if control.watch then
            scheduleReload()
        else
            print("|cff66ccffFunc Probe|r Control.lua has watch off; nothing to resume.")
        end
        return
    end
    local list = msg:match("^targets%s+(.+)$")
    if list then
        FuncProbeDB.targets = {}
        for name in list:gmatch("%S+") do table.insert(FuncProbeDB.targets, name) end
        print(("|cff66ccffFunc Probe|r will watch %s from the next login."):format(
            table.concat(FuncProbeDB.targets, ", ")))
        return
    end
    local add = msg:match("^add%s+(%S+)$")
    if add then
        FuncProbeDB.targets = FuncProbeDB.targets or {}
        table.insert(FuncProbeDB.targets, add)
        print(("|cff66ccffFunc Probe|r will watch %s from the next login."):format(add))
        return
    end
    for addon, t in pairs(targets) do
        local rows = {}
        for name, s in pairs(t.stats) do
            if s.slow > 0 then rows[#rows + 1] = { name = name, s = s } end
        end
        table.sort(rows, function(a, b) return a.s.slow > b.s.slow end)
        print(("|cff66ccffFunc Probe|r %s: %s, %d functions and scripts timed. Over %d ms:"):format(
            addon, t.loaded and "loaded" or "not loaded", t.wrapped, SLOW_MS))
        for i = 1, math.min(#rows, 6) do
            print(("  %s: %d times, worst %.1f ms"):format(rows[i].name, rows[i].s.slow, rows[i].s.max))
        end
    end
    print("|cff66ccffFunc Probe|r /reload to save the details.")
end
