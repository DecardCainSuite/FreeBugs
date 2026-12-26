-- what Free Bugs uses of BugJar: the handler kept, listeners told of each error, the list of the session
seterrorhandler = function() end
local listeners, list = {}, { { kind = "lua", message = "Interface/AddOns/FreeAuras/a.lua:1: early", stack = "", session = 7 },
    { kind = "lua", message = "old", stack = "", session = 6 }, { kind = "taint", message = "[Blocked]", stack = "", session = 7 } }
BugJar = { OnChange = function(_, f) listeners[#listeners + 1] = f end, GetErrors = function() return list end, GetSessionId = function() return 7 end }
function JAR(kind, msg) for _, f in ipairs(listeners) do f("capture", { kind = kind, message = msg, stack = "" }) end end
