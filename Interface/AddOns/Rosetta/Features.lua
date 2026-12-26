-- Registry of optional built-in features, called plugins in the game. Each one lives in Features/ and registers itself
-- on load.
--
-- A feature definition:
--   key              saved under RosettaDB.features[key]; never rename it
--   name             display name
--   description      one or two sentences, also searched
--   requires         optional list of addon folder names that must be loaded
--   default          on or off before the player chooses (off when omitted)
--   reloadToEnable   true when turning it on only works at the next /reload
--   reloadToDisable  true when turning it off only works at the next /reload
--   enable()         starts the feature, at login or when it is turned on; an error is shown on the plugins page
--   disable()        stops it at once; needed unless reloadToDisable is set
--   options          optional list of { key, name, default, values = { { value, label }, ... } }
--   onOption()       optional, called after an option changes while the feature runs
--   tab              optional tab of the Rosetta window, described in Window.lua
local _, ns = ...
local U = ns.U

local Features = {}
ns.Features = Features

local list, byKey = {}, {}
local saved = {}             -- RosettaDB.features once init has run
local active, errors = {}, {} -- by key: running this session, and the last enable or disable error

function Features.register(def)
    assert(type(def.key) == "string" and type(def.name) == "string" and type(def.description) == "string",
        "a feature needs a key, name and description")
    assert(not byKey[def.key], "duplicate feature " .. def.key)
    assert(def.enable and (def.disable or def.reloadToDisable), def.key .. " needs enable, and disable or reloadToDisable")
    byKey[def.key] = def
    list[#list + 1] = def
end

function Features.get(key)
    return byKey[key]
end

local function state(def)
    saved[def.key] = saved[def.key] or {}
    return saved[def.key]
end

function Features.isOn(def)
    local on = state(def).on
    if on == nil then return def.default == true end
    return on
end

---Returns why the feature cannot run, or nil when every required addon is loaded.
function Features.blocked(def)
    local missing = {}
    for _, addon in ipairs(def.requires or {}) do
        if not C_AddOns.IsAddOnLoaded(addon) then
            local installed = C_AddOns.DoesAddOnExist(addon)
            missing[#missing + 1] = ("%s (%s)"):format(addon, installed and "not loaded" or "not installed")
        end
    end
    if #missing > 0 then return "Needs " .. table.concat(missing, " and ") end
end

---Whether the feature was started this session and not stopped.
function Features.isRunning(def)
    return active[def.key] == true
end

function Features.error(def)
    return errors[def.key]
end

function Features.needsReload(def)
    return not Features.blocked(def) and not errors[def.key] and Features.isOn(def) ~= Features.isRunning(def)
end

local function run(def, on)
    local ok, err = pcall(on and def.enable or def.disable)
    if ok then
        active[def.key] = on or nil
    else
        errors[def.key] = tostring(err)
    end
end

function Features.set(def, on)
    state(def).on = on
    errors[def.key] = nil
    if Features.blocked(def) or on == Features.isRunning(def) then return end
    if on and def.reloadToEnable or not on and def.reloadToDisable then return end
    run(def, on)
    if Features.changed then Features.changed() end
end

function Features.option(def, option)
    local value = state(def)[option.key]
    for _, choice in ipairs(option.values) do
        if choice[1] == value then return value, choice[2] end
    end
    for _, choice in ipairs(option.values) do
        if choice[1] == option.default then return choice[1], choice[2] end
    end
end

---Moves an option to its next value, wrapping around.
function Features.cycleOption(def, option)
    local value, index = Features.option(def, option), 0
    for i, choice in ipairs(option.values) do
        if choice[1] == value then index = i end
    end
    state(def)[option.key] = option.values[index % #option.values + 1][1]
    if active[def.key] and def.onOption then def.onOption() end
end

---Returns the features whose name or description contains every word of the query, sorted by name.
function Features.search(query)
    local found = {}
    for _, def in ipairs(list) do
        if U.matches((def.name .. "\n" .. def.description):lower(), (query or ""):lower()) then found[#found + 1] = def end
    end
    table.sort(found, function(a, b) return a.name < b.name end)
    return found, #list
end

---Runs at PLAYER_LOGIN, when saved variables and every OptionalDeps addon are loaded.
function Features.init(db)
    db.features = db.features or {}
    saved = db.features
    for _, def in ipairs(list) do
        if Features.isOn(def) and not Features.blocked(def) then run(def, true) end
    end
end
