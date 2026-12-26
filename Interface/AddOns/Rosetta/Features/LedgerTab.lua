-- The Ledger tab: gold by item, by category, and the latest changes. Loaded before Ledger.lua, which records.
local _, ns = ...
local UI, U = ns.UI, ns.U

local ledger = {}
ns.ledger = ledger

local PERIODS = { { 1, "Today" }, { 7, "7 days" }, { 30, "30 days" }, { nil, "All" } }
local ACTIONS = {
    bought = "Bought, auction house", vendorBought = "Bought, vendor", sold = "Sold, auction house",
    vendorSold = "Sold, vendor", buyback = "Bought back", deposit = "Deposit paid", bid = "Bid",
    cut = "Auction house cut", returned = "Deposit returned", unpaid = "Deposit returned, payment not recorded",
}
local MAX_RECENT = 500
local WIDE = 780 -- width of the item list from which it also has the totals, which an item's history shows too

local period, everyone = PERIODS[2], false
local view = "items"               -- "items", "categories" or "recent"
local opened                       -- item whose history is shown instead of the items
local sortKey, descending = "paid", true
local net, footer, filter, whoButton, back, itemTitle
local periodButtons, viewButtons, tables = {}, {}, {}
local names                        -- every item with a record, kept for the search until the ledger changes

-- Lines ---------------------------------------------------------------------

-- side is { count, money, unknown }. An average over an unknown count would be wrong, so there is none.
local function average(side)
    return side[3] == 0 and side[1] > 0 and math.abs(side[2]) / side[1] or nil
end

local function countText(side)
    if side[3] > 0 then return side[1] > 0 and side[1] .. "+?" or "?" end
    return side[1] ~= 0 and tostring(side[1]) or ""
end

local function moneyText(copper)
    return copper and copper ~= 0 and ledger.money(math.floor(copper + 0.5)) or ""
end

-- The item list has little room, so it leaves out the copper from 10 gold on.
local function short(copper)
    if not copper or math.abs(copper) < 100000 then return copper end
    return (copper < 0 and -1 or 1) * math.floor(math.abs(copper) / 100 + 0.5) * 100
end

local SORTS = {
    name = function(row) return row.name:lower() end,
    bought = function(row) return row.bought[1] end,
    paid = function(row) return -row.bought[2] end,
    paidEach = function(row) return average(row.bought) or 0 end,
    sold = function(row) return row.sold[1] end,
    got = function(row) return row.sold[2] end,
    gotEach = function(row) return average(row.sold) or 0 end,
    net = function(row) return row.net end,
}

local function itemLines(report, query)
    local lines, value = {}, SORTS[sortKey]
    for _, row in ipairs(report) do
        if U.matches(row.name:lower(), query) then
            lines[#lines + 1] = { ledger.itemIcon(row.item) .. row.name, countText(row.bought), moneyText(short(row.bought[2])),
                moneyText(short(average(row.bought))), countText(row.sold), moneyText(short(row.sold[2])),
                moneyText(short(average(row.sold))), ledger.signed(short(row.net)),
                item = row.item, name = row.name, by = value(row) }
        end
    end
    table.sort(lines, function(a, b)
        if a.by == b.by then return a.name < b.name end
        if descending then return a.by > b.by end
        return a.by < b.by
    end)
    return lines
end

local function historyLines()
    local lines = {}
    for i, row in ipairs(ledger.itemHistory(opened, period[1], everyone)) do
        local side = { row[3], row[4], row[5] }
        lines[i] = { row[1], ACTIONS[row[2]] or row[2], everyone and row.name or "", countText(side),
            moneyText(average(side)), ledger.signed(row[4]) }
    end
    return lines
end

local function categoryLines(report)
    local lines = {}
    for _, category in ipairs(ledger.categories) do
        local totals = report.totals[category[1]]
        if totals then
            lines[#lines + 1] = { category[2], moneyText(totals[1]), moneyText(totals[2]),
                ledger.signed(totals[1] - totals[2], category[1] == "transfer") }
        end
    end
    return lines
end

local function recentLines(report, query)
    local lines, labels = {}, {}
    for _, category in ipairs(ledger.categories) do labels[category[1]] = category[2] end
    for _, row in ipairs(report.entries) do
        local at, category, amount, note, item, count = unpack(row.entry, 1, 6)
        local icon, name = "", item and ledger.itemName(item)
        if item then
            icon, note = ledger.itemIcon(item), (count and count > 0 and count .. " x " or "") .. name
        end
        note = note or ""
        local label = labels[category] or category
        if #lines < MAX_RECENT and U.matches((label .. "\n" .. note):lower(), query) then
            lines[#lines + 1] = { date("%m-%d %H:%M", at), label, icon .. note, everyone and row.name or "",
                ledger.signed(amount, category == "transfer"), item = item, name = name }
        end
    end
    return lines
end

-- Page ----------------------------------------------------------------------

local function sideText(verb, side)
    if side[1] == 0 and side[3] == 0 then return "" end
    local each = average(side)
    return ("%s %s for %s%s.   "):format(verb, countText(side), moneyText(side[2]),
        each and ", " .. moneyText(each) .. " each" or "")
end

local function unpaidText(money)
    return (" %s of returned deposits whose payment was not recorded"):format(moneyText(money))
end

local function historyTotals(items)
    for _, row in ipairs(items) do
        if row.item == opened then
            return sideText("Bought", row.bought) .. sideText("Sold", row.sold) .. "Net " .. ledger.signed(row.net)
                .. (row.unpaid > 0 and ", including" .. unpaidText(row.unpaid) or "")
        end
    end
    return "Nothing recorded in this period yet."
end

-- items is the item report, only in the Items view.
local function footerText(report, items)
    if opened and view == "items" then return historyTotals(items) end
    if #report.entries == 0 and not next(report.totals) then return "Nothing recorded in this period yet." end
    if view == "items" then
        local unpaid = 0
        for _, row in ipairs(items) do unpaid = unpaid + row.unpaid end
        if unpaid > 0 then return "Click an item for its history. The total includes" .. unpaidText(unpaid) .. "." end
        return "Click an item for its history. Money without a known item is only in Categories."
    end
    if view == "categories" and period == PERIODS[4] and report.untracked ~= 0 then
        return "Changed while the ledger was off, not counted: " .. ledger.signed(report.untracked, true)
    end
    return "Transfers between your characters are not counted in the total."
end

-- keep leaves the lists where they are scrolled, for changes that arrive while the player reads.
local function draw(keep)
    opened = opened and ledger.resolve(opened) -- its ID can become known while its history is open
    local report = ledger.report(period[1], everyone)
    local query = filter:GetText():lower()
    local shown = view == "items" and opened and "history" or view
    local items = view == "items" and ledger.itemReport(period[1], everyone)
    net:SetText(ledger.signed(report.net))
    footer:SetText(footerText(report, items))
    whoButton.setLabel(everyone and "All characters" or "This character")
    for _, button in ipairs(periodButtons) do button.choose(button.period == period) end
    for key, button in pairs(viewButtons) do button.choose(key == view) end
    for key, list in pairs(tables) do list:SetShown(key == shown) end
    filter:SetShown(shown == "items" or shown == "recent")
    back:SetShown(shown == "history")
    itemTitle:SetText(shown == "history" and ledger.itemIcon(opened) .. ledger.itemName(opened) or "")

    local lines = shown == "items" and itemLines(items, query) or shown == "history" and historyLines()
        or shown == "categories" and categoryLines(report) or recentLines(report, query)
    tables.items.sorted(sortKey)
    tables[shown].set(lines, keep)
end

local function choose(change)
    return function()
        change()
        draw()
    end
end

local function tooltip(line)
    if not line.item then return end
    local item = ledger.resolve(line.item)
    if type(item) == "number" then return "item:" .. item, line.name end
    return nil, line.name, "Rosetta does not know which item this is yet: auction mail only has its name. Open a "
        .. "profession that makes or uses it, or look at it in the auction house."
end

local function build(page)
    whoButton = UI.button(page, "", choose(function() everyone = not everyone end), 110)
    local controls = { whoButton }
    for i = #PERIODS, 1, -1 do
        local button = UI.button(page, PERIODS[i][2], choose(function() period = PERIODS[i] end))
        button.period = PERIODS[i]
        periodButtons[#periodButtons + 1] = button
        controls[#controls + 1] = button
    end
    UI.row(controls, "TOPRIGHT")
    net = UI.text(page, "large")
    net:SetPoint("TOPLEFT", 90, -4)

    local function viewButton(key, label)
        viewButtons[key] = UI.button(page, label, choose(function() view, opened = key, nil end))
        return viewButtons[key]
    end
    UI.row({ viewButton("items", "Items"), viewButton("categories", "Categories"), viewButton("recent", "Recent") },
        "TOPLEFT", 0, -34)
    filter = UI.input(page, "Filter", function() draw() end)
    filter:SetSize(180, UI.CONTROL)
    filter:SetPoint("TOPRIGHT", 0, -34)
    back = UI.button(page, "Back", choose(function() opened = nil end))
    back:SetPoint("TOPRIGHT", 0, -34)
    itemTitle = UI.text(page, "normal")
    itemTitle:SetPoint("RIGHT", back, "LEFT", -10, 0)

    tables.items = UI.list(page, {
        { "Item", nil, "LEFT", "name" }, { "Bought", 48, "RIGHT", "bought" }, { "Paid", 86, "RIGHT", "paid", WIDE },
        { "Each", 86, "RIGHT", "paidEach" }, { "Sold", 44, "RIGHT", "sold" }, { "Sold for", 86, "RIGHT", "got", WIDE },
        { "Each", 86, "RIGHT", "gotEach" }, { "Net", 92, "RIGHT", "net" },
    }, {
        tooltip = tooltip,
        onClick = function(line)
            opened = line.item
            draw()
        end,
        onSort = function(key)
            if key == sortKey then descending = not descending else sortKey, descending = key, key ~= "name" end
            draw()
        end,
    })
    tables.history = UI.list(page, { { "Day", 90 }, { "What" }, { "Character", 140 }, { "Count", 60, "RIGHT" },
        { "Each", 90, "RIGHT" }, { "Total", 110, "RIGHT" } })
    tables.categories = UI.list(page, { { "Category" }, { "In", 120, "RIGHT" }, { "Out", 120, "RIGHT" },
        { "Net", 130, "RIGHT" } })
    tables.recent = UI.list(page, { { "Time", 90 }, { "Category", 110 }, { "What" }, { "Character", 140 },
        { "Amount", 110, "RIGHT" } }, { tooltip = tooltip })
    for _, list in pairs(tables) do
        list:SetPoint("TOPLEFT", 0, -64)
        list:SetPoint("BOTTOMRIGHT", -UI.BAR, 20)
    end
    footer = UI.text(page, "small", "dim")
    footer:SetPoint("BOTTOMLEFT")
end

ledger.tab = {
    icon = "INV_Misc_Coin_01",
    build = build,
    refresh = function() draw(true) end,
    search = function(add)
        names = names or ledger.itemReport(nil, true)
        for _, row in ipairs(names) do
            local detail = ("bought %s, sold %s"):format(countText(row.bought) ~= "" and countText(row.bought) or "0",
                countText(row.sold) ~= "" and countText(row.sold) or "0")
            add(row.name, detail, function()
                view, opened, period, everyone = "items", row.item, PERIODS[4], true
                ns.Window.open("ledger")
            end, nil, ledger.itemIcon(row.item))
        end
    end,
}

---Runs after every recorded change.
function ledger.changed()
    names = nil
    ns.Window.refresh("ledger")
end

ns.addCommand("ledger", "", "shows where gold comes from and goes, and what you paid and got per item.",
    function() ns.Window.toggle("ledger") end)
