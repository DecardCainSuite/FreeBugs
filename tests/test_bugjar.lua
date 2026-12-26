local ok = true
local function eq(n, g, w) if g ~= w then ok = false; io.write("FAIL " .. n .. " got " .. tostring(g) .. " want " .. tostring(w) .. "\n") end end
FIRE("ADDON_LOADED", "FreeBugs"); FIRE("PLAYER_LOGIN")
local e = FreeBugsDB.errors
eq("source", NS.Source(), "BugJar")
eq("errors before us, this session only", #e, 1); eq("which", e[1].addon, "FreeAuras")
JAR("lua", "Interface/AddOns/FreeBags/b.lua:2: boom"); JAR("secret", "Interface/AddOns/FreeBags/b.lua:2: boom")
eq("counted", e[1].count, 2)
JAR("taint", "[Blocked] FreeHub tried"); JAR("warning", "w")
eq("blocked actions arrive by their own event", #e, 2)
io.write(ok and "bugjar: ok\n" or "")
