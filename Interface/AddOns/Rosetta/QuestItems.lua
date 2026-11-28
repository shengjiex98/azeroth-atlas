local _, ns = ...
local U = ns.U
local get, pack = U.get, U.pack

local QuestItems = {}
ns.QuestItems = QuestItems

local BATCH_SIZE, BATCH_MS = 25, 2
local ITEM_FIELDS = { "objectives", "sourceItemId", "requiredSourceItems", "startedBy", "extraObjectives" }
local index, building
local itemLibrary, itemCache
local NO_ITEM_LINKS = {}

local function id(value)
    if type(value) == "number" and not (issecretvalue and issecretvalue(value)) and value > 0 then return value end
end

local function addLink(items, itemID, questID)
    if not id(itemID) then return end
    local quests = items[itemID] or {}
    items[itemID] = quests
    quests[questID] = true
end

local function indexQuest(items, starters, quest, questID)
    local fields = quest.GetAll(questID, ITEM_FIELDS)
    if not fields then return false end
    local objectives, source, required, startedBy, extra = unpack(fields, 1, #ITEM_FIELDS)
    for _, entry in ipairs(objectives and objectives[3] or {}) do addLink(items, entry[1], questID) end
    addLink(items, source, questID)
    for _, itemID in ipairs(required or {}) do addLink(items, itemID, questID) end
    for _, itemID in ipairs(startedBy and startedBy[3] or {}) do
        addLink(items, itemID, questID)
        if id(itemID) then starters[itemID] = math.min(starters[itemID] or questID, questID) end
    end
    for _, objective in ipairs(extra or {}) do
        for _, ref in ipairs(objective[5] or {}) do
            if ref[1] == "item" then addLink(items, ref[2], questID) end
        end
    end
    return true
end

function QuestItems.schedule(onReady)
    local library = _G.LibQuestieDB
    local quest = library and library.Quest
    if index or building or not (ns.record and quest and quest.GetAll and C_Timer and C_Timer.After) then return end
    local ok, ids = pcall(quest.GetAllIds)
    if not (ok and type(ids) == "table" and #ids > 0) then return end
    building = true
    local items, starters, cursor = {}, {}, 1
    local function runBatch()
        local start = get(debugprofilestop)
        for _ = 1, BATCH_SIZE do
            local success, indexed = pcall(indexQuest, items, starters, quest, ids[cursor])
            if not (success and indexed) then
                -- A partial index cannot prove that an item has no quests.
                building = false
                return
            end
            cursor = cursor + 1
            if cursor > #ids then
                index = { library = library, items = items, starters = starters }
                building = false
                onReady()
                return
            end
            if start and (get(debugprofilestop) or start) - start >= BATCH_MS then break end
        end
        C_Timer.After(0, runBatch)
    end
    C_Timer.After(0, runBatch)
end

function QuestItems.ready()
    return index ~= nil and index.library == _G.LibQuestieDB
end

function QuestItems.readLog()
    local QL = C_QuestLog or {}
    local log = { entries = {}, byID = {}, byName = {}, states = {} }
    local counts = pack(QL.GetNumQuestLogEntries or GetNumQuestLogEntries)
    if not (counts and type(counts[1]) == "number" and (QL.GetInfo or GetQuestLogTitle)) then return log end
    log.readable = true
    local seen = 0
    for i = 1, counts[1] do
        local row
        if QL.GetInfo then
            local ok, info = pcall(QL.GetInfo, i)
            row = ok and U.copy(info, 0)
        else
            local info = pack(GetQuestLogTitle, i)
            if info then
                row = { questID = info[8], title = info[1], isHeader = info[4], isComplete = info[6] == 1 }
            end
        end
        if not row then log.readable = false end
        local questID = row and not row.isHeader and id(row.questID)
        if questID then
            seen = seen + 1
            log.entries[questID] = row
            local link = get(QL.GetQuestLogSpecialItemInfo, i) or get(GetQuestLogSpecialItemInfo, i)
            if link then addLink(log.byID, tonumber(link:match("item:(%d+)")), questID) end
            local ok, objectives = pcall(QL.GetQuestObjectives or GetQuestObjectives, questID)
            for _, objective in ipairs(ok and type(objectives) == "table" and objectives or {}) do
                if objective.type == "item" and type(objective.text) == "string"
                    and not (issecretvalue and issecretvalue(objective.text)) then
                    local name = objective.text:match("^%d+/%d+%s+(.+)$")
                    if name then
                        local quests = log.byName[name] or {}
                        log.byName[name] = quests
                        quests[questID] = true
                    end
                end
            end
        end
    end
    -- A collapsed log can hide quests and their item objectives.
    if type(counts[2]) == "number" and seen < counts[2] then log.readable = false end
    return log
end

local function itemLinks(itemID)
    local library = _G.LibQuestieDB
    local item = library and library.Item
    if not item then return NO_ITEM_LINKS end
    if itemLibrary ~= library or not itemCache then itemLibrary, itemCache = library, {} end
    local cached = itemCache[itemID]
    if cached then return cached end
    local startOK, start = pcall(item.startQuest, itemID)
    local relatedOK, related = pcall(item.relatedQuests, itemID)
    local links = { starts = id(start), related = relatedOK and type(related) == "table" and related or nil }
    links.readable = startOK and relatedOK and (related == nil or type(related) == "table")
    if links.readable then itemCache[itemID] = links end
    return links
end

function QuestItems.resolve(item, log)
    local itemID = item.id
    local ready = QuestItems.ready()
    local indexed = ready and index.items[itemID]
    local database = itemLinks(itemID)
    local starter = ready and index.starters[itemID]
    local starts = item.startsQuestID or database.starts or starter or nil
    local quests = {}
    for questID in pairs(indexed or {}) do quests[questID] = true end
    for _, questID in ipairs(database.related or {}) do
        if id(questID) then quests[questID] = true end
    end
    if database.starts then quests[database.starts] = true end
    if item.startsQuestID then quests[item.startsQuestID] = true end
    local byID, byName = log.byID[itemID], log.byName[item.name]
    -- A log-only match is evidence to keep the item. Indexed matches use the normal verdict rules.
    for questID in pairs(byID or {}) do
        if quests[questID] == nil then quests[questID] = false end
    end
    for questID in pairs(byName or {}) do
        if quests[questID] == nil then quests[questID] = false end
    end
    return { starts = starts, quests = quests, inObjectives = byID ~= nil or byName ~= nil, readable = database.readable }
end

function QuestItems.isCandidate(item, links)
    return item.classID == 12 or item.isQuestItem or links.starts ~= nil
end

function QuestItems.state(questID, log)
    if log.states[questID] then return log.states[questID] end
    local QL = C_QuestLog or {}
    local library = _G.LibQuestieDB
    local quest = library and library.Quest or {}
    local row = log.entries[questID]
    local inLog = row ~= nil or get(QL.IsOnQuest, questID) == true or id(get(QL.GetLogIndexForQuestID, questID)) ~= nil
    local complete
    if inLog then
        complete = get(QL.IsComplete, questID)
        if complete == nil then complete = get(QL.ReadyForTurnIn, questID) end
        if complete == nil and row then complete = row.isComplete end
    end
    local state = {
        id = questID,
        name = get(quest.name, questID) or (row and row.title) or get(QL.GetTitleForQuestID, questID),
        level = get(quest.questLevel, questID),
        completed = get(QL.IsQuestFlaggedCompleted, questID),
        inLog = inLog,
        complete = complete,
    }
    log.states[questID] = state
    return state
end

function QuestItems.exportLinks(links, log)
    local relatedIDs = {}
    for questID in pairs(links.quests) do
        if questID ~= links.starts then relatedIDs[#relatedIDs + 1] = questID end
    end
    table.sort(relatedIDs)
    local function savedState(questID)
        local q = U.copy(QuestItems.state(questID, log), 0)
        q.complete = nil
        return q
    end
    local related = {}
    for _, questID in ipairs(relatedIDs) do related[#related + 1] = savedState(questID) end
    return {
        starts = links.starts and savedState(links.starts) or nil,
        related = #related > 0 and related or nil,
    }
end
