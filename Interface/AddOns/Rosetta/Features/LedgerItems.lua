-- The ledger's items: what was bought and sold, for how much, and what was crafted from what.
--
-- Added to each character's ledger:
--   bids      open auction bids: { item, amount, name }
--   crafts    ["YYYY-MM-DD"][recipeID] = casts
--   made      ["YYYY-MM-DD"][itemID] = items crafted
--   training  ["YYYY-MM-DD"][profession, or "Class"] = copper
-- Shared by all characters:
--   RosettaDB.ledgerItems    [item name] = item ID
--   RosettaDB.ledgerRecipes  [recipeID] = { name, profession, item, min, max, reagents = { [itemID] = count per cast } }
--
-- Item actions and their category: bought, sold, deposit and bid belong to auction; vendorBought, vendorSold and
-- buyback to vendor.
local _, ns = ...
local U, ledger = ns.U, ns.ledger

local book

local function positive(value)
    return type(value) == "number" and value > 0 and value or nil
end

-- Item names ----------------------------------------------------------------

local function linkID(link)
    return link and tonumber(link:match("|Hitem:(%d+)") or link:match("^item:(%d+)"))
end

-- Auction mail names items without an ID, so every name seen with one is remembered.
local function remember(id, name)
    if not id then return end
    name = name or U.get(C_Item and C_Item.GetItemNameByID, id)
    if name and name ~= "" then RosettaDB.ledgerItems[name] = id end
    return id
end

local function rememberLink(link)
    return remember(linkID(link), link and link:match("%[(.-)%]"))
end

---Returns the item's ID when its name has been seen, or the name.
function ledger.resolve(item)
    return type(item) == "string" and RosettaDB.ledgerItems[item] or item
end

function ledger.itemName(item)
    item = ledger.resolve(item)
    if type(item) == "string" then return item end
    local name = U.get(C_Item and C_Item.GetItemNameByID, item)
    if name and name ~= "" then return name end
    for known, id in pairs(RosettaDB.ledgerItems) do
        if id == item then return known end
    end
    return "Item " .. item
end

-- Vendor --------------------------------------------------------------------

local function merchantOpen()
    return MerchantFrame and MerchantFrame:IsShown()
end

local function merchantPrice(index)
    if C_MerchantFrame and C_MerchantFrame.GetItemInfo then
        local info = U.copy(C_MerchantFrame.GetItemInfo(index)) or {}
        return info.price, info.stackCount
    end
    local info = U.pack(GetMerchantItemInfo, index) or {}
    return info[3], info[4]
end

local function boughtFromVendor(index, quantity)
    local price, bundle = merchantPrice(index)
    local link = U.get(GetMerchantItemLink, index)
    if not (positive(price) and link) then return end
    bundle = positive(bundle) or 1
    -- The quantity counts single items, the price is for a bundle.
    quantity = positive(quantity) or bundle
    ledger.expect({ category = "vendor", action = "vendorBought", item = rememberLink(link), count = quantity,
        amount = -math.floor(price * quantity / bundle + 0.5) })
end

local function expectSale(bag, slot)
    local item = U.containerItem(bag, slot)
    if not item or item.noValue or not positive(item.sellPrice) then return end
    local count = item.count or 1
    -- Damaged gear sells for less than its price.
    ledger.expect({ category = "vendor", action = "vendorSold", item = remember(item.id, item.name), count = count,
        amount = item.sellPrice * count, loose = item.equipLoc and "less" })
end

local function soldJunk()
    if not merchantOpen() then return end
    for _, bag in ipairs(U.playerBagIDs()) do
        for slot = 1, U.get(C_Container.GetContainerNumSlots, bag) or 0 do
            local item = U.containerItem(bag, slot)
            if item and item.quality == 0 then expectSale(bag, slot) end
        end
    end
end

local function boughtBack(index)
    local info = U.pack(GetBuybackItemInfo, index) or {}
    local link = U.get(GetBuybackItemLink, index)
    if not (positive(info[3]) and link) then return end
    ledger.expect({ category = "vendor", action = "buyback", item = rememberLink(link), count = positive(info[4]) or 1,
        amount = -info[3] })
end

-- Auction house -------------------------------------------------------------

local quote     -- total price the server last offered for a commodity
local resultKey -- item whose auctions are listed

local function confirmedCommodity(itemID, quantity)
    ledger.expect({ category = "auction", action = "bought", item = remember(itemID), count = quantity,
        amount = quote and -quote, sign = -1, loose = not quote, commodity = true })
    quote = nil
end

local function auctionInfo(auctionID)
    local api = C_AuctionHouse
    if resultKey and api.GetNumItemSearchResults then
        for i = 1, api.GetNumItemSearchResults(resultKey) do
            local row = api.GetItemSearchResultInfo(resultKey, i)
            if row and row.auctionID == auctionID then return row end
        end
    end
    return api.GetAuctionInfoByID and api.GetAuctionInfoByID(auctionID)
end

local function placedBid(auctionID, amount)
    local ok, info = pcall(auctionInfo, auctionID)
    info = ok and info or nil
    local item = info and info.itemKey and remember(info.itemKey.itemID)
    if info and info.itemLink then rememberLink(info.itemLink) end
    local reason = { category = "auction", action = "bought", item = item, amount = -amount, auction = auctionID }
    local buyout = info and positive(info.buyoutAmount)
    if buyout and amount >= buyout then
        -- Forever lists identical auctions as one row: the buyout is for one item, the quantity for the whole row.
        reason.count = math.max(1, math.min(positive(info.quantity) or 1, math.floor(amount / buyout + 0.5)))
    elseif item then
        local name = ledger.itemName(item)
        reason.action, reason.count, reason.note = "bid", 0, "Bid on " .. name
        reason.saved = function() book.bids[#book.bids + 1] = { item = item, amount = amount, name = name } end
    end
    ledger.expect(reason)
end

-- Removes and returns the open bid of this amount on this item.
local function takeBid(name, amount)
    for i, bid in ipairs(book.bids) do
        if bid.amount == amount and (bid.name == name or bid.item == ledger.resolve(name)) then
            return table.remove(book.bids, i)
        end
    end
end

-- A won bid was already paid. When its item is collected, the bid becomes a purchase.
local function takingItem(index)
    local invoice = U.pack(GetInboxInvoiceInfo, index) or {}
    if invoice[1] ~= "buyer" or not invoice[2] then return end
    local bid = takeBid(invoice[2], invoice[4])
    if not bid then return end
    local item = U.pack(GetInboxItem, index, 1) or {}
    ledger.addItem(time(), bid.item, "bid", bid.amount, 0)
    ledger.addItem(time(), bid.item, "bought", -bid.amount, positive(item[4]) or 1)
end

local function pattern(text)
    return type(text) == "string" and "^" .. text:gsub("[%^%$%(%)%.%[%]%*%+%-%?]", "%%%0"):gsub("%%s", "(.+)") .. "$"
end
local OUTBID = pattern(AUCTION_OUTBID_MAIL_SUBJECT)

---Returns why mail with money came from the auction house, or nil for other mail.
function ledger.auctionMail(index, subject)
    local invoice = U.pack(GetInboxInvoiceInfo, index) or {}
    if invoice[1] == "seller" then
        local name, count = invoice[2], positive(invoice[11])
        if not name then return { category = "auction", note = "Sale" } end
        local bare, stack = name:match("^(.-) %((%d+)%)$")
        if bare then name, count = bare, count or tonumber(stack) end
        return { category = "auction", action = "sold", item = ledger.resolve(name), count = count,
            note = "Sold " .. name, gross = invoice[4], cut = invoice[7] }
    end
    local name = OUTBID and subject and subject:match(OUTBID)
    if name then
        return { category = "auction", action = "bid", item = ledger.resolve(name), count = 0, note = subject,
            saved = function(amount) takeBid(name, amount) end }
    end
end

local function posted(location, duration, quantity, commodity)
    local id = U.get(C_Item.GetItemID, location)
    if not id then return end
    remember(id, U.get(C_Item.GetItemName, location))
    local deposit
    if commodity then
        deposit = U.get(C_AuctionHouse.CalculateCommodityDeposit, id, duration, quantity)
    else
        deposit = U.get(C_AuctionHouse.CalculateItemDeposit, location, duration, quantity)
    end
    if deposit == 0 then return end
    -- A price warning makes the game post the same item a second time.
    ledger.unexpect(function(reason) return reason.action == "deposit" and reason.item == id end)
    ledger.expect({ category = "auction", action = "deposit", item = id, count = quantity or 1,
        amount = deposit and -deposit, sign = -1, loose = true })
end

-- Crafting ------------------------------------------------------------------

local notRecipes = {} -- spells already checked, so that ordinary casts cost one lookup

local function readRecipe(spellID)
    local TS = C_TradeSkillUI
    local ok, schematic = pcall(TS.GetRecipeSchematic, spellID, false)
    if not ok or type(schematic) ~= "table" then return end
    local basic = Enum.CraftingReagentType and Enum.CraftingReagentType.Basic
    local reagents = {}
    for _, slot in ipairs(schematic.reagentSlotSchematics or {}) do
        local first = slot.reagents and slot.reagents[1]
        if first and first.itemID and slot.required ~= false and (not basic or slot.reagentType == basic) then
            reagents[first.itemID] = (reagents[first.itemID] or 0) + (slot.quantityRequired or 1)
            remember(first.itemID)
        end
    end
    if not next(reagents) then return end
    local found, profession = pcall(TS.GetProfessionInfoByRecipeID, spellID)
    profession = found and type(profession) == "table" and profession or {}
    return {
        name = schematic.name, profession = profession.parentProfessionName or profession.professionName,
        item = remember(positive(schematic.outputItemID)), min = schematic.quantityMin, max = schematic.quantityMax,
        reagents = reagents,
    }
end

local function add(name, key, amount)
    local date = date("%Y-%m-%d")
    book[name][date] = book[name][date] or {}
    book[name][date][key] = (book[name][date][key] or 0) + amount
end

function ledger.events.UNIT_SPELLCAST_SUCCEEDED(_, _, spellID)
    spellID = U.get(function() return spellID end)
    if not spellID or notRecipes[spellID] then return end
    local recipe = readRecipe(spellID)
    if recipe then
        RosettaDB.ledgerRecipes[spellID] = recipe
    elseif not RosettaDB.ledgerRecipes[spellID] then
        notRecipes[spellID] = true
        return
    end
    add("crafts", spellID, 1)
end

function ledger.events.TRADE_SKILL_ITEM_CRAFTED_RESULT(result)
    local id = U.get(function() return result.itemID end)
    local count = U.get(function() return result.quantity end)
    if positive(id) then add("made", remember(id), positive(count) or 1) end
end

-- Training ------------------------------------------------------------------

local function trained(index)
    local cost = positive(U.get(GetTrainerServiceCost, index))
    if not cost then return end
    local skill = U.get(IsTradeskillTrainer) and U.get(GetTrainerServiceSkillReq, index) or "Class"
    ledger.expect({ category = "training", amount = -cost, note = U.get(GetTrainerServiceInfo, index),
        saved = function() add("training", skill, cost) end })
end

-- Setup ---------------------------------------------------------------------

function ledger.events.COMMODITY_PRICE_UPDATED(_, total)
    quote = U.get(function() return total end)
end

function ledger.events.COMMODITY_PURCHASE_FAILED()
    ledger.unexpect(function(reason) return reason.commodity end)
end

local function listed(itemKey)
    resultKey = itemKey
end
ledger.events.ITEM_SEARCH_RESULTS_UPDATED, ledger.events.ITEM_SEARCH_RESULTS_ADDED = listed, listed

---Prepares the saved tables, also for a ledger from before items were recorded.
function ledger.openItems(saved)
    book = saved
    for _, name in ipairs({ "items", "bids", "crafts", "made", "training", "errors" }) do book[name] = book[name] or {} end
    RosettaDB.ledgerItems = RosettaDB.ledgerItems or {}
    RosettaDB.ledgerRecipes = RosettaDB.ledgerRecipes or {}
end

function ledger.installItemHooks()
    local hook = ledger.hook
    hook(_G, "BuyMerchantItem", boughtFromVendor)
    hook(_G, "BuybackItem", boughtBack)
    hook(C_Container, "UseContainerItem", function(bag, slot)
        if merchantOpen() then expectSale(bag, slot) end
    end)
    hook(C_MerchantFrame, "SellAllJunkItems", soldJunk)
    hook(C_AuctionHouse, "ConfirmCommoditiesPurchase", confirmedCommodity)
    hook(C_AuctionHouse, "PlaceBid", placedBid)
    for _, name in ipairs({ "PostItem", "ConfirmPostItem" }) do
        hook(C_AuctionHouse, name, function(location, duration, quantity) posted(location, duration, quantity, false) end)
    end
    for _, name in ipairs({ "PostCommodity", "ConfirmPostCommodity" }) do
        hook(C_AuctionHouse, name, function(location, duration, quantity) posted(location, duration, quantity, true) end)
    end
    hook(_G, "TakeInboxItem", takingItem)
    hook(_G, "AutoLootMailItem", takingItem)
    hook(_G, "BuyTrainerService", trained)
end

-- Reports -------------------------------------------------------------------

---Returns what happened to one item over the last `days` calendar days, newest first: a list of { date, action,
---count, money, unknown, name = character }.
function ledger.itemHistory(item, days, everyone)
    local list = {}
    ledger.eachDay("items", days, everyone, function(saved, date, items)
        for key, actions in pairs(items) do
            if ledger.resolve(key) == item then
                for action, totals in pairs(actions) do
                    list[#list + 1] = { date, action, totals[1], totals[2], totals[3], name = saved.name }
                end
            end
        end
    end)
    table.sort(list, function(a, b)
        if a[1] ~= b[1] then return a[1] > b[1] end
        if a[2] ~= b[2] then return a[2] < b[2] end
        return tostring(a.name) < tostring(b.name)
    end)
    return list
end

---Adds up each item over the last `days` calendar days. Returns a list of { item, name, bought = { count, money,
---unknown }, sold = the same, fees, net }. Money spent is negative. fees are deposits and open bids.
function ledger.itemReport(days, everyone)
    local byItem, list = {}, {}
    ledger.eachDay("items", days, everyone, function(_, _, items)
        for item, actions in pairs(items) do
            item = ledger.resolve(item)
            local row = byItem[item]
            if not row then
                row = { item = item, name = ledger.itemName(item), bought = { 0, 0, 0 }, sold = { 0, 0, 0 }, fees = 0, net = 0 }
                byItem[item] = row
                list[#list + 1] = row
            end
            for action, totals in pairs(actions) do
                local side = (action == "bought" or action == "vendorBought") and row.bought
                    or (action == "sold" or action == "vendorSold" or action == "buyback") and row.sold
                if side then
                    -- Buying an item back undoes its sale.
                    side[1] = side[1] + (action == "buyback" and -totals[1] or totals[1])
                    side[2], side[3] = side[2] + totals[2], side[3] + totals[3]
                else
                    row.fees = row.fees + totals[2]
                end
                row.net = row.net + totals[2]
            end
        end
    end)
    table.sort(list, function(a, b) return a.name < b.name end)
    return list
end
