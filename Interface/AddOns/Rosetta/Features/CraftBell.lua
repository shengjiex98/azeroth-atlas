-- Rings and flashes the taskbar icon when a run of crafting ends. It only watches; it never crafts.
local _, ns = ...

local MIN_RUN = 10 -- seconds; the player is probably still at the keyboard after a shorter run
local GAP = 2.5    -- seconds without a new craft before the run counts as over
local RINGS, RING_EVERY = 3, 1.5

local run     -- { startedAt, stoppedAt, crafts, name, spellID, open } while crafting
local waiting -- timer that ends the run unless another craft starts
local ringer  -- ticker for the remaining rings
local lastError, lastErrorAt
local lastAlert

-- The client can hide some values from addons; treat those as missing.
local function plain(v)
    if issecretvalue and issecretvalue(v) then return nil end
    return v
end

local function cancel(timer)
    if timer then timer:Cancel() end
end

local function ring()
    PlaySound(SOUNDKIT and SOUNDKIT.READY_CHECK or 8960, "Master")
end

local function alert(text)
    print("|cff33ff99Rosetta|r Craft Bell: " .. text)
    lastAlert = date("%H:%M") .. "  " .. text
    ns.Window.refresh("craftBell")
    if FlashClientIcon then FlashClientIcon() end
    cancel(ringer)
    ring()
    ringer = C_Timer.NewTicker(RING_EVERY, ring, RINGS - 1)
end

---Returns the name of the craft being cast, and whether the player is casting one.
local function currentCraft()
    local name, _, _, _, _, isTradeSkill = UnitCastingInfo("player")
    return plain(name), plain(isTradeSkill) == true
end

local function endRun()
    -- A failed key press during a craft also starts the wait.
    local _, crafting = currentCraft()
    if not run or crafting then return end
    local ended = run
    run = nil
    ns.Window.refresh("craftBell")
    if ended.stoppedAt - ended.startedAt < MIN_RUN then return end
    local text = ("crafting stopped after %d x %s."):format(ended.crafts, ended.name or "craft")
    if lastError and lastErrorAt >= ended.stoppedAt - 1 then
        text = text .. " The game said: " .. lastError
    end
    alert(text)
end

local function onCastStart(spellID)
    local name, crafting = currentCraft()
    if not crafting then return end
    cancel(waiting)
    run = run or { startedAt = GetTime(), crafts = 0 }
    run.name, run.spellID, run.open = name, spellID, true
    ns.Window.refresh("craftBell")
end

local function onCastEnd(event, spellID)
    -- Other spells must not extend the run or delay its end.
    if not run or spellID ~= run.spellID then return end
    if event == "UNIT_SPELLCAST_SUCCEEDED" and run.open then
        run.crafts, run.open = run.crafts + 1, false
    end
    run.stoppedAt = GetTime()
    cancel(waiting)
    waiting = C_Timer.NewTimer(GAP, endRun)
end

local frame = CreateFrame("Frame")
frame:SetScript("OnEvent", function(_, event, ...)
    if event == "UI_ERROR_MESSAGE" then
        local _, message = ...
        lastError, lastErrorAt = plain(message), GetTime()
    elseif event == "PLAYER_CAMPING" then
        if run then alert("the game is about to log you out.") end
    else
        local _, _, spellID = ...
        spellID = plain(spellID)
        if event == "UNIT_SPELLCAST_START" then onCastStart(spellID) else onCastEnd(event, spellID) end
    end
end)

local function test()
    alert("this is a test.")
end

ns.addCommand("bell", "[test]", "opens Craft Bell, or plays its alert.", function(args)
    if args:lower():find("test", 1, true) then test() else ns.Window.toggle("craftBell") end
end)

ns.Features.register({
    key = "craftBell",
    name = "Craft Bell",
    description = "Rings three times and flashes the taskbar icon when crafting stops for any reason, or when the "
        .. "game starts to log you out while you craft. Runs under 10 seconds stay silent. "
        .. "/rs bell test plays the alert.",
    tab = {
        icon = "INV_Misc_Bell_01",
        build = function(page)
            local UI = ns.UI
            local button = UI.button(page, "Test the alert", test)
            button:SetPoint("TOPRIGHT")
            page.status = UI.text(page, "normal")
            UI.across(page.status, -42)
            page.last = UI.text(page, "small", "dim")
            UI.across(page.last, -64)
            local about = UI.text(page, "small", "dim")
            UI.across(about, -96)
            about:SetSpacing(4)
            about:SetText("Rings three times and flashes the taskbar icon when a run of at least 10 seconds of crafting "
                .. "stops.\nTo hear it while another window is in front, turn on Sound in Background in the game's audio "
                .. "options.")
        end,
        refresh = function(page)
            page.status:SetText(run and "Crafting " .. (run.name or "") or "Waiting for you to craft")
            page.last:SetText("Last alert: " .. (lastAlert or "none since login or /reload"))
        end,
    },
    enable = function()
        frame:RegisterEvent("UI_ERROR_MESSAGE")
        -- Unknown event names raise errors on this client.
        pcall(frame.RegisterEvent, frame, "PLAYER_CAMPING")
        for _, event in ipairs({ "START", "STOP", "SUCCEEDED", "FAILED", "INTERRUPTED" }) do
            frame:RegisterUnitEvent("UNIT_SPELLCAST_" .. event, "player")
        end
    end,
    disable = function()
        frame:UnregisterAllEvents()
        cancel(waiting)
        cancel(ringer)
        run, lastError = nil, nil
    end,
})
