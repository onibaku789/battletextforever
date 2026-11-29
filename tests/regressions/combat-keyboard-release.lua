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

BT.db.locked = false
BT:SelectArea(BT.areas.outgoing)
local keys = BT.nudgeKeys
keys.__scripts.OnKeyDown(keys, "UP")
eq(keys.__propagate, false, "arrow is consumed while editing")
COMBAT = true
fire("PLAYER_REGEN_DISABLED")
eq(BT.selectedArea, nil, "selection released")
eq(keys:IsVisible(), false, "keyboard frame cannot consume combat keys")
keys.__scripts.OnKeyDown(keys, "W")
eq(keys:IsVisible(), false, "late key events keep it hidden")
COMBAT = false
fire("PLAYER_REGEN_ENABLED")
BT:SelectArea(BT.areas.outgoing)
eq(keys:IsVisible(), true, "editing works after combat")
eq(keys.__propagate, true, "keys propagate before the next arrow")
keys.__scripts.OnKeyDown(keys, "RIGHT")
eq(keys.__propagate, false, "arrows still move the selected area")
BT:SelectArea(nil)
eq(keys:IsVisible(), false, "deselection hides the keyboard listener")
eq(keys.__keyboard, false, "keyboard disabled outside combat")

eq(#BLOCKED, 0, "no protected action in combat")
eq(#VIOLATIONS, 0, "no game API violations")
realPrint("REGRESSION PASSED: combat-keyboard-release")
