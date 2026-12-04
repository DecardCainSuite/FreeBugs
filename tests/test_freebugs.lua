local ns = NS
local pass, fail = 0, 0
local function eq(n, g, w) if g == w then pass = pass + 1 else fail = fail + 1; io.write("FAIL " .. n .. " got " .. tostring(g) .. " want " .. tostring(w) .. "\n") end end
-- an error before the saved variables: kept, stored at ADDON_LOADED
HANDLER("Interface/AddOns/FreeChat/Core.lua:12: attempt to index nil")
FIRE("ADDON_LOADED", "FreeBugs"); FIRE("PLAYER_LOGIN")
local db = FreeBugsDB
eq("pending stored", #db.errors, 1)
eq("addon guessed", db.errors[1].addon, "FreeChat")
HANDLER("Interface/AddOns/FreeChat/Core.lua:12: attempt to index nil")
eq("same error counted", db.errors[1].count, 2)
HANDLER("Interface/AddOns/FreeBags/Bags.lua:40: table: 0000ABCD bad")
HANDLER("Interface/AddOns/FreeBags/Bags.lua:40: table: 0000FFFF bad")
eq("addresses ignored in the key", #db.errors, 2)
FIRE("ADDON_ACTION_BLOCKED", "FreeHub", "FreeHubFrame:Show()")
eq("taint recorded", db.errors[1].kind, "taint")
eq("taint addon", db.errors[1].addon, "FreeHub")
eq("addon from stack", ns.AddonOf("bad", "Interface/AddOns/FreeUI/Layout.lua:5: in function"), "FreeUI")
FreeQoLDB = { errors = { { where = "loot", msg = "boom", count = 3, time = "2026-12-04 20:00:00" } } }
eq("free caught", #ns.FreeCaught(), 1)
eq("session list", #ns.List(db.errors, "SESSION", ns.Session()), 3)
eq("copy text", ns.CopyText(db.errors[2]):find("FreeBags x2") ~= nil, true)
ns.Toggle()
eq("window", FreeBugsWindow ~= nil, true)
ns.Paint()
eq("passes errors on", PREV_CALLED, 4)
io.write(string.format("%d passed, %d failed\n", pass, fail))
