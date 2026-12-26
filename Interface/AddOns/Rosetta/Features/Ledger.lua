-- Records every change of the character's money by category and shows it in a window.
--
-- Saved per character in RosettaDB.characters[key].ledger:
--   name       full character name, to recognize mail between the player's own characters
--   start      money when recording first began
--   last       money after the last recorded change
--   untracked  sum of changes made while the ledger was not recording
--   days       ["YYYY-MM-DD"][category] = { money in, money out }; every total comes from here
--   entries    the latest changes for the list, oldest first: { time, category, amount, note }
-- start + all days + untracked always equals last.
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
local CLOSES = {}
for _, window in pairs(WINDOWS) do CLOSES[window[3]] = window end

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

local function save(category, amount, note, at)
    local key = day(at)
    book.days[key] = book.days[key] or {}
    local totals = book.days[key][category] or { 0, 0 }
    book.days[key][category] = totals
    local side = amount > 0 and 1 or 2
    totals[side] = totals[side] + math.abs(amount)
    book.entries[#book.entries + 1] = { at, category, amount, note }
    if #book.entries > MAX_ENTRIES then table.remove(book.entries, 1) end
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
        save(category, change.amount, note, change.at)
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

local function expect(category, amount, note)
    expected[#expected + 1] = { category = category, amount = amount, note = note, at = GetTime() }
end

-- Returns the reason a click gave for exactly this amount.
local function takeExpected(amount)
    for i = #expected, 1, -1 do
        if GetTime() - expected[i].at > EXPECT_WINDOW then table.remove(expected, i) end
    end
    for i, reason in ipairs(expected) do
        if reason.amount == amount then return table.remove(expected, i) end
    end
end

local function classify(amount)
    local now = GetTime()
    local reason = takeExpected(amount)
    if reason then return reason.category, reason.note end
    if amount < 0 and cues.flights and now - cues.flights.at <= EXPECT_WINDOW then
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
        save("transfer", -sent.money, sent.note, time())
        if amount + sent.money ~= 0 then save("mail", amount + sent.money, "Postage", time()) end
        return refresh()
    end
    local category, note = classify(amount)
    if category then
        save(category, amount, note, time())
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
    local invoice = U.pack(GetInboxInvoiceInfo, index) or {}
    if invoice[1] == "seller" then
        expect("auction", money, invoice[2] and "Sold " .. invoice[2])
    elseif isOwn(sender) then
        expect("transfer", money, "From " .. sender)
    else
        expect("mail", money, subject or sender)
    end
end

local function sendingMail(target)
    local money = U.get(GetSendMailMoney)
    if money and money > 0 and isOwn(target) then
        cues.sent = { at = GetTime(), money = money, note = "To " .. target }
    end
end

-- Events --------------------------------------------------------------------

local function hook(name, fn)
    if type(_G[name]) ~= "function" then return end
    hooksecurefunc(name, function(...)
        if active then pcall(fn, ...) end
    end)
end

local function installHooks()
    if hooked then return end
    hooked = true
    hook("RepairAllItems", function(guildFunds)
        local cost = U.get(GetRepairAllCost)
        if cost and cost > 0 and (not guildFunds or guildFunds == 0) then expect("repairs", -cost) end
    end)
    hook("TakeTaxiNode", function() cues.flights = { at = GetTime() } end)
    hook("TakeInboxMoney", takingMail)
    hook("AutoLootMailItem", takingMail)
    hook("SendMail", sendingMail)
end

local frame = CreateFrame("Frame")
frame:SetScript("OnEvent", function(_, event, ...)
    if event == "PLAYER_MONEY" then
        if book.last then moneyChanged() else takeBaseline() end
    elseif event == "PLAYER_ENTERING_WORLD" then
        -- Money might not be known yet when the feature starts at login.
        local login, reload = ...
        if login or reload then takeBaseline() end
        current = nil
    elseif event == "PLAYER_LOGOUT" then
        decide(true)
    elseif event == "QUEST_TURNED_IN" then
        local title = C_QuestLog and U.get(C_QuestLog.GetTitleForQuestID, (...))
        cues.quests = { at = GetTime(), note = title }
    elseif event == "CHAT_MSG_MONEY" or event == "LOOT_READY" then
        cues.loot = { at = GetTime() }
    elseif WINDOWS[event] then
        current, closedAt = WINDOWS[event], nil
    elseif CLOSES[event] == current and not closedAt then
        closedAt = GetTime()
    end
end)

-- Reports -------------------------------------------------------------------

local PERIODS = { { 1, "Today" }, { 7, "7 days" }, { 30, "30 days" }, { nil, "All" } }

---Adds up the last `days` calendar days (all of them when nil) for this character or for all.
function ledger.report(days, everyone)
    local report = { totals = {}, entries = {}, net = 0, untracked = 0 }
    local wanted
    if days then
        wanted = {}
        -- Counting back from noon keeps clock changes from skipping a day.
        local now = date("*t")
        for i = 0, days - 1 do
            wanted[day(time({ year = now.year, month = now.month, day = now.day - i, hour = 12 }))] = true
        end
    end
    for _, record in pairs(RosettaDB.characters) do
        local saved = record.ledger
        if saved and (everyone or saved == book) then
            report.untracked = report.untracked + saved.untracked
            for key, categories in pairs(saved.days) do
                for category, sums in pairs(not wanted and categories or wanted[key] and categories or {}) do
                    local totals = report.totals[category] or { 0, 0 }
                    report.totals[category] = totals
                    totals[1], totals[2] = totals[1] + sums[1], totals[2] + sums[2]
                    -- Moving gold between the player's own characters is neither profit nor loss.
                    if category ~= "transfer" then report.net = report.net + sums[1] - sums[2] end
                end
            end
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

function ns.ledgerCommand()
    if not active then
        print("|cff33ff99Rosetta|r Turn on \"Ledger\" in /rosetta features first.")
        return
    end
    if not window then createWindow() end
    if window:IsShown() then return window:Hide() end
    window:Show()
    draw()
end

ns.Features.register({
    key = "ledger",
    name = "Ledger",
    description = "Records where this character's gold comes from and goes: auctions, vendors, repairs, training, mail, "
        .. "quests, loot, flights and trades. /rosetta ledger opens it.",
    enable = function()
        book = ns.record.ledger or { untracked = 0, days = {}, entries = {} }
        ns.record.ledger = book
        book.name = fullName() or book.name
        cues, expected, undecided, current = {}, {}, {}, nil
        takeBaseline()
        installHooks()
        for _, event in ipairs({ "PLAYER_MONEY", "PLAYER_ENTERING_WORLD", "PLAYER_LOGOUT" }) do frame:RegisterEvent(event) end
        -- Unknown event names raise errors on this client.
        for _, event in ipairs({ "QUEST_TURNED_IN", "CHAT_MSG_MONEY", "LOOT_READY" }) do
            pcall(frame.RegisterEvent, frame, event)
        end
        for show, info in pairs(WINDOWS) do
            pcall(frame.RegisterEvent, frame, show)
            pcall(frame.RegisterEvent, frame, info[3])
        end
        active = true
    end,
    disable = function()
        active = false
        frame:UnregisterAllEvents()
        decide(true)
        if window then window:Hide() end
    end,
})
