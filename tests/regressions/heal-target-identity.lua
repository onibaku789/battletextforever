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

STATE.unit.aliceA = { name="Alice-RealmA", guid="Player-1-AAAA", enemy=false }
STATE.unit.aliceB = { name="Alice-RealmB", guid="Player-2-BBBB", enemy=false }
STATE.who.target, STATE.who.party1 = "aliceA", "aliceB"
BT:OnSpellSent("Alice-RealmB", 139)
eq(BT.sent and BT.sent.guid, "Player-2-BBBB", "full identity wins over earlier short name")
BT:OnSpellSent("Alice", 139)
eq(BT.sent, nil, "ambiguous short names are not guessed")
STATE.who.target = nil
BT:OnSpellSent("alice", 139)
eq(BT.sent and BT.sent.guid, "Player-2-BBBB", "unique short names remain supported")
STATE.who.mouseover = "aliceB"
BT:OnSpellSent("Alice", 139)
eq(BT.sent and BT.sent.guid, "Player-2-BBBB", "aliases for one unit are not ambiguity")
STATE.who.target = "aliceA"
BT:OnSpellSent("Player-2-BBBB", 139)
eq(BT.sent and BT.sent.guid, "Player-2-BBBB", "exact GUID remains supported")
local oldName = UnitName
rawset(_G, "UnitName", function(u)
    local n = oldName(u)
    if type(n)=="string" then local first,realm=n:match("^(.-)%-(.+)$"); if first then return first,realm end end
    return n
end)
BT:OnSpellSent("Alice-RealmB", 139)
eq(BT.sent and BT.sent.guid, "Player-2-BBBB", "separate UnitName realm is respected")
rawset(_G, "UnitName", oldName)

eq(#BLOCKED, 0, "no protected action in combat")
eq(#VIOLATIONS, 0, "no game API violations")
realPrint("REGRESSION PASSED: heal-target-identity")
