-- Free Bugs - catches Lua errors and blocked actions, as light as possible.
--   * the game's error handler is chained (seterrorhandler): the error is recorded, then handed to the previous
--     handler (the game's own window, or another catcher), so nothing else changes;
--   * ADDON_ACTION_BLOCKED / ADDON_ACTION_FORBIDDEN (taint) and LUA_WARNING are recorded too;
--   * the same error is stored once, with a count, the first and last time and the session it was seen in;
--   * errors that happen before the saved variables are loaded are kept in memory and stored then.
-- The Free addons catch their own errors (ns.Safe -> <Addon>DB.errors): those never reach the game's handler, so
-- the window also reads them from each Free addon's saved table.

local ADDON, ns = ...
local MAX = 200
local db
local pending = {}
local session = 0
local listeners = {}
function ns.OnNew(fn) listeners[#listeners + 1] = fn end

-- pure: the addon an error comes from (first "AddOns\<Name>\" of the message or the stack)
function ns.AddonOf(msg, stack)
    local t = (msg or ""):match("^%[%a+%] ([%w_!%-]+) tried")
    if t then return t end
    local s = (msg or "") .. "\n" .. (stack or "")
    local a = s:match("[Ii]nterface[\\/][Aa]dd[Oo]ns[\\/]([^\\/]+)[\\/]") or s:match("^AddOns[\\/]([^\\/]+)[\\/]") or s:match("\n?AddOns[\\/]([^\\/]+)[\\/]")
    return a or "?"
end
-- pure: the key two errors share when they are "the same" (message without the numbers that change: addresses)
function ns.Key(msg, kind)
    return (kind or "error") .. "|" .. tostring(msg or ""):gsub("0x%x+", "0x"):gsub("table: %x+", "table"):gsub("function: %x+", "function")
end

local function Store(e)
    local list = db.errors
    for _, x in ipairs(list) do
        if x.key == e.key then
            x.count = (x.count or 1) + 1; x.last = e.time; x.session = session
            if (not x.stack or x.stack == "") and e.stack then x.stack = e.stack end
            for _, fn in ipairs(listeners) do pcall(fn, x, false) end
            return
        end
    end
    local x = { key = e.key, kind = e.kind, msg = e.msg, stack = e.stack, addon = e.addon, count = 1, first = e.time, last = e.time, session = session }
    table.insert(list, 1, x)
    while #list > MAX do table.remove(list) end
    for _, fn in ipairs(listeners) do pcall(fn, x, true) end
end

local busy = false
local function Record(kind, msg, stack)
    if busy then return end            -- an error inside our own code: never loop
    busy = true
    pcall(function()
        msg = tostring(msg or "")
        local e = { kind = kind, msg = msg, stack = stack, addon = ns.AddonOf(msg, stack), key = ns.Key(msg, kind),
                    time = date and date("%Y-%m-%d %H:%M:%S") or "" }
        if db then Store(e) else pending[#pending + 1] = e end
    end)
    busy = false
end
ns.Record = Record

-- the game's error handler, chained
local previous = geterrorhandler and geterrorhandler()
local function Handler(msg, ...)
    local stack = debugstack and debugstack(3) or nil
    Record("error", msg, stack)
    if previous then return previous(msg, ...) end
end
if seterrorhandler then seterrorhandler(Handler) end

local ev = CreateFrame("Frame")
for _, e in ipairs({ "ADDON_LOADED", "PLAYER_LOGIN", "ADDON_ACTION_BLOCKED", "ADDON_ACTION_FORBIDDEN", "LUA_WARNING" }) do pcall(ev.RegisterEvent, ev, e) end
ev:SetScript("OnEvent", function(_, event, a1, a2)
    if event == "ADDON_LOADED" and a1 == ADDON then
        FreeBugsDB = type(FreeBugsDB) == "table" and FreeBugsDB or {}
        db = FreeBugsDB
        db.errors = db.errors or {}
        db.minimap = db.minimap or { hide = false }
        if db.chat == nil then db.chat = true end
        db.session = (db.session or 0) + 1
        session = db.session
        for _, e in ipairs(pending) do Store(e) end
        pending = {}
    elseif event == "ADDON_ACTION_BLOCKED" or event == "ADDON_ACTION_FORBIDDEN" then
        local tag = event == "ADDON_ACTION_BLOCKED" and "Blocked" or "Forbidden"
        Record("taint", string.format("[%s] %s tried to call the protected function '%s'.", tag, tostring(a1 or "?"), tostring(a2 or "?")),
            debugstack and debugstack(2) or nil)
    elseif event == "LUA_WARNING" then
        Record("warning", tostring(a2 or a1 or ""), nil)
    end
end)

function ns.GetDB() return db end
function ns.Session() return session end

-- errors the Free addons caught themselves: { addon, where, msg, count, time }
function ns.FreeCaught()
    local out = {}
    for name, t in pairs(_G) do
        if type(name) == "string" and name:match("^Free%w+DB$") and name ~= "FreeBugsDB" and type(t) == "table" and type(t.errors) == "table" then
            for _, x in ipairs(t.errors) do
                if type(x) == "table" then
                    out[#out + 1] = { kind = "caught", addon = name:gsub("DB$", ""), msg = (x.where and (x.where .. ": ") or "") .. tostring(x.msg or x.message or ""),
                                      count = x.count or 1, last = x.time or x.lastSeen or "", first = x.time or "", stack = x.stack }
                end
            end
        end
    end
    table.sort(out, function(a, b) return (a.last or "") > (b.last or "") end)
    return out
end
function ns.ClearFreeCaught()
    for name, t in pairs(_G) do
        if type(name) == "string" and name:match("^Free%w+DB$") and name ~= "FreeBugsDB" and type(t) == "table" and type(t.errors) == "table" then t.errors = {} end
    end
end
