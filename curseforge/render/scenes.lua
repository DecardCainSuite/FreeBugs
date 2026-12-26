-- Free Bugs: errors of made-up addons, recorded by the addon's own code; then the scenes of the gallery.

SlashCmdList, UISpecialFrames = SlashCmdList or {}, UISpecialFrames or {}
local HANDLER, STACK
function geterrorhandler() return HANDLER end
function seterrorhandler(f) HANDLER = f end
function debugstack() return STACK end
FreeBugsDB = { session = 11, errors = {
    { key = "error|a", kind = "error", addon = "MyOtherAddon", count = 3, session = 9, first = "2026-12-20 21:14:02", last = "2026-12-20 21:16:40",
      msg = "Interface/AddOns/MyOtherAddon/Bars.lua:88: bad argument #1 to 'pairs' (table expected, got nil)" },
    { key = "warning|b", kind = "warning", addon = "MyAddon", count = 1, session = 10, first = "2026-12-22 19:03:11", last = "2026-12-22 19:03:11",
      msg = "Interface/AddOns/MyAddon/MyAddon.xml:12: Unknown element" },
} }
local function Lua(msg, stack, times)
    STACK = stack
    for _ = 1, times do HANDLER(msg) end
    Advance(11)
end

SCENES = {
    { "window", function()
        Lua("Interface/AddOns/MyOtherAddon/Bars.lua:131: attempt to perform arithmetic on field 'width' (a nil value)",
            "[Interface/AddOns/MyOtherAddon/Bars.lua]:131: in function 'Layout'\n[Interface/AddOns/MyOtherAddon/Bars.lua]:164: in function <Bars.lua:158>", 2)
        STACK = "[Interface/AddOns/MyAddon/Core.lua]:57: in function 'Toggle'\n[Interface/AddOns/MyAddon/Core.lua]:80: in function <Core.lua:77>"
        Fire("ADDON_ACTION_BLOCKED", "MyAddon", "MultiBarLeft:Show()"); Advance(11)
        Lua("Interface/AddOns/MyAddon/Core.lua:42: attempt to index local 'frame' (a nil value)",
            "[Interface/AddOns/MyAddon/Core.lua]:42: in function 'Update'\n[Interface/AddOns/MyAddon/Core.lua]:71: in function <Core.lua:66>", 14)
        ns.Toggle()
        return FreeBugsWindow
    end },
    { "blocked", function()
        for _, r in ipairs(FreeBugsWindow.rows) do if r.e and r.e.kind == "taint" then r:Click() end end
        return FreeBugsWindow
    end },
    { "all", function() FreeBugsWindow.tabs.ALL:Click(); FreeBugsWindow.rows[4]:Click(); return FreeBugsWindow end },
    { "chat", function()
        local from = #PRINTED + 1
        Lua("Interface/AddOns/MyAddon/Options.lua:19: attempt to call method 'Refresh' (a nil value)", "", 1)
        STACK = ""; Fire("ADDON_ACTION_BLOCKED", "MyAddon", "ActionButton1:Hide()"); Advance(1)
        return ChatBox(from, 430)
    end },
}
