-- A stand-in for the client's frames that works out where everything is, so tests can check a window's layout. It
-- raises an error for frame methods it does not know and for anchors that contradict each other.
-- Use: local ui = dofile("tests/rosetta/wow_ui.lua"). ui.settle() does what the client does between two frames.
local ui = { frames = {}, width = 1365, height = 768, scale = 1 }

local FONTS = { GameFontHighlightLarge = 16, GameFontHighlight = 12, GameFontHighlightSmall = 10, ChatFontNormal = 14 }
for name in pairs(FONTS) do _G[name] = name end

local layout = 0 -- changes whenever something could have moved
local function moved() layout = layout + 1 end

-- Text ----------------------------------------------------------------------

---Removes color and link codes, and turns inline textures into a wide character.
function ui.plain(text)
    return (text:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|H.-|h(.-)|h", "%1"):gsub("|T.-|t", "@@")
        :gsub("[\128-\191]", ""))
end

local function lineWidth(line, size)
    local width = 0
    for char in line:gmatch(".") do
        width = width + (char:find("[ilI.,:;|'!]") and 0.28 or char:find("[%umw@]") and 0.68 or char == " " and 0.28 or 0.52)
    end
    return width * size
end

local function textSize(region, wrap)
    local size, width, lines = FONTS[region.font] or 12, 0, 0
    for line in (ui.plain(region.text or "") .. "\n"):gmatch("(.-)\n") do
        local full = lineWidth(line, size)
        width = math.max(width, full)
        lines = lines + (wrap and math.max(1, math.ceil(full / wrap)) or 1)
    end
    return width, lines * size * 1.2 + (lines - 1) * (region.spacing or 0)
end

-- Layout --------------------------------------------------------------------

local EDGE = { LEFT = { "left" }, RIGHT = { "right" }, TOP = { "top", "y" }, BOTTOM = { "bottom", "y" } }

local function names(point)
    local x = point:find("LEFT") and "left" or point:find("RIGHT") and "right" or "middle"
    local y = point:find("TOP") and "top" or point:find("BOTTOM") and "bottom" or "center"
    return x, y
end

local rect
local function axis(region, set, size, natural, low, high, mid, origin)
    local a, b, c = set[low], set[high], set[mid]
    if a and b then return a, b end
    if c and (a or b) then
        local half = size and size / 2 or (a and c - a or b - c)
        if not size or math.abs((a and c - a or b - c) - half) > 0.5 then
            error("contradicting anchors on " .. (region.name or region.kind) .. ": " .. low .. "/" .. mid, 0)
        end
    end
    size = size or natural() or 0
    if a then return a, a + size end
    if b then return b - size, b end
    c = c or origin
    return c - size / 2, c + size / 2
end

---The scale of a region inside UIParent.
local function inner(region)
    local scale = 1
    while region and region ~= UIParent do
        scale, region = scale * (region.scale or 1), region.parent
    end
    return scale
end
ui.inner = inner

-- In units of UIParent; y grows downward from the top of the screen.
function rect(region)
    if region.seen == layout then return region.rect end
    if region == UIParent then
        region.rect = { 0, 0, ui.width, ui.height }
        region.seen = layout
        return region.rect
    end
    if region.busy then error("anchors form a loop at " .. (region.name or region.kind), 0) end
    region.busy = true
    local result
    local scale = inner(region)
    local function sized(value) return value and value * scale end
    local scroll = region.scrollOwner
    if scroll then
        local area = rect(scroll)
        local x, y = area[1], area[2] - scroll.offset * scale
        local width = region.w or 0
        local height = region.kind == "EditBox" and math.max(select(2, textSize(region, math.max(width, 1))), 1) or region.h or 0
        result = { x, y, x + width * scale, y + height * scale }
    elseif #region.points == 0 then
        result = { 0, 0, 0, 0, missing = true }
    else
        local set = {}
        for _, p in ipairs(region.points) do
            local target = rect(p.target)
            if target.missing then set.missing = true end
            local rx, ry = names(p.relative)
            local x = (rx == "left" and target[1] or rx == "right" and target[3] or (target[1] + target[3]) / 2) + p.x * scale
            local y = (ry == "top" and target[2] or ry == "bottom" and target[4] or (target[2] + target[4]) / 2) - p.y * scale
            local px, py = names(p.point)
            for key, value in pairs({ [px] = x, [py] = y }) do
                -- A point on one side also pins the other axis' center; only a full conflict matters.
                if set[key] and math.abs(set[key] - value) > 0.5 then
                    error("two anchors disagree about the " .. key .. " of " .. (region.name or region.text or region.kind), 0)
                end
                set[key] = value
            end
        end
        local isText = region.kind == "FontString"
        local left, right = axis(region, set, sized(region.w), function() return isText and sized((textSize(region))) end,
            "left", "right", "middle", 0)
        local top, bottom = axis(region, set, sized(region.h), function()
            return isText and sized((select(2, textSize(region, (region.w or set.left and set.right) and region.wrap ~= false
                and math.max((right - left) / scale, 1) or nil))))
        end, "top", "bottom", "center", 0)
        result = { left, top, right, bottom, missing = set.missing }
    end
    region.busy = false
    region.rect, region.seen = result, layout
    return result
end
ui.rect = rect

-- Regions -------------------------------------------------------------------

local methods, new = {}, nil

local function run(region, name, ...)
    if region.scripts[name] then region.scripts[name](region, ...) end
end

local function visible(region)
    while region and region ~= UIParent do
        if not region.shown then return false end
        region = region.parent
    end
    return region == UIParent
end
ui.visible = visible

local function announce(region, script)
    run(region, script)
    for _, child in ipairs(region.children) do
        if child.shown then announce(child, script) end
    end
end

function methods:Show()
    if self.shown then return end
    self.shown = true
    if visible(self) then announce(self, "OnShow") end
end
function methods:Hide()
    if not self.shown then return end
    local was = visible(self)
    self.shown = false
    if was then announce(self, "OnHide") end
end
function methods:SetShown(on) if on then self:Show() else self:Hide() end end
function methods:IsShown() return self.shown end
function methods:IsVisible() return visible(self) end
function methods:GetName() return self.name end
function methods:GetParent() return self.parent end
function methods:SetParent(parent)
    local was = visible(self)
    for i, child in ipairs(self.parent and self.parent.children or {}) do
        if child == self then table.remove(self.parent.children, i) break end
    end
    self.parent = parent
    parent.children[#parent.children + 1] = self
    if was and not visible(self) then announce(self, "OnHide") end
    moved()
end
function methods:SetPoint(point, a, b, c, d)
    assert(point:find("^%u+$") and (EDGE[point] or point == "CENTER" or point:find("^TOP") or point:find("^BOTTOM")), point)
    local target, relative, x, y = self.parent, point, 0, 0
    if type(a) == "table" then
        target = a
        if type(b) == "string" then relative, x, y = b, c or 0, d or 0 else x, y = b or 0, c or 0 end
    elseif type(a) == "number" then
        x, y = a, b or 0
    else
        assert(a == nil, "bad anchor")
    end
    local entry = { point = point, target = target, relative = relative, x = x, y = y }
    for i, old in ipairs(self.points) do
        if old.point == point then
            self.points[i] = entry
            return moved()
        end
    end
    self.points[#self.points + 1] = entry
    moved()
end
function methods:GetPoint()
    local p = self.points[1]
    return p.point, p.target, p.relative, p.x, p.y
end
function methods:ClearAllPoints() self.points = {} moved() end
function methods:SetAllPoints(target)
    self.points = {}
    self:SetPoint("TOPLEFT", target or self.parent, "TOPLEFT")
    self:SetPoint("BOTTOMRIGHT", target or self.parent, "BOTTOMRIGHT")
end
function methods:SetSize(w, h) self.w, self.h = w, h moved() end
function methods:SetWidth(w) assert(type(w) == "number") self.w = w moved() end
function methods:SetHeight(h) assert(type(h) == "number") self.h = h moved() end
function methods:GetWidth() local r = rect(self) return (r[3] - r[1]) / inner(self) end
function methods:GetHeight() local r = rect(self) return (r[4] - r[2]) / inner(self) end
function methods:GetCenter()
    local r, scale = rect(self), inner(self)
    return (r[1] + r[3]) / 2 / scale, (ui.height - (r[2] + r[4]) / 2) / scale
end
function methods:SetAlpha(alpha) self.alpha = alpha end

local texture = {}
function texture:SetColorTexture(r, g, b, a) self.color = { r, g, b, a or 1 } end
function texture:SetTexture(path) self.path = path end
function texture:SetTexCoord() end
function texture:SetBlendMode() end

local font = {}
function font:SetText(text) self.text = tostring(text or "") moved() end
function font:GetText() return self.text end
function font:SetTextColor(r, g, b, a) assert(r and g and b) self.color = { r, g, b, a or 1 } end
function font:SetJustifyH(side) self.justify = side end
function font:SetJustifyV() end
function font:SetSpacing(spacing) self.spacing = spacing moved() end
function font:SetWordWrap(on) self.wrap = on moved() end
function font:SetMaxLines(lines) self.maxLines = lines end
function font:SetFontObject(name) self.font = name moved() end
function font:GetStringWidth() return (textSize(self)) end
function font:GetStringHeight() return self:GetHeight() end

local frame = {}
function frame:SetScript(name, fn) self.scripts[name] = fn end
function frame:GetScript(name) return self.scripts[name] end
function frame:HookScript(name, fn)
    local before = self.scripts[name]
    self.scripts[name] = before and function(...) before(...) fn(...) end or fn
end
function frame:CreateTexture(_, layer)
    local t = new("Texture", nil, self, texture)
    t.layer = layer
    return t
end
function frame:CreateFontString(_, layer, name)
    local f = new("FontString", nil, self, font)
    f.layer, f.font, f.text = layer, name, ""
    return f
end
function frame:SetScale(scale) assert(scale > 0) self.scale = scale moved() end
function frame:GetScale() return self.scale or 1 end
function frame:GetEffectiveScale() return ui.scale * inner(self) end
function frame:SetFrameStrata(strata) self.strata = strata end
function frame:SetToplevel() end
function frame:Raise() end
function frame:SetMovable(on) self.movable = on end
function frame:SetResizable(on) self.resizable = on end
function frame:SetResizeBounds(...) self.bounds = { ... } end
function frame:SetClampedToScreen() end
function frame:EnableMouse(on) self.mouse = on end
function frame:EnableMouseWheel(on) self.wheel = on end
function frame:RegisterForDrag(button) self.drag = button end
function frame:StartMoving() self.moving = true end
function frame:StartSizing(corner) self.sizing = corner end
function frame:StopMovingOrSizing() self.moving, self.sizing = nil, nil end
function frame:RegisterEvent(event) self.events[event] = true end
function frame:RegisterUnitEvent(event) self.events[event] = true end
function frame:UnregisterAllEvents() self.events = {} end

local button = {}
function button:SetEnabled(on)
    on = on and true or false
    if self.enabled == on then return end
    self.enabled = on
    run(self, on and "OnEnable" or "OnDisable")
end
function button:IsEnabled() return self.enabled end
function button:SetNormalTexture() end
function button:SetPushedTexture() end
function button:SetHighlightTexture() end
function button:SetText(text) self.text = text end -- only for templates
function button:Click()
    assert(visible(self), "clicked a hidden button")
    if not self.enabled then return end
    if self.kind == "CheckButton" then self:SetChecked(not self.checked) end
    run(self, "OnClick", "LeftButton")
end
local check = {}
function check:SetCheckedTexture(mark) self.mark = mark mark:SetShown(self.checked == true) end
function check:SetChecked(on) self.checked = on and true or false self.mark:SetShown(self.checked) end
function check:GetChecked() return self.checked end

local edit = {}
for _, name in ipairs({ "SetTextColor", "SetFontObject" }) do edit[name] = font[name] end
function edit:SetText(text, typed)
    self.text = tostring(text)
    moved()
    run(self, "OnTextChanged", typed or false)
end
function edit:GetText() return self.text end
function edit:SetAutoFocus() end
function edit:SetMultiLine(on) self.multiline = on end
function edit:SetMaxLetters() end
function edit:SetTextInsets() end
function edit:SetHyperlinksEnabled() end
function edit:SetCursorPosition(at) self.cursor = at end
function edit:GetCursorPosition() return self.cursor or 0 end
function edit:HighlightText() self.highlighted = self.text end
function edit:SetFocus() ui.focus = self end
function edit:HasFocus() return ui.focus == self end
function edit:ClearFocus() if ui.focus == self then ui.focus = nil end end
function edit:Insert(text) self:SetText(self.text .. text) end

local scroll = {}
function scroll:SetScrollChild(child)
    child:SetParent(self)
    child.scrollOwner, self.scrollChild = self, child
    moved()
end
function scroll:UpdateScrollChildRect() end
function scroll:GetVerticalScroll() return self.offset end
function scroll:GetVerticalScrollRange()
    return self.scrollChild and math.max(0, self.scrollChild:GetHeight() - self:GetHeight()) or 0
end
function scroll:SetVerticalScroll(offset)
    self.offset = offset
    moved()
    run(self, "OnVerticalScroll", offset)
end

local slider = {}
function slider:SetOrientation() end
function slider:SetThumbTexture(thumb) self.thumb = thumb thumb:Hide() end
function slider:SetMinMaxValues(low, high) self.low, self.high = low, high self:SetValue(self.value or low) end
function slider:SetValue(value)
    value = math.max(self.low, math.min(self.high, value))
    if value == self.value then return end
    self.value = value
    run(self, "OnValueChanged", value)
end

local KINDS = { Frame = {}, Button = { button }, CheckButton = { button, check }, EditBox = { edit }, ScrollFrame = { scroll },
    Slider = { slider } }

-- Lower-case keys are the addon's own fields.
function new(kind, name, parent, ...)
    local region = { kind = kind, name = name, parent = parent, shown = true, points = {}, children = {}, scripts = {},
        events = {}, enabled = true, offset = 0, text = kind == "EditBox" and "" or nil }
    if parent then parent.children[#parent.children + 1] = region end
    local groups = { methods, ... }
    return setmetatable(region, { __index = function(_, key)
        for _, group in ipairs(groups) do
            if group[key] then return group[key] end
        end
        if type(key) == "string" and key:find("^%u") then error(kind .. " has no method " .. key, 2) end
    end })
end

UIParent = new("Frame", "UIParent", nil, frame)
UISpecialFrames, StaticPopupDialogs = {}, {}

function CreateFrame(kind, name, parent)
    local region = new(kind, name, parent, frame, unpack((assert(KINDS[kind], kind))))
    ui.frames[#ui.frames + 1] = region
    if name then _G[name] = region end
    return region
end

---Reports sizes and scroll ranges that changed and runs OnUpdate, until nothing changes.
function ui.settle()
    for _ = 1, 20 do
        local busy = false
        for i = 1, #ui.frames do
            local f = ui.frames[i]
            if visible(f) then
                local r = rect(f)
                local w, h = f:GetWidth(), f:GetHeight()
                if f.lastW ~= w or f.lastH ~= h then
                    f.lastW, f.lastH, busy = w, h, true
                    run(f, "OnSizeChanged", w, h)
                end
                if f.kind == "ScrollFrame" then
                    local range = f:GetVerticalScrollRange()
                    if f.lastRange ~= range then
                        f.lastRange, busy = range, true
                        run(f, "OnScrollRangeChanged", 0, range)
                    end
                end
                run(f, "OnUpdate", 0.016)
            end
        end
        if not busy then return end
    end
    error("the layout never settles")
end

---Closes the windows that close with Esc, as the client does.
function ui.escape()
    if ui.focus then return run(ui.focus, "OnEscapePressed") end
    for _, name in ipairs(UISpecialFrames) do _G[name]:Hide() end
end

---Calls fn(region) for a region and everything visible inside it.
function ui.each(region, fn)
    if not region.shown then return end
    fn(region)
    for _, child in ipairs(region.children) do ui.each(child, fn) end
end

---Finds the visible button whose label is this text.
function ui.button(text, inside)
    local found
    ui.each(inside or UIParent, function(region)
        if region.scripts.OnClick and region.label and region.label.text == text then found = found or region end
    end)
    return found
end

---Returns all visible text inside a region.
function ui.text(region)
    local out = {}
    ui.each(region or UIParent, function(r)
        if (r.kind == "FontString" or r.kind == "EditBox") and r.text ~= "" then out[#out + 1] = ui.plain(r.text) end
    end)
    return table.concat(out, "\n")
end

local function css(color)
    return ("rgba(%d,%d,%d,%.3f)"):format(color[1] * 255, color[2] * 255, color[3] * 255, color[4] or 1)
end

local function markup(text)
    text = text:gsub("&", "&amp;"):gsub("<", "&lt;"):gsub("||", "\1"):gsub("|T(.-):.-|t", function(path)
        local coin = path:match("UI%-(%a+)Icon")
        return coin and '<i class="' .. coin .. '"></i>'
            or '<i class="icon" style="background-image:url(icons/' .. path:match("[^\\/]+$"):lower() .. '.jpg)"></i>'
    end):gsub("|H.-|h(.-)|h", "%1")
    text = text:gsub("|c%x%x(%x%x%x%x%x%x)", function(color) return '<b style="color:#' .. color .. '">' end):gsub("|r", "</b>")
    return (text:gsub("\1", "|"):gsub("\n", "<br>"))
end

---Writes what is on the screen as an HTML page, to look at a window without the game.
function ui.html(path)
    local out = { [[<!DOCTYPE html><meta charset="utf-8"><style>
body{margin:0;background:#39424a;font-family:"Friz Quadrata TT","Open Sans","DejaVu Sans Condensed",sans-serif}
div{position:absolute;white-space:nowrap;overflow:hidden}b{font-weight:400}
i{display:inline-block;width:.9em;height:.9em;border-radius:.9em;margin:0 1px 0 2px;vertical-align:-1px}
.icon{width:1.4em;height:1.4em;border-radius:0;background-size:112%;background-position:center;vertical-align:-.3em}
.Gold{background:#e8b923}.Silver{background:#b9c0c7}.Copper{background:#b8703a}</style>]] }
    local function draw(region, clip, alpha)
        if not region.shown or region.layer == "HIGHLIGHT" then return end
        local r, scale = rect(region), inner(region)
        alpha = alpha * (region.alpha or 1)
        if region.kind == "ScrollFrame" then
            clip = { math.max(clip[1], r[1]), math.max(clip[2], r[2]), math.min(clip[3], r[3]), math.min(clip[4], r[4]) }
        end
        if r[3] > clip[1] and r[1] < clip[3] and r[4] > clip[2] and r[2] < clip[4] then
            local w, h = r[3] - r[1], r[4] - r[2]
            local style = ("left:%.1fpx;top:%.1fpx;width:%.1fpx;height:%.1fpx;opacity:%.2f;clip-path:inset(%.1fpx %.1fpx %.1fpx %.1fpx);")
                :format(r[1], r[2], w, h, alpha, math.max(0, clip[2] - r[2]), math.max(0, r[3] - clip[3]),
                    math.max(0, r[4] - clip[4]), math.max(0, clip[1] - r[1]))
            if region.kind == "Texture" and region.color then
                out[#out + 1] = ('<div style="%sbackground:%s"></div>'):format(style, css(region.color))
            elseif region.kind == "Texture" and region.path then
                out[#out + 1] = ('<div style="%sbackground:url(icons/%s.jpg);background-size:112%%;background-position:center"></div>')
                    :format(style, region.path:match("[^\\/]+$"):lower())
            elseif (region.kind == "FontString" or region.kind == "EditBox") and region.text ~= "" then
                local size = (FONTS[region.font] or 12) * scale
                local wraps = region.kind == "EditBox" or region.wrap ~= false and (region.w or #region.points > 1)
                out[#out + 1] = ('<div style="%sfont-size:%.1fpx;line-height:%.1fpx;color:%s;text-align:%s;%s">%s</div>'):format(
                    style, size, size * 1.2 + (region.spacing or 0) * scale, css(region.color or { 1, 1, 1 }),
                    (region.justify or "LEFT"):lower(),
                    wraps and "white-space:normal" or (region.w or #region.points > 1) and "text-overflow:ellipsis"
                        or "overflow:visible", markup(region.text))
            end
        end
        for _, child in ipairs(region.children) do draw(child, clip, alpha) end
        if region.thumb and region.high > 0 then
            local y = r[2] + (r[4] - r[2] - 36 * scale) * region.value / region.high
            out[#out + 1] = ('<div style="left:%dpx;top:%dpx;width:%dpx;height:%dpx;background:%s"></div>'):format(r[1] + 2, y, 4 * scale, 36 * scale,
                css(region.thumb.color))
        end
    end
    draw(UIParent, { 0, 0, ui.width, ui.height }, 1)
    local file = assert(io.open(path, "w"))
    file:write(table.concat(out, "\n"))
    file:close()
end

return ui
