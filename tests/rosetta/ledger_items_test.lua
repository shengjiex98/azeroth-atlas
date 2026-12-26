-- Run with lua5.1 from the repository root.
local ADDON_PATH = "Interface/AddOns/Rosetta/"

local function eq(actual, expected, what)
    if actual ~= expected then
        error(("%s: expected %s, got %s"):format(what, tostring(expected), tostring(actual)), 2)
    end
end

-- Game stand-ins ------------------------------------------------------------

local clock, wall = 0, os.time({ year = 2026, month = 12, day = 26, hour = 12 })
function GetTime() return clock end
function time(t) return t and os.time(t) or wall end
function date(format, t) return os.date(format, t or wall) end
local timers = {}
C_Timer = { After = function(delay, fn) timers[#timers + 1] = { at = clock + delay, fn = fn } end }
local function advance(seconds)
    clock, wall = clock + seconds, wall + seconds
    local due = timers
    timers = {}
    for _, timer in ipairs(due) do
        if timer.at <= clock then timer.fn() else timers[#timers + 1] = timer end
    end
end
function hooksecurefunc(owner, name, fn)
    local before = owner[name]
    owner[name] = function(...) before(...); fn(...) end
end
local function nothing() end

local frame
function CreateFrame()
    local events = {}
    frame = {
        SetScript = function(_, _, fn) frame.onEvent = fn end,
        RegisterEvent = function(_, event) events[event] = true end,
        RegisterUnitEvent = function(_, event, unit) eq(unit, "player", "unit"); events[event] = true end,
        UnregisterAllEvents = function() events = {} end,
    }
    return frame
end
local function fire(event, ...) frame.onEvent(frame, event, ...) end

local NAMES = { [1] = "Silk", [2] = "Wool", [3] = "Grey Rag", [4] = "Worn Boots", [5] = "Thread", [6] = "Silk Bolt", [7] = "Robe" }
local PRICES = { 100, 40, 7, 500, 0, 250, 1000 }
local function link(id) return ("|cnIQ1:|Hitem:%d::::|h[%s]|h|r"):format(id, NAMES[id]) end
C_Item = {
    GetItemNameByID = function(id) return NAMES[id] end,
    GetItemID = function(location) return location.id end,
    GetItemName = function(location) return NAMES[location.id] end,
    GetItemInfoInstant = function(id) return id, "", "", id == 4 and "INVTYPE_FEET" or "" end,
    GetItemInfo = function(id) return NAMES[id], link(id), id == 3 and 0 or 1, 1, 1, "", "", 20, "", 0, PRICES[id] end,
}
NUM_BAG_SLOTS = 0
local bag = {}
C_Container = {
    UseContainerItem = nothing,
    GetContainerNumSlots = function(id) return id == 0 and #bag or 0 end,
    GetContainerItemInfo = function(_, slot)
        local item = bag[slot]
        return item and { itemID = item[1], hyperlink = link(item[1]), stackCount = item[2], hasNoValue = PRICES[item[1]] == 0 }
    end,
}
C_MerchantFrame = {
    GetItemInfo = function(i) return ({ { price = 12, stackCount = 1 }, { price = 50, stackCount = 5 } })[i] end,
    SellAllJunkItems = nothing,
}
function GetMerchantItemLink(i) return link(({ 5, 2 })[i]) end
function GetBuybackItemInfo() return "Wool", nil, 80, 2 end
function GetBuybackItemLink() return link(2) end
local auctions = {}
C_AuctionHouse = {
    ConfirmCommoditiesPurchase = nothing, PlaceBid = nothing, PostItem = nothing, ConfirmPostItem = nothing,
    PostCommodity = nothing, ConfirmPostCommodity = nothing,
    GetNumItemSearchResults = function() return #auctions end,
    GetItemSearchResultInfo = function(_, i) return auctions[i] end,
    GetAuctionInfoByID = nothing,
    CalculateCommodityDeposit = function(_, _, count) return count * 3 end,
    CalculateItemDeposit = function() return 45 end,
}
Enum = { CraftingReagentType = { Basic = 1, Optional = 0 } }
C_TradeSkillUI = {
    GetRecipeSchematic = function(id)
        if id == 900 then
            return { name = "Bolt of Silk", outputItemID = 6, quantityMin = 1, quantityMax = 1, reagentSlotSchematics = {
                { reagentType = 1, required = true, quantityRequired = 4, reagents = { { itemID = 1 } } },
                { reagentType = 0, required = false, quantityRequired = 1, reagents = { { itemID = 5 } } },
            } }
        elseif id == 901 then
            error("not a recipe")
        end
        return { reagentSlotSchematics = {} }
    end,
    GetProfessionInfoByRecipeID = function() return { professionName = "Tailoring" } end,
}
AUCTION_OUTBID_MAIL_SUBJECT = "Outbid on %s"
local inbox = {}
function GetInboxHeaderInfo(i) local m = inbox[i]; return nil, nil, "Auction House", m.subject, m.money or 0 end
function GetInboxInvoiceInfo(i)
    local m = inbox[i]
    if m.kind then return m.kind, m.item, "Someone", m.bid, m.bid, m.deposit or 0, m.cut or 0, 0, 0, 0, m.count end
end
function GetInboxItem() return "Robe", 7, nil, 1 end
function IsTradeskillTrainer() return true end
function GetTrainerServiceCost() return 900 end
function GetTrainerServiceSkillReq() return "Tailoring", 125 end
function GetTrainerServiceInfo() return "Bolt of Silk" end
for _, name in ipairs({ "BuyMerchantItem", "BuybackItem", "TakeInboxItem", "TakeInboxMoney", "AutoLootMailItem", "SendMail",
    "BuyTrainerService", "RepairAllItems", "TakeTaxiNode" }) do _G[name] = nothing end
function GetRepairAllCost() return 33 end
function UnitName() return "Jaina", "Proudmoore" end
local money = 1000000
function GetMoney() return money end
for _, name in ipairs({ "MerchantFrame", "AuctionHouseFrame", "ClassTrainerFrame", "MailFrame" }) do
    _G[name] = { IsShown = function(self) return self.shown end }
end
C_AddOns, SlashCmdList = {}, {}

-- 1.13.0 saved only totals and entries.
RosettaDB = {
    features = { ledger = { on = true } },
    characters = { J = { ledger = {
        name = "Jaina Proudmoore", start = 999000, last = 1000000, untracked = 0,
        days = { ["2026-12-25"] = { vendor = { 1000, 0 } } },
        entries = { { wall - 86400, "vendor", 1000 } },
    } } },
}
local ns, ledger
local function login()
    ns = { record = RosettaDB.characters.J, UI = {}, Window = dofile("tests/rosetta/window_stub.lua") }
    for _, file in ipairs({ "Util.lua", "Commands.lua", "Features.lua", "Features/LedgerTab.lua", "Features/Ledger.lua", "Features/LedgerItems.lua" }) do
        assert(loadfile(ADDON_PATH .. file))("Rosetta", ns)
    end
    ledger = ns.ledger
    ns.Features.init(RosettaDB)
    eq(ns.Features.error(ns.Features.get("ledger")), nil, "no error")
    fire("PLAYER_ENTERING_WORLD", true, false)
end
login()
local book = RosettaDB.characters.J.ledger
eq(#book.entries, 1, "old entries stay")
eq(ledger.report(nil).net, 1000, "old totals stay")
eq(#ledger.itemReport(nil), 0, "no items yet")

local function pay(amount) money = money + amount; fire("PLAYER_MONEY") end
local function item(name)
    for _, row in ipairs(ledger.itemReport(nil)) do if row.name == name then return row end end
    error("no item " .. name, 2)
end
local function shows(name, side, count, copper, unknown)
    local totals = item(name)[side]
    eq(totals[1] .. " " .. totals[2] .. " " .. totals[3], count .. " " .. copper .. " " .. (unknown or 0), name .. " " .. side)
end
local function history(name, action)
    for _, row in ipairs(ledger.itemHistory(item(name).item, nil)) do
        if row[2] == action then return row[3] .. "/" .. row[4] end
    end
end
local AUCTION = { bought = true, sold = true, deposit = true, bid = true }
-- Items must not hold more than their category, and money must add up.
local function balanced(noItem)
    local days = { auction = 0, vendor = 0 }
    for _, categories in pairs(book.days) do
        for category in pairs(days) do
            local sums = categories[category] or { 0, 0 }
            days[category] = days[category] + sums[1] - sums[2]
        end
    end
    for _, items in pairs(book.items) do
        for _, actions in pairs(items) do
            for action, totals in pairs(actions) do
                local category = AUCTION[action] and "auction" or "vendor"
                days[category] = days[category] - totals[2]
            end
        end
    end
    eq(days.auction, 0, "auction money without an item")
    eq(days.vendor, noItem or 1000, "vendor money without an item")
    eq(book.start + ledger.report(nil).net + book.untracked, money, "sum")
    eq(next(book.errors), nil, "no errors")
end

-- Auction purchases -----------------------------------------------------------

AuctionHouseFrame.shown = true
fire("AUCTION_HOUSE_SHOW")
fire("COMMODITY_PRICE_UPDATED", 10, 120)
C_AuctionHouse.ConfirmCommoditiesPurchase(1, 12)
eq(#book.entries, 1, "a click is not a purchase")
pay(-120)
fire("COMMODITY_PRICE_UPDATED", 15, 120)
C_AuctionHouse.ConfirmCommoditiesPurchase(1, 8)
pay(-120)
shows("Silk", "bought", 20, -240)
fire("COMMODITY_PRICE_UPDATED", 15, 150)
C_AuctionHouse.ConfirmCommoditiesPurchase(1, 10)
fire("COMMODITY_PURCHASE_FAILED")
advance(1)
eq(#book.entries, 3, "a failed purchase is nothing")
inbox = { { subject = "Auction won: Silk", kind = "buyer", item = "Silk", bid = 120, count = 12 } }
TakeInboxItem(1, 1)
shows("Silk", "bought", 20, -240)
login()
book = RosettaDB.characters.J.ledger
fire("AUCTION_HOUSE_SHOW")
shows("Silk", "bought", 20, -240)
balanced()

-- One row lists 30 of the same item for 25 each.
auctions = { { auctionID = 77, itemKey = { itemID = 2 }, quantity = 30, buyoutAmount = 25 },
    { auctionID = 78, itemKey = { itemID = 7 }, quantity = 1, buyoutAmount = 9000 } }
fire("ITEM_SEARCH_RESULTS_UPDATED", { itemID = 2 })
C_AuctionHouse.PlaceBid(77, 25)
pay(-25)
C_AuctionHouse.PlaceBid(77, 75)
pay(-75)
shows("Wool", "bought", 4, -100)
C_AuctionHouse.PlaceBid(999, 60) -- not in the list
pay(-60)
eq(book.entries[#book.entries][5], nil, "unknown item")
eq(book.entries[#book.entries][2], "auction", "but still the auction house")
eq(ledger.report(nil).totals.auction[2], 400, "auction out")
book.days[date("%Y-%m-%d")].auction[2] = 340 -- leave the unknown one out of the checks below
book.start = book.start - 60
balanced()

-- Bids: outbid and refunded, then won.
C_AuctionHouse.PlaceBid(78, 500)
pay(-500)
eq(item("Robe").net, -500, "an open bid is money spent")
shows("Robe", "bought", 0, 0)
MailFrame.shown = true
fire("MAIL_SHOW")
inbox = { { subject = "Outbid on Robe", money = 500 } }
TakeInboxMoney(1)
pay(500)
eq(item("Robe").net, 0, "the refund cancels the bid")
eq(#book.bids, 0, "bid closed")
C_AuctionHouse.PlaceBid(78, 600)
pay(-600)
inbox = { { subject = "Auction won: Robe", kind = "buyer", item = "Robe", bid = 600 } }
AutoLootMailItem(1)
TakeInboxItem(1, 1)
shows("Robe", "bought", 1, -600)
eq(item("Robe").net, -600, "a won bid is a purchase")
balanced()

-- Auction sales -------------------------------------------------------------------

C_AuctionHouse.PostCommodity({ id = 6 }, 2, 10, 300)
C_AuctionHouse.ConfirmPostCommodity({ id = 6 }, 2, 10, 300)
pay(-30)
C_AuctionHouse.PostItem({ id = 7 }, 2, 1, nil, 5000)
pay(-44) -- the client's estimate was off
eq(history("Silk Bolt", "deposit"), "10/-30", "deposit")
eq(history("Robe", "deposit"), "1/-44", "deposit without an exact amount")
inbox = {
    { subject = "Auction successful: Silk Bolt", kind = "seller", item = "Silk Bolt", bid = 3000, deposit = 30, cut = 150, count = 10, money = 2880 },
    { subject = "Auction successful: Robe", kind = "seller", item = "Robe", bid = 5000, deposit = 44, cut = 250, money = 4794 },
    { subject = "Auction successful: Odd Thing (3)", kind = "seller", item = "Odd Thing (3)", bid = 100, cut = 5, money = 95 },
}
TakeInboxMoney(1)
AutoLootMailItem(2)
TakeInboxMoney(3)
pay(2880)
pay(4794 + 95) -- two mails in one change
shows("Silk Bolt", "sold", 10, 3000)
shows("Robe", "sold", 0, 5000, 1)
shows("Odd Thing", "sold", 3, 100)
eq(item("Silk Bolt").net, 2850, "the net is the money")
eq(history("Silk Bolt", "sold") .. " " .. history("Silk Bolt", "cut") .. " " .. history("Silk Bolt", "returned"),
    "10/3000 0/-150 0/30", "price, cut and deposit")
eq(history("Odd Thing", "cut") .. " " .. tostring((history("Odd Thing", "returned"))), "0/-5 nil", "no deposit")
eq(item("Silk Bolt").unpaid, 0, "the deposit was paid in the ledger")
-- A deposit from before the ledger was on, partly covered by a later payment that a later sale returns.
local sums = {}
book.items["2026-12-01"] = { Old = { sold = { 2, 1150, 0, 1000, 50 } } }
book.items["2026-12-02"] = { Old = { deposit = { 1, -120, 0 } } }
book.items["2026-12-03"] = { Old = { sold = { 1, 625, 0, 500, 25 } } }
for _, row in ipairs(ledger.itemHistory("Old", nil)) do sums[#sums + 1] = row[1]:sub(-2) .. row[2] .. row[4] end
eq(table.concat(sums, " "), "03sold500 03cut-25 03returned120 03unpaid30 02deposit-120 01sold1000 01cut-50 01unpaid200",
    "returned deposits without a payment")
eq(item("Old").unpaid, 230, "their sum")
eq(item("Old").net, 1655, "are part of the net")
for _, day in ipairs({ "2026-12-01", "2026-12-02", "2026-12-03" }) do book.items[day] = nil end
local sale = book.items[date("%Y-%m-%d")][6].sold
eq(sale[4] .. " " .. sale[5], "3000 150", "gross and cut")
RosettaDB.ledgerItems["Odd Thing"] = 5
eq(item("Thread").sold[1], 3, "a name gets its ID once it is known")
RosettaDB.ledgerItems["Odd Thing"] = nil
balanced()

-- Vendor ------------------------------------------------------------------------------

MailFrame.shown, MerchantFrame.shown = false, true
fire("MERCHANT_SHOW")
BuyMerchantItem(1, 20)
pay(-240)
BuyMerchantItem(2)
pay(-50)
BuyMerchantItem(2, 15)
pay(-150)
shows("Thread", "bought", 20, -240)
shows("Wool", "bought", 24, -300)
-- Several sales at once: one by one, merged, and in another order.
bag = { { 1, 5 }, { 2, 3 }, { 3, 4 }, { 1, 5 }, { 5, 1 } }
for slot = 1, 5 do C_Container.UseContainerItem(0, slot) end
pay(500)
pay(120 + 28)
pay(500)
shows("Silk", "sold", 10, 1000)
shows("Wool", "sold", 3, 120)
shows("Grey Rag", "sold", 4, 28)
bag = { { 3, 2 }, { 1, 1 }, { 3, 10 } }
C_MerchantFrame.SellAllJunkItems()
pay(84)
shows("Grey Rag", "sold", 16, 112)
BuybackItem(1)
pay(-80)
shows("Wool", "sold", 1, 40)
bag = { { 4, 1 } }
C_Container.UseContainerItem(0, 1)
pay(320) -- damaged
shows("Worn Boots", "sold", 1, 320)
RepairAllItems()
bag = { { 2, 1 } }
C_Container.UseContainerItem(0, 1)
pay(-33)
pay(40)
eq(ledger.report(nil).totals.repairs[2], 33, "repairs stay apart")
balanced()
pay(77) -- dragged onto the merchant, which no click names
eq(book.entries[#book.entries][5], nil, "no guess")
balanced(1077)
MerchantFrame.shown = false
C_Container.UseContainerItem(0, 1)
pay(40)
advance(5)
eq(book.entries[#book.entries][2], "other", "using an item elsewhere is no sale")

-- Crafts and training ----------------------------------------------------------------

for _ = 1, 3 do
    fire("UNIT_SPELLCAST_SUCCEEDED", "player", "guid", 900)
    fire("TRADE_SKILL_ITEM_CRAFTED_RESULT", { itemID = 6, quantity = 1 })
end
fire("UNIT_SPELLCAST_SUCCEEDED", "player", "guid", 901)
fire("UNIT_SPELLCAST_SUCCEEDED", "player", "guid", 133)
local today = date("%Y-%m-%d")
eq(book.crafts[today][900], 3, "crafts")
eq(book.crafts[today][133], nil, "other spells")
eq(book.made[today][6], 3, "made")
local recipe = RosettaDB.ledgerRecipes[900]
eq(recipe.name .. " " .. recipe.profession .. " " .. recipe.item, "Bolt of Silk Tailoring 6", "recipe")
eq(recipe.reagents[1], 4, "reagents of one craft")
eq(recipe.reagents[5], nil, "optional reagents are left out")
local lookups = 0
C_TradeSkillUI.GetRecipeSchematic = function() lookups = lookups + 1 end
fire("UNIT_SPELLCAST_SUCCEEDED", "player", "guid", 133)
eq(lookups, 0, "an ordinary spell is checked once")

BuyTrainerService(3)
pay(-900)
eq(book.training[today].Tailoring, 900, "training by profession")
eq(book.entries[#book.entries][4], "Bolt of Silk", "training note")
balanced(1077)

-- Names without an ID -----------------------------------------------------------------

local day = book.items[today]
day.Gem, day.Bomb, day.Ore, day.Ring = { sold = { 1, 95, 0, 100, 5 } }, { sold = { 1, 95, 0, 100, 5 } },
    { sold = { 1, 95, 0, 100, 5 } }, { sold = { 1, 95, 0, 100, 5 } }
eq(item("Gem").item, "Gem", "no ID yet")
assert(ledger.itemIcon("Gem"):find("QuestionMark", 1, true), "an unknown icon")
NAMES[50], NAMES[51], NAMES[52], NAMES[53], NAMES[54] = "Gem", "Bomb", "Ore", "Ring", "Unrelated"
local cached, asked = { [50] = true, [54] = true }, {}
C_Item.GetItemNameByID = function(id) return (id < 50 or cached[id]) and NAMES[id] or nil end
C_Item.IsItemDataCachedByID = function(id) return id < 50 or cached[id] == true end
C_Item.RequestLoadItemDataByID = function(id) asked[#asked + 1] = id end
C_Item.GetItemIconByID = function(id) return id < 60 and 1000 + id or nil end
local reads = 0
C_TradeSkillUI.GetBaseProfessionInfo = function() return { professionID = 202 } end
C_TradeSkillUI.GetAllRecipeIDs = function() return { 1, 2 } end
C_TradeSkillUI.GetRecipeSchematic = function(id)
    reads = reads + 1
    if id == 2 then error("no such recipe") end
    return { outputItemID = 51, reagentSlotSchematics = { { reagents = { { itemID = 50 }, { itemID = 54 } } } } }
end
fire("TRADE_SKILL_LIST_UPDATE")
eq(item("Gem").item, 50, "a reagent is identified")
eq(ledger.resolve("Bomb"), "Bomb", "an item that is not loaded waits")
eq(table.concat(asked, ","), "51", "and is requested")
cached[51] = true
fire("ITEM_DATA_LOAD_RESULT", 51, true)
eq(item("Bomb").item, 51, "until it is loaded")
eq(RosettaDB.ledgerItems.Unrelated, nil, "other items are not saved")
fire("TRADE_SKILL_LIST_UPDATE")
eq(reads, 2, "a profession is read once")
local redraws, changed = 0, ledger.changed
ledger.changed = function() redraws = redraws + 1 end
advance(1)
eq(redraws, 1, "the page is drawn again once")
ledger.changed = changed
cached[52] = true
fire("COMMODITY_SEARCH_RESULTS_UPDATED", 52)
eq(ledger.resolve("Ore"), 52, "an item looked at in the auction house")
cached[53] = true
C_AuctionHouse.GetOwnedAuctions = function() return { { itemKey = { itemID = 53 } } } end
fire("OWNED_AUCTIONS_UPDATED")
eq(ledger.resolve("Ring"), 53, "the player's own auctions")
eq(ledger.itemIcon("Ring"), "|T1053:14:14:0:0:64:64:5:59:5:59|t ", "icon")
day.Wand = { sold = { 1, 95, 0, 100, 5 } }
C_Item.GetItemInfoInstant = function(id) if id == "Wand" then return 55 end end
eq(ledger.resolve("Wand"), 55, "an item the client finds by name")

print("ledger items tests passed")
