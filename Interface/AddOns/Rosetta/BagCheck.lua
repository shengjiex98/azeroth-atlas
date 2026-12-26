local _, ns = ...
local U, QuestItems = ns.U, ns.QuestItems
local get, pack = U.get, U.pack

local BagCheck = {}
ns.BagCheck = BagCheck

local PREFIX = "|cff33ff99Rosetta|r "
local CAPITALS = {
    [1453] = "Stormwind", [1454] = "Orgrimmar", [1455] = "Ironforge",
    [1456] = "Thunder Bluff", [1457] = "Darnassus", [1458] = "Undercity",
}
local BANK_EXCLUDED = { [0] = true, [5] = true, [6] = true, [13] = true }
local MOVES_PER_FRAME = 3
local city, cityAnnounced, lastNudge, deposit

local function say(message)
    print(PREFIX .. message)
end

local function keepList()
    return type(RosettaDB.bagKeep) == "table" and RosettaDB.bagKeep or {}
end

local function greyLevel(level)
    if level <= 5 then return 0 end
    if level <= 39 then return level - 5 - math.floor(level / 10) end
    if level <= 59 then return level - 1 - math.floor(level / 5) end
    return level - 9
end

local function guideDrops()
    local guide, current = U.currentGuide()
    local abandons, uses = {}, {}
    if not (guide and guide.steps and type(current) == "number" and current >= 1) then return abandons end
    for i, step in pairs(guide.steps) do
        if type(i) == "number" and i >= current then
            for _, element in ipairs(step.elements or {}) do
                local target = element.tag == "abandon" and abandons or uses
                local questID, id = tonumber(element.questId), tonumber(element.id)
                if questID then target[questID] = true end
                if id then target[id] = true end
                for _, value in pairs(type(element.ids) == "table" and element.ids or {}) do
                    local id = tonumber(value)
                    if id then target[id] = true end
                end
            end
        end
    end
    for questID in pairs(uses) do abandons[questID] = nil end
    return abandons
end

local function questVerdicts(log)
    local QL = C_QuestLog or {}
    local quest = LibQuestieDB.Quest
    local level = get(UnitLevel, "player")
    local range = get(UnitQuestTrivialLevelRange, "player")
    local drops = guideDrops()
    local verdicts = {}

    local function state(id)
        return QuestItems.state(id, log)
    end

    local function trivial(q)
        if q.inLog then
            local result = get(QL.IsQuestTrivial, q.id)
            if type(result) == "boolean" then return result end
        end
        if type(q.level) ~= "number" or q.level < 0 or type(level) ~= "number" or level < 1 then return end
        if type(range) == "number" then return q.level < level - range end
        return q.level <= greyLevel(level)
    end

    local function leadsOn(q)
        local id = q.id
        for _ = 1, 5 do
            local ok, nextID = pcall(quest.nextQuestInChain, id)
            if not ok or (nextID ~= nil and type(nextID) ~= "number") then return true end
            if not nextID or nextID == 0 then return false end
            local nextQuest = state(nextID)
            if nextQuest.completed ~= true and trivial(nextQuest) ~= true then return true end
            id = nextID
        end
        return false
    end

    return function(id)
        if verdicts[id] ~= nil then return verdicts[id] end
        local q = state(id)
        local dropped = q.inLog and drops[id]
        local grey = trivial(q) == true and not leadsOn(q)
        local needed
        if q.inLog then
            needed = q.complete ~= false or (not grey and not dropped)
        else
            needed = q.completed ~= true and not grey
        end
        local verdict = not needed and { quest = q, grey = grey, dropped = dropped }
        verdicts[id] = verdict
        return verdict
    end
end

local function questName(q)
    return q.name or "Quest " .. q.id
end

local function deletionGroup(links, verdictFor)
    if not links.readable then return end
    local ids = {}
    for id, verified in pairs(links.quests) do
        if not verified then return end
        ids[#ids + 1] = id
    end
    if #ids == 0 then return "unused", "No quest uses it", false end
    table.sort(ids)

    local allDone, firstGrey = true, nil
    local active = {}
    for _, id in ipairs(ids) do
        local result = verdictFor(id)
        if not result then return end
        local q = result.quest
        allDone = allDone and q.completed == true
        if result.grey then firstGrey = firstGrey or q end
        if q.inLog then active[#active + 1] = result end
    end

    if #active > 0 then
        local activeIDs, labels = {}, {}
        for _, result in ipairs(active) do
            local reasons = {}
            if allDone then
                reasons[1] = "done"
            else
                if result.grey then reasons[#reasons + 1] = "grey" end
                if result.dropped then reasons[#reasons + 1] = "guide abandons it" end
            end
            activeIDs[#activeIDs + 1] = result.quest.id
            labels[#labels + 1] = questName(result.quest) .. " (" .. table.concat(reasons, ", ") .. ")"
        end
        local advice = #active == 1 and "abandon it, then delete " or "abandon them, then delete "
        local key = table.concat(activeIDs, ",") .. (allDone and " done" or "")
        return key, table.concat(labels, ", "), advice
    end
    if allDone then
        return ids[1] .. " done", questName(verdictFor(ids[1]).quest) .. " (done)", false
    end
    if firstGrey then return firstGrey.id .. " grey", questName(firstGrey) .. " is grey", false end
end

local function freeSlots(bag)
    local CI = C_Container or {}
    local slots = pack(CI.GetContainerNumFreeSlots or GetContainerNumFreeSlots, bag)
    if slots then return slots[1], slots[2] end
end

local function normalBag(bag, family)
    return bag ~= U.reagentBag and (bag == 0 or family == 0)
end

local function bankable(item, links, keep)
    return not keep[item.id] and item.id ~= 6948 and item.classID ~= nil and not BANK_EXCLUDED[item.classID]
        and not QuestItems.isCandidate(item, links) and not links.inObjectives
end

local function scan(wantQuest, wantBank)
    local groups, bank = {}, {}
    local questCount, bankCount = 0, 0
    wantQuest = wantQuest and QuestItems.ready()
    if not (wantQuest or wantBank) then return groups, bank, questCount, bankCount end
    local keep, log = keepList(), QuestItems.readLog()
    local verdictFor
    local CI = C_Container or {}
    for _, bag in ipairs(U.playerBagIDs()) do
        local normal
        if wantBank then
            local _, family = freeSlots(bag)
            normal = normalBag(bag, family)
        end
        if wantQuest or normal then
            local size = get(CI.GetContainerNumSlots or GetContainerNumSlots, bag) or 0
            for slot = 1, size do
                local item = U.containerItem(bag, slot)
                if item and not keep[item.id] then
                    local links = QuestItems.resolve(item, log)
                    if QuestItems.isCandidate(item, links) then
                        if wantQuest and log.readable then
                            verdictFor = verdictFor or questVerdicts(log)
                            local key, label, advice = deletionGroup(links, verdictFor)
                            if key then
                                local group = groups[key] or { label = label, advice = advice, items = {} }
                                groups[key] = group
                                group.items[#group.items + 1] = item
                                questCount = questCount + (item.count or 1)
                            end
                        end
                    elseif normal and bankable(item, links, keep) then
                        bank[#bank + 1] = { bag = bag, item = item }
                        bankCount = bankCount + (item.count or 1)
                    end
                end
            end
        end
    end
    return groups, bank, questCount, bankCount
end

local function itemLabel(item)
    return item.link or "[" .. (item.name or "Item " .. item.id) .. "]"
end

local function listItems(header, items, add)
    local totals, labels = {}, {}
    for _, item in ipairs(items) do
        local label = itemLabel(item)
        if not totals[label] then labels[#labels + 1] = label end
        totals[label] = (totals[label] or 0) + (item.count or 1)
    end
    local line = {}
    for i, label in ipairs(labels) do
        local count = totals[label]
        line[#line + 1] = count == 1 and label or label .. " x" .. count
        if #line == 4 or i == #labels then
            add(header .. table.concat(line, ", "))
            line, header = {}, "  "
        end
    end
end

local function listQuests(groups, add)
    local sorted = {}
    for _, group in pairs(groups) do sorted[#sorted + 1] = group end
    table.sort(sorted, function(a, b) return a.label < b.label end)
    for _, group in ipairs(sorted) do
        listItems(group.label .. ": " .. (group.advice or "delete "), group.items, add)
    end
end

local function listBank(bank, add)
    local items = {}
    for _, entry in ipairs(bank) do items[#items + 1] = entry.item end
    listItems("Bank: ", items, add)
end

local function checkCity(recheck)
    local map = C_Map and get(C_Map.GetBestMapForUnit, "player")
    if not map or (map == city and (not recheck or cityAnnounced)) then return end
    if map ~= city then city, cityAnnounced = map, false end
    local name = CAPITALS[map]
    if not name then return end
    local _, _, questCount = scan(true, false)
    if questCount == 0 then return end
    cityAnnounced = true
    say(("%s: %d quest item%s can be deleted. /rs bag lists them.")
        :format(name, questCount, questCount == 1 and "" or "s"))
end

function BagCheck.indexReady()
    if CAPITALS[city] then checkCity(true) end
end

local function checkLowSpace()
    local now = get(GetTime) or get(time)
    if not (QuestItems.ready() and now) or (lastNudge and now - lastNudge < 600) then return end
    local free = 0
    local CI = C_Container or {}
    for _, bag in ipairs(U.playerBagIDs()) do
        local count, family = freeSlots(bag)
        if normalBag(bag, family) then
            if count == nil then return end
            free = free + count
        elseif bag ~= U.reagentBag and family == nil and (get(CI.GetContainerNumSlots or GetContainerNumSlots, bag) or 0) > 0 then
            return
        end
    end
    if free > 4 then return end
    local groups = scan(true, false)
    if not next(groups) then return end
    lastNudge = now
    listQuests(groups, say)
end

-- Bag addons such as Baganator hide Blizzard's BankFrame, so ask the bank API instead.
local function bankOpen()
    if not ns.bankOpen then return false end
    local bankType = Enum and Enum.BankType and Enum.BankType.Character
    if not (C_Bank and C_Bank.CanUseBank and bankType) then return true end
    return get(C_Bank.CanUseBank, bankType) ~= false
end

local function inCombat()
    return get(InCombatLockdown) or get(UnitAffectingCombat, "player")
end

local function bankFreeSlots()
    local free = 0
    for _, bag in ipairs(U.bankBagIDs()) do free = free + (freeSlots(bag) or 0) end
    return free
end

local function sameItem(first, second)
    return first and first.id == second.id and first.link == second.link
end

local function runDeposit()
    local job = deposit
    local waiting
    -- UseContainerItem has no success return. Wait for the source stack to shrink or disappear.
    for i, entry in pairs(job.pending) do
        local item, locked, read = U.containerItem(entry.bag, entry.item.slot)
        local remaining = 0
        if sameItem(item, entry.item) then remaining = item.count end
        if read and not locked and remaining and remaining < entry.item.count then
            job.moved = job.moved + entry.item.count - remaining
            job.pending[i] = nil
        elseif job.retries < 20 then
            waiting = true
        end
    end
    if waiting then
        job.retries = job.retries + 1
        C_Timer.After(0.05, runDeposit)
        return
    end

    local stopped = job.stopped
    if not stopped and not bankOpen() then stopped = "The bank closed." end
    if not stopped and inCombat() then stopped = "Deposit stopped in combat." end
    local free
    if not stopped and job.queue[job.cursor] then
        free = bankFreeSlots()
        if free == 0 then stopped = "The bank is full." end
    end
    if stopped or not free then
        deposit = nil
        say(("Moved %d item%s to the bank."):format(job.moved, job.moved == 1 and "" or "s")
            .. (stopped and " " .. stopped or ""))
        return
    end

    job.pending, job.retries = {}, 0
    local log = QuestItems.readLog()
    for _ = 1, math.min(MOVES_PER_FRAME, free) do
        local entry = job.queue[job.cursor]
        if not entry or job.stopped or not bankOpen() or inCombat() then break end
        job.cursor = job.cursor + 1
        local item, locked = U.containerItem(entry.bag, entry.item.slot)
        local _, family = freeSlots(entry.bag)
        if not locked and sameItem(item, entry.item) and item.count and normalBag(entry.bag, family) then
            local links = QuestItems.resolve(item, log)
            if bankable(item, links, keepList()) and job.use(entry.bag, item.slot) then
                job.pending[#job.pending + 1] = { bag = entry.bag, item = item }
            end
        end
    end
    C_Timer.After(0, runDeposit)
end

local function startDeposit()
    if not bankOpen() then return say("The bank is closed.") end
    if inCombat() then return say("Leave combat to deposit items.") end
    if deposit then return say("A deposit is already running.") end
    local modern = C_Container and C_Container.UseContainerItem
    local use = modern or UseContainerItem
    if not (use and C_Timer and C_Timer.After) then return say("Deposit is unavailable.") end
    local _, bank = scan(false, true)
    if #bank == 0 then return say("Nothing to deposit.") end
    local bankType = modern and Enum and Enum.BankType and Enum.BankType.Character
    deposit = {
        queue = bank, cursor = 1, moved = 0, pending = {}, retries = 0,
        use = function(bag, slot)
            if bankType then return pcall(use, bag, slot, nil, bankType) end
            return pcall(use, bag, slot)
        end,
    }
    C_Timer.After(0, runDeposit)
end

local function keepCommand(link)
    local keep = keepList()
    if link ~= "" then
        local id = tonumber(link:match("|Hitem:(%d+)[:|]"))
        if not id or id == 0 then return say("Use /rs bag keep <item link>.") end
        RosettaDB.bagKeep = keep
        keep[id] = not keep[id] or nil
        say((keep[id] and "Keeping " or "Removed from keep list: ") .. link .. ".")
        return
    end

    local ids, items = {}, {}
    for id, enabled in pairs(keep) do
        if type(id) == "number" and enabled then ids[#ids + 1] = id end
    end
    table.sort(ids)
    for _, id in ipairs(ids) do
        local info = pack(C_Item and C_Item.GetItemInfo or GetItemInfo, id)
        items[#items + 1] = U.itemRecord(info and info[2], id, 1)
    end
    if #items == 0 then return say("The keep list is empty.") end
    listItems("Keep: ", items, say)
end

---Returns the quest items to delete and the items to bank, as lines of text.
function BagCheck.report()
    local lines = {}
    local function add(line) lines[#lines + 1] = line end
    local groups, bank = scan(true, true)
    listQuests(groups, add)
    listBank(bank, add)
    if #lines == 0 then add("Nothing to do.") end
    return lines
end

function BagCheck.command(args)
    if not ns.record then return say("Character data is still loading.") end
    args = strtrim(args or "")
    if args == "" then return ns.Window.toggle("bag") end
    local command, rest = args:match("^(%S+)%s*(.*)$")
    command = command:lower()
    if command == "keep" then return keepCommand(rest) end
    if command == "deposit" and rest == "" then return startDeposit() end
    say("Use /rs bag, /rs bag keep or /rs bag deposit.")
end

function BagCheck.onEvent(event)
    if event == "PLAYER_ENTERING_WORLD" or event == "ZONE_CHANGED_NEW_AREA" then
        checkCity(false)
    elseif event == "BAG_UPDATE_DELAYED" then
        checkLowSpace()
        ns.Window.refresh("bag")
    elseif event == "BANKFRAME_CLOSED" then
        if deposit then deposit.stopped = "The bank closed." end
        ns.Window.refresh("bag")
    end
end

ns.addCommand("bag", "[keep <item link> | deposit]", "lists quest items to delete and items to bank.", BagCheck.command)

ns.Window.addTab({
    key = "bag", name = "Bag check", icon = "INV_Misc_Bag_08", settings = { "Deposit to the bank", "Quest items to delete" },
    build = function(page)
        local UI = ns.UI
        page.deposit = UI.button(page, "Deposit to bank", startDeposit)
        page.deposit:SetPoint("TOPRIGHT")
        local hint = UI.text(page, "small", "dim")
        UI.across(hint, -40)
        hint:SetText("Old quest items you can delete, and items you could move to the bank while it is open. "
            .. "/rs bag keep <item link> keeps an item off this list.")
        page.list = UI.scrollText(page, "normal")
        page.list:SetPoint("TOPLEFT", hint, "BOTTOMLEFT", 0, -12)
        page.list:SetPoint("BOTTOMRIGHT", -UI.BAR, 0)
    end,
    refresh = function(page)
        page.deposit:SetEnabled(bankOpen())
        page.list.setText(table.concat(BagCheck.report(), "\n"))
    end,
})
