-- Run with lua5.1 from the repository root.
local ADDON_PATH = "Interface/AddOns/Rosetta/"

local function eq(actual, expected, what)
    if actual ~= expected then
        error(("%s: expected %s, got %s"):format(what, tostring(expected), tostring(actual)), 2)
    end
end

-- Game stand-ins ------------------------------------------------------------

local made = {}
local methods = {
    SetScript = function(self, name, fn) self.scripts[name] = fn end,
    HookScript = function(self, name, fn) self.scripts[name] = fn end,
    SetText = function(self, v) self.text = v end,
    GetText = function(self) return self.text or "" end,
    SetChecked = function(self, v) self.checked = v end,
    GetChecked = function(self) return self.checked end,
    SetEnabled = function(self, v) self.enabled = v end,
    SetShown = function(self, v) self.shown = v end,
    IsShown = function(self) return self.shown end,
    Show = function(self) self.shown = true end,
    Hide = function(self) self.shown = false end,
    SetHeight = function(self, v) self.height = v end,
    GetWidth = function() return 600 end,
    GetStringHeight = function() return 12 end,
}
function CreateFrame(kind, name, parent, template)
    local o = { kind = kind, name = name, parent = parent, template = template, scripts = {}, shown = true }
    o.CreateFontString = function() return CreateFrame("FontString") end
    made[#made + 1] = o
    -- Unlisted frame methods do nothing; lowercase keys are the addon's own fields.
    return setmetatable(o, { __index = function(_, k)
        return methods[k] or k:match("^%u") and function() end or nil
    end })
end

local loaded, installed = {}, {}
C_AddOns = {
    IsAddOnLoaded = function(name) return loaded[name] == true end,
    DoesAddOnExist = function(name) return installed[name] == true end,
}
local timers = {}
C_Timer = { After = function(_, fn) timers[#timers + 1] = fn end }
local function runTimers()
    local due = timers
    timers = {}
    for _, fn in ipairs(due) do fn() end
end
local DAY = 86400
local now = 1000 * DAY
function GetServerTime() return now end
local faction = "Horde"
function UnitFactionGroup() return faction end
local reloads = 0
function ReloadUI() reloads = reloads + 1 end
local opened
Settings = {
    RegisterCanvasLayoutSubcategory = function(_, panel) return { panel = panel, GetID = function() return "features" end } end,
    OpenToCategory = function(id) opened = id end,
}

local function newSession(...)
    local ns = { settingsCategory = {}, addCommand = function() end }
    for _, file in ipairs({ "Features.lua", ... }) do assert(loadfile(ADDON_PATH .. file))("Rosetta", ns) end
    return ns, ns.Features
end

-- Registry ------------------------------------------------------------------

local calls = {}
local function feature(key, extra)
    local def = {
        key = key, name = key, description = "About " .. key,
        enable = function() calls[#calls + 1] = "+" .. key end,
        disable = function() calls[#calls + 1] = "-" .. key end,
    }
    for k, v in pairs(extra or {}) do def[k] = v end
    return def
end
local function took()
    local s = table.concat(calls, " ")
    calls = {}
    return s
end

local db = {}
local _, F = newSession()
local live = feature("live")
local slow = feature("slow", { reloadToEnable = true, reloadToDisable = true })
local needy = feature("needy", { requires = { "Here", "Gone", "Asleep" }, default = true })
local broken = feature("broken", { enable = function() error("no luck", 0) end })
for _, def in ipairs({ live, slow, needy, broken }) do F.register(def) end
assert(not pcall(F.register, feature("live")), "duplicate keys are refused")
assert(not pcall(F.register, { key = "x", name = "x", description = "x", enable = print }), "disable is required")
loaded.Here, installed.Here, installed.Asleep = true, true, true

F.init(db)
eq(took(), "", "features are off by default, and blocked ones do not start")
eq(F.isOn(live), false, "default off")
eq(F.isOn(needy), true, "default on")
eq(F.blocked(live), nil, "no requirements")
eq(F.blocked(needy), "Needs Gone (not installed) and Asleep (not loaded)", "reason")
eq(F.needsReload(needy), false, "a reload does not help a blocked feature")

F.set(live, true)
eq(took(), "+live", "starts at once")
eq(db.features.live.on, true, "saved")
F.set(live, true)
eq(took(), "", "not started twice")
F.set(live, false)
eq(took(), "-live", "stops at once")
eq(db.features.live.on, false, "off is saved")

F.set(slow, true)
eq(took(), "", "waits for the reload")
eq(F.needsReload(slow), true, "pending on")
F.set(slow, false)
eq(F.needsReload(slow), false, "changed back, nothing pending")
F.set(slow, true)

F.set(broken, true)
eq(F.error(broken), "no luck", "error is kept")
eq(F.needsReload(broken), false, "an error is not a pending reload")
F.set(broken, false)
eq(F.error(broken), nil, "turning it off clears the error")

-- The next session starts what was saved.
_, F = newSession()
F.register(slow)
F.init(db)
eq(took(), "+slow", "started at login")
eq(F.needsReload(slow), false, "nothing pending")
F.set(slow, false)
eq(took(), "", "keeps running until the reload")
eq(F.needsReload(slow), true, "pending off")

-- Search --------------------------------------------------------------------

local function names(query)
    local out = {}
    for _, def in ipairs((F.search(query))) do out[#out + 1] = def.name end
    return table.concat(out, ",")
end
_, F = newSession()
F.register(feature("b", { name = "Bag sorter", description = "Sorts 100% of your bags" }))
F.register(feature("a", { name = "Auction prices", description = "Reads scans" }))
F.init({})
eq(names(), "Auction prices,Bag sorter", "sorted by name")
eq(names("AUCTION"), "Auction prices", "name, any case")
eq(names("scans auc"), "Auction prices", "every word, name or description")
eq(names("100%"), "Bag sorter", "no patterns")
eq(names("bag scans"), "", "all words must match")
eq(select(2, F.search("bag")), 2, "total")

-- AHDB price source ---------------------------------------------------------

local prices, typicals, houses, listeners = {}, {}, {}, {}
local view = "Horde"
local function fakeAddons()
    AuctionDB = {
        ViewHouse = function() return view end,
        LastPrice = function(_, id, house) return prices[house .. id] end,
        Typical = function(_, id, house, days)
            eq(days, 30, "typical days")
            local t = typicals[house .. id] or { 0, 0, 0 }
            return t[1], t[2], t[3]
        end,
        SavedHouse = function(_, house) return houses[house] end,
        Listen = function(_, name, fn) listeners[name] = fn end,
    }
    local sources = { list = {}, byKey = {} }
    function sources:Register(def)
        if self.byKey[def.key] then return end
        self.byKey[def.key] = def
        self.list[#self.list + 1] = def
    end
    function sources:Get(key) return self.byKey[key] end
    function sources:Resolve() return self.byKey[self.want] end
    CraftProfit = { Sources = sources, fired = 0 }
    function CraftProfit:Fire(event)
        eq(event, "PRICES_UPDATED", "event")
        self.fired = self.fired + 1
    end
end

loaded, installed = {}, { AuctionDB = true }
db = { features = { ahdbPriceSource = { on = true } } }
_, F = newSession("Features/AHDBPriceSource.lua")
F.init(db)
eq(F.blocked(F.get("ahdbPriceSource")), "Needs AuctionDB (not loaded) and CraftProfit (not installed)", "both required")

fakeAddons()
loaded = { AuctionDB = true, CraftProfit = true }
_, F = newSession("Features/AHDBPriceSource.lua")
F.init({})
eq(#CraftProfit.Sources.list, 0, "nothing registered while off")
local ahdb = F.get("ahdbPriceSource")
F.set(ahdb, true)
eq(F.error(ahdb), nil, "enabled")
eq(#CraftProfit.Sources.list, 1, "registered without a reload")
local source = CraftProfit.Sources:Get("ahdb")

eq(source:HasData(), false, "no house yet")
houses.Horde = { items = {}, daily = {} }
eq(source:HasData(), false, "empty house")
houses.Horde.daily[1] = "x"
eq(source:HasData(), true, "daily data only")

prices.Horde1, typicals.Horde1 = { now - DAY, 100, 150, 5 }, { 80, 120, 20 }
eq(source:GetCostPrice(1), 100, "latest min")
eq(source:GetSalePrice(1), 100, "latest min while recent")
eq(source:GetAge(1), DAY, "age")
eq(source:GetSoldPerDay(1), nil, "sold per day")
prices.Horde1[1] = now - 8 * DAY
eq(source:GetCostPrice(1), 100, "cost stays on the latest price")
eq(source:GetSalePrice(1), 80, "sale falls back to typical min")
prices.Horde1 = { now + 5, 0, 0, 3 }
eq(source:GetCostPrice(1), nil, "bids only")
eq(source:GetSalePrice(1), 80, "bids only falls back")
eq(source:GetAge(1), 0, "never negative")
eq(source:GetCostPrice(2), nil, "unknown cost")
eq(source:GetSalePrice(2), nil, "unknown sale")
eq(source:GetAge(2), nil, "unknown age")

-- Options cycle and wrap.
local cost, sale = ahdb.options[1], ahdb.options[2]
prices.Horde1 = { now - DAY, 100, 150, 5 }
F.cycleOption(ahdb, cost)
F.cycleOption(ahdb, sale)
eq(source:GetCostPrice(1), 150, "median cost")
eq(source:GetSalePrice(1), 150, "median sale")
prices.Horde1[1] = now - 8 * DAY
eq(source:GetSalePrice(1), 120, "median falls back to typical median")
F.cycleOption(ahdb, cost)
F.cycleOption(ahdb, sale)
eq(source:GetCostPrice(1), 80, "typical cost")
eq(source:GetSalePrice(1), 80, "typical sale")
F.cycleOption(ahdb, cost)
eq(F.option(ahdb, cost), "min", "wraps around")

-- AHDB's last house is account-wide, so it can be the other faction's.
prices.Alliance1, prices.Neutral1 = { now, 999, 999, 1 }, { now, 555, 555, 1 }
view = "Alliance"
eq(source:GetCostPrice(1), 100, "never the other faction's house")
view = "Neutral"
eq(source:GetCostPrice(1), 555, "neutral house")
view = "Horde"

-- New prices reach CraftProfit's cache once per burst, only while it uses this source.
runTimers()
CraftProfit.fired = 0
listeners.SCAN_DATA()
runTimers()
eq(CraftProfit.fired, 0, "another source is in use")
CraftProfit.Sources.want = "ahdb"
listeners.SCAN_DATA()
listeners.HISTORY_MERGED()
listeners.HISTORY_MERGED()
runTimers()
eq(CraftProfit.fired, 1, "one refresh")
F.cycleOption(ahdb, cost)
runTimers()
eq(CraftProfit.fired, 2, "an option change refreshes")

F.set(ahdb, false)
eq(F.needsReload(ahdb), true, "turning it off waits for a reload")

-- A changed or conflicting addon shows as an error instead of breaking login.
fakeAddons()
AuctionDB.Typical = nil
_, F = newSession("Features/AHDBPriceSource.lua")
F.init({ features = { ahdbPriceSource = { on = true } } })
assert(F.error(F.get("ahdbPriceSource")):find("no Typical", 1, true), "missing API")
fakeAddons()
CraftProfit.Sources:Register({ key = "ahdb" })
_, F = newSession("Features/AHDBPriceSource.lua")
F.init({ features = { ahdbPriceSource = { on = true } } })
assert(F.error(F.get("ahdbPriceSource")):find("already has", 1, true), "key taken")

-- Settings page -------------------------------------------------------------

fakeAddons()
made = {}
local ns
ns, F = newSession("Features/AHDBPriceSource.lua", "FeaturesPanel.lua")
F.register(needy)
for i = 1, 40 do F.register(feature(("filler %02d"):format(i))) end
db = {}
F.init(db)
ns.openFeatures()
eq(opened, "features", "opens the page")
local panel = made[1]
panel.scripts.OnShow(panel)

local function find(test)
    for _, o in ipairs(made) do if test(o) then return o end end
end
local function rowOf(def)
    return find(function(o) return rawget(o, "def") == def and o.shown end)
end
local function shownRows()
    local n = 0
    for _, o in ipairs(made) do if rawget(o, "def") and o.shown then n = n + 1 end end
    return n
end
local search = find(function(o) return o.template == "SearchBoxTemplate" end)
local reload = find(function(o) return o.text == "Reload UI" end)

eq(shownRows(), 42, "every feature is listed")
eq(reload.shown, false, "nothing pending")
local row = rowOf(needy)
eq(row.check.enabled, false, "blocked features cannot be clicked")
eq(row.check.checked, true, "but show their state")
assert(row.detail.text:find("Gone (not installed)", 1, true), "reason is shown")

search:SetText("craftprofit")
search.scripts.OnTextChanged(search)
eq(shownRows(), 1, "filtered")
row = rowOf(F.get("ahdbPriceSource"))
assert(row.status.text:find("Off", 1, true), "off")
eq(#row.options, 0, "options are hidden while off")
row.check.checked = true
row.check.scripts.OnClick(row.check)
eq(db.features.ahdbPriceSource.on, true, "click saves")
assert(row.status.text:find("On", 1, true), "on")
eq(row.options[1].button.text, "Latest lowest", "option value")
row.options[1].button.scripts.OnClick()
eq(row.options[1].button.text, "Latest median", "option changes")
row.check.checked = false
row.check.scripts.OnClick(row.check)
eq(row.status.text, "Off after /reload", "pending off")
eq(row.options[1].shown, false, "options hide again")
search:SetText("filler")
search.scripts.OnTextChanged(search)
eq(shownRows(), 40, "other results")
eq(reload.shown, true, "reload stays offered while the pending feature is filtered out")
reload.scripts.OnClick()
eq(reloads, 1, "reload")

print("features tests passed")
