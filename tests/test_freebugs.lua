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
-- journals written differently: numbers for the time, err / error / event, a text alone; the same error once
FreeAuctionDB = { errors = { { event = "PostItem", err = "no answer", time = 1798224084 }, { event = "PostItem", err = "no answer", time = 1798224182 } } }
FreeGuildDB = { errors = { "sync failed" } }
FreeUnitFramesDB = { errors = { { where = "tags", error = "bad tag", time = "2026-12-25 21:13:11" } } }
FreeBarsDB = { errors = { { where = "layout", error = "bad bar" } } }
local rows = ns.FreeCaught()
eq("every journal read", #rows, 5)
local fa; for _, x in ipairs(rows) do if x.addon == "FreeAuction" then fa = x end end
eq("same error once", fa.count .. fa.msg, "2PostItem: no answer")
eq("journal of texts", ns.CaughtRow("FreeGuild", "sync failed").msg, "sync failed")
eq("error field", ns.CaughtRow("FreeBars", FreeBarsDB.errors[1]).msg, "layout: bad bar")
FreeBugsWindow.tabs.FREE:GetScript("OnClick")(FreeBugsWindow.tabs.FREE)
eq("third tab has its text", FreeBugsWindow.tabs.FREE.t:GetText(), "Caught by Free addons (5)")
-- blame
eq("the game's file, the addon below", ns.AddonOf("...rd_Env/SecureGroupHeaders.lua:467: attempt to index", "[Interface/AddOns/Blizzard_Env/SecureGroupHeaders.lua]:467: in x\n[Interface/AddOns/FreeUnitFrames/Spawn.lua]:203: in y"), "FreeUnitFrames")
eq("only the game's files", ns.AddonOf("x", "[Interface/AddOns/Blizzard_WorldMap/A.lua]:1: in y"), "Blizzard_WorldMap")
eq("tainted by", ns.AddonOf("cannot be accessed (execution tainted by 'FreeChat')", "[C]: ?"), "FreeChat")
-- a secret message is kept, not lost
local n = #db.errors
HANDLER(SECRET)
eq("secret recorded", #db.errors, n + 1)
eq("secret text", db.errors[1].msg, "(hidden by the game: secret value)")
-- macros, and the refusals the game only writes in chat
FIRE("MACRO_ACTION_BLOCKED", "CastSpellByName()")
eq("macro", db.errors[1].addon, "Macro")
local refused; for _, h in ipairs(HOOKED) do if h[1] == "DisplayInterfaceActionBlockedMessage" then refused = h[2] end end
local function flush() local t = TIMERS or {}; TIMERS = {}; for _, f in ipairs(t) do f() end end
flush(); n = #db.errors
refused(); flush()
eq("same frame as an event: not twice", #db.errors, n)
NOW = 2000; refused(); refused(); flush()
eq("refusal recorded once", #db.errors, n + 1)
-- another addon replaces the handler after us, calling us: every error once, the game's handler still called
local ours = HANDLER
eq("source", ns.Source(), "own")
HANDLER = function(m) ours(m) end
FIRE("PLAYER_LOGIN")
local before = PREV_CALLED
HANDLER("Interface/AddOns/Z/z.lua:1: chained")
eq("chained once", db.errors[1].count, 1)
eq("game's handler called once", PREV_CALLED, before + 1)
eq("empty session", ns.EmptyText("SESSION", 6, 3):find("6 in All, 3 caught") ~= nil, true)
io.write(string.format("%d passed, %d failed\n", pass, fail))
