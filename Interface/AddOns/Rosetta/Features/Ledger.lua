-- Records every change of the character's money by category and shows it in a window.
--
-- Saved per character in RosettaDB.characters[key].ledger:
--   name       full character name, to recognize mail between the player's own characters
--   start      money when recording first began
--   last       money after the last recorded change
--   untracked  sum of changes made while the ledger was not recording
--   days       ["YYYY-MM-DD"][category] = { money in, money out }; every total comes from here
--   entries    the latest changes for the list, oldest first: { time, category, amount, note, item, count, action }
--   errors     [game function] = last error while reading what a click did
--   items      ["YYYY-MM-DD"][item][action] = { count, money, unknown, gross, cut }; money is signed, unknown counts
--              the changes without a known count, gross and cut are for auction sales
-- LedgerItems.lua adds more. An item is an item ID, or a name while the ID is not known.
-- start + all days + untracked always equals last. Items only repeat money that is also in days, so what a category
-- has beyond its items is money without a known item.
local _, ns = ...
local U = ns.U

local MAX_ENTRIES = 500 -- per character; trimming them does not change any total
local LINGER = 1        -- seconds a payment can arrive after its window closed
local CUE_WINDOW = 1.5  -- seconds between looting or a quest turn-in and its money, in either order
local EXPECT_WINDOW = 10 -- seconds a click's exact amount stays expected

local ledger = {}
ns.ledger = ledger

local CATEGORIES = {
    { "auction", "Auction house" }, { "vendor", "Vendor" }, { "repairs", "Repairs" }, { "training", "Training" },
    { "mail", "Mail" }, { "quests", "Quests" }, { "loot", "Loot" }, { "flights", "Flights" }, { "trade", "Trade" },
    { "other", "Other" }, { "transfer", "Transfer" },
}
local NAMES = {}
for _, category in ipairs(CATEGORIES) do NAMES[category[1]] = category[2] end

local WINDOWS = {
    MERCHANT_SHOW = { "vendor", "MerchantFrame", "MERCHANT_CLOSED" },
    AUCTION_HOUSE_SHOW = { "auction", "AuctionHouseFrame", "AUCTION_HOUSE_CLOSED" },
    TRAINER_SHOW = { "training", "ClassTrainerFrame", "TRAINER_CLOSED" },
    MAIL_SHOW = { "mail", "MailFrame", "MAIL_CLOSED" },
    TRADE_SHOW = { "trade", "TradeFrame", "TRADE_CLOSED" },
}

local book                      -- this character's saved ledger
local active, hooked = false, false
local current, closedAt         -- last opened window, and when it closed
local cues, expected = {}, {}   -- time-based and exact-amount reasons for the next change
local undecided = {}            -- changes waiting for a cue
local refresh                   -- redraws the window, if there is one

-- Recording -----------------------------------------------------------------

local function day(t)
    return date("%Y-%m-%d", t)
end

local function dayTable(name, at, key)
    local days = book[name]
    local date = day(at)
    days[date] = days[date] or {}
    days[date][key] = days[date][key] or {}
    return days[date][key]
end

---Adds to an item's totals. The money must also be saved, or cancel out, or items and categories stop agreeing.
function ledger.addItem(at, item, action, money, count, gross, cut)
    local actions = dayTable("items", at, item)
    local totals = actions[action] or { 0, 0, 0 }
    actions[action] = totals
    totals[1], totals[2] = totals[1] + (count or 0), totals[2] + money
    if not count then totals[3] = totals[3] + 1 end
    if gross then totals[4], totals[5] = (totals[4] or 0) + gross, (totals[5] or 0) + (cut or 0) end
end

-- details, all optional: note, item, action, count, gross, cut, and saved() to run afterwards.
local function save(category, amount, at, details)
    details = details or {}
    local totals = dayTable("days", at, category)
    local side = amount > 0 and 1 or 2
    totals[1], totals[2] = totals[1] or 0, totals[2] or 0
    totals[side] = totals[side] + math.abs(amount)
    if details.item then
        ledger.addItem(at, details.item, details.action, amount, details.count, details.gross, details.cut)
    end
    book.entries[#book.entries + 1] = { at, category, amount, details.note, details.item, details.count, details.action }
    if #book.entries > MAX_ENTRIES then table.remove(book.entries, 1) end
    if details.saved then details.saved(amount, at) end
end

-- Files the changes that have waited long enough for a cue, or all of them.
local function decide(all)
    while undecided[1] and (all or GetTime() - undecided[1].clock >= CUE_WINDOW) do
        local change = table.remove(undecided, 1)
        local category, note = "other", nil
        if change.amount > 0 then
            for _, name in ipairs({ "quests", "loot" }) do
                local cue = cues[name]
                if cue and math.abs(cue.at - change.clock) <= CUE_WINDOW then
                    category, note = name, cue.note
                    break
                end
            end
        end
        save(category, change.amount, change.at, { note = note })
    end
    refresh()
end

local function openWindow()
    if not current then return end
    if closedAt then return GetTime() - closedAt <= LINGER and current[1] or nil end
    -- The close event can be missed, so an open window must also be visible.
    local frame = _G[current[2]]
    return (not frame or frame:IsShown()) and current[1] or nil
end

---Tells the ledger why money is about to change. The reason has category, amount and the details of save().
---loose: the amount can differ (or is missing), so match any change of the right sign when nothing else fits.
---"less" allows only a smaller change than the amount.
function ledger.expect(reason)
    reason.at = GetTime()
    expected[#expected + 1] = reason
end

---Drops expected changes that will not come, for example a failed purchase.
function ledger.unexpect(test)
    for i = #expected, 1, -1 do
        if test(expected[i]) then table.remove(expected, i) end
    end
end

local function takeRange(first, last)
    local taken = {}
    for _ = first, last do taken[#taken + 1] = table.remove(expected, first) end
    return taken
end

-- Returns the reasons that explain exactly this amount: one, or several in a row that arrived as one change.
local function takeExpected(amount)
    local now = GetTime()
    ledger.unexpect(function(reason) return now - reason.at > EXPECT_WINDOW end)
    for i, reason in ipairs(expected) do
        if reason.amount == amount then return takeRange(i, i) end
    end
    for first = 1, #expected do
        local sum = 0
        for last = first, #expected do
            if not expected[last].amount then break end
            sum = sum + expected[last].amount
            if last > first and sum == amount then return takeRange(first, last) end
        end
    end
    local found
    for i, reason in ipairs(expected) do
        if reason.loose and (reason.sign or reason.amount) * amount > 0
            and (reason.loose ~= "less" or math.abs(amount) < math.abs(reason.amount)) then
            if found then return end -- two candidates: do not guess
            found = i
        end
    end
    return found and takeRange(found, found)
end

local function classify(amount)
    if amount < 0 and cues.flights and GetTime() - cues.flights.at <= EXPECT_WINDOW then
        cues.flights = nil
        return "flights"
    end
    local window = openWindow()
    if window == "vendor" and amount < 0 and U.get(InRepairMode) then return "repairs" end
    return window
end

local function moneyChanged()
    local money = U.get(GetMoney)
    if not money then return end
    local amount = money - book.last
    if amount == 0 then return end
    book.last = money
    local sent = cues.sent
    if sent and -amount >= sent.money and GetTime() - sent.at <= EXPECT_WINDOW and openWindow() == "mail" then
        cues.sent = nil
        save("transfer", -sent.money, time(), { note = sent.note })
        if amount + sent.money ~= 0 then save("mail", amount + sent.money, time(), { note = "Postage" }) end
        return refresh()
    end
    local reasons = takeExpected(amount)
    if reasons then
        for _, reason in ipairs(reasons) do
            save(reason.category, #reasons == 1 and amount or reason.amount, time(), reason)
        end
        return refresh()
    end
    local category = classify(amount)
    if category then
        save(category, amount, time())
        return refresh()
    end
    undecided[#undecided + 1] = { amount = amount, at = time(), clock = GetTime() }
    C_Timer.After(CUE_WINDOW + 0.1, decide)
end

-- Changes made while not recording are no profit or loss of any category.
local function takeBaseline()
    local money = U.get(GetMoney)
    if not money then return end
    if next(book.days) then
        book.untracked = book.untracked + money - book.last
    else
        book.start, book.untracked = money, 0
    end
    book.last = money
end

-- Mail ----------------------------------------------------------------------

-- "Jaina Proudmoore-RP" and "jaina proudmoore" are the same character.
local function plainName(name)
    return type(name) == "string" and name:gsub("%-.*", ""):gsub("%s+", " "):lower() or nil
end

-- Forever names have a surname, returned second by UnitName. First names alone are not unique.
local function fullName()
    local parts = U.pack(UnitName, "player") or {}
    if not parts[1] then return end
    return parts[2] and parts[2] ~= "" and parts[1] .. " " .. parts[2] or parts[1]
end

local function isOwn(name)
    name = plainName(name)
    for _, record in pairs(RosettaDB.characters) do
        if name and record.ledger and plainName(record.ledger.name) == name then return true end
    end
    return false
end

local function takingMail(index)
    local header = U.pack(GetInboxHeaderInfo, index) or {}
    local sender, subject, money = header[3], header[4], header[5]
    if type(money) ~= "number" or money <= 0 then return end
    local reason = ledger.auctionMail(index, subject)
    if not reason then
        if isOwn(sender) then
            reason = { category = "transfer", note = "From " .. sender }
        else
            reason = { category = "mail", note = subject or sender }
        end
    end
    reason.amount = money
    ledger.expect(reason)
end

local function sendingMail(target)
    local money = U.get(GetSendMailMoney)
    if money and money > 0 and isOwn(target) then
        cues.sent = { at = GetTime(), money = money, note = "To " .. target }
    end
end

-- Events --------------------------------------------------------------------

---Calls fn after a game function while the ledger is on. owner is the table that holds the function.
function ledger.hook(owner, name, fn)
    if type(owner) ~= "table" or type(owner[name]) ~= "function" then return end
    hooksecurefunc(owner, name, function(...)
        if not active then return end
        local ok, err = pcall(fn, ...)
        -- Saved, because the player would only see money without an item.
        if not ok then book.errors[name] = tostring(err) end
    end)
end

local function installHooks()
    if hooked then return end
    hooked = true
    ledger.hook(_G, "RepairAllItems", function(guildFunds)
        local cost = U.get(GetRepairAllCost)
        if cost and cost > 0 and (not guildFunds or guildFunds == 0) then
            ledger.expect({ category = "repairs", amount = -cost })
        end
    end)
    ledger.hook(_G, "TakeTaxiNode", function() cues.flights = { at = GetTime() } end)
    ledger.hook(_G, "TakeInboxMoney", takingMail)
    ledger.hook(_G, "AutoLootMailItem", takingMail)
    ledger.hook(_G, "SendMail", sendingMail)
    ledger.installItemHooks()
end

-- Handlers by event name; LedgerItems.lua adds its own.
local events = {}
ledger.events = events

function events.PLAYER_MONEY()
    if book.last then moneyChanged() else takeBaseline() end
end

function events.PLAYER_ENTERING_WORLD(login, reload)
    -- Money might not be known yet when the feature starts at login.
    if login or reload then takeBaseline() end
    current = nil
end

function events.PLAYER_LOGOUT()
    decide(true)
end

function events.QUEST_TURNED_IN(questID)
    cues.quests = { at = GetTime(), note = C_QuestLog and U.get(C_QuestLog.GetTitleForQuestID, questID) }
end

local function looted()
    cues.loot = { at = GetTime() }
end
events.CHAT_MSG_MONEY, events.LOOT_READY = looted, looted

for show, window in pairs(WINDOWS) do
    events[show] = function() current, closedAt = window, nil end
    events[window[3]] = function()
        if current == window and not closedAt then closedAt = GetTime() end
    end
end

local frame = CreateFrame("Frame")
frame:SetScript("OnEvent", function(_, event, ...) events[event](...) end)

local function registerEvents()
    for event in pairs(events) do
        -- Unknown event names raise errors on this client.
        if event:find("^UNIT_") then
            pcall(frame.RegisterUnitEvent, frame, event, "player")
        else
            pcall(frame.RegisterEvent, frame, event)
        end
    end
end

-- Reports -------------------------------------------------------------------

local PERIODS = { { 1, "Today" }, { 7, "7 days" }, { 30, "30 days" }, { nil, "All" } }

-- Returns the last `days` calendar days as a set, or nil for all.
local function daySet(days)
    if not days then return end
    local set = {}
    -- Counting back from noon keeps clock changes from skipping a day.
    local now = date("*t")
    for i = 0, days - 1 do
        set[day(time({ year = now.year, month = now.month, day = now.day - i, hour = 12 }))] = true
    end
    return set
end

---Calls fn(saved, date, content) for each day of one of the saved tables, for this character or for all.
function ledger.eachDay(name, days, everyone, fn)
    local wanted = daySet(days)
    for _, record in pairs(RosettaDB.characters) do
        local saved = record.ledger
        if saved and saved[name] and (everyone or saved == book) then
            for date, content in pairs(saved[name]) do
                if not wanted or wanted[date] then fn(saved, date, content) end
            end
        end
    end
end

---Adds up the last `days` calendar days (all of them when nil) for this character or for all.
function ledger.report(days, everyone)
    local report = { totals = {}, entries = {}, net = 0, untracked = 0 }
    ledger.eachDay("days", days, everyone, function(_, _, categories)
        for category, sums in pairs(categories) do
            local totals = report.totals[category] or { 0, 0 }
            report.totals[category] = totals
            totals[1], totals[2] = totals[1] + sums[1], totals[2] + sums[2]
            -- Moving gold between the player's own characters is neither profit nor loss.
            if category ~= "transfer" then report.net = report.net + sums[1] - sums[2] end
        end
    end)
    local wanted = daySet(days)
    for _, record in pairs(RosettaDB.characters) do
        local saved = record.ledger
        if saved and (everyone or saved == book) then
            report.untracked = report.untracked + saved.untracked
            for i, entry in ipairs(saved.entries) do
                if not wanted or wanted[day(entry[1])] then
                    report.entries[#report.entries + 1] = { entry = entry, order = i, name = saved.name }
                end
            end
        end
    end
    table.sort(report.entries, function(a, b)
        if a.entry[1] ~= b.entry[1] then return a.entry[1] > b.entry[1] end
        if a.order ~= b.order then return a.order > b.order end
        return tostring(a.name) < tostring(b.name)
    end)
    return report
end

local GREEN, RED, GREY = "|cff33ff66", "|cffff5555", "|cff9d9d9d"
local COINS = { { 10000, "Gold" }, { 100, "Silver" }, { 1, "Copper" } }

---Formats copper with the game's coin icons, leaving out zero parts.
function ledger.money(copper)
    local rest, parts = math.abs(copper), {}
    for _, coin in ipairs(COINS) do
        local count = math.floor(rest / coin[1])
        rest = rest - count * coin[1]
        if count > 0 or (coin[1] == 1 and #parts == 0) then
            parts[#parts + 1] = ("%d|TInterface\\MoneyFrame\\UI-%sIcon:12:12:2:0|t"):format(count, coin[2])
        end
    end
    return table.concat(parts, " ")
end

local function signed(copper, neutral)
    local sign = copper > 0 and "+" or copper < 0 and "-" or ""
    local color = (neutral or copper == 0) and GREY or copper > 0 and GREEN or RED
    return color .. sign .. ledger.money(copper) .. "|r"
end

-- Window --------------------------------------------------------------------

local MAX_SHOWN = 200 -- recent changes in the list
local ROW = 17
local window, net, footer, header, scroll, content, whoButton
local periodButtons, categoryRows, entryRows = {}, {}, {}
local period, everyone = PERIODS[1], false

-- columns: { left edge, width, justification }
local function makeRow(parent, columns)
    local row = CreateFrame("Frame", nil, parent)
    row:SetSize(516, ROW)
    row.cells = {}
    for i, column in ipairs(columns) do
        local cell = row:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
        cell:SetPoint("LEFT", column[1], 0)
        cell:SetWidth(column[2])
        cell:SetJustifyH(column[3])
        cell:SetWordWrap(false)
        row.cells[i] = cell
    end
    return row
end

local function fill(row, ...)
    for i, cell in ipairs(row.cells) do cell:SetText((select(i, ...))) end
    row:Show()
end

local SUMMARY = { { 0, 140, "LEFT" }, { 140, 120, "RIGHT" }, { 266, 120, "RIGHT" }, { 392, 124, "RIGHT" } }
local ENTRY = { { 0, 82, "LEFT" }, { 86, 90, "LEFT" }, { 180, 200, "LEFT" }, { 384, 128, "RIGHT" } }

local function draw()
    local report = ledger.report(period[1], everyone)
    for _, button in ipairs(periodButtons) do button:SetEnabled(button.period ~= period) end
    whoButton:SetText(everyone and "All characters" or "This character")
    net:SetText(signed(report.net))

    local used = 0
    for _, category in ipairs(CATEGORIES) do
        local totals = report.totals[category[1]]
        if totals then
            used = used + 1
            local row = categoryRows[used] or makeRow(window, SUMMARY)
            categoryRows[used] = row
            row:SetPoint("TOPLEFT", 14, -98 - used * ROW)
            local neutral = category[1] == "transfer"
            fill(row, category[2], totals[1] > 0 and ledger.money(totals[1]) or "",
                totals[2] > 0 and ledger.money(totals[2]) or "", signed(totals[1] - totals[2], neutral))
        end
    end
    for i = used + 1, #categoryRows do categoryRows[i]:Hide() end
    header:SetShown(used > 0)

    scroll:SetPoint("TOPLEFT", 14, -98 - (used + 1) * ROW - 10)
    local shown = math.min(#report.entries, MAX_SHOWN)
    for i = 1, shown do
        local row = entryRows[i] or makeRow(content, ENTRY)
        entryRows[i] = row
        row:SetPoint("TOPLEFT", 0, -(i - 1) * ROW)
        local item = report.entries[i]
        local at, category, amount, note = item.entry[1], item.entry[2], item.entry[3], item.entry[4]
        if item.entry[5] then
            note = (item.entry[6] and item.entry[6] .. " x " or "") .. ledger.itemName(item.entry[5])
        end
        if everyone then note = (item.name or "?") .. (note and ": " .. note or "") end
        fill(row, GREY .. date("%m-%d %H:%M", at) .. "|r", NAMES[category] or category, note or "",
            signed(amount, category == "transfer"))
    end
    for i = shown + 1, #entryRows do entryRows[i]:Hide() end
    content:SetHeight(math.max(1, shown * ROW))
    footer:SetText(#report.entries == 0 and "Nothing recorded in this period yet."
        or period == PERIODS[4] and report.untracked ~= 0
        and "Changed while the ledger was off, not counted: " .. signed(report.untracked, true)
        or "Transfers between your characters are not counted in the total.")
end

function refresh()
    if window and window:IsShown() then draw() end
end

local function button(width, label, action)
    local b = CreateFrame("Button", nil, window, "UIPanelButtonTemplate")
    b:SetSize(width, 22)
    b:SetText(label)
    b:SetScript("OnClick", function()
        action()
        scroll:SetVerticalScroll(0)
        draw()
    end)
    return b
end

local function createWindow()
    local finishDrag
    window, finishDrag = ns.createTextWindow("RosettaLedgerFrame", "ledgerPosition", "Rosetta Ledger")
    window:SetSize(560, 480)
    for i, choice in ipairs(PERIODS) do
        local b = button(64, choice[2], function() period = choice end)
        b.period = choice
        b:SetPoint("TOPLEFT", 12 + (i - 1) * 68, -34)
        periodButtons[i] = b
    end
    whoButton = button(120, "", function() everyone = not everyone end)
    whoButton:SetPoint("TOPRIGHT", -14, -34)
    net = window:CreateFontString(nil, "ARTWORK", "GameFontNormalHuge")
    net:SetPoint("TOP", 0, -66)
    header = makeRow(window, SUMMARY)
    header:SetPoint("TOPLEFT", 14, -98)
    fill(header, GREY .. "Category|r", GREY .. "In|r", GREY .. "Out|r", GREY .. "Net|r")
    scroll = CreateFrame("ScrollFrame", "RosettaLedgerScrollFrame", window, "UIPanelScrollFrameTemplate")
    scroll:SetPoint("BOTTOMRIGHT", -30, 32)
    content = CreateFrame("Frame", nil, scroll)
    content:SetSize(516, 1)
    scroll:SetScrollChild(content)
    footer = window:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
    footer:SetPoint("BOTTOMLEFT", 14, 12)
    window:SetScript("OnHide", finishDrag)
end

local function ledgerCommand()
    if not active then
        print("|cff33ff99Rosetta|r Turn on \"Ledger\" in /rs features first.")
        return
    end
    if not window then createWindow() end
    if window:IsShown() then return window:Hide() end
    window:Show()
    draw()
end

ns.addCommand("ledger", "", "shows where gold comes from and goes.", ledgerCommand)

ns.Features.register({
    key = "ledger",
    name = "Ledger",
    description = "Records where this character's gold comes from and goes, what you pay and get for each item, and what "
        .. "you craft. /rs ledger opens it.",
    enable = function()
        book = ns.record.ledger or { untracked = 0, days = {}, entries = {} }
        ns.record.ledger = book
        book.name = fullName() or book.name
        cues, expected, undecided, current = {}, {}, {}, nil
        ledger.openItems(book)
        takeBaseline()
        installHooks()
        registerEvents()
        active = true
    end,
    disable = function()
        active = false
        frame:UnregisterAllEvents()
        decide(true)
        if window then window:Hide() end
    end,
})
