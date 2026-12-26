-- Shows a pasted list of items as one entry on CraftProfit's shopping list.
--
-- CraftProfit lists recipes and asks its calculator for each one's reagents. The plan is an entry under a recipe ID the
-- game never uses, and the calculator answers for it with the plan's items. CraftProfit then subtracts what the
-- character owns, prices the rest and keeps vendor items out of auction searches, as for any recipe.
local _, ns = ...

local ENTRY = -1      -- recipe ID of the plan on CraftProfit's list
local MAX_ITEMS = 100 -- the auction house refuses to search more items at once
local MAX_COUNT = 100000

local plan = {}
ns.shoppingPlan = plan

local active, hooked = false, false
local economics = { reagents = {} } -- what CraftProfit's calculator returns for the plan
local window, edit, status

---Parses "RSL1 name" followed by "itemID count [vendor]" lines. "#" starts a comment.
function plan.parse(text)
    local name, items, byID, number = nil, {}, {}, 0
    for raw in (text:gsub("\r\n?", "\n") .. "\n"):gmatch("([^\n]*)\n") do
        number = number + 1
        local line = strtrim((raw:gsub("#.*", "")))
        if line ~= "" and not name then
            name = line == "RSL1" and "shopping" or line:match("^RSL1%s+(.+)$")
            if not name then return nil, "Line " .. number .. ": Not a Rosetta shopping list" end
            name = name:gsub("|", "")
        elseif line ~= "" then
            local id, count, source = line:match("^(%d+)%s+(%d+)%s*(%a*)$")
            id, count = tonumber(id), tonumber(count)
            if not id or id < 1 or count < 1 or count > MAX_COUNT or (source ~= "" and source ~= "vendor") then
                return nil, "Line " .. number .. ": Expected an item ID, a count and optionally \"vendor\""
            end
            local item = byID[id]
            if not item then
                if #items >= MAX_ITEMS then return nil, "Line " .. number .. ": Maximum " .. MAX_ITEMS .. " items" end
                item = { id = id, count = 0 }
                byID[id] = item
                items[#items + 1] = item
            end
            item.count = item.count + count
            item.vendor = item.vendor or source == "vendor" or nil
        end
    end
    if not name then return nil, "Not a Rosetta shopping list" end
    if #items == 0 then return nil, "No items" end
    return { name = name, items = items }
end

local function apply(saved)
    local reagents = {}
    for i, item in ipairs(saved and saved.items or {}) do
        reagents[i] = { itemID = item.id, qty = item.count, kind = item.vendor and "vendor" or "buy" }
    end
    economics = { reagents = reagents }
end

---Puts the list on CraftProfit's shopping list in place of the previous plan.
function plan.import(text)
    local parsed, err = plan.parse(text)
    if not parsed then return nil, err end
    RosettaDB.shoppingPlan = parsed
    apply(parsed)
    CraftProfit.Shopping:Remove(ENTRY)
    CraftProfit.Shopping:Add(ENTRY, 1, "Plan: " .. parsed.name)
    return parsed
end

local function send()
    local parsed, err = plan.import(ns.U.get(edit.GetText, edit) or "")
    if not parsed then
        status:SetText("|cffff5555" .. err .. "|r")
        return
    end
    edit:SetText("")
    status:SetText(("|cff33ff99Sent %d items.|r Open the auction house to see them."):format(#parsed.items))
end

local function createWindow()
    local finishDrag
    window, finishDrag = ns.createTextWindow("RosettaShoppingFrame", "shoppingPosition", "Rosetta: send a list to CraftProfit")
    local scroll = CreateFrame("ScrollFrame", "RosettaShoppingScrollFrame", window, "UIPanelScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT", 12, -36)
    scroll:SetPoint("BOTTOMRIGHT", -32, 44)
    scroll:EnableMouse(true)
    scroll:SetScript("OnMouseDown", function() edit:SetFocus() end)
    edit = CreateFrame("EditBox", nil, scroll)
    edit:SetMultiLine(true)
    edit:SetAutoFocus(false)
    edit:SetFontObject(ChatFontNormal)
    edit:SetMaxLetters(0)
    edit:SetWidth(510)
    edit:SetScript("OnEscapePressed", function() window:Hide() end)
    edit:SetScript("OnCursorChanged", ns.scrollEditCursor)
    scroll:SetScrollChild(edit)

    local button = CreateFrame("Button", nil, window, "UIPanelButtonTemplate")
    button:SetSize(70, 22)
    button:SetPoint("BOTTOMLEFT", 12, 12)
    button:SetText("Send")
    button:SetScript("OnClick", send)
    status = window:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    status:SetPoint("LEFT", button, "RIGHT", 10, 0)
    window:SetScript("OnHide", function(self)
        edit:ClearFocus()
        finishDrag(self)
    end)
end

local function shoppingCommand()
    if not active then
        print("|cff33ff99Rosetta|r Turn on \"Shopping plan -> CraftProfit\" in /rs features first.")
        return
    end
    if not window then createWindow() end
    if window:IsShown() then return window:Hide() end
    status:SetText("Paste a list, then click Send. It replaces the last plan.")
    window:Show()
    edit:SetFocus()
end

ns.addCommand("shop", "", "opens a box that sends a list of materials to CraftProfit.", shoppingCommand)

ns.Features.register({
    key = "shoppingPlan",
    name = "Shopping plan -> CraftProfit",
    description = "/rs shop opens a box for a crafting plan's materials and puts them on CraftProfit's shopping "
        .. "list. Recipes you added there yourself stay. Turning this off takes the plan off the list.",
    requires = { "CraftProfit" },
    enable = function()
        local shopping, calc = CraftProfit and CraftProfit.Shopping, CraftProfit and CraftProfit.Calc
        assert(shopping and shopping.Add and shopping.Remove and calc and calc.Get,
            "this CraftProfit version has no shopping list Rosetta knows")
        apply(RosettaDB.shoppingPlan)
        if not hooked then
            local get = calc.Get
            calc.Get = function(self, recipeID, ...)
                if recipeID == ENTRY then return economics end
                return get(self, recipeID, ...)
            end
            hooked = true
        end
        active = true
    end,
    disable = function()
        active = false
        if window then window:Hide() end
        RosettaDB.shoppingPlan = nil
        CraftProfit.Shopping:Remove(ENTRY)
    end,
})
