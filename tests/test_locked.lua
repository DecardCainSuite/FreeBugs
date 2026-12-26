FIRE("ADDON_LOADED", "FreeBugs"); FIRE("PLAYER_LOGIN")
local text, bad = NS.SourceText(NS.Source())
io.write((NS.Source() == nil and bad) and "locked: ok\n" or "FAIL locked\n")
