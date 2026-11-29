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
STATE.unit.casterA = { enemy=true, guid="Creature-0-1-2-3-4-000099" }
STATE.unit.casterB = { enemy=true, guid="Creature-0-1-2-3-4-000098" }
STATE.who.target, STATE.who.nameplate1, STATE.who.nameplate2 = "casterA", "casterA", "casterB"
local notices = {}
BT.Notify = function(_, text) notices[#notices+1] = text end
local function interrupted(unit, cast, bar, by)
    fire("UNIT_SPELLCAST_INTERRUPTED", unit, cast, 116, by or UnitGUID("player"), bar)
end
interrupted("target", Secret("cast-a"), 101)
interrupted("nameplate1", Secret("cast-a"), 101)
eq(#notices, 1, "aliases of one hidden cast appear once")
interrupted("nameplate2", Secret("cast-b"), 102, UnitGUID("pet"))
eq(#notices, 2, "distinct hidden casts do not share one dedup key")
interrupted("target", Secret("cast-c"), 103)
eq(#notices, 3, "second cast on the same target is preserved")
interrupted("nameplate2", Secret("cast-d"), 103)
eq(#notices, 4, "bar IDs are scoped to the unit")
interrupted("target", "Cast-readable", 104)
interrupted("nameplate1", "Cast-readable", nil)
eq(#notices, 5, "readable cast GUID remains the primary identity")
interrupted("target", Secret("cast-e"), Secret(105))
interrupted("nameplate2", nil, nil)
eq(#notices, 7, "unknown identities never suppress unrelated interrupts")
interrupted("target", "Cast-other-player", 106, "Player-9-OTHER")
eq(#notices, 7, "ownership still excludes someone else's interrupt")
Advance(1.1)
interrupted("target", Secret("later-cast"), 101)
eq(#notices, 8, "expired identities are discarded")

eq(#BLOCKED, 0, "no protected action in combat")
eq(#VIOLATIONS, 0, "no game API violations")
realPrint("REGRESSION PASSED: interrupt-cast-identity")
