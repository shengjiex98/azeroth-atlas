-- Run with lua5.1 from the repository root.
local ADDON_PATH = "Interface/AddOns/Rosetta/"
local PREFIX = "|cff33ff99Rosetta|r "
local report = print
local messages, timers, frame = {}, {}, nil
local now, map, level, combat, bankFree = 0, 1426, 35, false, 0
local hiddenQuests = 0
local quests, items, log, complete, done, trivial = {}, {}, {}, {}, {}, {}
local bags, sizes, families = {}, {}, { [0] = 0, [1] = 0, [2] = 32, [5] = 0 }
local guide, moves, bagReads, indexReads, idReads = nil, {}, 0, 0, 0

local function eq(actual, expected, label)
    if actual ~= expected then
        error(("%s: expected %s, got %s"):format(label, tostring(expected), tostring(actual)), 2)
    end
end

local function includes(output, fragment)
    assert(output:find(fragment, 1, true), ("missing %q in:\n%s"):format(fragment, output))
end

local function excludes(output, fragment)
    assert(not output:find(fragment, 1, true), ("unexpected %q in:\n%s"):format(fragment, output))
end

local function output()
    local text = table.concat(messages, "\n")
    messages = {}
    return text
end

local function advance(seconds)
    now = now + (seconds or 0)
    local pending = timers
    timers = {}
    for _, timer in ipairs(pending) do
        if timer.at <= now then
            timer.callback()
        else
            timers[#timers + 1] = timer
        end
    end
end

local function fire(event, ...)
    if frame.events[event] then frame.handler(frame, event, ...) end
end

local ns
-- Without arguments: what the Bag check tab lists.
local function slash(args)
    if not args then return table.concat(ns.BagCheck.report(), "\n") end
    SlashCmdList.ROSETTA(args)
    return output()
end

local function item(id, name, class, fields)
    local row = fields or {}
    row.name, row.class = name, class
    row.link = ("|cff1eff00|Hitem:%d:0|h[%s]|h|r"):format(id, name)
    items[id] = row
    return id
end

local function stack(id, count)
    return { itemID = id, hyperlink = items[id].link, stackCount = count or 1 }
end

local function fill(bag, ...)
    bags[bag] = { ... }
    sizes[bag] = select("#", ...)
end

local function quest(id, level, name, fields)
    local row = fields or {}
    row.level, row.name = level, name
    quests[id] = row
end

function CreateFrame()
    frame = { events = {} }
    function frame:RegisterEvent(event) self.events[event] = true end
    function frame:SetScript(_, handler) self.handler = handler end
    return frame
end

function GetTime() return now end
function time() return 1700000000 + math.floor(now) end
function debugprofilestop() return 0 end
function UnitLevel() return level end
function UnitName() return "Tester" end
function GetRealmName() return "Test Realm" end
function InCombatLockdown() return combat end
function strtrim(s) return s:match("^%s*(.-)%s*$") end
function print(message)
    eq(message:sub(1, #PREFIX), PREFIX, "Rosetta chat prefix")
    messages[#messages + 1] = message:sub(#PREFIX + 1)
end

SlashCmdList = {}
Enum = { BagIndex = { ReagentBag = 5, CharacterBankTab_1 = 6, Keyring = -1 }, BankType = { Character = 0 } }
KEYRING_CONTAINER = Enum.BagIndex.Keyring
C_Timer = { After = function(delay, callback) timers[#timers + 1] = { at = now + delay, callback = callback } end }
C_Map = { GetBestMapForUnit = function() return map end }
C_Item = {
    GetItemInfoInstant = function(id) return id, nil, nil, nil, nil, items[id].class end,
    GetItemInfo = function(id) return items[id].name, items[id].link end,
}
C_QuestLog = {
    GetNumQuestLogEntries = function()
        local quests = hiddenQuests
        for _, id in ipairs(log) do if id > 0 then quests = quests + 1 end end
        return #log, quests
    end,
    GetInfo = function(index)
        local id = log[index]
        return id and id > 0 and { questID = id, title = quests[id].name } or { isHeader = true }
    end,
    IsComplete = function(id) return complete[id] == true end,
    IsQuestFlaggedCompleted = function(id) return done[id] == true end,
    IsQuestTrivial = function(id)
        if trivial[id] == nil then error("triviality unavailable") end
        return trivial[id]
    end,
    GetQuestObjectives = function(id) return quests[id].clientObjectives end,
}

function GetQuestLogSpecialItemInfo(index)
    local id = quests[log[index]].specialItem
    if id then return items[id].link end
end

local function move(bag, slot)
    assert(bankFree > 0, "attempted to deposit with a full bank")
    moves[#moves + 1] = bags[bag][slot].itemID
    bags[bag][slot] = nil
    bankFree = bankFree - 1
end

C_Container = {
    GetContainerNumSlots = function(bag) return sizes[bag] or 0 end,
    GetContainerNumFreeSlots = function(bag)
        if bag == 6 then return bankFree, 0 end
        if bag == KEYRING_CONTAINER then return 12, 0 end
        local count = 0
        for i = 1, sizes[bag] or 0 do if not bags[bag][i] then count = count + 1 end end
        return count, families[bag]
    end,
    GetContainerItemInfo = function(bag, slot)
        bagReads = bagReads + 1
        return bags[bag] and bags[bag][slot]
    end,
    GetContainerItemQuestInfo = function(bag, slot)
        local row = items[bags[bag][slot].itemID]
        return { isQuestItem = row.questItem, questID = row.clientStart }
    end,
    UseContainerItem = function(bag, slot, unit, bankType)
        eq(unit, nil, "deposit uses no unit target")
        eq(bankType, Enum.BankType.Character, "deposit targets the character bank")
        move(bag, slot)
    end,
}

LibStub = setmetatable({}, { __call = function(_, name)
    eq(name, "AceAddon-3.0", "guide library")
    return { GetAddon = function(_, addon) eq(addon, "RXPGuides", "guide addon"); return { currentGuide = guide } end }
end })
RXPCData = { currentStep = 45 }

local db = {
    Quest = {
        GetAllIds = function()
            idReads = idReads + 1
            local ids = {}
            for id in pairs(quests) do ids[#ids + 1] = id end
            table.sort(ids)
            return ids
        end,
        GetAll = function(id, fields)
            indexReads = indexReads + 1
            local row = {}
            for i, field in ipairs(fields) do row[i] = quests[id][field] end
            return row
        end,
        questLevel = function(id) return quests[id].level end,
        name = function(id) return quests[id].name end,
        nextQuestInChain = function(id) return quests[id].nextQuestInChain or 0 end,
    },
    Item = {
        startQuest = function(id) return items[id].startQuest or 0 end,
        relatedQuests = function(id) return items[id].related end,
    },
}

local mixed = item(100, "Mixed Links", 12, { startQuest = 17, clientStart = 18, related = { 15, 10 } })
local unused = item(101, "Unused Token", 12)
local clientOnly = item(102, "Thicket Raptor Meat", 12)
local specialOnly = item(103, "Special-only Item", 12)
local indexedStart = item(104, "Indexed Quest Starter", 15)
quest(10, 26, "Objective Quest", { objectives = { [3] = { { mixed, "Mixed Links" } } } })
quest(11, 26, "Source Quest", { sourceItemId = mixed })
quest(12, 26, "Required Source Quest", { requiredSourceItems = { mixed } })
quest(13, 26, "Item Giver Quest", { startedBy = { [3] = { mixed, indexedStart } } })
quest(14, 26, "Extra Objective Quest", { extraObjectives = { { [5] = { { "item", mixed }, { "object", unused } } } } })
quest(15, 26, "Item Table Quest")
quest(16, 26, "Name Match Quest", { clientObjectives = {
    { type = "item", text = "4/4 Thicket Raptor Meat" }, { type = "item", text = "1/1 Mixed Links" },
    { type = "monster", text = "1/1 Unused Token" }, { type = "item", text = "1/1 Unused Token Fragment" },
} })
quest(17, 26, "Database Starting Quest")
quest(18, 26, "Client Starting Quest")
quest(19, 26, "Special Item Quest", { specialItem = specialOnly })

local gone = item(120, "Turned-In Memento", 12, { related = { 30, 31 } })
local grey = item(121, "Old Token", 12, { related = { 32 } })
local completeInLog = item(122, "Ready-to-Turn-In Item", 12, { related = { 33 } })
local guideOnly = item(123, "Guide Drop Item", 15, { questItem = true, related = { 34 } })
local both = item(124, "Grey and Guide Item", 12, { related = { 35 } })
local another = item(125, "Second Grey and Guide Item", 12, { related = { 35 } })
local laterTurnin = item(126, "Later Turn-in Item", 12, { related = { 36 } })
local pastAbandon = item(127, "Past Abandon Item", 12, { related = { 37 } })
local chain = item(128, "Chain Item", 12, { related = { 38 } })
local shared = item(129, "Shared Quest Item", 12, { related = { 35, 41 } })
local apiTrivial = item(130, "Client Grey Item", 12, { related = { 42 } })
local apiNontrivial = item(131, "Client Active Item", 12, { related = { 43 } })
local unknown = item(132, "Unknown Level Item", 12, { related = { 44 } })
local boundary = item(133, "Boundary Item", 12, { related = { 45 } })
local multiActive = item(134, "Two Active Quests Item", 12, { related = { 34, 35 } })
local chainGuide = item(135, "Guide Overrides Chain Item", 12, { related = { 46 } })
local apiStarter = item(136, "Container API Starter", 15, { clientStart = 41 })
local dbStarter = item(137, "Database API Starter", 15, { startQuest = 41 })
local marked = item(138, "Client Quest Flag", 15, { questItem = true })

quest(30, 35, "Finished Quest")
quest(31, 35, "Other Finished Quest")
quest(32, 27, "Old Quest")
quest(33, 26, "Complete In Log Quest")
quest(34, 35, "Guide Drop Quest")
quest(35, 26, "Grey and Guide Quest", {
    clientObjectives = { { type = "item", text = "0/6 Grey and Guide Item" } },
})
quest(36, 35, "Later Turn-in Quest")
quest(37, 35, "Past Abandon Quest")
quest(38, 26, "Grey Chain Opener", { nextQuestInChain = 39 })
quest(39, 26, "Grey Link", { nextQuestInChain = 40 })
quest(40, 35, "Chain Finale")
quest(41, 35, "Live Quest")
quest(42, 35, "Client Grey Quest")
quest(43, 26, "Client Active Quest")
quest(44, -1, "Unknown Level Quest")
quest(45, 27, "Boundary Quest")
quest(46, 26, "Guide Drops Chain", { nextQuestInChain = 39 })

ns = { initJournal = function() end, scheduleQuestBackfill = function() end, Window = dofile("tests/rosetta/window_stub.lua") }
for _, file in ipairs({ "Util.lua", "Commands.lua", "QuestItems.lua", "Collectors.lua", "BagCheck.lua", "Core.lua" }) do
    assert(loadfile(ADDON_PATH .. file))("Rosetta", ns)
end
fill(0, stack(mixed), stack(unused), stack(clientOnly), stack(specialOnly))
log = { 0, 16, 19 }
fire("PLAYER_LOGIN")
eq(slash(), "Nothing to do.", "no deletion without QuestieDB")
local function bagItems()
    return ns.collectors.bags.collect()[1].items
end
local rows = bagItems()
eq(rows[1].quests.starts.id, 18, "container API starter preserved")
eq(rows[3].quests.related[1].id, 16, "log objective without QuestieDB")
eq(rows[3].quests.related[1].inLog, true, "log objective is in log")
eq(rows[4].quests.related[1].id, 19, "special item without QuestieDB")
eq(rows[2].quests.related, nil, "partial text and monster objectives ignored")

LibQuestieDB = db
fill(0, stack(mixed), stack(unused), stack(clientOnly), stack(specialOnly), stack(indexedStart))
fire("ADDON_LOADED", "OtherAddon")
eq(idReads, 0, "unrelated addon must not start the index")
fire("ADDON_LOADED", "QuestieDB")
fire("ADDON_LOADED", "QuestieDB")
advance()
eq(idReads, 1, "one index scan queued")
eq(indexReads, 25, "the scan yields after its first batch")
excludes(slash(), "delete")
advance()
fire("ADDON_LOADED", "QuestieDB")
eq(idReads, 1, "the completed index is reused")
advance(1)
rows = ns.record.bags[1].items
eq(rows[1].quests.starts.id, 18, "client starter wins the primary start field")
local related = {}
for _, q in ipairs(rows[1].quests.related) do related[#related + 1] = q.id end
eq(table.concat(related, ","), "10,11,12,13,14,15,16,17", "merged and deduplicated exported relationship sources")
eq(rows[5].quests.starts.id, 13, "startedBy detects a starter for a non-quest class")
local reasons = slash()
includes(reasons, "No quest uses it: delete " .. items[unused].link)
excludes(reasons, "[Mixed Links]")
excludes(reasons, "[Thicket Raptor Meat]")
excludes(reasons, "[Special-only Item]")
hiddenQuests = 1
excludes(slash(), "delete")
hiddenQuests = 0
report("PASS resolver sources, export, late loading, batching and client-only protection")

fill(0, stack(gone), stack(grey), stack(completeInLog), stack(guideOnly), stack(both, 4), stack(both, 2),
    stack(another), stack(laterTurnin), stack(pastAbandon), stack(chain), stack(shared), stack(apiTrivial),
    stack(apiNontrivial), stack(unknown), stack(multiActive), stack(chainGuide))
log = { 33, 34, 35, 36, 37, 42, 43, 46 }
complete[33], done[30], done[31], trivial[42], trivial[43] = true, true, true, true, false
guide = { steps = {
    [44] = { elements = { { tag = "abandon", questId = 37 }, { tag = "complete", questId = 34 } } },
    [45] = { elements = { { tag = "abandon", id = 34 }, { tag = "abandon", ids = { 35, 36, 46 } } } },
    [46] = { elements = { { tag = "turnin", questId = 36 } } },
} }
local verdicts = slash()
includes(verdicts, "Finished Quest (done): delete " .. items[gone].link)
includes(verdicts, "Old Quest is grey: delete " .. items[grey].link)
includes(verdicts, "Guide Drop Quest (guide abandons it): abandon it, then delete " .. items[guideOnly].link)
includes(verdicts, "Grey and Guide Quest (grey, guide abandons it): abandon it, then delete " .. items[both].link
    .. " x6, " .. items[another].link)
includes(verdicts, "Guide Drop Quest (guide abandons it), Grey and Guide Quest (grey, guide abandons it): abandon them")
includes(verdicts, "Client Grey Quest (grey): abandon it, then delete " .. items[apiTrivial].link)
includes(verdicts, "Guide Drops Chain (guide abandons it)")
for _, id in ipairs({ completeInLog, laterTurnin, pastAbandon, chain, shared, apiNontrivial, unknown }) do
    excludes(verdicts, items[id].link)
end
done[40], done[41] = true, true
verdicts = slash()
includes(verdicts, "Grey Chain Opener is grey: delete " .. items[chain].link)
includes(verdicts, items[shared].link)
done[31] = false
excludes(slash(), items[gone].link)
guide.steps[46] = { elements = { { tag = "isQuestComplete", ids = { 34, 35 } } } }
verdicts = slash()
excludes(verdicts, items[guideOnly].link)
includes(verdicts, "Grey and Guide Quest (grey): abandon it, then delete " .. items[both].link)
report("PASS deletion reasons, all-linked-quest vetoes, completed quests, guide steps and chain checks")

fill(0, stack(boundary))
log, guide = {}, nil
for _, check in ipairs({ { 5, 0 }, { 6, 1 }, { 10, 4 }, { 35, 27 }, { 39, 31 }, { 40, 31 }, { 59, 47 }, { 60, 51 } }) do
    level = check[1]
    quests[45].level = check[2] + 1
    eq(slash(), "Nothing to do.", "above Classic grey boundary at level " .. level)
    quests[45].level = check[2]
    includes(slash(), "Boundary Quest is grey")
end
level, quests[45].level = 35, 27
function UnitQuestTrivialLevelRange(unit) eq(unit, "player", "trivial range unit"); return 8 end
eq(slash(), "Nothing to do.", "client range comparison is strict")
quests[45].level = 26
includes(slash(), "Boundary Quest is grey")
UnitQuestTrivialLevelRange = nil
report("PASS Classic grey formula boundaries and client range precedence")

local gear = item(200, "Spare Gear", 4)
local trade = item(201, "Trade Goods", 7)
local recipe = item(202, "Recipe", 9)
local container = item(203, "Spare Bag", 1)
local misc = item(204, "Miscellaneous", 15)
local hearth = item(6948, "Hearthstone", 15)
local potion = item(205, "Potion", 0)
local reagent = item(206, "Reagent", 5)
local ammo = item(207, "Ammo", 6)
local key = item(208, "Key", 13)
local professionBag = item(209, "Herb Bag Contents", 7)
local reagentBag = item(210, "Reagent Bag Contents", 7)
local activeObjective = item(211, "Active Trade Goods", 7)
local equippedBag = item(212, "Equipped Bag", 1)
quest(47, 35, "Active Objective Quest", { clientObjectives = { { type = "item", text = "1/1 Active Trade Goods" } } })
log = { 47 }
C_Container.ContainerIDToInventoryID = function(bag) return bag + 20 end
function GetInventoryItemLink() return items[equippedBag].link end
fill(0, stack(gear), stack(trade, 3), stack(recipe), stack(container), stack(misc), stack(hearth), stack(potion),
    stack(reagent), stack(ammo), stack(key), stack(apiStarter), stack(dbStarter), stack(marked), stack(activeObjective))
fill(1, stack(trade, 2))
fill(2, stack(professionBag))
fill(5, stack(reagentBag))
fire("BANKFRAME_OPENED")
eq(output(), "", "opening the bank prints nothing")
local bankList = slash():match("Bank: .*$")
includes(bankList, items[trade].link .. " x5")
for _, id in ipairs({ gear, recipe, container, misc }) do includes(bankList, items[id].link) end
for _, id in ipairs({ hearth, potion, reagent, ammo, key, apiStarter, dbStarter, marked, activeObjective,
    professionBag, reagentBag, equippedBag }) do excludes(bankList, items[id].link) end
includes(slash("  BaG KeEp " .. items[trade].link), "Keeping " .. items[trade].link)
eq(RosettaDB.bagKeep[trade], true, "keep is account-wide")
includes(slash("bag keep"), items[trade].link)
excludes(slash(), items[trade].link)
includes(slash("bag keep " .. items[trade].link), "Removed from keep list")
eq(RosettaDB.bagKeep[trade], nil, "toggle clears the saved item")
includes(slash("bag keep " .. items[marked].link), "Keeping " .. items[marked].link)
excludes(slash(), items[marked].link)
report("PASS bankable classes and bag types, silent bank opening, counts and keep list")

fill(0, stack(gear), stack(trade, 2), stack(recipe))
fill(1)
map = 1454
fire("PLAYER_ENTERING_WORLD")
eq(output(), "", "bankable items alone do not remind")
map = 1426
fire("ZONE_CHANGED_NEW_AREA")
fill(0, stack(gear), stack(unused))
map = 1454
fire("ZONE_CHANGED_NEW_AREA")
eq(output(), "Orgrimmar: 1 quest item can be deleted. /rs bag lists them.",
    "capital reminder counts quest items only")
fire("ZONE_CHANGED_NEW_AREA")
fire("PLAYER_ENTERING_WORLD")
eq(output(), "", "one reminder per visit")

fill(0, stack(unused), nil, nil, nil, nil, nil)
local before = bagReads
fire("BAG_UPDATE_DELAYED")
eq(bagReads, before, "bag update with five free slots does not scan items for advice")
eq(output(), "", "five free slots do not nudge")
fill(0, stack(unused), nil, nil, nil, nil)
families[1] = nil
fill(1, nil)
fire("BAG_UPDATE_DELAYED")
eq(output(), "", "unknown equipped bag family suppresses an uncertain nudge")
families[1] = 0
fill(1)
fire("BAG_UPDATE_DELAYED")
includes(output(), "No quest uses it: delete " .. items[unused].link)
advance(599)
fire("BAG_UPDATE_DELAYED")
eq(output(), "", "ten-minute nudge cooldown")
advance(1)
fire("BAG_UPDATE_DELAYED")
includes(output(), items[unused].link)
report("PASS capital entry, one reminder per visit, quest-only reminder and low-space cooldown")

fire("BANKFRAME_CLOSED")
eq(slash("bag deposit"), "The bank is closed.", "closed bank")
fill(0, stack(gear), stack(trade, 2), stack(recipe), stack(container), stack(misc))
fire("BANKFRAME_OPENED")
output()
combat = true
eq(slash("bag deposit"), "Leave combat to deposit items.", "combat guard")
combat, bankFree = false, 4
eq(slash("bag deposit"), "", "deposit starts on a timer")
advance()
eq(#moves, 3, "first batch moves at most three slots")
advance()
eq(#moves, 4, "second batch observes remaining bank space")
advance()
eq(output(), "Moved 5 items to the bank. The bank is full.", "reports actual moved units and full bank")
eq(bags[0][5].itemID, misc, "full bank leaves remaining items in bags")

C_Container.UseContainerItem = nil
UseContainerItem = function(bag, slot)
    bags[bag][slot].isLocked = true
    C_Timer.After(0.1, function() move(bag, slot) end)
end
bankFree = 1
slash("bag deposit")
advance()
advance()
eq(output(), "", "a locked asynchronous move has no early success report")
advance(0.11)
eq(output(), "Moved 1 item to the bank.", "legacy API and deferred move confirmation")
fill(0, stack(gear), stack(misc))
bankFree = 2
slash("bag deposit")
fire("BANKFRAME_CLOSED")
fire("BANKFRAME_OPENED")
output()
advance()
eq(output(), "Moved 0 items to the bank. The bank closed.", "closing the bank cancels queued moves across reopen")
report("PASS deposit batching, full bank, combat, legacy use and bank closing")
report("All Rosetta bag check tests passed.")
