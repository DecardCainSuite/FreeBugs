-- Free Bugs - catches Lua errors and blocked actions, as light as possible.
--   * the game's error handler is chained (seterrorhandler): the error is recorded, then handed to the previous
--     handler (the game's own window, or another catcher), so nothing else changes;
--   * some error catchers (BugJar, BugGrabber) keep the handler for themselves: seterrorhandler then does nothing for
--     the addons loaded after them. BugJar tells its listeners about each error, so Free Bugs listens to it; with
--     another one the window says that Lua errors do not arrive (ns.Source);
--   * blocked actions (taint) of addons and macros, the ones the game only reports in chat, and LUA_WARNING are recorded too;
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

local function Clock() return date and date("%Y-%m-%d %H:%M:%S") or "" end
-- a text that is safe to read: a secret value of the game cannot be compared, cut or saved
local function Plain(v)
    if v == nil then return nil end
    if issecretvalue and issecretvalue(v) then return "(hidden by the game: secret value)" end
    return tostring(v)
end

-- pure: the addon an error comes from. The one the game names, else the first player addon of the message, then of the
-- stack; the game's own files (Blizzard_...) only when there is nothing else
function ns.AddonOf(msg, stack)
    msg, stack = msg or "", stack or ""
    local named = msg:match("^%[%a+%] ([%w_!%-]+) tried")
    if named then return named end
    local game
    for i, text in ipairs({ msg, stack }) do
        for a in text:gmatch("[Aa]dd[Oo]ns[\\/]([^\\/%]:\n]+)[\\/]") do
            if not a:find("^Blizzard_") then return a end
            game = game or a
        end
        local taint = i == 1 and msg:match("tainted by '([^'*]+)'")
        if taint then return taint end
    end
    return game or "?"
end
-- pure: the key two errors share when they are "the same" (message without the numbers that change: addresses)
function ns.Key(msg, kind)
    return (kind or "error") .. "|" .. tostring(msg or ""):gsub("0x%x+", "0x"):gsub("table: %x+", "table"):gsub("function: %x+", "function")
end

local function Store(e)
    local list = db.errors
    for _, x in ipairs(list) do
        if x.key == e.key then
            x.count = (x.count or 1) + (e.count or 1); x.last = e.time; x.addon = e.addon; x.session = session
            if (not x.stack or x.stack == "") and e.stack then x.stack = e.stack end
            for _, fn in ipairs(listeners) do pcall(fn, x, false) end
            return
        end
    end
    local x = { key = e.key, kind = e.kind, msg = e.msg, stack = e.stack, addon = e.addon, count = e.count or 1, first = e.time, last = e.time, session = session }
    table.insert(list, 1, x)
    while #list > MAX do table.remove(list) end
    for _, fn in ipairs(listeners) do pcall(fn, x, true) end
end

local busy = false
local function Record(kind, msg, stack, addon, count)
    if busy then return end            -- an error inside our own code: never loop
    busy = true
    pcall(function()
        msg, stack = Plain(msg) or "", Plain(stack)
        local e = { kind = kind, msg = msg, stack = stack, addon = addon or ns.AddonOf(msg, stack), key = ns.Key(msg, kind),
                    time = Clock(), count = count }
        if db then Store(e) else pending[#pending + 1] = e end
    end)
    busy = false
end
ns.Record = Record

-- the game's error handler, chained
local previous, original               -- the handler to call next; the first one found
local inside = false
local function Handler(msg, ...)
    if inside then                     -- the handler we call next calls us back: go on to the first one
        if original and original ~= previous then original(msg, ...) end
        return
    end
    local stack = debugstack and debugstack(3) or nil
    Record("error", msg, stack)
    if previous then
        inside = true
        pcall(previous, msg, ...)
        inside = false
    end
end
local source                           -- "own", "BugJar", or nil: Lua errors do not arrive
local function Claim()
    if not (seterrorhandler and geterrorhandler) then return end
    local current = geterrorhandler()
    if current == Handler then source = "own" return end
    seterrorhandler(Handler)
    if geterrorhandler() == Handler then previous = current; original = original or current; source = "own" else source = nil end
end
-- BugJar holds the handler: it announces each error to its listeners. Blocked actions and warnings arrive here directly.
local function FromBugJar(e, count)
    if type(e) == "table" and (e.kind == "lua" or e.kind == "secret") then Record("error", e.message, e.stack, nil, count) end
end
local function ListenBugJar()
    local jar = BugJar
    if type(jar) ~= "table" or type(jar.OnChange) ~= "function" then return end
    if not pcall(jar.OnChange, jar, function(what, e) if what == "capture" then FromBugJar(e) end end) then return end
    source = "BugJar"
    -- the errors of this session that came before us
    pcall(function()
        local now = jar:GetSessionId()
        for _, e in ipairs(jar:GetErrors()) do if e.session == now then FromBugJar(e, 1) end end
    end)
end
Claim()
if not source then ListenBugJar() end
function ns.Source() return source end

local ev = CreateFrame("Frame")
for _, e in ipairs({ "ADDON_LOADED", "PLAYER_LOGIN", "ADDON_ACTION_BLOCKED", "ADDON_ACTION_FORBIDDEN",
    "MACRO_ACTION_BLOCKED", "MACRO_ACTION_FORBIDDEN", "LUA_WARNING" }) do pcall(ev.RegisterEvent, ev, e) end
local lastBlocked                      -- when the game last named a blocked action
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
    elseif event == "PLAYER_LOGIN" then
        if source ~= "BugJar" then Claim() end      -- an addon loaded after us may have replaced the handler
    elseif event == "ADDON_ACTION_BLOCKED" or event == "ADDON_ACTION_FORBIDDEN" then
        local tag = event == "ADDON_ACTION_BLOCKED" and "Blocked" or "Forbidden"
        lastBlocked = GetTime()
        Record("taint", string.format("[%s] %s tried to call the protected function '%s'.", tag, tostring(a1 or "?"), tostring(a2 or "?")),
            debugstack and debugstack(2) or nil)
    elseif event == "MACRO_ACTION_BLOCKED" or event == "MACRO_ACTION_FORBIDDEN" then
        lastBlocked = GetTime()
        Record("taint", string.format("[%s] A macro tried to call the protected function '%s'.",
            event == "MACRO_ACTION_BLOCKED" and "Blocked" or "Forbidden", tostring(a1 or "?")), nil, "Macro")
    elseif event == "LUA_WARNING" then
        Record("warning", a2 or a1, nil)
    end
end)

-- a window the game refuses to open or close in combat: only a chat line ("Interface action failed because of an
-- AddOn"), no event. Kept unless an event names the same action in the same frame.
local lastRefused
local function OnRefused()
    local now = GetTime()
    if now == lastRefused then return end
    lastRefused = now
    local stack = debugstack and debugstack(2) or nil
    C_Timer.After(0, function()
        if lastBlocked ~= now then Record("taint", "[Blocked] Interface action failed because of an AddOn (no function named by the game).", stack) end
    end)
end
if type(DisplayInterfaceActionBlockedMessage) == "function" then hooksecurefunc("DisplayInterfaceActionBlockedMessage", OnRefused) end

function ns.GetDB() return db end
function ns.Session() return session end

-- pure: one line of a Free addon's own journal. They are not all written the same way: the text is msg, error, err or
-- message, the place where, event or label, the time a text or a number; Free Guild keeps the text alone.
function ns.CaughtRow(addon, x)
    if type(x) ~= "table" then x = { msg = x } end
    local function when(t)
        if type(t) == "number" then return date and date("%Y-%m-%d %H:%M:%S", t) or "" end
        return t and tostring(t) or ""
    end
    local where = x.where or x.event or x.label
    local first = when(x.time or x.first)
    local last = when(x.lastSeen or x.last)
    return { kind = "caught", addon = addon, msg = (where and (tostring(where) .. ": ") or "") .. tostring(x.msg or x.error or x.err or x.message or ""),
             count = tonumber(x.count) or 1, first = first, last = last ~= "" and last or first, stack = x.stack and tostring(x.stack) or nil }
end
-- the errors the Free addons caught themselves, the same one once, latest first
function ns.FreeCaught()
    local out, seen = {}, {}
    for name, t in pairs(_G) do
        if type(name) == "string" and name:match("^Free%w+DB$") and name ~= "FreeBugsDB" and type(t) == "table" and type(t.errors) == "table" then
            for _, x in ipairs(t.errors) do
                local ok, e = pcall(ns.CaughtRow, (name:gsub("DB$", "")), x)
                if ok then
                    local key = e.addon .. "|" .. ns.Key(e.msg)
                    local same = seen[key]
                    if same then
                        same.count = same.count + e.count
                        if e.last > same.last then same.last = e.last end
                    else seen[key] = e; out[#out + 1] = e end
                end
            end
        end
    end
    table.sort(out, function(a, b)
        if a.last ~= b.last then return a.last > b.last end
        return a.addon .. a.msg < b.addon .. b.msg
    end)
    return out
end
function ns.ClearFreeCaught()
    for name, t in pairs(_G) do
        if type(name) == "string" and name:match("^Free%w+DB$") and name ~= "FreeBugsDB" and type(t) == "table" and type(t.errors) == "table" then t.errors = {} end
    end
end
