-- The look of every Rosetta window: colors, spacing, and the widgets the tabs are built from.
local _, ns = ...

local UI = {}
ns.UI = UI

UI.GAP = 8     -- between neighboring controls
UI.CONTROL = 22 -- height of buttons and one-line inputs
UI.BAR = 12    -- width to leave free on the right of anything that scrolls

local COLORS = {
    window = { 0.06, 0.065, 0.075, 0.97 },
    panel = { 1, 1, 1, 0.03 },
    field = { 1, 1, 1, 0.06 },
    hover = { 1, 1, 1, 0.10 },
    line = { 1, 1, 1, 0.10 },
    thumb = { 1, 1, 1, 0.22 },
    accent = { 0.36, 0.68, 0.95, 1 },
    chosen = { 0.36, 0.68, 0.95, 0.18 },
    text = { 0.90, 0.91, 0.93, 1 },
    dim = { 0.56, 0.59, 0.64, 1 },
    off = { 0.38, 0.40, 0.44, 1 },
}
UI.colors = COLORS

-- For text that mixes colors.
UI.DIM, UI.RED, UI.GREEN = "|cff8f96a3", "|cffff6060", "|cff4fd08a"

local function finite(value)
    return type(value) == "number" and not (issecretvalue and issecretvalue(value))
        and value > -math.huge and value < math.huge
end

-- Parts ---------------------------------------------------------------------

---Colors a texture that covers the frame, or one the caller places when loose is set.
function UI.fill(frame, color, layer, loose)
    local texture = frame:CreateTexture(nil, layer or "BACKGROUND")
    texture:SetColorTexture(unpack(COLORS[color]))
    if not loose then texture:SetAllPoints() end
    return texture
end

---Draws a one-pixel line along one side of the frame.
function UI.line(frame, side)
    local line = UI.fill(frame, "line", "BORDER", true)
    local vertical = side == "LEFT" or side == "RIGHT"
    line:SetPoint(vertical and "TOP" .. side or side .. "LEFT")
    line:SetPoint(vertical and "BOTTOM" .. side or side .. "RIGHT")
    if vertical then line:SetWidth(1) else line:SetHeight(1) end
    return line
end

---size: "small", "normal" or "large".
function UI.text(parent, size, color)
    local font = size == "large" and "GameFontHighlightLarge" or size == "small" and "GameFontHighlightSmall"
        or "GameFontHighlight"
    local text = parent:CreateFontString(nil, "ARTWORK", font)
    text:SetTextColor(unpack(COLORS[color or "text"]))
    text:SetJustifyH("LEFT")
    return text
end

---Makes a flat button. Without a width it fits its label.
function UI.button(parent, label, onClick, width)
    local button = CreateFrame("Button", nil, parent)
    button.fill = UI.fill(button, "field")
    button.label = UI.text(button, "small")
    button.label:SetPoint("CENTER")
    local hover = UI.fill(button, "hover", "HIGHLIGHT")
    hover:SetBlendMode("ADD")

    local chosen = false
    local function color()
        button.fill:SetColorTexture(unpack(COLORS[chosen and "chosen" or "field"]))
        button.label:SetTextColor(unpack(COLORS[not button:IsEnabled() and "off" or chosen and "accent" or "text"]))
    end
    function button.setLabel(text)
        button.label:SetText(text)
        button:SetSize(width or math.ceil(button.label:GetStringWidth()) + 20, UI.CONTROL)
    end
    ---Marks the button as the current choice of a group.
    function button.choose(on)
        chosen = on
        color()
    end
    button:SetScript("OnEnable", color)
    button:SetScript("OnDisable", color)
    button:SetScript("OnClick", onClick)
    button.setLabel(label)
    return button
end

---Places controls in a row, starting at a corner of the parent.
function UI.row(controls, point, x, y)
    local right = point:find("RIGHT") ~= nil
    for i, control in ipairs(controls) do
        if i == 1 then
            control:SetPoint(point, x or 0, y or 0)
        else
            control:SetPoint(right and "RIGHT" or "LEFT", controls[i - 1], right and "LEFT" or "RIGHT",
                right and -4 or 4, 0)
        end
    end
end

---Places a region across the whole width of its parent, y below the top.
function UI.across(region, y)
    region:SetPoint("TOPLEFT", 0, y)
    region:SetPoint("TOPRIGHT", 0, y)
end

function UI.closeButton(frame, onClick)
    local close = UI.button(frame, "×", onClick, UI.CONTROL)
    close.fill:Hide()
    close.label:SetFontObject(GameFontHighlightLarge)
    close:SetPoint("TOPRIGHT", -8, -8)
    return close
end

---Makes a small box that is filled while on. Read and set it with GetChecked and SetChecked.
function UI.check(parent, onClick)
    local check = CreateFrame("CheckButton", nil, parent)
    check:SetSize(16, 16)
    UI.fill(check, "field")
    for _, side in ipairs({ "TOP", "BOTTOM", "LEFT", "RIGHT" }) do UI.line(check, side) end
    UI.fill(check, "hover", "HIGHLIGHT")
    local mark = UI.fill(check, "accent", "ARTWORK", true)
    mark:SetPoint("TOPLEFT", 4, -4)
    mark:SetPoint("BOTTOMRIGHT", -4, 4)
    check:SetCheckedTexture(mark)
    check:SetScript("OnClick", onClick)
    return check
end

---Makes a one-line edit box with a grey hint. onText runs after every change.
function UI.input(parent, hint, onText)
    local input = CreateFrame("EditBox", nil, parent)
    input:SetHeight(UI.CONTROL)
    input:SetAutoFocus(false)
    input:SetFontObject(GameFontHighlightSmall)
    input:SetTextColor(unpack(COLORS.text))
    input:SetTextInsets(8, 8, 0, 0)
    UI.fill(input, "field")
    local label = UI.text(input, "small", "dim")
    label:SetPoint("LEFT", 8, 0)
    label:SetText(hint)
    input:SetScript("OnTextChanged", function(self)
        label:SetShown(self:GetText() == "")
        onText(self:GetText())
    end)
    input:SetScript("OnEscapePressed", function(self)
        self:SetText("")
        self:ClearFocus()
    end)
    input:SetScript("OnEnterPressed", input.ClearFocus)
    return input
end

-- Scrolling -----------------------------------------------------------------

-- A thin bar on the right of area. onMove gets the new value.
local function scrollBar(area, onMove)
    local bar = CreateFrame("Slider", nil, area)
    bar:SetOrientation("VERTICAL")
    bar:EnableMouse(true)
    bar:SetWidth(8)
    bar:SetPoint("TOPLEFT", area, "TOPRIGHT", 4, 0)
    bar:SetPoint("BOTTOMLEFT", area, "BOTTOMRIGHT", 4, 0)
    local thumb = UI.fill(bar, "thumb", "ARTWORK", true)
    thumb:SetSize(4, 36)
    bar:SetThumbTexture(thumb)
    bar:SetMinMaxValues(0, 0)
    bar:SetValue(0)
    bar:Hide()
    bar:SetScript("OnValueChanged", function(_, value) onMove(value) end)
    return bar
end

---Makes a scrolling area. Its child is as wide as the area; the caller sets the child's height, and can set
---scroll.onWidth to lay the child out again when the width changes.
function UI.scroll(parent, child)
    local scroll = CreateFrame("ScrollFrame", nil, parent)
    if not child then
        child = CreateFrame("Frame", nil, scroll)
        child:SetHeight(1)
    end
    child:SetWidth(1)
    scroll:SetScrollChild(child)
    scroll.child = child

    local function move(value)
        scroll:SetVerticalScroll(math.max(0, math.min(value, scroll:GetVerticalScrollRange())))
    end
    local bar = scrollBar(scroll, move)
    scroll:EnableMouseWheel(true)
    scroll:SetScript("OnMouseWheel", function(_, delta) move(scroll:GetVerticalScroll() - delta * 40) end)
    scroll:SetScript("OnVerticalScroll", function(_, value) bar:SetValue(value) end)
    scroll:SetScript("OnScrollRangeChanged", function(_, _, range)
        bar:SetMinMaxValues(0, range or 0)
        bar:SetShown((range or 0) > 1)
        move(scroll:GetVerticalScroll())
    end)
    scroll:SetScript("OnSizeChanged", function(_, width)
        child:SetWidth(width)
        if scroll.onWidth then scroll.onWidth(width) end
    end)
    return scroll
end

---Makes a scrolling area for text; set it with scroll.setText.
function UI.scrollText(parent, size)
    local scroll = UI.scroll(parent)
    local label = UI.text(scroll.child, size)
    label:SetPoint("TOPLEFT")
    label:SetSpacing(4)
    -- The label needs a width of its own: its height is not reliable when anchors set the width.
    function scroll.onWidth(width)
        label:SetWidth(math.max(1, width))
        scroll.child:SetHeight(math.max(1, label:GetStringHeight()))
    end
    function scroll.setText(text)
        label:SetText(text)
        scroll.onWidth(scroll:GetWidth())
    end
    return scroll
end

---Keeps the text cursor of an edit box inside its scrolling area.
local function followCursor(edit, _, y, _, height)
    local scroll = edit.scroll
    if not finite(y) or not finite(height) then return end
    local top = -y
    local offset = scroll:GetVerticalScroll()
    local target = math.max(top + height - scroll:GetHeight(), math.min(offset, top))
    if target ~= offset then
        scroll:SetVerticalScroll(math.max(0, math.min(target, scroll:GetVerticalScrollRange())))
    end
end

---Makes a multi-line edit box: area.edit inside area.scroll. onEscape defaults to leaving the box.
function UI.textArea(parent, onEscape)
    local area = CreateFrame("Frame", nil, parent)
    UI.fill(area, "field")
    local edit = CreateFrame("EditBox", nil, area)
    edit:SetMultiLine(true)
    edit:SetAutoFocus(false)
    edit:EnableMouse(true)
    edit:SetFontObject(ChatFontNormal)
    edit:SetMaxLetters(0)
    edit:SetScript("OnCursorChanged", followCursor)
    edit:SetScript("OnEscapePressed", onEscape or edit.ClearFocus)
    local scroll = UI.scroll(area, edit)
    scroll:SetPoint("TOPLEFT", 8, -8)
    scroll:SetPoint("BOTTOMRIGHT", -8 - UI.BAR, 8)
    -- The edit box is only as tall as its text.
    area:EnableMouse(true)
    area:SetScript("OnMouseDown", function() edit:SetFocus() end)
    area:SetScript("OnHide", function() edit:ClearFocus() end)
    area.edit, area.scroll, edit.scroll = edit, scroll, scroll
    return area
end

local ROW = 20

---Makes a table that only has frames for the rows in view, so its length costs nothing.
---columns: list of { title, width, align, sort, narrowest }. One column has no width and takes the rest. A column with
---narrowest hides while the table is narrower than that.
---options: onClick(line), onSort(key) for clicks on titles of columns with sort, and tooltip(line), which returns an
---item link or nil, then a title and a note to show without one.
---A line is a list of cell texts plus whatever the callbacks need.
function UI.list(parent, columns, options)
    options = options or {}
    local list = CreateFrame("Frame", nil, parent)
    local rows, lines, first, drawing = {}, {}, 0, false
    local bar, draw
    local hovered -- row under the mouse

    local function cells(row, make)
        row.cells = {}
        for i, column in ipairs(columns) do
            local cell = make(i, column)
            cell:SetJustifyH(column[3] or "LEFT")
            cell:SetWordWrap(false)
            row.cells[i] = cell
        end
    end
    local function place(row, width)
        local fixed, x = 0, 0
        for i, column in ipairs(columns) do
            local shown = width >= (column[5] or 0)
            row.cells[i]:SetShown(shown)
            if row.cells[i].sorter then row.cells[i].sorter:SetShown(shown) end
            if shown then fixed = fixed + (column[2] or 0) end
        end
        for i, column in ipairs(columns) do
            local cell = row.cells[i]
            if cell:IsShown() then
                local space = column[2] or math.max(20, width - fixed)
                cell:ClearAllPoints()
                cell:SetPoint("LEFT", row, "LEFT", x + 4, 0)
                cell:SetWidth(space - 8)
                x = x + space
            end
        end
    end

    local header = CreateFrame("Frame", nil, list)
    header:SetPoint("TOPLEFT")
    header:SetPoint("TOPRIGHT")
    header:SetHeight(ROW)
    UI.line(header, "BOTTOM")
    cells(header, function(_, column)
        local title = UI.text(header, "small", "dim")
        title:SetText(column[1])
        if column[4] and options.onSort then
            local button = CreateFrame("Button", nil, header)
            button:SetAllPoints(title)
            button:SetScript("OnClick", function() options.onSort(column[4]) end)
            title.sorter = button
        end
        return title
    end)
    ---Highlights the title of the column the lines are sorted by.
    function list.sorted(key)
        for i, column in ipairs(columns) do
            header.cells[i]:SetTextColor(unpack(COLORS[column[4] == key and "accent" or "dim"]))
        end
    end

    local function showTooltip(row)
        local link, title, note = options.tooltip(row.line)
        if not (link or title) then return GameTooltip:Hide() end
        GameTooltip:SetOwner(row, "ANCHOR_RIGHT")
        -- The tooltip stays empty while the client does not have the item's data.
        if not (link and pcall(GameTooltip.SetHyperlink, GameTooltip, link) and GameTooltip:NumLines() > 0) then
            GameTooltip:SetText(title or "")
            if note then GameTooltip:AddLine(note, COLORS.dim[1], COLORS.dim[2], COLORS.dim[3], true) end
        end
        GameTooltip:Show()
    end

    local function makeRow(index)
        local row = CreateFrame("Button", nil, list)
        row:SetPoint("TOPLEFT", 0, -index * ROW)
        row:SetPoint("TOPRIGHT", 0, -index * ROW)
        row:SetHeight(ROW)
        cells(row, function() return UI.text(row, "small") end)
        if options.onClick then
            UI.fill(row, "hover", "HIGHLIGHT")
            row:SetScript("OnClick", function(self) options.onClick(self.line) end)
        end
        row:EnableMouse(options.onClick ~= nil or options.tooltip ~= nil)
        if options.tooltip then
            row:SetScript("OnEnter", function(self)
                hovered = self
                showTooltip(self)
            end)
            row:SetScript("OnLeave", function()
                hovered = nil
                GameTooltip:Hide()
            end)
        end
        return row
    end

    function draw()
        local width = list:GetWidth()
        if drawing or width <= 0 then return end
        drawing = true
        local fit = math.max(0, math.floor((list:GetHeight() - ROW) / ROW))
        local most = math.max(0, #lines - fit)
        first = math.max(0, math.min(first, most))
        bar:SetMinMaxValues(0, most)
        bar:SetValue(first)
        bar:SetShown(most > 0)
        place(header, width)
        for i = 1, math.max(fit, #rows) do
            local line = i <= fit and lines[first + i]
            if line then
                local row = rows[i] or makeRow(i)
                rows[i] = row
                row.line = line
                place(row, width)
                for j, cell in ipairs(row.cells) do cell:SetText(line[j] or "") end
                row:Show()
            elseif rows[i] then
                rows[i]:Hide()
            end
        end
        drawing = false
        -- Another line can be under the mouse now, or more is known about the same one.
        if hovered and hovered:IsVisible() then showTooltip(hovered) end
    end

    bar = scrollBar(list, function(value)
        value = math.floor(value + 0.5)
        if drawing or value == first then return end
        first = value
        draw()
    end)
    list:EnableMouseWheel(true)
    list:SetScript("OnMouseWheel", function(_, delta)
        first = first - delta * 3
        draw()
    end)
    list:SetScript("OnSizeChanged", function() draw() end)

    ---Shows these lines. keep leaves the scroll position alone.
    function list.set(new, keep)
        lines = new
        if not keep then first = 0 end
        draw()
    end
    return list
end

-- Scale ---------------------------------------------------------------------

-- The game's small font is hard to read in a large window, so 100% is somewhat larger than the game's own size.
local NORMAL = 1.15
local windows = {}

---Returns the scale settings for this screen. Computers share the saved file but not the screen.
local function scaleSettings()
    RosettaDB.scales = RosettaDB.scales or {}
    local size = ns.U.pack(GetPhysicalScreenSize) or {}
    local key = ("%dx%d"):format(size[1] or 0, size[2] or 0)
    RosettaDB.scales[key] = RosettaDB.scales[key] or { percent = 100 }
    return RosettaDB.scales[key]
end

---The game's UI scale and its text size setting, which its ordinary fonts ignore.
function UI.gameScale()
    local text = tonumber(ns.U.get(C_CVar and C_CVar.GetCVar or GetCVar, "userFontScale")) or 1
    return UIParent:GetEffectiveScale(), math.max(text, 0.8)
end

-- The scale of a window inside UIParent. settings.fixed replaces the game's part while Rosetta does not follow it.
local function wantedScale(percent)
    local interface, text = UI.gameScale()
    local fixed = scaleSettings().fixed
    return NORMAL * percent / 100 * (fixed and fixed / interface or text)
end

-- The largest scale at which the smallest size of the window still fits the screen.
local function largestScale(bounds)
    return math.min(UIParent:GetWidth() / bounds[1], UIParent:GetHeight() / bounds[2])
end

---Returns the percentage and whether the size follows the game.
function UI.getScale()
    local settings = scaleSettings()
    return settings.percent, settings.fixed == nil
end

function UI.scaleFits(percent, bounds)
    return wantedScale(percent) <= largestScale(bounds)
end

local function rescale()
    for _, window in ipairs(windows) do window.rescale() end
    ns.Window.refresh("options")
end

function UI.setScale(percent)
    scaleSettings().percent = percent
    rescale()
end

---Turns following the game's UI scale and text size on or off, keeping the present size.
function UI.followGame(on)
    local settings, interface, text = scaleSettings(), UI.gameScale()
    if on and settings.fixed then
        settings.percent = math.floor(settings.percent * settings.fixed / (interface * text) + 0.5)
        settings.fixed = nil
    elseif not on then
        settings.fixed = interface * text
    end
    rescale()
end

local watcher = CreateFrame("Frame")
-- Unknown event names raise errors on this client.
for _, event in ipairs({ "UI_SCALE_CHANGED", "DISPLAY_SIZE_CHANGED", "CVAR_UPDATE" }) do
    pcall(watcher.RegisterEvent, watcher, event)
end
watcher:SetScript("OnEvent", function(_, event, name)
    if #windows == 0 or event == "CVAR_UPDATE" and (type(name) ~= "string" or name:lower() ~= "userfontscale") then return end
    -- UIParent can still have its old size during the event.
    C_Timer.After(0, rescale)
end)

-- Windows -------------------------------------------------------------------

---Makes a movable and resizable window that remembers its place and size. options: name, title, width, height,
---bounds = { min width, min height, max width, max height }, position and size (keys in RosettaDB), x (distance from
---the middle of the screen until the player moves it) and escape (closes with Esc).
function UI.window(options)
    local frame = CreateFrame("Frame", options.name, UIParent)
    local bounds = options.bounds
    local function fits(width, height)
        return finite(width) and finite(height) and width >= bounds[1] and height >= bounds[2]
            and width <= bounds[3] and height <= bounds[4]
    end
    -- The place is saved in UIParent's units, but offsets and sizes of the window are in its own.
    function frame.rescale()
        local scale = math.min(wantedScale(scaleSettings().percent), largestScale(bounds))
        local size, position = RosettaDB[options.size], RosettaDB[options.position]
        if type(size) ~= "table" or not fits(size.w, size.h) then size = { w = options.width, h = options.height } end
        if type(position) ~= "table" or not finite(position.x) or not finite(position.y) then
            position = { x = options.x or 0, y = 0 }
        end
        frame:SetScale(scale)
        frame:SetSize(math.min(size.w, UIParent:GetWidth() / scale), math.min(size.h, UIParent:GetHeight() / scale))
        frame:ClearAllPoints()
        frame:SetPoint("CENTER", UIParent, "CENTER", position.x / scale, position.y / scale)
    end
    frame.rescale()
    windows[#windows + 1] = frame
    -- Below the game's own dialogs, such as the question before deleting a note.
    frame:SetFrameStrata("HIGH")
    frame:SetToplevel(true)
    frame:SetMovable(true)
    frame:SetClampedToScreen(true)
    frame:EnableMouse(true)
    frame:RegisterForDrag("LeftButton")
    frame:Hide()
    if options.escape then UISpecialFrames[#UISpecialFrames + 1] = options.name end
    local fill = UI.fill(frame, "window")
    function frame.setBackground(alpha)
        fill:SetColorTexture(COLORS.window[1], COLORS.window[2], COLORS.window[3], alpha)
    end
    for _, side in ipairs({ "TOP", "BOTTOM", "LEFT", "RIGHT" }) do UI.line(frame, side) end
    frame.title = UI.text(frame, "normal")
    frame.title:SetPoint("TOPLEFT", 14, -13)
    frame.title:SetText(options.title)
    frame.close = UI.closeButton(frame, function() frame:Hide() end)

    local moving -- "move" or "size" while the player drags
    local function finish()
        if not moving then return end
        local sized = moving == "size"
        moving = nil
        frame:StopMovingOrSizing()
        -- The layout cache restores frames at login, before this window exists.
        local center, origin = ns.U.pack(frame.GetCenter, frame), ns.U.pack(UIParent.GetCenter, UIParent)
        if center and origin and finite(center[1]) and finite(center[2]) and finite(origin[1]) and finite(origin[2]) then
            local scale = frame:GetScale()
            RosettaDB[options.position] = { x = center[1] * scale - origin[1], y = center[2] * scale - origin[2] }
        end
        -- The size can be reduced to fit the screen, which must not replace the size the player chose.
        if sized then RosettaDB[options.size] = { w = frame:GetWidth(), h = frame:GetHeight() } end
    end
    frame:SetScript("OnDragStart", function()
        moving = "move"
        frame:StartMoving()
    end)
    frame:SetScript("OnDragStop", finish)
    frame:SetScript("OnHide", finish)

    frame:SetResizable(true)
    if not pcall(frame.SetResizeBounds, frame, unpack(bounds)) then
        pcall(frame.SetMinResize, frame, bounds[1], bounds[2])
        pcall(frame.SetMaxResize, frame, bounds[3], bounds[4])
    end
    local grip = CreateFrame("Button", nil, frame)
    grip:SetSize(16, 16)
    grip:SetPoint("BOTTOMRIGHT", -1, 1)
    local texture = "Interface/ChatFrame/UI-ChatIM-SizeGrabber-"
    grip:SetNormalTexture(texture .. "Up")
    grip:SetPushedTexture(texture .. "Down")
    grip:SetHighlightTexture(texture .. "Highlight")
    grip:SetScript("OnMouseDown", function(_, mouse)
        if mouse ~= "LeftButton" then return end
        moving = "size"
        frame:StartSizing("BOTTOMRIGHT")
    end)
    grip:SetScript("OnMouseUp", finish)
    frame.grip = grip

    ---Stops or allows moving and resizing.
    function frame.lock(on)
        if on then finish() end
        frame:SetMovable(not on)
        frame:SetResizable(not on)
        if on then frame:RegisterForDrag() else frame:RegisterForDrag("LeftButton") end
        grip:SetShown(not on)
    end
    return frame
end
