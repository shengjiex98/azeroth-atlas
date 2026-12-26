-- Loads the whole addon, opens every tab and checks the window. Run with lua5.1 from the repository root.
-- With a folder as the argument it also writes each view there as an HTML page.
local ADDON_PATH = "Interface/AddOns/Rosetta/"
local ui = dofile("tests/rosetta/wow_ui.lua")
local folder = arg[1]

local function eq(actual, expected, what)
    if actual ~= expected then
        error(("%s: expected %s, got %s"):format(what, tostring(expected), tostring(actual)), 2)
    end
end
local function has(text, fragment, what)
    assert(text:find(fragment, 1, true), ("%s: no %q in\n%s"):format(what, fragment, text))
end

-- Game stand-ins ------------------------------------------------------------

local clock = 0
local NOON = os.time({ year = 2026, month = 12, day = 26, hour = 12 })
function GetTime() return clock end
function time(t) return t and os.time(t) or NOON end
function date(format, t) return os.date(format, t or NOON) end
function debugprofilestop() return 0 end
function strtrim(s) return (s:gsub("^%s+", ""):gsub("%s+$", "")) end
function wipe(t) for k in pairs(t) do t[k] = nil end return t end
function InCombatLockdown() return false end
function IsControlKeyDown() return false end
function hooksecurefunc() end
function GetMoney() return 1234567 end
function UnitName() return "Jaina", "Proudmoore" end
function UnitCastingInfo() end
local said = {}
local realPrint = print
function print(text) said[#said + 1] = text end
SlashCmdList = {}
GameTooltip = { AddLine = function(self, text) self.text = self.text .. "\n" .. text end }
function GameTooltip:SetOwner() self.link, self.text, self.shown = nil, "", false end
function GameTooltip:Show() self.shown = true end
function GameTooltip:Hide() self.shown = false end
function GameTooltip:SetText(text) self.text = text end
local empty = {} -- item IDs without data
function GameTooltip:SetHyperlink(link)
    self.link = link
    self.lines = empty[tonumber(link:match("%d+"))] and 0 or 3
end
function GameTooltip:NumLines() return self.lines end
local cvars = {}
C_CVar = { GetCVar = function(name) return cvars[name] end }
local physical = { 1920, 1080 }
function GetPhysicalScreenSize() return physical[1], physical[2] end
local timers = {}
C_Timer = {
    After = function(_, fn) timers[#timers + 1] = fn end,
    NewTimer = function() return { Cancel = function() end } end,
    NewTicker = function() return { Cancel = function() end } end,
}
local loaded = { CraftProfit = true }
C_AddOns = {
    IsAddOnLoaded = function(name) return loaded[name] == true end,
    DoesAddOnExist = function() return false end,
    GetAddOnMetadata = function() return "1.0" end,
    GetNumAddOns = function() return 0 end,
}
local optionsPage
Settings = {
    RegisterCanvasLayoutCategory = function(panel) optionsPage = panel return panel end,
    RegisterAddOnCategory = function() end,
}
local entry
CraftProfit = {
    Shopping = { Add = function(_, _, _, name) entry = name end, Remove = function() entry = nil end },
    Calc = { Get = function() return {} end },
}
function PlaySound() end

local function itemDay(bought, paid, sold, got)
    return { bought = bought and { bought, -paid, 0 }, sold = sold and { sold, got, 0, got, 0 } }
end

local ns, F, spikes
local function login(on, saved)
    for _, f in ipairs(ui.frames) do f:Hide() end
    ns, UISpecialFrames, timers = {}, {}, {}
    RosettaDB = saved or { characters = {} }
    RosettaDB.features = RosettaDB.features or {}
    for line in io.lines(ADDON_PATH .. "Rosetta.toc") do
        local file = line:match("^(%S+%.lua)%s*$")
        if file then assert(loadfile(ADDON_PATH .. file))("Rosetta", ns) end
        if file == "Spikes.lua" then spikes = ui.frames[#ui.frames] end
    end
    ns.record = RosettaDB.characters.Jaina or { errors = {}, updated = { bags = NOON, bank = NOON } }
    RosettaDB.characters.Jaina, ns.charKey = ns.record, "Jaina"
    spikes.scripts.OnEvent(spikes, "PLAYER_LOGIN")
    F = ns.Features
    for _, def in ipairs((F.search())) do
        RosettaDB.features[def.key] = RosettaDB.features[def.key] or { on = on }
    end
    F.init(RosettaDB)
end

local function type_(input, text)
    input:SetText(text, true)
    ui.settle()
end
local function slash(text)
    SlashCmdList.ROSETTA(text)
    ui.settle()
end
local function click(label, inside)
    local button = assert(ui.button(label, inside), "no button " .. label)
    button:Click()
    ui.settle()
    return button
end
local function searchBox()
    local found
    ui.each(RosettaFrame, function(r)
        if r.kind == "EditBox" and r.parent == RosettaFrame then found = r end
    end)
    return found
end
local function line(text, inside)
    local found
    ui.each(inside or RosettaFrame, function(r)
        if r.line and (ui.plain(r.line[1]):gsub("^@@ ", "")) == text then found = r end
    end)
    return found
end

-- Everything visible must be inside its page, and controls next to each other must not overlap.
local function checkLayout(what)
    local problem = ui.text(RosettaFrame):match("This page has an error[^\n]*")
    assert(not problem, what .. ": " .. tostring(problem))
    local window, controls = ui.rect(RosettaFrame), {}
    ui.each(RosettaFrame, function(r)
        local box = ui.rect(r)
        assert(not box.missing, what .. ": something has no place: " .. tostring(r.text or r.kind))
        local scrolled, parent = false, r
        while parent do
            scrolled, parent = scrolled or parent.kind == "ScrollFrame", parent.parent
        end
        if scrolled then return end
        local name = r.text or r.label and r.label.text or r.kind
        assert(box[3] >= box[1] and box[4] >= box[2], what .. ": negative size: " .. name)
        assert(box[1] >= window[1] - 1 and box[3] <= window[3] + 1 and box[2] >= window[2] - 1 and box[4] <= window[4] + 1,
            what .. ": outside the window: " .. name)
        if (r.kind == "FontString" and r.text ~= "") or (r.label and r.scripts.OnClick) then
            controls[#controls + 1] = { r = r, box = box, name = name }
        end
    end)
    for i, a in ipairs(controls) do
        for j = i + 1, #controls do
            local b = controls[j]
            if a.r.parent ~= b.r and b.r.parent ~= a.r and a.box[1] < b.box[3] - 1 and b.box[1] < a.box[3] - 1
                and a.box[2] < b.box[4] - 1 and b.box[2] < a.box[4] - 1 then
                error(("%s: %q covers %q"):format(what, a.name, b.name))
            end
        end
    end
end
local function snap(name)
    checkLayout(name)
    if folder then ui.html(folder .. "/" .. name .. ".html") end
end

local ALL = { "Overview", "Bag check", "Journal", "Notes", "Route", "Spikes", "Craft Bell", "Ledger", "Shopping plan",
    "Plugins", "Options" }
local function sidebar()
    local out = {}
    ui.each(RosettaFrame, function(r)
        if r.kind == "Button" and r.icon then out[#out + 1] = r.label.text end
    end)
    return table.concat(out, ",")
end

-- Opening -------------------------------------------------------------------

login(false)
SlashCmdList.ROSETTA("")
eq(RosettaFrame.shown, true, "opens")
ui.settle()
eq(sidebar(), "Overview,Bag check,Journal,Notes,Route,Spikes,Plugins,Options", "no tabs for plugins that are off")
eq(UISpecialFrames[1], "RosettaFrame", "Esc closes it")
has(ui.text(RosettaFrame), "/rs export", "commands are listed")
local count = #ui.frames
for _, tab in ipairs({ "Bag check", "Journal", "Notes", "Route", "Plugins", "Options", "Overview" }) do
    click(tab)
    checkLayout("all off, " .. tab)
end
count = #ui.frames
for _, tab in ipairs({ "Notes", "Plugins", "Overview" }) do click(tab) end
eq(#ui.frames, count, "pages are built once")
slash("")
eq(RosettaFrame.shown, false, "the bare command closes it")
slash("ledger")
has(said[#said], "Ledger is off", "says that the plugin is off")
has(ui.text(RosettaFrame), "1 of", "and shows it on the plugins page")

-- Turning a plugin on and off changes the tabs at once.
local function checkOf(name)
    local found
    ui.each(RosettaFrame, function(r)
        if r.kind == "Frame" and r.def and r.def.name == name then found = r.check end
    end)
    return assert(found, name)
end
checkOf("Ledger"):Click()
eq(sidebar(), "Overview,Bag check,Journal,Notes,Route,Spikes,Ledger,Plugins,Options", "tab appears")
click("Ledger", RosettaFrame)
has(ui.text(RosettaFrame), "Nothing recorded in this period yet.", "empty ledger")
click("Plugins")
F.set(F.get("ledger"), false)
eq(sidebar(), "Overview,Bag check,Journal,Notes,Route,Spikes,Plugins,Options", "tab goes")
F.set(F.get("ledger"), true)
slash("ledger")
F.set(F.get("ledger"), false)
eq(RosettaDB.windowTab, "overview", "a tab that goes while open leaves the first one")
ui.escape()
eq(RosettaFrame.shown, false, "Esc closes the window")

-- Data ----------------------------------------------------------------------

local long = "Pattern: Robe of the Extremely Long Item Name That Does Not Fit"
local saved = { characters = {
    Jaina = { errors = {}, updated = { bags = NOON, bank = NOON }, ledger = {
        name = "Jaina Proudmoore", start = 1000000, last = 1234567, untracked = 0,
        days = {
            ["2026-12-26"] = { auction = { 420000, 152340 }, vendor = { 5230, 1800 }, repairs = { 0, 940 },
                quests = { 12000, 0 }, transfer = { 0, 50000 } },
            ["2026-12-24"] = { auction = { 0, 96000 }, loot = { 3120, 0 } },
        },
        entries = {
            { NOON - 180000, "auction", -96000, nil, 4306, 40, "bought" },
            { NOON - 9000, "repairs", -940 }, { NOON - 8000, "quests", 12000, "The Missing Diplomat" },
            { NOON - 4000, "auction", 420000, nil, 10050, 4, "sold" },
            { NOON - 600, "vendor", 5230, nil, 2589, 7, "vendorSold" },
            { NOON - 60, "auction", -152340, nil, 4306, 60, "bought" },
        },
        items = {
            ["2026-12-26"] = { [4306] = itemDay(60, 152340), [10050] = itemDay(nil, nil, 4, 420000),
                [2589] = { vendorSold = { 7, 5230, 0 } }, [3371] = { vendorBought = { 90, -1800, 0 } },
                ["Bolt of Mageweave"] = { sold = { 0, 9000, 1 } },
                ["Shadowgem"] = { sold = { 88, 44801, 0, 33264, 1663 } } },
            ["2026-12-24"] = { [4306] = itemDay(40, 96000), [14466] = itemDay(1, 3500) },
        },
    } },
    Thrall = { errors = {}, ledger = { name = "Thrall", untracked = 0, days = {}, entries = {},
        items = { ["2026-12-25"] = { [4306] = itemDay(20, 40000) } } } },
}, ledgerItems = { ["Silk Cloth"] = 4306, ["Mooncloth Bag"] = 10050, ["Linen Cloth"] = 2589, ["Empty Vial"] = 3371,
    [long] = 14466 },
    notes = { nextId = 3, selected = 1, list = {
        { id = 1, text = "Tailoring plan\nBuy silk until 60 bolts\nThen Mageweave", created = NOON, updated = NOON },
        { id = 2, text = "Raid list", created = NOON, updated = NOON - 5 },
    } } }
for i = 1, 60 do
    saved.ledgerItems["Reagent " .. i] = 20000 + i
    saved.characters.Jaina.ledger.items["2026-12-24"][20000 + i] = itemDay(i, i * 137)
end
local ICONS = { [4306] = "inv_fabric_silk_01", [10050] = "inv_misc_bag_08", [2589] = "inv_fabric_linen_01",
    [3371] = "inv_drink_06", [14466] = "inv_scroll_03" }
C_Item = { GetItemInfo = function(id)
    for name, known in pairs(saved.ledgerItems) do if known == id then return name end end
end, GetItemIconByID = function(id) return ICONS[id] or "inv_misc_gem_01" end }
login(true, saved)
slash("")
eq(sidebar(), table.concat(ALL, ","), "a tab for every running plugin that has one")
for _, tab in ipairs(ALL) do
    click(tab)
    snap((tab:lower():gsub(" ", "_")))
end

-- Ledger --------------------------------------------------------------------

local function filterBox()
    local found
    ui.each(RosettaFrame, function(r)
        if r.kind == "EditBox" and r.parent ~= RosettaFrame then found = r end
    end)
    return found
end
local function cells(name)
    type_(filterBox(), name)
    local row = assert(line(name), "no line " .. name)
    local out = {}
    for i = 2, #row.line do out[#out + 1] = (ui.plain(row.line[i]):gsub("@@", "")) end
    type_(filterBox(), "")
    return table.concat(out, " / ")
end
click("Ledger")
eq(cells("Silk Cloth"), "100 / 24 83 / 24 83 /  /  /  / -24 83", "bought: count, total, average and net")
eq(cells("Mooncloth Bag"), " /  /  / 4 / 42 / 10 50 / +42", "sold")
eq(cells("Shadowgem"), " /  /  / 88 / 3 32 64 / 3 78 / +4 48 1", "the average is of the price, the net is the money")
eq(cells("Bolt of Mageweave"), " /  /  / ? / 90 /  / +90", "an unknown count has no average")
click("Today")
eq(cells("Silk Cloth"), "60 / 15 23 / 25 39 /  /  /  / -15 23", "period")
click("All")
click("This character")
eq(cells("Silk Cloth"), "120 / 28 83 / 24 3 /  /  /  / -28 83", "all characters")

-- The longest list only has frames for the rows in view.
local rows = 0
ui.each(RosettaFrame, function(r) if r.line then rows = rows + 1 end end)
assert(rows > 10 and rows < 30, "rows in view: " .. rows)
local function firstLine()
    local top
    ui.each(RosettaFrame, function(r)
        if r.line and (not top or ui.rect(r)[2] < ui.rect(top)[2]) then top = r end
    end)
    return top.line.name
end
eq(firstLine(), "Silk Cloth", "sorted by money paid")
local function title(text)
    local label
    ui.each(RosettaFrame, function(r) if r.text == text and r.kind == "FontString" then label = label or r end end)
    ui.each(RosettaFrame, function(r)
        if r.kind == "Button" and r.points[1] and r.points[1].target == label then r:Click() end
    end)
end
title("Item")
eq(firstLine(), "Bolt of Mageweave", "sorted by name")
title("Item")
eq(firstLine(), "Silk Cloth", "and back")
title("Sold for")
eq(firstLine(), "Mooncloth Bag", "sorted by money got")
local list = line("Mooncloth Bag").parent
list.scripts.OnMouseWheel(list, -1)
assert(firstLine() ~= "Mooncloth Bag", "scrolls")
type_(filterBox(), "silk")
eq(firstLine(), "Silk Cloth", "filter")
local row = line("Silk Cloth")
row.scripts.OnEnter(row)
eq(GameTooltip.link, "item:4306", "item tooltip")
empty[4306] = true
row.scripts.OnEnter(row)
eq(GameTooltip.text, "Silk Cloth", "an item without data shows its name")
empty[4306] = nil
ns.ledger.changed()
eq(GameTooltip.link .. GameTooltip.text, "item:4306", "and its tooltip once the ledger is drawn again")
row.scripts.OnLeave(row)
ns.ledger.changed()
eq(GameTooltip.shown, false, "no tooltip after the mouse left")
type_(filterBox(), "shadowgem")
row = line("Shadowgem")
row.scripts.OnEnter(row)
has(GameTooltip.text, "Shadowgem\nRosetta does not know which item this is yet", "a name without an ID")
row.scripts.OnLeave(row)
row:Click()
ui.settle()
local sales = ui.text(RosettaFrame):gsub("@@", "")
has(sales, "Auction house cut", "the cut")
has(sales, "-16 63", "and its amount")
has(sales, "Deposit returned, payment not recorded", "a deposit that was never paid in the ledger")
has(sales, "Sold 88 for 3 32 64, 3 78 each.   Net +4 48 1, including 1 32 of returned deposits whose payment was not recorded", "totals")
snap("ledger_sale")
click("Back")
type_(filterBox(), "silk")
row = line("Silk Cloth")
row:Click()
ui.settle()
local history = ui.text(RosettaFrame)
has(history, "2026-12-24", "history has each day")
has(history, "Thrall", "and each character")
has((history:gsub("@@", "")), "Bought 120 for 28 83 40, 24 3 each.   Net -28 83 40", "and the totals")
snap("ledger_history")
click("Back")
type_(filterBox(), "")
click("Categories")
has(ui.text(RosettaFrame), "Repairs", "categories")
snap("ledger_categories")
click("Recent")
has(ui.text(RosettaFrame), "The Missing Diplomat", "recent changes")
snap("ledger_recent")

-- Search --------------------------------------------------------------------

local function find(text)
    type_(searchBox(), text)
    local out = {}
    ui.each(RosettaFrame, function(r)
        if r.line then out[#out + 1] = ui.plain(r.line[1]):gsub("^@@ ", "") .. " (" .. ui.plain(r.line[2]) .. ")" end
    end)
    return table.concat(out, ", ")
end
eq(find("ledger"), "Ledger (Tab), Ledger (Plugin)", "tab first, then the plugin")
eq(find("silk clo"), "Silk Cloth (Ledger)", "ledger items")
snap("search")
searchBox().scripts.OnEnterPressed(searchBox())
ui.settle()
has(ui.text(RosettaFrame), "2026-12-25", "Enter opens the item's history")
eq(searchBox():GetText(), "", "the search is done")
eq(find("mageweave bolts"), "Tailoring plan (Notes)", "text of notes")
eq(find("tracker lock"), "Route tracker lock (Setting)", "settings")
assert(find("ahdb"):find("AHDB -> CraftProfit price source (Plugin)", 1, true), "plugins that are off")
line("AHDB -> CraftProfit price source"):Click()
ui.settle()
has(ui.text(RosettaFrame), "Needs AuctionDB", "opens its entry")
eq(find("zzz"), "", "nothing")
has(ui.text(RosettaFrame), "Nothing found", "says so")
ui.focus = searchBox()
ui.escape()
eq(RosettaFrame.shown, true, "Esc first clears the search")
ui.escape()
eq(RosettaFrame.shown, false, "then closes the window")

-- Notes, in the tab and in their own window ---------------------------------

slash("note")
local function noteEditor(inside)
    local found
    ui.each(inside, function(r) if r.kind == "EditBox" and r.multiline then found = r end end)
    return found
end
local editor = noteEditor(RosettaFrame)
type_(editor, "Changed")
eq(RosettaDB.notes.list[1].text, "Changed", "typing saves")
click("Open in own window")
eq(noteEditor(RosettaFrame), nil, "the editor moved out")
eq(noteEditor(RosettaNotesFrame), editor, "to the pop-out")
checkLayout("notes popped out")
ui.escape()
eq(RosettaFrame.shown, false, "Esc closes the window")
eq(RosettaNotesFrame.shown, true, "but not the pop-out")
slash("note more")
eq(editor:GetText(), "Changed\nmore", "a note added by command shows up")
slash("note")
click("Bring back")
eq(noteEditor(RosettaFrame), editor, "back in the tab")
eq(RosettaNotesFrame.shown, false, "pop-out closed")

-- Route ---------------------------------------------------------------------

slash("route")
type_(noteEditor(RosettaFrame), "nonsense")
click("Load")
has(ui.text(RosettaFrame), "Not a Rosetta route", "error")
type_(noteEditor(RosettaFrame), "RSR1 Farholde\n- | Fly there\n> Mind the harpies\n- | Talk to Demar")
click("Load")
eq(RosettaRouteFrame.shown, true, "loading a route shows the tracker")
has(ui.text(RosettaRouteFrame), "Mind the harpies", "with the step's details")
has(ui.text(RosettaFrame), "Farholde   step 1/2", "status in the tab")
snap("route_loaded")
click("Next", RosettaRouteFrame)
has(ui.text(RosettaFrame), "step 2/2", "the tab follows")
ui.escape()
eq(RosettaRouteFrame.shown, true, "Esc keeps the tracker")
slash("route track")
eq(RosettaRouteFrame.shown, false, "command hides it")

-- Other pages ---------------------------------------------------------------

slash("shop")
type_(noteEditor(RosettaFrame), "RSL1 Alchemy\n765 56")
click("Send")
eq(entry, "Plan: Alchemy", "sent")
has(ui.text(RosettaFrame), "Current plan: Alchemy (1 items)", "shown")
slash("bell")
click("Test the alert")
has(ui.text(RosettaFrame), "this is a test", "last alert")
ns.showSummaryExport("RSJ1.abc")
ui.settle()
snap("export")
eq(ui.focus and ui.focus:GetText(), "RSJ1.abc", "the export is ready to copy")
ui.escape()
eq(RosettaFrame.shown, false, "Esc closes it from a text box")
optionsPage:SetParent(UIParent)
optionsPage:SetAllPoints()
click("Open Rosetta", optionsPage)
eq(RosettaFrame.shown, true, "the options page opens the window")

-- A page with an error keeps the rest usable.
F.get("craftBell").tab.refresh = function() error("broken page") end
slash("bell")
has(ui.text(RosettaFrame), "broken page", "error is shown")
click("Overview")
assert(not ui.text(RosettaFrame):find("broken page", 1, true), "and gone on the next tab")

-- No work while hidden.
local calls, report = 0, ns.ledger.report
ns.ledger.report = function(...) calls = calls + 1 return report(...) end
ns.ledger.changed()
eq(calls, 0, "another tab is open")
slash("ledger")
eq(calls, 1, "opened")
ns.ledger.changed()
eq(calls, 2, "updates in view")
slash("ledger")
eq(RosettaFrame.shown, false, "the command toggles its tab")
ns.ledger.changed()
eq(calls, 2, "hidden")

-- Sizes ---------------------------------------------------------------------

eq(RosettaDB.windowTab, "ledger", "last tab is saved")
for _, screen in ipairs({ { 1365, 768 }, { 1024, 768 }, { 2130, 1200 }, { 1067, 600 } }) do
    ui.width, ui.height = screen[1], screen[2]
    for _, size in ipairs({ { 800, 420 }, { 1600, 1100 }, { 5, 5 } }) do
        saved.windowSize = { w = size[1], h = size[2] }
        login(true, saved)
        slash("")
        local box = ui.rect(RosettaFrame)
        assert(box[3] - box[1] <= ui.width and box[4] - box[2] <= ui.height, "fits the screen")
        for _, tab in ipairs(ALL) do
            click(tab)
            checkLayout(("%s at %dx%d"):format(tab, size[1], size[2]))
        end
    end
end
saved.windowSize = nil
login(true, saved)
slash("")
RosettaFrame.scripts.OnDragStart(RosettaFrame)
RosettaFrame.scripts.OnDragStop(RosettaFrame)
eq(type(RosettaDB.windowPosition), "table", "position is saved")
eq(RosettaDB.windowSize, nil, "moving does not save a size")
RosettaFrame.grip.scripts.OnMouseDown(RosettaFrame.grip, "LeftButton")
RosettaFrame:SetSize(900, 500)
RosettaFrame.grip.scripts.OnMouseUp(RosettaFrame.grip)
assert(math.abs(RosettaDB.windowSize.w - 900) < 0.01, "resizing does")

-- Scale ---------------------------------------------------------------------

local function near(actual, expected, what)
    assert(math.abs(actual - expected) < 0.01, ("%s: expected %s, got %s"):format(what, expected, actual))
end
-- UIParent is 768 units high at scale 1, whatever the screen is.
local function gameScale(scale)
    ui.scale, ui.width, ui.height = scale, 1365 / scale, 768 / scale
    UIParent:SetSize(ui.width, ui.height)
end
local function gameEvent(event, ...)
    for _, f in ipairs(ui.frames) do
        if f.events[event] and f.scripts.OnEvent then f.scripts.OnEvent(f, event, ...) end
    end
    local due = timers
    timers = {}
    for _, fn in ipairs(due) do fn() end
    ui.settle()
end
local function size(frame) return frame:GetEffectiveScale() end
local function now() return ui.text(RosettaFrame):match("Now (%d+)%%") end

physical, saved.scales, saved.windowPosition = { 3840, 2160 }, nil, { x = 100, y = -50 }
cvars.userFontScale = "1.1429"
gameScale(0.85)
login(true, saved)
slash("")
click("Options")
snap("options")
near(size(RosettaFrame), 1.15 * 1.1429 * 0.85, "follows the game's UI scale and text size")
eq(now(), "100", "normal size")
local center = { ui.rect(RosettaFrame)[1] + ui.rect(RosettaFrame)[3], ui.rect(RosettaFrame)[2] + ui.rect(RosettaFrame)[4] }
click("120%")
near(size(RosettaFrame), 1.2 * 1.15 * 1.1429 * 0.85, "larger")
near(ui.rect(RosettaFrame)[1] + ui.rect(RosettaFrame)[3], center[1], "in the same place")
near(ui.rect(RosettaFrame)[2] + ui.rect(RosettaFrame)[4], center[2], "in the same height")
eq(RosettaDB.scales["3840x2160"].percent, 120, "saved for this screen")
RosettaFrame.scripts.OnDragStart(RosettaFrame)
RosettaFrame.scripts.OnDragStop(RosettaFrame)
near(RosettaDB.windowPosition.x, 100, "a place in units of the screen")
near(RosettaDB.windowPosition.y, -50, "both ways")
click("100%")

local before = size(RosettaFrame)
local function matchBox()
    local found
    ui.each(RosettaFrame, function(r) if r.kind == "CheckButton" then found = r end end)
    return found
end
eq(matchBox():GetChecked(), true, "matches the game at first")
matchBox():Click()
near(size(RosettaFrame), before, "turning it off changes nothing")
gameScale(0.65)
gameEvent("UI_SCALE_CHANGED")
near(size(RosettaFrame), before, "the size stays")
cvars.userFontScale = "1"
gameEvent("CVAR_UPDATE", "userFontScale", "1")
near(size(RosettaFrame), before, "also with another text size")
matchBox():Click()
assert(math.abs(size(RosettaFrame) / before - 1) < 0.005, "turning it on changes nothing")
click("100%")
near(size(RosettaFrame), 1.15 * 0.65, "follows again")
gameScale(1)
gameEvent("UI_SCALE_CHANGED")
near(size(RosettaFrame), 1.15, "at once")
cvars.userFontScale = "1.2"
gameEvent("CVAR_UPDATE", "userFontScale", "1.2")
near(size(RosettaFrame), 1.15 * 1.2, "text size too")

eq(ui.button("200%", RosettaFrame):IsEnabled(), false, "a size that does not fit cannot be chosen")
has(ui.text(RosettaFrame), "Grey sizes do not fit the screen", "with the reason")
slash("route track")
near(size(RosettaRouteFrame), size(RosettaFrame), "the tracker has the same scale")
slash("route track")
physical = { 2560, 1600 }
gameEvent("DISPLAY_SIZE_CHANGED")
slash("options")
RosettaDB.scales["2560x1600"].percent = 90
physical = { 3840, 2160 }
gameEvent("DISPLAY_SIZE_CHANGED")
eq(RosettaDB.scales["3840x2160"].percent .. " " .. RosettaDB.scales["2560x1600"].percent, "100 90", "each screen has its own")

-- Every page at every size the game and Rosetta allow.
for _, scale in ipairs({ 0.65, 0.85, 1.15 }) do
    gameScale(scale)
    for _, percent in ipairs({ 80, 100, 150, 200 }) do
        for _, width in ipairs({ 807, 1600 }) do
            saved.windowSize, saved.scales = { w = width, h = 547 }, { ["3840x2160"] = { percent = percent } }
            login(true, saved)
            slash("")
            local place = ui.rect(RosettaFrame)
            assert(place[3] - place[1] <= ui.width + 1 and place[4] - place[2] <= ui.height + 1, "fits the screen")
            for _, tab in ipairs(ALL) do
                click(tab)
                checkLayout(("%s at %d%%, UI scale %s, width %d"):format(tab, percent, scale, width))
            end
        end
    end
end

-- A 4K television with larger text.
gameScale(0.85)
cvars.userFontScale = "1.1429"
for _, width in ipairs({ 807, 1000 }) do
    saved.windowSize, saved.scales = { w = width, h = 547 }, nil
    login(true, saved)
    slash("ledger")
    snap("scaled_ledger_" .. width)
    local cells = line("Silk Cloth").cells
    eq(cells[3]:IsShown(), width == 1000, "only wide lists have the totals")
    assert(cells[1]:GetWidth() > 230, "room for names: " .. cells[1]:GetWidth())
end

realPrint("window tests passed")
