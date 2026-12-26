-- The first tab: the journey export, what is recorded for this character, and every command. Also the small page under
-- Options > AddOns that opens the window.
local ADDON, ns = ...
local UI = ns.UI

local TITLE = "|cffffffff"

-- Sections that only refresh while a particular window is open.
local SECTION_HINTS = {
    bank = "open the bank to refresh",
    recipes = "open each profession window to refresh",
}

local function when(t)
    return t and date("%Y-%m-%d %H:%M", t) or "never"
end

local function sectionLines(add)
    local record = ns.record
    add(TITLE .. "This character|r")
    add(("Saved as %s, logged in %s. Recorded data reaches disk on /reload, logout or exit."):format(ns.charKey or "?",
        when(record.lastLogin)))
    local names = {}
    for name in pairs(ns.collectors or {}) do names[#names + 1] = name end
    table.sort(names)
    local current = {}
    for _, name in ipairs(names) do
        local err, updated = record.errors[name], record.updated and record.updated[name]
        if err then
            add(UI.RED .. name .. ": " .. err .. "|r")
        elseif SECTION_HINTS[name] or not updated then
            add(("%s: %s  %s"):format(name, when(updated),
                SECTION_HINTS[name] and UI.DIM .. SECTION_HINTS[name] .. "|r" or ""))
        else
            current[#current + 1] = name .. UI.DIM .. " " .. date("%H:%M", updated) .. "|r"
        end
    end
    add(table.concat(current, ", "))
end

local function commandLines(add)
    add(TITLE .. "Commands|r")
    add("/rs " .. UI.DIM .. "opens or closes this window. /rosetta does the same.|r")
    for _, command in ipairs(ns.commands) do
        add(("/rs %s%s  %s%s|r"):format(command.name, command.usage ~= "" and " " .. command.usage or "", UI.DIM,
            command.help))
    end
end

local function text()
    local out = {}
    local function add(line) out[#out + 1] = line end
    sectionLines(add)
    add("")
    commandLines(add)
    return table.concat(out, "\n")
end

-- Mac clients copy with Cmd, which WoW reports as the meta key.
local function copyHint()
    local mac = IsMacClient and IsMacClient()
    return (mac and "Cmd+C" or "Ctrl+C") .. " copies and closes the window. Paste into the Azeroth Atlas."
end

local function isCopy(key)
    if key ~= "C" then return false end
    return (IsControlKeyDown and IsControlKeyDown()) or (IsMetaKeyDown and IsMetaKeyDown()) or false
end

local EXPORT_HEIGHT = 96
local info, exportHint, exportArea

local function showExport(on)
    exportHint:SetShown(on)
    exportArea:SetShown(on)
    if not on then exportArea.edit:ClearFocus() end
    info:SetPoint("TOPLEFT", 0, on and -72 - EXPORT_HEIGHT or -40)
end

ns.Window.addTab({
    key = "overview", name = "Overview", icon = "INV_Misc_Spyglass_03",
    settings = { "Journey summary export", "Commands" },
    build = function(page)
        UI.row({
            UI.button(page, "Export journey", ns.exportSummary),
            UI.button(page, "Update snapshot", function()
                ns.snapshot()
                ns.Window.refresh("overview")
            end),
        }, "TOPRIGHT")

        exportHint = UI.text(page, "small", "dim")
        UI.across(exportHint, -42)
        exportHint:SetText(copyHint())
        exportArea = UI.textArea(page, ns.Window.close)
        UI.across(exportArea, -60)
        exportArea:SetHeight(EXPORT_HEIGHT)
        -- Hiding inside the key handler would clear focus before the edit box copies, so wait a frame.
        exportArea.edit:SetScript("OnKeyDown", function(_, key)
            if isCopy(key) then C_Timer.After(0, ns.Window.close) end
        end)

        info = UI.scrollText(page, "small")
        info:SetPoint("BOTTOMRIGHT", -UI.BAR, 0)
        showExport(false)
        page:SetScript("OnHide", function() showExport(false) end)
    end,
    refresh = function()
        info.setText(text())
    end,
})

---Opens the window with the journey summary selected for copying.
function ns.showSummaryExport(transport)
    if not ns.Window.open("overview") then return end
    showExport(true)
    exportArea.edit:SetText(transport)
    exportArea.edit:SetCursorPosition(0)
    exportArea.scroll:SetVerticalScroll(0)
    exportArea.edit:SetFocus()
    exportArea.edit:HighlightText()
end

-- Options > AddOns ----------------------------------------------------------

if Settings and Settings.RegisterCanvasLayoutCategory then
    local version = C_AddOns and C_AddOns.GetAddOnMetadata and C_AddOns.GetAddOnMetadata(ADDON, "Version")
    local panel = CreateFrame("Frame")
    local label = UI.text(panel, "normal")
    label:SetPoint("TOPLEFT", 16, -16)
    label:SetText(("Rosetta %s\nEverything is in the Rosetta window. /rs opens it too."):format(version or ""))
    label:SetSpacing(6)
    local open = UI.button(panel, "Open Rosetta", function() ns.Window.open() end)
    open:SetPoint("TOPLEFT", label, "BOTTOMLEFT", 0, -12)
    Settings.RegisterAddOnCategory(Settings.RegisterCanvasLayoutCategory(panel, "Rosetta"))
end
