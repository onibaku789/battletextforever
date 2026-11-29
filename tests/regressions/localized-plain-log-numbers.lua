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

for _, written in ipairs({ "1,234", "1.234", "1 234", "1\194\160234", "1\226\128\175234", "1'234", "1234" }) do
    for _, event in ipairs({ {"hit", "damage", "Fire"}, {"healed", "heal", "Nature"}, {"energized", "energize", "Mana"} }) do
        local got = Parser:Parse("Your Spell " .. event[1] .. " You " .. written .. " " .. event[3] .. ".")
        eq(got.amount, 1234, "whole localized amount: " .. written)
        eq(got.toMe, true, "amount separators do not become part of destination")
        eq(got.unit, event[3], "school or power preserved")
    end
end
eq(Parser:Parse("Your Fireball hit Target 1234567 Fire.").amount, 1234567, "ungrouped amount")
eq(Parser:Parse("Your Fireball hit Target 1 234 567 Fire. (Critical)").amount, 1234567, "multiple groups")
eq(Parser:Parse("Your Fireball hit Mob 12 34 Fire.").amount, 34, "digits in a name are not a thousands group")
eq(Parser:Parse("Your Fireball hit Target 1 234.").amount, 1234, "amount without school")
eq(Parser:Parse("Your Fireball hit You 1 234 Fire. (12 Absorbed)").absorbed, 12, "partial amount preserved")

eq(#BLOCKED, 0, "no protected action in combat")
eq(#VIOLATIONS, 0, "no game API violations")
realPrint("REGRESSION PASSED: localized-plain-log-numbers")
