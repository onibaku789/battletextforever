-- Regression tests. Run from the repository root with Lua 5.1.
local realPrint = print
ADDON_DIR = "."
dofile("tests/wowstub.lua")
local ns, ADDON = {}, "BattleTextForever"
local toc = assert(io.open("BattleTextForever.toc")):read("*a")
for line in toc:gmatch("[^\r\n]+") do
    if not line:find("^#") and line:find("%S") then
        local path = line:match("^%s*(.-)%s*$"):gsub("\\", "/")
        assert(loadfile(path))(ADDON, ns)
    end
end
local BT, Parser = ns.BT, ns.Parser
local function fire(event, ...)
    for _, f in ipairs(ALL_FRAMES) do
        if f.__events and f.__events[event] and f.__scripts.OnEvent then f.__scripts.OnEvent(f, event, ...) end
    end
end
local function eq(actual, expected, message)
    assert(actual == expected, message .. ": got " .. tostring(actual) .. ", expected " .. tostring(expected))
end
fire("ADDON_LOADED", ADDON)
fire("PLAYER_LOGIN")
fire("PLAYER_ENTERING_WORLD")

BT.started, BT.hiddenSeen = nil, nil
ClickTab(ChatFrame2Tab)
COMBAT = true
for i=1,8 do BT:NoteAction(GetTime()); Advance(3) end
eq(BT.started, nil, "a window with no live log does not stay started forever")
COMBAT = false
fire("PLAYER_REGEN_ENABLED")
eq(BT.startButton:IsShown(), true, "failed startup can be retried")
ClickTab(ChatFrame1Tab)
ClickTab(ChatFrame2Tab)
eq(BT.startRequested, true, "retry still needs live data")
BT:OnCombatLogMessage("unparsed fresh line", nil,nil,nil,Enum.CombatLogMessageOrder.Newest)
eq(BT.startRequested, nil, "fresh data confirms the startup attempt")
eq(BT.started, true, "confirmed startup remains running")
eq(BT.startButton:IsShown(), false, "confirmed startup hides restart")
BT.started, BT.startRequested = nil, true
BT:OnCombatLogMessage("history",nil,nil,nil,Enum.CombatLogMessageOrder.Oldest)
eq(BT.startRequested, true, "history never confirms startup")

eq(#BLOCKED, 0, "no protected action in combat")
eq(#VIOLATIONS, 0, "no game API violations")
realPrint("REGRESSION PASSED: combat-log-start-confirmation")
