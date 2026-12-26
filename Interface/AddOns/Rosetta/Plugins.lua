-- The last tab: turns the optional features on and off and sets their options.
local _, ns = ...
local UI, Features = ns.UI, ns.Features

local TEXT_LEFT, PADDING, OPTION_HEIGHT = 30, 10, 26

local filter, countLabel, reloadButton, scroll, emptyLabel
local rows = {}
local refresh

local function statusText(def, blocked)
    local text = Features.isOn(def) and "On" or "Off"
    if blocked then return UI.DIM .. text .. "|r" end
    if Features.error(def) then return UI.RED .. "Error|r" end
    if Features.needsReload(def) then return text .. " after /reload" end
    return (Features.isOn(def) and UI.GREEN or UI.DIM) .. text .. "|r"
end

local function detailText(def, blocked)
    local lines = { def.description }
    if def.reloadToEnable and def.reloadToDisable then
        lines[2] = "Turning it on or off needs a /reload."
    elseif def.reloadToEnable or def.reloadToDisable then
        lines[2] = ("Turning it %s needs a /reload."):format(def.reloadToEnable and "on" or "off")
    end
    if blocked then lines[#lines + 1] = UI.RED .. blocked .. ".|r" end
    if Features.error(def) then lines[#lines + 1] = UI.RED .. Features.error(def) .. "|r" end
    return table.concat(lines, "\n")
end

local function makeRow()
    local row = CreateFrame("Frame", nil, scroll.child)
    UI.line(row, "BOTTOM")
    row.check = UI.check(row, function(self)
        Features.set(row.def, self:GetChecked() and true or false)
        refresh()
    end)
    row.check:SetPoint("TOPLEFT", 2, -PADDING + 1)
    row.status = UI.text(row, "small")
    row.status:SetPoint("TOPRIGHT", -4, -PADDING)
    row.name = UI.text(row, "normal")
    row.name:SetPoint("TOPLEFT", TEXT_LEFT, -PADDING)
    row.name:SetPoint("TOPRIGHT", row.status, "TOPLEFT", -8, 0)
    row.name:SetWordWrap(false)
    row.detail = UI.text(row, "small", "dim")
    row.detail:SetPoint("TOPLEFT", row.name, "BOTTOMLEFT", 0, -5)
    row.detail:SetSpacing(3)
    row.options = {}
    return row
end

local function makeOption(row, index)
    local line = CreateFrame("Frame", nil, row)
    line:SetSize(340, OPTION_HEIGHT)
    line:SetPoint("TOPLEFT", row.detail, "BOTTOMLEFT", 0, -6 - (index - 1) * OPTION_HEIGHT)
    line.label = UI.text(line, "small")
    line.label:SetPoint("LEFT")
    line.button = UI.button(line, "", function()
        Features.cycleOption(row.def, line.option)
        refresh()
    end, 200)
    line.button:SetPoint("LEFT", 120, 0)
    return line
end

local function fillRow(row, def, width)
    local blocked = Features.blocked(def)
    row.def = def
    row:SetWidth(width)
    row.check:SetChecked(Features.isOn(def))
    row.check:SetEnabled(not blocked)
    row:SetAlpha(blocked and 0.6 or 1)
    row.name:SetText(def.name)
    row.status:SetText(statusText(def, blocked))
    row.detail:SetWidth(width - TEXT_LEFT - 4)
    row.detail:SetText(detailText(def, blocked))

    -- Options stay hidden until they do something, which keeps a long list short.
    local options = not blocked and Features.isOn(def) and def.options or {}
    for i, option in ipairs(options) do
        local line = row.options[i] or makeOption(row, i)
        row.options[i] = line
        line.option = option
        line.label:SetText(option.name)
        line.button.setLabel((select(2, Features.option(def, option))))
        line:Show()
    end
    for i = #options + 1, #row.options do row.options[i]:Hide() end

    local height = PADDING + row.name:GetStringHeight() + 5 + row.detail:GetStringHeight() + PADDING
    if #options > 0 then height = height + 6 + #options * OPTION_HEIGHT end
    row:SetHeight(height)
    row:Show()
    return height
end

function refresh()
    local found, total = Features.search(filter:GetText())
    local width = scroll:GetWidth()
    if width <= 0 then return end
    local y = 0
    for i, def in ipairs(found) do
        local row = rows[i] or makeRow()
        rows[i] = row
        row:SetPoint("TOPLEFT", 0, -y)
        y = y + fillRow(row, def, width)
    end
    for i = #found + 1, #rows do rows[i]:Hide() end
    scroll.child:SetHeight(math.max(y, 1))
    countLabel:SetText(#found == total and ("%d plugins"):format(total) or ("%d of %d plugins"):format(#found, total))
    emptyLabel:SetShown(#found == 0)

    -- Not limited to the search results: a feature filtered out of view can still be waiting for a reload.
    local pending = false
    for _, def in ipairs(Features.search()) do pending = pending or Features.needsReload(def) end
    reloadButton:SetShown(pending)
end

ns.Window.addTab({
    key = "plugins", name = "Plugins", icon = "INV_Misc_Gear_01", last = true,
    build = function(page)
        filter = UI.input(page, "Filter plugins", function()
            scroll:SetVerticalScroll(0)
            refresh()
        end)
        filter:SetSize(200, UI.CONTROL)
        filter:SetPoint("TOPRIGHT")
        countLabel = UI.text(page, "small", "dim")
        countLabel:SetPoint("RIGHT", filter, "LEFT", -10, 0)
        reloadButton = UI.button(page, "Reload UI", function() ReloadUI() end)
        reloadButton.choose(true)
        reloadButton:SetPoint("RIGHT", countLabel, "LEFT", -10, 0)

        scroll = UI.scroll(page)
        scroll:SetPoint("TOPLEFT", 0, -34)
        scroll:SetPoint("BOTTOMRIGHT", -UI.BAR, 0)
        scroll.onWidth = refresh
        emptyLabel = UI.text(page, "small", "dim")
        emptyLabel:SetPoint("TOPLEFT", scroll, 4, -PADDING)
        emptyLabel:SetText("No plugin matches.")
        page:SetScript("OnHide", function() filter:SetText("") end)
    end,
    refresh = function() refresh() end,
})

---Opens the plugins page on one feature.
function ns.openPlugin(def)
    if ns.Window.open("plugins") then filter:SetText(def.name) end
end

ns.addCommand("plugins", "", "opens the list of plugins, to turn them on or off.", function() ns.Window.toggle("plugins") end)
