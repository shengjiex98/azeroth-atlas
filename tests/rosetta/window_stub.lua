-- Stands in for ns.Window in tests of one module: records the calls instead of drawing. window_test.lua covers the pages.
local stub = { tabs = {}, calls = {} }
function stub.addTab(tab) stub.tabs[tab.key] = tab end
for _, name in ipairs({ "open", "toggle", "refresh", "close" }) do
    stub[name] = function(key) stub.calls[#stub.calls + 1] = name .. " " .. tostring(key) end
end
---Returns the last call that was not a refresh.
function stub.last()
    for i = #stub.calls, 1, -1 do
        if not stub.calls[i]:find("^refresh") then return stub.calls[i] end
    end
end
return stub
