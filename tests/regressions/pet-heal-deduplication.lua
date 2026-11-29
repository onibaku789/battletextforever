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

STATE.pet = true
BT.db.inHeals, BT.db.inOtherHeals, BT.db.healNames, BT.db.healIcons = true, true, true, false
local function count() return #BT.areas[BT:HealArea("incoming")].active end
local function logged(n)
    BT:ShowCombat({kind="heal", amount=n, toMe=true, srcGUID=UnitGUID("pet"), spell="Pet Heal"})
end
local before = count()
logged(120)
BT:OnUnitCombat("player", "HEAL", "", 120, 2)
Advance(0.3)
eq(count()-before, 1, "pet heal displayed once: log first")
before = count()
BT:OnUnitCombat("player", "HEAL", "", 121, 2)
logged(121)
Advance(0.3)
eq(count()-before, 1, "pet heal displayed once: unit event first")
before = count()
logged(122)
BT:OnUnitCombat("player", "HEAL", "", 122, 2)
BT:OnUnitCombat("player", "HEAL", "", 123, 2)
Advance(0.3)
eq(count()-before, 2, "an unrelated heal is not swallowed")
before = count()
logged(124)
BT:OnUnitCombat("player", "HEAL", "", Secret(124), 2)
Advance(0.3)
eq(count()-before, 1, "hidden pet heal counterpart is consumed safely")

eq(#BLOCKED, 0, "no protected action in combat")
eq(#VIOLATIONS, 0, "no game API violations")
realPrint("REGRESSION PASSED: pet-heal-deduplication")
