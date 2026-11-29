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

eq(BT.TEST_VERSION, "1.53.0-test.7429", "identifiable test build")
eq(#BattleTextForeverTestLog.sessions, 1, "automatic persistent session")
local session = BT.testSession
BT:OnCombatLogMessage("Your Fireball hit Target 10 Fire.",nil,nil,nil,Enum.CombatLogMessageOrder.Newest)
BT:OnCombatLogMessage(Secret("live"),nil,nil,nil,Enum.CombatLogMessageOrder.Newest)
BT:OnCombatLogMessage("history",nil,nil,nil,Enum.CombatLogMessageOrder.Oldest)
eq(session.counts.fresh, 2, "history is not fresh traffic")
eq(session.counts.read, 1, "parsed traffic counter")
eq(session.counts.hidden, 1, "hidden traffic counter")
eq(session.counts.history, 1, "replay traffic counter")
COMBAT = true
fire("PLAYER_REGEN_DISABLED")
for i=1,8 do BT:NoteAction(GetTime()); Advance(3) end
COMBAT = false
fire("PLAYER_REGEN_ENABLED")
local events = table.concat(session.events,"\n")
assert(events:find("WATCHDOG_OUTAGE",1,true), "outage state is recorded without verbose debug")
assert(events:find("COMBAT_END",1,true), "fight boundaries are recorded")
BT:TraceTest("SECRET_TEST", Secret("private"), Secret(123), Secret(true), nil)
assert(session.events[#session.events]:find("(hidden)",1,true), "hidden values are redacted")
for i=1,950 do BT:TraceTest("BOUNDED",i) end
assert(#session.events <= 800, "automatic trace is bounded")
BT.recorded={"detailed line",Secret("private detail")}
fire("PLAYER_LOGOUT")
eq(session.details[1],"detailed line","details are persisted at logout")
eq(session.details[2],"(hidden)","hidden details are never persisted")
BT:StartTestSession()
BT:StartTestSession()
eq(#BattleTextForeverTestLog.sessions,3,"three sessions are retained")
eq(BattleTextForeverTestLog.sessions[1],session,"previous session survives reload")
BT:StartTestSession()
eq(#BattleTextForeverTestLog.sessions,3,"session history is bounded")
local text
BT.ShowTextWindow=function(_,title,body) text=body end
SlashCmdList.BATTLETEXTFOREVER("trace")
assert(text:find(BT.TEST_VERSION,1,true),"trace shows the running version")
local recorded=BT.recorded
SlashCmdList.BATTLETEXTFOREVER("mark saw the start button")
assert(BT.testSession.events[#BT.testSession.events]:find("saw the start button",1,true),"user marker is retained")
eq(BT.recorded,recorded,"trace does not overwrite existing debug data")
eq(#BLOCKED,0,"no protected actions in combat")
eq(#VIOLATIONS,0,"no game API violations")
realPrint("REGRESSION PASSED: playtest-diagnostics")
