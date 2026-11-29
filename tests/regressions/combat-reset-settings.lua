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

STATE.class = "PRIEST"
STATE.cvars.nameplateShowFriendlyPlayers = "0"
STATE.cvars.nameplateShowOnlyNameForFriendlyPlayerUnits = "0"
BT.db.friendPlatesSet, BT.db.savedPlateCVars = nil, nil
BT.db.friendPlates, BT.db.outHeals = true, true
BT:ApplyFriendPlates()
eq(STATE.cvars.nameplateShowFriendlyPlayers, "1", "addon enabled friendly names")
BT.db.fontSize = 39
COMBAT = true
BT:ResetAll()
eq(BT.db.fontSize, 39, "reset waits for protected restoration")
eq(BT.db.savedPlateCVars.nameplateShowFriendlyPlayers, "0", "original value survives combat")
COMBAT = false
fire("PLAYER_REGEN_ENABLED")
eq(BT.db.fontSize, BT.DEFAULTS.fontSize, "reset completes after combat")
BT.db.friendPlates = false
BT:ApplyFriendPlates()
eq(STATE.cvars.nameplateShowFriendlyPlayers, "0", "original setting can still be restored")
COMBAT = true
BT:SetOwnSettings(true)
BT:ResetAll()
BT:SetOwnSettings(false)
eq(BT:OwnSettings(), false, "profile changes wait too")
COMBAT = false
fire("PLAYER_REGEN_ENABLED")
eq(BT:OwnSettings(), false, "queued changes preserve request order")
eq(BattleTextForeverCharDB.settings.fontSize, BT.DEFAULTS.fontSize, "reset affected the queued character profile")

eq(#BLOCKED, 0, "no protected action in combat")
eq(#VIOLATIONS, 0, "no game API violations")
realPrint("REGRESSION PASSED: combat-reset-settings")
