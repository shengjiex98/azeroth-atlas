-- The Rosetta window: a sidebar with one tab per feature, the open tab's page, and a search over everything.
--
-- A tab definition:
--   key            also opens it with ns.Window.open(key); saved as the last tab
--   name           shown in the sidebar and above the page
--   icon           file name in Interface/Icons
--   settings       optional list of settings on the page, only for the search
--   build(page)    makes the page's frames, the first time the tab is opened
--   refresh(page)  optional, shows current data; runs when the page opens and on ns.Window.refresh(key)
--   search(add)    optional, calls add(title, detail, run, words, icon) for each thing on the page: run opens it,
--                  words is optional text to find it by besides the title, icon is optional text before the title
-- An optional feature puts the same table in its definition as `tab`; key and name default to the feature's. Its tab
-- exists only while the feature runs.
local _, ns = ...
local UI, U, Features = ns.UI, ns.U, ns.Features

local PREFIX = "|cff33ff99Rosetta|r "
local SIDEBAR, TOP, MARGIN, ITEM = 156, 44, 16, 26
local BOUNDS = { 800, 420, 1600, 1100 }
local MAX_RESULTS = 60

local Window = { bounds = BOUNDS }
ns.Window = Window

local tabs = {}              -- built-in tabs in the order they were added
local pages, buttons = {}, {} -- page by tab key, and the sidebar's button frames
local current                -- key of the open tab
local frame, body, heading, problem, sidebar, search, results

function Window.addTab(tab)
    tabs[#tabs + 1] = tab
end

-- The tabs that exist now: built-in, running features by name, then the plugins page.
local function visibleTabs()
    local list, last = {}, {}
    for _, tab in ipairs(tabs) do
        local target = tab.last and last or list
        target[#target + 1] = tab
    end
    for _, def in ipairs((Features.search())) do
        if def.tab and Features.isRunning(def) then
            def.tab.key, def.tab.name = def.tab.key or def.key, def.tab.name or def.name
            list[#list + 1] = def.tab
        end
    end
    for _, tab in ipairs(last) do list[#list + 1] = tab end
    return list
end

local function findTab(key)
    for _, tab in ipairs(visibleTabs()) do
        if tab.key == key then return tab end
    end
end

-- Pages ---------------------------------------------------------------------

-- A broken page must not take the window down with it.
local function run(page, fn)
    if not fn then return end
    local ok, err = pcall(fn, page)
    problem:SetText(ok and "" or "This page has an error: " .. tostring(err))
end

local function showPage(tab)
    if current and pages[current] then pages[current]:Hide() end
    current = tab.key
    RosettaDB.windowTab = current
    heading:SetText(tab.name)
    problem:SetText("")
    local page = pages[current]
    if page then
        page:Show()
    else
        page = CreateFrame("Frame", nil, body)
        page:SetAllPoints()
        pages[current] = page
        run(page, tab.build)
        if problem:GetText() ~= "" then return end
    end
    run(page, tab.refresh)
end

local function drawSidebar()
    local list = visibleTabs()
    local searching = results:IsShown()
    for i, tab in ipairs(list) do
        local button = buttons[i]
        if not button then
            button = CreateFrame("Button", nil, sidebar.child)
            button:SetHeight(ITEM)
            button.chosen = UI.fill(button, "chosen")
            UI.fill(button, "hover", "HIGHLIGHT")
            button.mark = UI.fill(button, "accent", "ARTWORK", true)
            button.mark:SetPoint("TOPLEFT")
            button.mark:SetPoint("BOTTOMLEFT")
            button.mark:SetWidth(2)
            button.icon = button:CreateTexture(nil, "ARTWORK")
            button.icon:SetSize(16, 16)
            button.icon:SetPoint("LEFT", 14, 0)
            button.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
            button.label = UI.text(button, "small")
            button.label:SetPoint("LEFT", button.icon, "RIGHT", 8, 0)
            button.label:SetPoint("RIGHT", -4, 0)
            button.label:SetWordWrap(false)
            button:SetScript("OnClick", function(self) Window.open(self.key) end)
            buttons[i] = button
        end
        button.key = tab.key
        button.label:SetText(tab.name)
        button.icon:SetTexture("Interface\\Icons\\" .. tab.icon)
        local chosen = tab.key == current and not searching
        button.chosen:SetShown(chosen)
        button.mark:SetShown(chosen)
        button:SetPoint("TOPLEFT", 0, -(i - 1) * ITEM)
        button:SetPoint("TOPRIGHT", 0, -(i - 1) * ITEM)
        button:Show()
    end
    for i = #list + 1, #buttons do buttons[i]:Hide() end
    sidebar.child:SetHeight(#list * ITEM)
end

-- Search --------------------------------------------------------------------

---Returns everything that has every word of the query, best match first.
function Window.find(query)
    local found, wanted = {}, strtrim(query):lower()
    local function adder(kind)
        return function(title, detail, action, words, icon)
            local name = title:lower()
            if not U.matches(name .. "\n" .. (words or ""):lower(), wanted) then return end
            local at = name:find(wanted, 1, true)
            local rank = name == wanted and 1 or at == 1 and 2 or at and 3 or 4
            found[#found + 1] = { (icon or "") .. title, UI.DIM .. kind .. "|r", UI.DIM .. detail .. "|r",
                rank = rank, order = #found, run = action }
        end
    end
    local list = visibleTabs()
    local addTab, addSetting, addPlugin = adder("Tab"), adder("Setting"), adder("Plugin")
    for _, tab in ipairs(list) do
        local function open() Window.open(tab.key) end
        addTab(tab.name, "", open)
        for _, setting in ipairs(tab.settings or {}) do addSetting(setting, tab.name, open, tab.name) end
    end
    for _, def in ipairs((Features.search())) do
        local function open() ns.openPlugin(def) end
        addPlugin(def.name, (Features.isOn(def) and "On. " or "Off, click to turn it on. ") .. def.description, open,
            def.description)
        for _, option in ipairs(def.options or {}) do addSetting(option.name, def.name, open, def.name) end
    end
    for _, tab in ipairs(list) do
        if tab.search then pcall(tab.search, adder(tab.name)) end
    end
    table.sort(found, function(a, b)
        if a.rank ~= b.rank then return a.rank < b.rank end
        return a.order < b.order
    end)
    for i = #found, MAX_RESULTS + 1, -1 do found[i] = nil end
    return found
end

local function pick(result)
    if not result then return end
    search:ClearFocus()
    result.run()
end

local function showResults(on)
    results:SetShown(on)
    body:SetShown(not on)
    problem:SetShown(not on)
end

local function searchChanged(text)
    if text:find("%S") then
        results.found = Window.find(text)
        showResults(true)
        results.list.set(results.found)
        heading:SetText(#results.found == 0 and "Nothing found" or "Search")
        drawSidebar()
    elseif results:IsShown() then
        Window.open(current)
    end
end

-- Window --------------------------------------------------------------------

local function build()
    frame = UI.window({
        name = "RosettaFrame", title = "Rosetta", width = 1000, height = 600, bounds = BOUNDS,
        position = "windowPosition", size = "windowSize", escape = true,
    })
    local side = CreateFrame("Frame", nil, frame)
    side:SetPoint("TOPLEFT")
    side:SetPoint("BOTTOMLEFT")
    side:SetWidth(SIDEBAR)
    UI.fill(side, "panel")
    UI.line(side, "RIGHT")
    sidebar = UI.scroll(side)
    sidebar:SetPoint("TOPLEFT", 0, -TOP)
    sidebar:SetPoint("BOTTOMRIGHT", -UI.BAR, 8)

    search = UI.input(frame, "Search tabs, plugins, settings, notes and items", searchChanged)
    search:SetPoint("TOPLEFT", SIDEBAR + MARGIN, -10)
    search:SetPoint("TOPRIGHT", -MARGIN - 28, -10)
    search:SetScript("OnEnterPressed", function() pick(results.found and results.found[1]) end)
    search:SetScript("OnEscapePressed", function(self)
        if self:GetText() == "" then return frame:Hide() end
        self:SetText("")
    end)

    heading = UI.text(frame, "large")
    heading:SetPoint("TOPLEFT", SIDEBAR + MARGIN, -TOP - 4)
    problem = UI.text(frame, "small")
    problem:SetPoint("BOTTOMLEFT", SIDEBAR + MARGIN, 4)
    problem:SetPoint("BOTTOMRIGHT", -MARGIN - 16, 4)
    problem:SetTextColor(1, 0.38, 0.38)

    -- The page starts at the heading's height, so a page can put its main controls at its top right.
    body = CreateFrame("Frame", nil, frame)
    results = CreateFrame("Frame", nil, frame)
    results:Hide()
    for _, area in ipairs({ body, results }) do
        area:SetPoint("TOPLEFT", SIDEBAR + MARGIN, -TOP)
        area:SetPoint("BOTTOMRIGHT", -MARGIN, 18)
    end
    results.list = UI.list(results, { { "Name", 250 }, { "Type", 90 }, { "Details" } }, { onClick = pick })
    results.list:SetPoint("TOPLEFT", 0, -34)
    results.list:SetPoint("BOTTOMRIGHT", -UI.BAR, 0)

    frame:HookScript("OnHide", function()
        search:ClearFocus()
        search:SetText("")
        showResults(false)
    end)
end

---Opens the window on a tab, or on the last one used. Returns nil when the tab does not exist now.
function Window.open(key)
    if not ns.record then
        print(PREFIX .. "Character data is still loading.")
        return
    end
    local tab = findTab(key or RosettaDB.windowTab)
    if not tab and key then return end
    if not frame then build() end
    frame:Show()
    frame:Raise()
    -- The client can report the emptied search box a frame later, so do not wait for it.
    showResults(false)
    search:SetText("")
    showPage(tab or tabs[1])
    drawSidebar()
    return pages[current]
end

function Window.close()
    if frame then frame:Hide() end
end

---For commands: opens a tab (the last one without a key), or closes the window when it already shows it.
---If the tab's feature is not running, opens its entry on the plugins page.
function Window.toggle(key)
    if frame and frame:IsShown() and (not key or key == current) and not results:IsShown() then return frame:Hide() end
    if Window.open(key) or not ns.record then return end
    local def = Features.get(key)
    print(PREFIX .. def.name .. " is off. Turn it on here.")
    ns.openPlugin(def)
end

---Whether the player sees this tab's page.
function Window.shows(key)
    return frame ~= nil and frame:IsShown() and current == key and body:IsShown()
end

---Updates a tab's page after its data changed. Does nothing while the page is not in view.
function Window.refresh(key)
    if Window.shows(key) then run(pages[key], findTab(key).refresh) end
end

---Adds and removes tabs when a feature starts or stops.
function Features.changed()
    if not frame then return end
    if not findTab(current) then showPage(tabs[1]) end
    drawSidebar()
end
