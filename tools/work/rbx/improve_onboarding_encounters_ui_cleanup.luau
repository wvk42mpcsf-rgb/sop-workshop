-- Survive On Pillars: approved improvement batch.
-- Scope: first-session clarity, water-rise warning, conservative encounter pressure,
-- secondary-menu copy polish, and player-facing terminology audit.
-- Intentionally does not change economy, odds/pity, rewards/prices/purchases, saves,
-- shop, Battle Pass, RollView, round-system logic, bot labeling, or pillar geometry.
local fs = require("@lune/fs")
local roblox = require("@lune/roblox")
local process = require("@lune/process")

local input = process.args[1]
local output = process.args[2]
assert(input and output, "usage: lune run improve_onboarding_encounters_ui_cleanup.luau <input.rbxl> <output.rbxl>")

local game = roblox.deserializePlace(fs.readFile(input))
local function required(path, className)
    local node = game
    for part in string.gmatch(path, "[^%.]+") do
        node = node and node:FindFirstChild(part)
    end
    assert(node, "missing exact instance path: " .. path)
    if className then assert(node:IsA(className), path .. " is not " .. className) end
    if node:IsA("Script") or node:IsA("LocalScript") then
        assert(node.Disabled ~= true, path .. " is disabled; refusing to edit an archive copy")
    end
    return node
end
local function replaceOnce(script, label, old, new)
    local src = script.Source
    local patched, count = string.gsub(src, old, new, 1)
    assert(count == 1, label .. " expected exactly one match, got " .. tostring(count))
    script.Source = patched
end

local roundClient = required("StarterPlayer.StarterPlayerScripts.SOPRoundStartV2Client", "LocalScript")
local pacing = required("ServerScriptService.SuddenDeathPacing", "ModuleScript")
local index = required("StarterGui.IndexGUI.IndexView", "LocalScript")
local quests = required("StarterGui.QuestsGUI.QuestsView", "LocalScript")

-- #2: restore the existing, already device-aware first-item hint.
replaceOnce(roundClient, "start-item hint gate",
    "\t\t-- Automatic new-player teaching hints are off; normal round status/callouts stay unchanged.\n\t\tif true then return end\n",
    "\t\t-- Existing hint is intentionally limited to the first few rounds and respects the tutorial card.\n")

-- #2: a compact warning reusing the established responsive announcement lane.
replaceOnce(roundClient, "water warning chip construction",
    "local hint = makeChip(\"GoHint\", 420, 84)\nhint.frame.AnchorPoint = Vector2.new(0.5, 1)\n",
    "local hint = makeChip(\"GoHint\", 420, 84)\nhint.frame.AnchorPoint = Vector2.new(0.5, 1)\n-- Water warning shares the existing announcement lane; no new HUD system or remote is introduced.\n")
replaceOnce(roundClient, "water warning event",
    "\t\telseif action == \"SuddenDeath\" or action == \"WaterRising\" then\n\t\t\twaterOn = true\n\t\telseif action == \"Winner\" or action == \"Intermission\" or action == \"ResetToLobby\" then\n\t\t\tlive = false\n\t\t\tendIntro()\n\t\t\thideChip(intro) hideChip(hint)\n\t\t\tif action ~= \"Winner\" then hideChip(callout) table.clear(hits) end\n",
    "\t\telseif action == \"SuddenDeath\" or action == \"WaterRising\" then\n\t\t\twaterOn = true\n\t\t\t-- Keep the warning out of the tutorial's top slot; if a tutorial card is up, retry once.\n\t\t\tlocal function warnWater()\n\t\t\t\tif not live or not inRound() then return end\n\t\t\t\tif tutorialCardUp() then task.delay(1.25, warnWater) return end\n\t\t\t\tshowChip(callout, ICON_SPLASH, \"WATER RISING!\", \"MOVE TO A SAFE PILLAR OR THE CENTER\", nil, 470)\n\t\t\tend\n\t\t\twarnWater()\n\t\telseif action == \"Winner\" or action == \"Intermission\" or action == \"ResetToLobby\" then\n\t\t\tlive = false\n\t\t\tendIntro()\n\t\t\thideChip(intro) hideChip(hint) hideChip(callout)\n\t\t\tif action ~= \"Winner\" then table.clear(hits) end\n")

-- #4: conservative, reversible endgame pressure. Geometry and collapse cadence stay unchanged.
replaceOnce(pacing, "protected-pillar release threshold",
    "local PROTECT_UNTIL = 85",
    "-- v(approved improvement): release the two protected neighbors earlier for a clearer endgame pressure curve.\n-- Collapse cadence, warning time, sink time, and selection logic remain unchanged.\nlocal PROTECT_UNTIL = 80")

-- #6: small copy hierarchy improvements in already-active white secondary menus.
replaceOnce(index, "Index helper copy",
    'sub = "Your profile, blessings, rewards and items."',
    'sub = "Collect blessings, track mastery, and claim milestones."')
replaceOnce(quests, "Quests helper copy",
    'text = "New quests every day"',
    'text = "Complete goals, then claim your rewards"')

-- #5 audit guard: the active views use Blessings as the player-facing term. Internal
-- Kit* remotes/attributes and variable names are deliberately left intact.
assert(string.find(roundClient.Source, "WATER RISING!", 1, true), "water warning missing")
assert(string.find(index.Source, "Collect blessings", 1, true), "blessing terminology copy missing")
assert(not string.find(index.Source, 'text = "Power', 1, true), "player-facing power label remains in Index")
assert(not string.find(quests.Source, 'text = "Power', 1, true), "player-facing power label remains in Quests")

fs.writeFile(output, roblox.serializePlace(game))
print("Patched exact paths:")
print(" - " .. roundClient:GetFullName() .. " (hint gate + water warning)")
print(" - " .. pacing:GetFullName() .. " (PROTECT_UNTIL 85 -> 80)")
print(" - " .. index:GetFullName() .. " (helper copy)")
print(" - " .. quests:GetFullName() .. " (helper copy)")
print("Protected systems and bot labeling: unchanged")
