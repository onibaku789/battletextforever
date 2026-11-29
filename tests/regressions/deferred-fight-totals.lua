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

local function start()
    COMBAT = true
    fire("PLAYER_REGEN_DISABLED")
    return BT.fight
end
local function stop()
    COMBAT = false
    fire("PLAYER_REGEN_ENABLED")
end
local function heal(n)
    BT.healCast = { id=5185, name="Healing Touch", at=GetTime() }
    BT:OnUnitCombat("player", "HEAL", "", n, 8)
end
local first = start()
Advance(2)
heal(120)
stop()
Advance(0.3)
eq(first.heal, 120, "a delayed final heal belongs to the fight that ended")
eq(BT.lastFight, first, "a fight with only a delayed heal is retained")
eq(first.secs, 2, "waiting does not extend combat duration")
eq(first.spells["heal:Healing Touch"].total, 120, "spell breakdown includes the final heal")

local older = start()
heal(121)
stop()
Advance(0.05)
local newer = start()
BT:CountFight("damage", 15)
stop()
Advance(0.3)
eq(older.heal, 121, "the original fight owns its pending heal")
eq(newer.heal, 0, "a later fight never receives an earlier heal")
eq(BT.lastFight, newer, "late completion cannot replace a newer last fight")

heal(122) -- outside combat
local nextFight = start()
Advance(0.3)
eq(nextFight.heal, 0, "an out-of-combat heal never migrates into a new fight")
stop()

STATE.unit.mob = { enemy=true, guid="Creature-0-1-2-3-4-000099", target="player" }
STATE.who.target = "mob"
local queued = start()
BT:OnUnitHit("target", "WOUND", "", 42, 1)
assert(BT.seq and #BT.seq > 0, "hit waits for frame resolution")
stop()
Advance(2)
eq(queued.damage, 42, "a queued final hit remains in its original fight")
eq(BT.lastFight, queued, "queued damage reaches the last-fight view")

local held = start()
local h = { hit=true, unit="target", key="Creature-0-1-2-3-4-000099", time=GetTime(),
    kind="damage", amount=17, n=17, school=1, fight=held }
eq(BT:HoldFirstPart(h, {name="Heroic Strike", id=78}, {h}, 1, 1, 1), true, "hit waits for second part")
stop()
Advance(0.4)
eq(held.damage, 17, "a held final hit remains in its original fight")
eq(held.spells["damage:Heroic Strike"].total, 17, "held damage reaches the spell breakdown")
eq(held.pending, 0, "all pending work is released")

eq(#BLOCKED, 0, "no protected action in combat")
eq(#VIOLATIONS, 0, "no game API violations")
realPrint("REGRESSION PASSED: deferred-fight-totals")
