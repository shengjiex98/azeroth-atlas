-- Run with lua5.1 from the repository root.
local ADDON_PATH = "Interface/AddOns/Rosetta/"

local function eq(actual, expected, what)
    if actual ~= expected then
        error(("%s: expected %s, got %s"):format(what, tostring(expected), tostring(actual)), 2)
    end
end

-- Game stand-ins ------------------------------------------------------------

function strtrim(s) return (s:gsub("^%s+", ""):gsub("%s+$", "")) end
C_AddOns = { IsAddOnLoaded = function() return CraftProfit ~= nil end, DoesAddOnExist = function() return false end }
SlashCmdList = {}
local said = {}
local realPrint = print
function print(text) said[#said + 1] = text end

local made = {}
local methods = {
    SetScript = function(self, name, fn) self.scripts[name] = fn end,
    SetText = function(self, v) self.text = v end,
    GetText = function(self) return self.text or "" end,
    IsShown = function(self) return self.shown end,
    Show = function(self) self.shown = true end,
    Hide = function(self) self.shown = false end,
}
function CreateFrame(kind)
    local o = { kind = kind, scripts = {} }
    o.CreateFontString = function() return CreateFrame("FontString") end
    made[#made + 1] = o
    return setmetatable(o, { __index = function(_, k)
        return methods[k] or k:match("^%u") and function() end or nil
    end })
end

-- The parts of CraftProfit the feature calls.
local list
local function fakeCraftProfit()
    list = {}
    CraftProfit = {
        Shopping = {
            Add = function(_, id, crafts, name)
                local entry = list[id] or { n = 0 }
                list[id] = { n = entry.n + crafts, name = name }
            end,
            Remove = function(_, id) list[id] = nil end,
        },
        Calc = { Get = function(_, id, depth) return { recipe = id, depth = depth } end },
    }
end

local ns, F, feature
local function newSession(on)
    ns = {
        U = { get = function(fn, ...) return fn(...) end },
        createTextWindow = function() return CreateFrame("Frame"), function() end end,
    }
    for _, file in ipairs({ "Commands.lua", "Features.lua", "Features/ShoppingPlan.lua" }) do
        assert(loadfile(ADDON_PATH .. file))("Rosetta", ns)
    end
    F = ns.Features
    feature = F.get("shoppingPlan")
    RosettaDB.features = { shoppingPlan = { on = on } }
    F.init(RosettaDB)
end
local function reagents()
    local out = {}
    for _, r in ipairs(CraftProfit.Calc:Get(-1).reagents) do out[#out + 1] = r.itemID .. "x" .. r.qty .. r.kind:sub(1, 1) end
    return table.concat(out, " ")
end

-- Parsing -------------------------------------------------------------------

RosettaDB = {}
fakeCraftProfit()
newSession(true)
local parse = ns.shoppingPlan.parse
local parsed = assert(parse("RSL1 My |cffAlchemy\r\n\r\n# herbs\r\n765 56 # Silverleaf\n 3371  149  vendor \n765 4"))
eq(parsed.name, "My cffAlchemy", "name without escapes")
eq(#parsed.items, 2, "repeated items are added up")
eq(parsed.items[1].count, 60, "sum")
eq(parsed.items[1].vendor, nil, "auction item")
eq(parsed.items[2].vendor, true, "vendor item")
eq(parse("RSL1\n1 1").name, "shopping", "default name")
local function fails(text, message)
    local ok, err = parse(text)
    eq(ok, nil, message)
    assert(err:find(message, 1, true), err)
end
fails("", "Not a Rosetta shopping list")
fails("RSR1 Farholde\n1 1", "Line 1: Not a Rosetta shopping list")
fails("RSL1 x", "No items")
for _, line in ipairs({ "765", "765 0", "0 5", "765 -1", "765 1.5", "765 5 ah", "765 999999", "Silverleaf 5" }) do
    fails("RSL1 x\n" .. line, "Line 2: Expected")
end
local many = { "RSL1 x" }
for i = 1, 101 do many[#many + 1] = i .. " 1" end
fails(table.concat(many, "\n"), "Line 102: Maximum 100")

-- Sending -------------------------------------------------------------------

eq(F.error(feature), nil, "enabled")
list[7183] = { n = 2, name = "Mine" }
assert(ns.shoppingPlan.import("RSL1 One\n765 56\n3371 149 vendor"))
eq(list[-1].n, 1, "one entry")
eq(list[-1].name, "Plan: One", "named")
eq(reagents(), "765x56b 3371x149v", "items")
assert(ns.shoppingPlan.import("RSL1 Two\n2447 90"))
eq(list[-1].n, 1, "a second import replaces the first")
eq(reagents(), "2447x90b", "new items only")
eq(ns.shoppingPlan.import("nonsense"), nil, "bad text")
eq(reagents(), "2447x90b", "a bad list keeps the last plan")
eq(list[7183].n, 2, "the player's own recipes stay")
local other = CraftProfit.Calc:Get(7183, 3)
eq(other.recipe .. "/" .. other.depth, "7183/3", "other recipes still reach CraftProfit")

-- The plan survives a reload.
local before = list
fakeCraftProfit()
for id, entry in pairs(before) do list[id] = entry end
newSession(true)
eq(reagents(), "2447x90b", "restored")

F.set(feature, false)
eq(list[-1], nil, "turning it off removes the plan")
eq(list[7183].n, 2, "and nothing else")
eq(RosettaDB.shoppingPlan, nil, "nothing left behind")
SlashCmdList.ROSETTA("shop")
assert(said[#said]:find("/rs features", 1, true), "says how to turn it on")
eq(#made, 0, "no window while off")
F.set(feature, true)
eq(F.error(feature), nil, "on again")
eq(reagents(), "", "no old plan")

-- Window --------------------------------------------------------------------

SlashCmdList.ROSETTA("shop")
local function find(test)
    for _, o in ipairs(made) do if test(o) then return o end end
end
local window = made[1]
local edit = find(function(o) return o.kind == "EditBox" end)
local send = find(function(o) return o.text == "Send" end)
local status = find(function(o) return o.kind == "FontString" end)
eq(window.shown, true, "opens")
edit:SetText("oops")
send.scripts.OnClick()
assert(status.text:find("Not a Rosetta", 1, true), "error is shown")
eq(edit.text, "oops", "text stays for fixing")
edit:SetText("RSL1 Three\n785 41")
send.scripts.OnClick()
assert(status.text:find("Sent 1 items", 1, true), "result")
eq(reagents(), "785x41b", "sent")
SlashCmdList.ROSETTA("shop")
eq(window.shown, false, "the command toggles")

-- A changed or missing CraftProfit.
CraftProfit.Shopping.Add = nil
newSession(true)
assert(F.error(feature):find("no shopping list", 1, true), "missing API")
CraftProfit = nil
newSession(true)
eq(F.blocked(feature), "Needs CraftProfit (not installed)", "blocked")

realPrint("shoppingplan tests passed")
