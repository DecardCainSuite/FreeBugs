-- Free Bugs - the window (/fbugs, minimap button): errors on the left, the selected one on the right with its stack
-- in a box you can select and copy. Filters: this session, all, caught by the Free addons. Free suite look.

local ADDON, ns = ...
local WHITE = "Interface\\Buttons\\WHITE8x8"
local FONT = "Fonts\\ARIALN.TTF"
local C = { bg = { 0.070, 0.074, 0.085, 0.97 }, panel = { 0.098, 0.104, 0.118, 1 }, control = { 0.145, 0.151, 0.170, 1 },
            hover = { 0.190, 0.197, 0.222, 1 }, text = { 0.930, 0.937, 0.955 }, dim = { 0.700, 0.712, 0.750 },
            muted = { 0.500, 0.515, 0.560 }, accent = { 1.000, 0.540, 0.240 }, bad = { 1, 0.42, 0.38 } }
local ROWS, ROWH = 16, 24
local W, H = 860, 520
local win, filter, offset, selected = nil, "SESSION", 0, nil      -- selected = the key of the error shown

local function Print(m) DEFAULT_CHAT_FRAME:AddMessage("|cffff8a3dFree Bugs|r: " .. m) end
local function Text(p, size, col, layer)
    local fs = p:CreateFontString(nil, layer or "OVERLAY"); fs:SetFont(FONT, size, ""); fs:SetTextColor(unpack(col or C.text)); fs:SetJustifyH("LEFT")
    return fs
end
local function Fill(p, col, layer) local t = p:CreateTexture(nil, layer or "BACKGROUND"); t:SetTexture(WHITE); t:SetVertexColor(unpack(col)); return t end
local function Button(p, label, w, onClick)
    local b = CreateFrame("Button", nil, p); b:SetSize(w, 24)
    b.bg = Fill(b, C.control); b.bg:SetAllPoints()
    b.t = Text(b, 12); b.t:SetPoint("CENTER"); b.t:SetJustifyH("CENTER"); b.t:SetText(label)
    b:SetScript("OnEnter", function(s) s.bg:SetVertexColor(unpack(C.hover)) end)
    b:SetScript("OnLeave", function(s) if not s.on then s.bg:SetVertexColor(unpack(C.control)) end end)
    b:SetScript("OnClick", onClick)
    function b:SetOn(on) self.on = on; self.bg:SetVertexColor(unpack(on and C.accent or C.control)); self.t:SetTextColor(unpack(on and { 0.1, 0.05, 0.02 } or C.text)) end
    return b
end

-- pure: the list for a filter
function ns.List(errors, f, session, caught)
    if f == "FREE" then return caught or {} end
    local out = {}
    for _, e in ipairs(errors or {}) do if f == "ALL" or e.session == session then out[#out + 1] = e end end
    return out
end
-- pure: the text to copy for one error
function ns.CopyText(e)
    return string.format("%s x%d (%s) %s\n%s\n%s", e.addon or "?", e.count or 1, e.kind or "error", e.last or "", e.msg or "", e.stack or "")
end
-- FreeCaught makes new rows each time: an error is known by its addon and its key
local function IdOf(e) return (e.addon or "?") .. "|" .. (e.key or ns.Key(e.msg, e.kind)) end
-- pure: where the Lua errors come from, and whether it is a problem
function ns.SourceText(source)
    if source == "own" then return "", false end
    if source == "BugJar" then return "Lua errors come through BugJar", false end
    return "Another addon keeps the Lua errors for itself", true
end
-- pure: what the empty list says
function ns.EmptyText(f, nAll, nFree)
    if f == "SESSION" and nAll + nFree > 0 then
        return "No error this session.\n" .. nAll .. " in All, " .. nFree .. " caught by the Free addons."
    end
    return "No error. Good."
end
local function Current()
    local db = ns.GetDB()
    return ns.List(db and db.errors, filter, ns.Session(), filter == "FREE" and ns.FreeCaught() or nil)
end

local function Paint()
    if not win or not win:IsShown() then return end
    local list = Current()
    local shown
    for _, e in ipairs(list) do if IdOf(e) == selected then shown = e end end
    if not shown then shown = list[1]; selected = shown and IdOf(shown) or nil end
    offset = math.max(0, math.min(offset, #list - ROWS))
    for i = 1, ROWS do
        local r, e = win.rows[i], list[i + offset]
        r.e = e
        if e then
            r.count:SetText("x" .. (e.count or 1))
            r.addon:SetText(e.addon or "?")
            r.msg:SetText((e.msg or ""):gsub("\n.*", ""):gsub("^[^:]*[\\/]([^\\/:]+:%d+):", "%1:"))
            r.sel:SetShown(IdOf(e) == selected)
            r:Show()
        else r:Hide() end
    end
    local db = ns.GetDB()
    local nSession = #ns.List(db and db.errors, "SESSION", ns.Session())
    local nFree = filter == "FREE" and #list or #ns.FreeCaught()
    win.tabs.SESSION.t:SetText("This session (" .. nSession .. ")")
    win.tabs.ALL.t:SetText("All (" .. #(db and db.errors or {}) .. ")")
    win.tabs.FREE.t:SetText("Caught by Free addons (" .. nFree .. ")")
    for k, b in pairs(win.tabs) do b:SetOn(k == filter) end
    local text = shown and ns.CopyText(shown) or ""
    if win.detail:GetText() ~= text then win.detail:SetText(text) end      -- unchanged: keeps what is selected in it
    win.chat.t:SetText(db and db.chat and "Chat notice: on" or "Chat notice: off")
    win.empty:SetText(ns.EmptyText(filter, #(db and db.errors or {}), nFree))
    local from, bad = ns.SourceText(ns.Source())
    win.source:SetText(from); win.source:SetTextColor(unpack(bad and C.bad or C.muted))
    win.empty:SetShown(#list == 0)
    if ns.UpdateBroker then ns.UpdateBroker() end
end
ns.Paint = Paint
-- a new error: at most five repaints a second, whatever the flood
local paintSoon
local function PaintSoon()
    if paintSoon or not win or not win:IsShown() then return end
    paintSoon = true
    C_Timer.After(0.2, function() paintSoon = nil; Paint() end)
end

local function Build()
    win = CreateFrame("Frame", "FreeBugsWindow", UIParent); do local L = LibStub and LibStub("LibFreeUI-1.0", true); if L and L.CombatGuard then L:CombatGuard(win) end end   -- closed in a fight, reopened after
    win:SetSize(W, H); win:SetPoint("CENTER"); win:SetFrameStrata("DIALOG"); win:SetToplevel(true)
    win:EnableMouse(true); win:SetMovable(true); win:SetClampedToScreen(true); win:RegisterForDrag("LeftButton")
    win:SetScript("OnDragStart", function(s) if not s.inHub then s:StartMoving() end end); win:SetScript("OnDragStop", win.StopMovingOrSizing)
    tinsert(UISpecialFrames, "FreeBugsWindow")
    Fill(win, C.bg):SetAllPoints()
    local top = Fill(win, C.accent, "BORDER"); top:SetHeight(2); top:SetPoint("TOPLEFT"); top:SetPoint("TOPRIGHT")
    local icon = win:CreateTexture(nil, "ARTWORK"); icon:SetTexture("Interface\\AddOns\\" .. ADDON .. "\\Media\\icon"); icon:SetSize(28, 28); icon:SetPoint("TOPLEFT", 16, -12)
    local title = Text(win, 17); title:SetPoint("LEFT", icon, "RIGHT", 10, 0); title:SetText("Free Bugs")
    win.source = Text(win, 12, C.muted); win.source:SetPoint("LEFT", title, "RIGHT", 14, -1)
    local close = Button(win, "Close", 70, function() win:Hide() end); close:SetPoint("TOPRIGHT", -14, -14)
    win.fhClose = close                          -- hidden inside Free Hub, which has its own
    win.fhNeedW = function() return 560 end      -- narrower, Free Hub shows its scroll bar
    -- filters
    win.tabs = {}
    local x = 16
    for _, f in ipairs({ { "SESSION", 150 }, { "ALL", 90 }, { "FREE", 200 } }) do
        local b = Button(win, "", f[2], function() filter = f[1]; offset = 0; selected = nil; Paint() end)
        b:SetPoint("TOPLEFT", x, -52); x = x + f[2] + 6
        win.tabs[f[1]] = b
    end
    -- list
    local list = CreateFrame("Frame", nil, win); list:SetPoint("TOPLEFT", 16, -86); list:SetSize(380, ROWS * ROWH)
    Fill(list, C.panel):SetAllPoints()
    list:EnableMouseWheel(true)
    list:SetScript("OnMouseWheel", function(_, d) offset = offset - d * 3; Paint() end)
    win.rows = {}
    for i = 1, ROWS do
        local r = CreateFrame("Button", nil, list); r:SetHeight(ROWH); r:SetPoint("TOPLEFT", 0, -(i - 1) * ROWH); r:SetPoint("RIGHT")
        r.sel = Fill(r, { C.accent[1], C.accent[2], C.accent[3], 0.18 }); r.sel:SetAllPoints(); r.sel:Hide()
        local hl = Fill(r, { 1, 1, 1, 0.05 }, "HIGHLIGHT"); hl:SetAllPoints()
        r.count = Text(r, 12, C.bad); r.count:SetPoint("LEFT", 8, 0); r.count:SetWidth(40)
        r.addon = Text(r, 12, C.text); r.addon:SetPoint("LEFT", 48, 0); r.addon:SetWidth(100); r.addon:SetWordWrap(false)
        r.msg = Text(r, 12, C.dim); r.msg:SetPoint("LEFT", 152, 0); r.msg:SetPoint("RIGHT", -6, 0); r.msg:SetWordWrap(false)
        r:SetScript("OnClick", function(s) selected = s.e and IdOf(s.e); Paint() end)
        win.rows[i] = r
    end
    win.empty = Text(list, 13, C.muted); win.empty:SetPoint("CENTER"); win.empty:SetJustifyH("CENTER")
    -- detail: a scrolling, selectable box
    local sf = CreateFrame("ScrollFrame", "FreeBugsDetailScroll", win, "UIPanelScrollFrameTemplate")
    sf:SetPoint("TOPLEFT", list, "TOPRIGHT", 14, 0); sf:SetPoint("BOTTOMRIGHT", -36, 52)
    local bg = Fill(win, C.panel); bg:SetPoint("TOPLEFT", sf, -6, 6); bg:SetPoint("BOTTOMRIGHT", sf, 28, -6)
    local eb = CreateFrame("EditBox", nil, sf); eb:SetMultiLine(true); eb:SetAutoFocus(false); eb:SetFont(FONT, 12, ""); eb:SetTextColor(unpack(C.text))
    -- the list and the text share the width of the window (narrower inside Free Hub)
    local function fit(w)
        local lw = math.floor(math.max(240, math.min(380, w * 0.44)))
        list:SetWidth(lw)
        eb:SetWidth(math.max(120, w - lw - 16 - 14 - 36 - 16))
    end
    fit(W)
    win:HookScript("OnSizeChanged", function(_, w) if w and w > 0 then fit(w) end end)
    eb:SetScript("OnEscapePressed", function(s) s:ClearFocus() end)
    eb:SetScript("OnTextChanged", function(s, user) if user then Paint() end end)   -- read-only: typing puts the text back
    sf:SetScrollChild(eb)
    win.detail = eb
    -- footer
    local copy = Button(win, "Select to copy", 130, function() eb:SetFocus(); eb:HighlightText() end); copy:SetPoint("BOTTOMRIGHT", -14, 14)
    local clear = Button(win, "Clear this list", 130, function(self)
        local now = GetTime()
        if self.armed and now - self.armed < 4 then
            self.armed = nil; self.t:SetText("Clear this list")
            local db = ns.GetDB()
            if filter == "FREE" then ns.ClearFreeCaught()
            elseif filter == "ALL" then db.errors = {}
            else local keep = {}; for _, e in ipairs(db.errors) do if e.session ~= ns.Session() then keep[#keep + 1] = e end end; db.errors = keep end
            selected = nil; Paint()
        else
            self.armed = now; self.t:SetText("Click again")
            C_Timer.After(4, function() if self.armed == now then self.armed = nil; self.t:SetText("Clear this list") end end)
        end
    end)
    clear:SetPoint("RIGHT", copy, "LEFT", -8, 0)
    local chat = Button(win, "", 190, function()
        local db = ns.GetDB(); db.chat = not db.chat; Paint()
    end)
    chat:SetPoint("BOTTOMLEFT", 16, 14)
    win.chat = chat
    win:SetScript("OnShow", Paint)
    win:Hide()
end

function ns.Toggle()
    if not ns.GetDB() then return end
    -- 0.1.1: inside Free Hub when it is installed (its "Bugs" entry showed only the product page)
    if FreeHub and FreeHub.IsRegistered and FreeHub:IsRegistered("FreeBugs") and FreeHub.Toggle then FreeHub:Toggle("FreeBugs") return end
    if not win then Build() end
    if win:IsShown() then win:Hide() else win:Show() end
end

-- Free Hub: the list inside the hub window, and its minimap button hidden when the hub keeps a single one
local function RegisterHub()
    if not (FreeHub and FreeHub.Register) then return end
    FreeHub:Register("FreeBugs", {
        embed = function(parent)
            if not win then Build() end
            win:SetParent(parent); win:ClearAllPoints(); win:SetAllPoints(parent)
            win:SetFrameStrata(parent:GetFrameStrata()); win:SetFrameLevel(parent:GetFrameLevel() + 1)
            win.fhClose:Hide(); win.inHub = true
            if win:IsShown() then Paint() else win:Show() end      -- shown: OnShow paints
            return win
        end,
        unembed = function()
            if not win then return end
            win:Hide(); win.inHub = nil; win.fhClose:Show(); win:SetParent(UIParent); win:ClearAllPoints(); win:SetSize(W, H); win:SetPoint("CENTER")
            win:SetFrameStrata("DIALOG")
        end,
        minW = 560, minH = H,
        minimap = function(show)
            local Icon = LibStub and LibStub("LibDBIcon-1.0", true)
            if not Icon then return end
            local db = ns.GetDB()
            if show and not (db and db.minimap and db.minimap.hide) then pcall(Icon.Show, Icon, "FreeBugs") else pcall(Icon.Hide, Icon, "FreeBugs") end
        end,
    })
end
FreeBugs_Toggle = function() ns.Toggle() end

-- a short chat line for a new error (at most one every 10 s); during a fight the last line waits for the end of combat
local lastNotice = 0
local waitingNotice
local noticeFrame = CreateFrame("Frame")
noticeFrame:RegisterEvent("PLAYER_REGEN_ENABLED")
noticeFrame:SetScript("OnEvent", function()
    if waitingNotice then local text = waitingNotice; waitingNotice = nil; Print(text) end
end)
ns.OnNew(function(e, isNew)
    local db = ns.GetDB()
    PaintSoon()
    if ns.UpdateBroker then ns.UpdateBroker() end
    if not isNew or not db or not db.chat then return end
    local now = GetTime and GetTime() or 0
    if now - lastNotice < 10 then return end
    lastNotice = now
    local text = "|cffff6b61" .. (e.kind == "taint" and "blocked action" or "error") .. "|r in " .. (e.addon or "?") .. " — /fbugs to see it."
    if InCombatLockdown() then waitingNotice = text; return end
    Print(text)
end)

-- minimap / data broker button: the count of this session's errors
local loader = CreateFrame("Frame")
loader:RegisterEvent("PLAYER_LOGIN")
loader:SetScript("OnEvent", function()
    local LDB = LibStub and LibStub("LibDataBroker-1.1", true)
    local Icon = LibStub and LibStub("LibDBIcon-1.0", true)
    local db = ns.GetDB()
    if not (LDB and db) then return end
    local obj = LDB:NewDataObject("FreeBugs", {
        type = "data source", text = "0", icon = "Interface\\AddOns\\" .. ADDON .. "\\Media\\icon",
        OnClick = function() ns.Toggle() end,
        OnTooltipShow = function(tt)
            local n = #ns.List(db.errors, "SESSION", ns.Session())
            tt:AddLine("Free Bugs"); tt:AddLine(n .. " error" .. (n == 1 and "" or "s") .. " this session", 0.8, 0.8, 0.8)
            tt:AddLine("|cffffffffClick|r  open the list", 0.8, 0.8, 0.8)
        end,
    })
    function ns.UpdateBroker()
        local n = #ns.List(db.errors, "SESSION", ns.Session())
        obj.text = n > 0 and ("|cffff6b61" .. n .. "|r") or "0"
    end
    ns.UpdateBroker()
    if Icon then Icon:Register("FreeBugs", obj, db.minimap) end
    RegisterHub()
end)

SLASH_FREEBUGS1 = "/fbugs"
SLASH_FREEBUGS2 = "/freebugs"
SlashCmdList.FREEBUGS = function(msg)
    msg = (msg or ""):lower()
    if msg == "test" then error("Free Bugs test error (from /fbugs test)") end
    ns.Toggle()
end
