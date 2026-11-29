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

BT.hiddenSeen, BT.started = true, true
COMBAT = true
for i=1,12 do
    BT:OnCombatLogMessage("Your Fireball hit Target 10 Fire.", nil, nil, nil, Enum.CombatLogMessageOrder.Newest)
    BT:NoteAction(GetTime())
    eq(BT.started, true, "parsed live data prevents a false outage")
    Advance(3)
end
eq(BT.started, true, "fresh readable lines prevent false outage")
for _, line in ipairs({ "unparsed but fresh", Secret("hidden live data") }) do
    BT.dryActs, BT.dryFrom = 7, GetTime()-30
    BT:OnCombatLogMessage(line, nil, nil, nil, Enum.CombatLogMessageOrder.Newest)
    eq(BT.dryActs, 0, "unparsed and hidden live data reset the gap too")
end
BT.dryActs, BT.dryFrom = 7, GetTime()-30
BT:OnCombatLogMessage("old", nil, nil, nil, Enum.CombatLogMessageOrder.Oldest)
eq(BT.dryActs, 7, "history does not prove live flow")
COMBAT = false
fire("PLAYER_REGEN_ENABLED")
eq(BT.dryActs, 0, "combat end clears partial gap")
Advance(100)
COMBAT = true
fire("PLAYER_REGEN_DISABLED")
eq(BT.dryFrom, nil, "combat begins without old elapsed time")
for i=1,8 do BT:NoteAction(GetTime()); Advance(3) end
eq(BT.started, nil, "a real outage is still detected")
COMBAT = false
fire("PLAYER_REGEN_ENABLED")
eq(BT.startButton:IsShown(), true, "real outage offers restart")
BT:OnCombatLogMessage(Secret("live"),nil,nil,nil,Enum.CombatLogMessageOrder.Newest)
eq(BT.started, true, "hidden live data recovers")

eq(#BLOCKED, 0, "no protected action in combat")
eq(#VIOLATIONS, 0, "no game API violations")
realPrint("REGRESSION PASSED: combat-log-watchdog")
