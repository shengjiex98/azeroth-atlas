-- Run with lua5.1 from the repository root.
local ADDON_PATH = "Interface/AddOns/Rosetta/"

local function eq(actual, expected, what)
    if actual ~= expected then
        error(("%s: expected %s, got %s"):format(what, tostring(expected), tostring(actual)), 2)
    end
end

-- Game stand-ins ------------------------------------------------------------

local NOON = os.time({ year = 2026, month = 12, day = 26, hour = 12 })
local clock, timers = 0, {}
local wall = NOON
function GetTime() return clock end
function time(t) return t and os.time(t) or wall end
function date(format, t) return os.date(format, t or wall) end
C_Timer = { After = function(delay, fn) timers[#timers + 1] = { at = clock + delay, fn = fn } end }
local function advance(seconds)
    clock, wall = clock + seconds, wall + seconds
    local due = timers
    timers = {}
    for _, timer in ipairs(due) do
        if timer.at <= clock then timer.fn() else timers[#timers + 1] = timer end
    end
end

local hooks = {}
function hooksecurefunc(_, name, fn)
    local before = hooks[name]
    hooks[name] = before and function(...) before(...); fn(...) end or fn
end
local function click(name, ...) hooks[name](...) end
for _, name in ipairs({ "RepairAllItems", "TakeTaxiNode", "TakeInboxMoney", "AutoLootMailItem", "SendMail" }) do
    _G[name] = function() end
end

local made = {}
local methods = {
    SetScript = function(self, name, fn) self.scripts[name] = fn end,
    SetText = function(self, v) self.text = v end,
    SetEnabled = function(self, v) self.enabled = v end,
    SetShown = function(self, v) self.shown = v end,
    IsShown = function(self) return self.shown end,
    Show = function(self) self.shown = true end,
    Hide = function(self) self.shown = false end,
    RegisterEvent = function(self, event)
        if event == "LOOT_READY" then error("unknown event") end
        self.events[event] = true
    end,
    UnregisterAllEvents = function(self) self.events = {} end,
}
function CreateFrame(kind)
    local o = { kind = kind, scripts = {}, events = {} }
    o.CreateFontString = function() return CreateFrame("FontString") end
    made[#made + 1] = o
    return setmetatable(o, { __index = function(_, k)
        return methods[k] or k:match("^%u") and function() end or nil
    end })
end
for _, name in ipairs({ "MerchantFrame", "AuctionHouseFrame", "ClassTrainerFrame", "MailFrame", "TradeFrame" }) do
    _G[name] = CreateFrame("Frame")
end

local money, repairCost, repairMode, sendMoney = 0, 0, false, 0
local player = { "Jaina", "Proudmoore" }
local inbox = {}
function GetMoney() return money end
function GetRepairAllCost() return repairCost end
function InRepairMode() return repairMode end
function GetSendMailMoney() return sendMoney end
function UnitName() return player[1], player[2] end
function GetInboxHeaderInfo(i) local m = inbox[i]; return nil, nil, m.sender, m.subject, m.money end
function GetInboxInvoiceInfo(i) local m = inbox[i]; return m.invoice, m.item end
C_QuestLog = { GetTitleForQuestID = function(id) return "Quest " .. id end }
C_AddOns, SlashCmdList = {}, {}
local said = {}
local realPrint = print
function print(text) said[#said + 1] = text end

local ns, F, feature, frame
local function login(key, amount, on)
    money, made, timers, hooks = amount, {}, {}, {}
    RosettaDB.characters[key] = RosettaDB.characters[key] or {}
    ns = {
        record = RosettaDB.characters[key],
        createTextWindow = function() return CreateFrame("Frame"), function() end end,
    }
    for _, file in ipairs({ "Util.lua", "Commands.lua", "Features.lua", "Features/Ledger.lua", "Features/LedgerItems.lua" }) do
        assert(loadfile(ADDON_PATH .. file))("Rosetta", ns)
    end
    F, frame = ns.Features, made[1]
    feature = F.get("ledger")
    RosettaDB.features = { ledger = { on = on ~= false } }
    F.init(RosettaDB)
    eq(F.error(feature), nil, "no error")
end
local function fire(event, ...)
    if frame.events[event] then frame.scripts.OnEvent(frame, event, ...) end
end
local function enterWorld(isLogin) fire("PLAYER_ENTERING_WORLD", isLogin, not isLogin) end
local function pay(amount)
    money = money + amount
    fire("PLAYER_MONEY")
end
local function open(event, window) window.shown = true; fire(event) end
local function close(event, window) window.shown = false; fire(event) end
local function book() return ns.record.ledger end
local function last() return book().entries[#book().entries] end
local function balanced()
    local sum = book().start + book().untracked
    for _, categories in pairs(book().days) do
        for _, sums in pairs(categories) do sum = sum + sums[1] - sums[2] end
    end
    eq(sum, money, "start + changes + untracked = money")
    eq(book().last, money, "last")
end
local function landed(category, amount, note)
    advance(5)
    eq(last() and last()[2], category, "category")
    eq(last()[3], amount, category .. " amount")
    eq(last()[4], note, category .. " note")
    balanced()
end

-- Baseline ------------------------------------------------------------------

RosettaDB = { characters = {} }
login("Jaina-1", 0)
money = 50000 -- known only once the world has loaded
enterWorld(true)
eq(#book().entries, 0, "logging in is no income")
eq(book().start, 50000, "start")
eq(book().untracked, 0, "nothing untracked")
eq(book().name, "Jaina Proudmoore", "full name")
fire("PLAYER_MONEY")
eq(#book().entries, 0, "an event without a change")

-- Categories ----------------------------------------------------------------

open("MERCHANT_SHOW", MerchantFrame)
pay(120)
landed("vendor", 120)
pay(-300)
landed("vendor", -300)
repairCost = 450
click("RepairAllItems")
pay(75)
landed("vendor", 75)
pay(-450)
landed("repairs", -450)
click("RepairAllItems", true)
pay(-450)
landed("vendor", -450)
repairMode = true
pay(-33)
landed("repairs", -33)
repairMode = false
pay(10)
close("MERCHANT_CLOSED", MerchantFrame)
advance(0.5)
pay(20)
landed("vendor", 20)
pay(5)
landed("other", 5)

open("TRAINER_SHOW", ClassTrainerFrame)
pay(-1000)
landed("training", -1000)
close("TRAINER_CLOSED", ClassTrainerFrame)
open("AUCTION_HOUSE_SHOW", AuctionHouseFrame)
pay(-60)
landed("auction", -60)
AuctionHouseFrame.shown = false -- the close event never came
pay(-7)
landed("other", -7)

open("TRADE_SHOW", TradeFrame)
close("TRADE_CLOSED", TradeFrame)
pay(500)
landed("trade", 500)
click("TakeTaxiNode", 3)
pay(-110)
landed("flights", -110)
pay(-110)
landed("other", -110)

-- Loot and quest events can come before or after the money.
fire("CHAT_MSG_MONEY", "You loot 12 Copper")
pay(12)
landed("loot", 12)
pay(13)
fire("CHAT_MSG_MONEY", "You loot 13 Copper")
landed("loot", 13)
pay(700)
advance(0.2)
fire("QUEST_TURNED_IN", 42, 100, 700)
landed("quests", 700, "Quest 42")
advance(5)
fire("QUEST_TURNED_IN", 43, 100, 0)
pay(-9)
landed("other", -9)

-- Mail ----------------------------------------------------------------------

-- A second character of the same player.
local jaina = RosettaDB.characters["Jaina-1"]
player = { "Arthas", "Menethil" }
login("Arthas-1", 1000)
enterWorld(true)
inbox = {
    { sender = "Auction House", subject = "Auction successful: Silk", money = 950, invoice = "seller", item = "Silk" },
    { sender = "Jaina Proudmoore", subject = "gold", money = 5000 },
    { sender = "Jaina Stranger", subject = "hi", money = 40 },
    { sender = "Auction House", subject = "Outbid on Silk", money = 70 },
    { sender = "Jaina Proudmoore", subject = "no gold", money = 0 },
}
open("MAIL_SHOW", MailFrame)
click("TakeInboxMoney", 1)
click("AutoLootMailItem", 2)
click("TakeInboxMoney", 5)
pay(950)
pay(5000)
eq(book().entries[1][2], "auction", "sale")
eq(book().entries[1][4], "Sold Silk", "item name")
landed("transfer", 5000, "From Jaina Proudmoore")
click("TakeInboxMoney", 3)
pay(40)
landed("mail", 40, "hi")
click("TakeInboxMoney", 4)
pay(70)
landed("mail", 70, "Outbid on Silk")

sendMoney = 2000
click("SendMail", "jaina proudmoore-RP", "back")
pay(-2030)
advance(5)
local entries = book().entries
eq(entries[#entries - 1][2], "transfer", "sent to an own character")
eq(entries[#entries - 1][3], -2000, "without the postage")
landed("mail", -30, "Postage")
click("SendMail", "Jaina", "a first name is not enough")
pay(-2030)
landed("mail", -2030)
sendMoney = 0
click("SendMail", "Jaina Proudmoore", "item only")
pay(-30)
landed("mail", -30)
eq(ns.ledger.report(nil).net, 950 + 40 + 70 - 30 - 2030 - 30, "transfers are left out of the total")
close("MAIL_CLOSED", MailFrame)

-- Reload, gaps and switching off ----------------------------------------------

local count = #book().entries
pay(25)
fire("PLAYER_LOGOUT") -- before the wait for a cue is over
eq(#book().entries, count + 1, "saved at logout")
balanced()
login("Arthas-1", money)
enterWorld(false)
advance(5)
eq(#book().entries, count + 1, "a reload adds nothing")
eq(book().untracked, 0, "and nothing untracked")

for _ = 1, 5 do pay(3) end
advance(1)
pay(-4)
advance(5)
eq(#book().entries, count + 7, "quick changes are all counted")
balanced()

pay(8)
F.set(feature, false)
eq(last()[3], 8, "a waiting change is saved when turned off")
count = #book().entries
pay(90000)
eq(#book().entries, count, "off")
F.set(feature, true)
advance(5)
eq(#book().entries, count, "the gap is no entry")
eq(book().untracked, 90000, "but is known")
balanced()
pay(1)
landed("other", 1)

-- Trimming and periods --------------------------------------------------------

local before = ns.ledger.report(nil).net
for _ = 1, 600 do pay(1) end
advance(5)
eq(#book().entries, 500, "old entries are trimmed")
eq(ns.ledger.report(nil).net, before + 600, "totals keep them")
balanced()

local today = ns.ledger.report(1).net
wall = wall + 6 * 86400
pay(11)
advance(5)
eq(ns.ledger.report(1).net, 11, "today")
eq(ns.ledger.report(7).net, today + 11, "7 days")
wall = wall + 86400
eq(ns.ledger.report(1).net, 0, "nothing today")
eq(ns.ledger.report(7).net, 11, "the first day left the 7 days")
eq(#ns.ledger.report(7).entries, 1, "entries follow the period")
eq(ns.ledger.report(30).net, today + 11, "30 days")
eq(ns.ledger.report(nil, true).net - ns.ledger.report(nil).net, 120 - 300 + 75 - 450 - 450 - 33 + 10 + 20 + 5 - 1000 - 60
    - 7 + 500 - 110 - 110 + 12 + 13 + 700 - 9, "all characters")
eq(jaina.ledger.last, 50000 + ns.ledger.report(nil, true).net - ns.ledger.report(nil).net, "the other book is untouched")

-- Random changes always add up.
math.randomseed(7)
for i = 1, 2000 do
    local roll = math.random(8)
    if roll == 1 then open("MERCHANT_SHOW", MerchantFrame) elseif roll == 2 then close("MERCHANT_CLOSED", MerchantFrame)
    elseif roll == 3 then fire("CHAT_MSG_MONEY") elseif roll == 4 then advance(math.random()) end
    pay(math.random(-50, 60))
    if i % 400 == 0 then
        fire("PLAYER_LOGOUT")
        login("Arthas-1", money)
        enterWorld(false)
    end
end
advance(5)
balanced()
MerchantFrame.shown = false

-- Window --------------------------------------------------------------------

local GOLD, SILVER, COPPER = "|TInterface\\MoneyFrame\\UI-GoldIcon:12:12:2:0|t",
    "|TInterface\\MoneyFrame\\UI-SilverIcon:12:12:2:0|t", "|TInterface\\MoneyFrame\\UI-CopperIcon:12:12:2:0|t"
eq(ns.ledger.money(120003), "12" .. GOLD .. " 3" .. COPPER, "zero parts are left out")
eq(ns.ledger.money(-500), "5" .. SILVER, "no sign")
eq(ns.ledger.money(0), "0" .. COPPER, "zero")

player = { "Uther", "" }
login("Uther-1", 100000)
enterWorld(true)
eq(book().name, "Uther", "no surname")
SlashCmdList.ROSETTA("ledger")
local function shown(text)
    for _, o in ipairs(made) do
        if o.kind == "FontString" and o.text and o.text:find(text, 1, true) then return o end
    end
end
assert(shown("Nothing recorded in this period yet."), "empty")
open("MERCHANT_SHOW", MerchantFrame)
pay(-20000)
assert(shown("|cffff5555-2" .. GOLD .. "|r"), "a loss is red with a minus, drawn at once")
pay(30000)
assert(shown("|cff33ff66+1" .. GOLD .. "|r"), "a gain is green with a plus")
pay(-10000)
assert(shown("|cff9d9d9d0" .. COPPER .. "|r"), "zero is grey")
for _, o in ipairs(made) do
    if o.text == "This character" then
        o.scripts.OnClick()
        eq(o.text, "All characters", "character switch")
        break
    end
end
assert(shown("Transfer"), "other characters' rows")
for _, o in ipairs(made) do
    if o.text == "All" then o.scripts.OnClick(); eq(o.enabled, false, "chosen period") end
end
assert(shown("Changed while the ledger was off"), "untracked note")
F.set(feature, false)
SlashCmdList.ROSETTA("ledger")
assert(said[#said]:find("/rs features", 1, true), "says how to turn it on")

realPrint("ledger tests passed")
