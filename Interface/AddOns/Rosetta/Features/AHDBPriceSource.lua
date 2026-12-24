-- Offers AHDB's scans to CraftProfit as a price source.
local _, ns = ...
local Features = ns.Features

local DAY = 86400
-- AHDB keeps single scans for at most this long; older prices are daily rollups.
local RECENT = 7 * DAY
local TYPICAL_DAYS = 30
local REFRESH_DELAY = 0.5

local PRICES = {
    { "min", "Latest lowest" },
    { "median", "Latest median" },
    { "typical", "Typical lowest (30 days)" },
}
local COST = { key = "cost", name = "Reagent cost", default = "min", values = PRICES }
local SALE = { key = "sale", name = "Sale price", default = "min", values = PRICES }

local feature = {
    key = "ahdbPriceSource",
    name = "AHDB -> CraftProfit price source",
    description = "Lets CraftProfit use the auction prices AHDB scans. After turning it on, pick AHDB as the price "
        .. "source in CraftProfit's options. Pick another source there before turning it off.",
    requires = { "AuctionDB", "CraftProfit" },
    reloadToDisable = true, -- CraftProfit cannot unregister a source
    options = { COST, SALE },
}

-- AHDB remembers the last house visited for the whole account, so it can name the other faction's house after
-- playing an alt. Only the neutral house is worth following over the character's own.
local function house()
    local view = AuctionDB:ViewHouse()
    local own = UnitFactionGroup("player")
    if view == "Neutral" or (own ~= "Alliance" and own ~= "Horde") then return view end
    return own
end

local function positive(value)
    return value and value > 0 and value or nil
end

local function age(itemID)
    local last = AuctionDB:LastPrice(itemID, house())
    return last and math.max(0, GetServerTime() - last[1])
end

-- AHDB stores 0 for a scan that saw only bids.
local function latest(itemID, basis)
    local last = AuctionDB:LastPrice(itemID, house())
    return last and positive(basis == "median" and last[3] or last[2])
end

local function typical(itemID, basis)
    local min, median = AuctionDB:Typical(itemID, house(), TYPICAL_DAYS)
    return positive(basis == "median" and median or min)
end

local source = {
    key = "ahdb",
    name = "AHDB",
    description = "Auction House DataBase's scans, through Rosetta.",
    IsAvailable = function() return true end,
    HasData = function()
        local saved = AuctionDB:SavedHouse(house())
        return saved ~= nil and (next(saved.items) ~= nil or next(saved.daily) ~= nil)
    end,
    GetCostPrice = function(_, itemID)
        local basis = Features.option(feature, COST)
        if basis == "typical" then return typical(itemID, basis) end
        return latest(itemID, basis)
    end,
    GetSalePrice = function(_, itemID)
        local basis = Features.option(feature, SALE)
        local scanned = age(itemID)
        if basis ~= "typical" and scanned and scanned <= RECENT then
            local price = latest(itemID, basis)
            if price then return price end
        end
        return typical(itemID, basis)
    end,
    GetAge = function(_, itemID) return age(itemID) end,
    GetSoldPerDay = function() return nil end,
}

-- CraftProfit caches recipe costs until it hears that prices changed. AHDB can report many merged items in a row.
local refreshScheduled = false
local function pricesChanged()
    if refreshScheduled then return end
    refreshScheduled = true
    C_Timer.After(REFRESH_DELAY, function()
        refreshScheduled = false
        if CraftProfit.Sources:Resolve() == source then CraftProfit:Fire("PRICES_UPDATED", source.key) end
    end)
end

function feature.enable()
    for _, method in ipairs({ "ViewHouse", "LastPrice", "Typical", "SavedHouse", "Listen" }) do
        assert(AuctionDB and type(AuctionDB[method]) == "function", "this AHDB version has no " .. method)
    end
    local sources = CraftProfit and CraftProfit.Sources
    assert(sources and sources.Register, "this CraftProfit version has no price source registry")
    sources:Register(source)
    assert(sources:Get(source.key) == source, "CraftProfit already has a source called " .. source.key)
    AuctionDB:Listen("SCAN_DATA", pricesChanged)
    AuctionDB:Listen("HISTORY_MERGED", pricesChanged)
    pricesChanged()
end

feature.onOption = pricesChanged

Features.register(feature)
