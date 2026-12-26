-- The Options tab: how large Rosetta's windows are on this screen.
local _, ns = ...
local UI = ns.UI

local SIZES = { 80, 90, 100, 110, 120, 130, 140, 150, 175, 200 }

ns.Window.addTab({
    key = "options", name = "Options", icon = "INV_Misc_Wrench_01", last = true,
    settings = { "Window and font size (scale)", "Match the game's UI scale and text size" },
    build = function(page)
        local title = UI.text(page, "normal")
        UI.across(title, -44)
        title:SetText("Window and font size")
        page.sizes = {}
        for i, percent in ipairs(SIZES) do
            page.sizes[i] = UI.button(page, percent .. "%", function() UI.setScale(percent) end, 52)
            page.sizes[i].percent = percent
        end
        UI.row(page.sizes, "TOPLEFT", 0, -68)
        page.now = UI.text(page, "small", "dim")
        UI.across(page.now, -98)

        page.match = UI.check(page, function(self) UI.followGame(self:GetChecked() and true or false) end)
        page.match:SetPoint("TOPLEFT", 0, -136)
        local label = UI.text(page, "normal")
        label:SetPoint("LEFT", page.match, "RIGHT", 10, 0)
        label:SetText("Match the game's UI scale and text size")
        page.game = UI.text(page, "small", "dim")
        UI.across(page.game, -162)
        page.game:SetSpacing(4)
    end,
    refresh = function(page)
        local percent, matches = UI.getScale()
        local allFit = true
        for _, button in ipairs(page.sizes) do
            local fits = UI.scaleFits(button.percent, ns.Window.bounds)
            allFit = allFit and fits
            button:SetEnabled(fits or button.percent == percent)
            button.choose(button.percent == percent)
        end
        page.now:SetText(("Now %d%%; 100%% is the normal size. Saved for this screen size. It also applies to the route tracker and the Notes window.%s")
            :format(percent, allFit and "" or " Grey sizes do not fit the screen."))
        page.match:SetChecked(matches)
        local interface, text = UI.gameScale()
        page.game:SetText(("In the game's settings now: UI scale %.0f%%, text size %.0f%%.\n%s"):format(interface * 100,
            text * 100, matches and "Rosetta changes size with them."
                or "Rosetta keeps its size when they change."))
    end,
})

ns.addCommand("options", "", "opens the options, such as the size of Rosetta's windows.",
    function() ns.Window.toggle("options") end)
