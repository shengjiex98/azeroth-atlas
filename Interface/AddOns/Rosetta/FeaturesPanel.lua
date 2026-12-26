-- Options > AddOns > Rosetta > Features: a searchable list of the optional features.
local _, ns = ...
local Features = ns.Features

local GREY, RED, GREEN = "|cff9d9d9d", "|cffff5555", "|cff33ff99"
local TEXT_LEFT, PADDING, OPTION_HEIGHT = 34, 8, 24

local panel = CreateFrame("Frame")
panel:Hide()
local searchBox, countLabel, reloadButton, scroll, content, emptyLabel
local rows = {}
local refresh

local function statusText(def, blocked)
    local text = Features.isOn(def) and "On" or "Off"
    if blocked then return GREY .. text .. "|r" end
    if Features.error(def) then return RED .. "Error|r" end
    if Features.needsReload(def) then return text .. " after /reload" end
    return (Features.isOn(def) and GREEN or GREY) .. text .. "|r"
end

local function detailText(def, blocked)
    local lines = { def.description }
    if def.reloadToEnable and def.reloadToDisable then
        lines[2] = GREY .. "Turning it on or off needs a /reload.|r"
    elseif def.reloadToEnable or def.reloadToDisable then
        lines[2] = GREY .. ("Turning it %s needs a /reload.|r"):format(def.reloadToEnable and "on" or "off")
    end
    if blocked then lines[#lines + 1] = RED .. blocked .. ".|r" end
    if Features.error(def) then lines[#lines + 1] = RED .. Features.error(def) .. "|r" end
    return table.concat(lines, "\n")
end

local function makeRow()
    local row = CreateFrame("Frame", nil, content)
    row.check = CreateFrame("CheckButton", nil, row, "UICheckButtonTemplate")
    row.check:SetSize(26, 26)
    row.check:SetPoint("TOPLEFT", 0, -2)
    row.check:SetScript("OnClick", function(self)
        Features.set(row.def, self:GetChecked() and true or false)
        refresh()
    end)
    row.status = row:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    row.status:SetPoint("TOPRIGHT", -4, -PADDING)
    row.name = row:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    row.name:SetPoint("TOPLEFT", TEXT_LEFT, -PADDING)
    row.name:SetPoint("TOPRIGHT", row.status, "TOPLEFT", -8, 0)
    row.name:SetJustifyH("LEFT")
    row.name:SetWordWrap(false)
    row.detail = row:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    row.detail:SetPoint("TOPLEFT", row.name, "BOTTOMLEFT", 0, -4)
    row.detail:SetJustifyH("LEFT")
    row.detail:SetSpacing(2)
    row.options = {}
    return row
end

local function makeOption(row, index)
    local line = CreateFrame("Frame", nil, row)
    line:SetSize(310, OPTION_HEIGHT)
    line:SetPoint("TOPLEFT", row.detail, "BOTTOMLEFT", 0, -4 - (index - 1) * OPTION_HEIGHT)
    line.label = line:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    line.label:SetPoint("LEFT")
    line.button = CreateFrame("Button", nil, line, "UIPanelButtonTemplate")
    line.button:SetSize(190, 20)
    line.button:SetPoint("LEFT", 110, 0)
    line.button:SetScript("OnClick", function()
        Features.cycleOption(row.def, line.option)
        refresh()
    end)
    return line
end

local function fillRow(row, def, width)
    local blocked = Features.blocked(def)
    row.def = def
    row:SetWidth(width)
    row.check:SetChecked(Features.isOn(def))
    row.check:SetEnabled(not blocked)
    row.name:SetFontObject(blocked and GameFontDisable or GameFontNormal)
    row.name:SetText(def.name)
    row.status:SetText(statusText(def, blocked))
    row.detail:SetFontObject(blocked and GameFontDisableSmall or GameFontHighlightSmall)
    row.detail:SetWidth(width - TEXT_LEFT - 4)
    row.detail:SetText(detailText(def, blocked))

    -- Options stay hidden until they do something, which keeps a long list short.
    local options = not blocked and Features.isOn(def) and def.options or {}
    for i, option in ipairs(options) do
        local line = row.options[i] or makeOption(row, i)
        row.options[i] = line
        line.option = option
        line.label:SetText(option.name)
        line.button:SetText((select(2, Features.option(def, option))))
        line:Show()
    end
    for i = #options + 1, #row.options do row.options[i]:Hide() end

    local height = PADDING + row.name:GetStringHeight() + 4 + row.detail:GetStringHeight() + PADDING
    if #options > 0 then height = height + 4 + #options * OPTION_HEIGHT end
    row:SetHeight(height)
    row:Show()
    return height
end

function refresh()
    local found, total = Features.search(searchBox:GetText())
    local width = scroll:GetWidth()
    local y = 0
    content:SetWidth(width)
    for i, def in ipairs(found) do
        local row = rows[i] or makeRow()
        rows[i] = row
        row:SetPoint("TOPLEFT", 0, -y)
        y = y + fillRow(row, def, width)
    end
    for i = #found + 1, #rows do rows[i]:Hide() end
    content:SetHeight(math.max(y, 1))
    countLabel:SetText(#found == total and ("%d features"):format(total) or ("%d of %d features"):format(#found, total))
    emptyLabel:SetShown(#found == 0)

    -- Not limited to the search results: a feature filtered out of view can still be waiting for a reload.
    local pending = false
    for _, def in ipairs(Features.search()) do pending = pending or Features.needsReload(def) end
    reloadButton:SetShown(pending)
end

local function build()
    local title = panel:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
    title:SetPoint("TOPLEFT", 16, -16)
    title:SetText("Rosetta features")

    searchBox = CreateFrame("EditBox", nil, panel, "SearchBoxTemplate")
    searchBox:SetSize(240, 22)
    searchBox:SetPoint("TOPLEFT", 22, -42)
    searchBox:SetAutoFocus(false)
    searchBox:HookScript("OnTextChanged", function()
        scroll:SetVerticalScroll(0)
        refresh()
    end)
    countLabel = panel:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
    countLabel:SetPoint("LEFT", searchBox, "RIGHT", 10, 0)

    reloadButton = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
    reloadButton:SetSize(110, 22)
    reloadButton:SetPoint("TOPRIGHT", -30, -42)
    reloadButton:SetText("Reload UI")
    reloadButton:SetScript("OnClick", function() ReloadUI() end)

    scroll = CreateFrame("ScrollFrame", "RosettaFeaturesScrollFrame", panel, "UIPanelScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT", 16, -74)
    scroll:SetPoint("BOTTOMRIGHT", -30, 12)
    content = CreateFrame("Frame", nil, scroll)
    content:SetSize(1, 1)
    scroll:SetScrollChild(content)
    emptyLabel = panel:CreateFontString(nil, "ARTWORK", "GameFontDisable")
    emptyLabel:SetPoint("TOPLEFT", scroll, 4, -PADDING)
    emptyLabel:SetText("No feature matches the search.")
    scroll:SetScript("OnSizeChanged", function() refresh() end)
end

panel:SetScript("OnShow", function()
    if not scroll then build() end
    refresh()
end)

local category = ns.settingsCategory and Settings.RegisterCanvasLayoutSubcategory(ns.settingsCategory, panel, "Features")

function ns.openFeatures()
    if category then Settings.OpenToCategory(category:GetID()) end
end

ns.addCommand("features", "", "opens the list of optional features.", ns.openFeatures)
