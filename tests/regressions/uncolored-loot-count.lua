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

BT.db.nLoot, BT.db.nIcons, BT.db.lootQuality = true, false, "0"
local link = "|Hitem:2589::::::::|h[Linen Cloth]|h"
for _, value in ipairs({ link, "|cffffffff"..link.."|r", "|cnIQ1:"..link.."|r" }) do
    BT:OnLoot("You receive loot: "..value.."x5.")
    local a = BT.areas[BT:Area("Notify")].active
    eq(a[#a].text:GetText(), "+5 "..value, "stack size survives optional link color")
    BT:OnLoot("You receive loot: "..value..".")
    eq(a[#a].text:GetText(), "+1 "..value, "a single item is still one")
end

eq(#BLOCKED, 0, "no protected action in combat")
eq(#VIOLATIONS, 0, "no game API violations")
realPrint("REGRESSION PASSED: uncolored-loot-count")
