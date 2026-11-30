-- Survive On Pillars: round-state clarity pass.
-- Client-only state feedback using existing elimination and winner events.
-- No gameplay, reward, spectate-camera, economy, or protected-system changes.
local fs = require("@lune/fs")
local roblox = require("@lune/roblox")
local process = require("@lune/process")
local input, output = process.args[1], process.args[2]
assert(input and output, "usage: lune run apply_round_state_clarity_pass.luau <input.rbxl> <output.rbxl>")
local game = roblox.deserializePlace(fs.readFile(input))
local function required(path, className)
    local node = game
    for part in string.gmatch(path, "[^%.]+") do node = node and node:FindFirstChild(part) end
    assert(node, "missing exact instance path: " .. path)
    if className then assert(node:IsA(className), path .. " is not " .. className) end
    if node:IsA("Script") or node:IsA("LocalScript") then assert(node.Disabled ~= true, path .. " is disabled") end
    return node
end
local function replaceOnce(script, label, old, new)
    local src = script.Source
    local at, endAt = string.find(src, old, 1, true)
    assert(at, label .. " expected exactly one match, got 0")
    assert(not string.find(src, old, endAt + 1, true), label .. " expected exactly one match, got at least 2")
    script.Source = string.sub(src, 1, at - 1) .. new .. string.sub(src, endAt + 1)
end

local roundClient = required("StarterPlayer.StarterPlayerScripts.SOPRoundStartV2Client", "LocalScript")

replaceOnce(roundClient, "local elimination state cue",
    'if victim == player.Name then firstDone = true return end -- you get ELIMINATED! instead',
    'if victim == player.Name then\n\t\tshowChip(callout, ICON_SPLASH, "ELIMINATED", "SPECTATING NOW", 1.5, 360)\n\t\tfirstDone = true\n\t\treturn\n\tend')

replaceOnce(roundClient, "winner state branch",
    'elseif action == "Winner" or action == "Intermission" or action == "ResetToLobby" then\n\t\tlive = false\n\t\tendIntro()\n\t\thideChip(intro) hideChip(hint) hideChip(callout)\n\t\tif action ~= "Winner" then hideChip(callout) table.clear(hits) end',
    'elseif action == "Winner" or action == "Intermission" or action == "ResetToLobby" then\n\t\tlive = false\n\t\tendIntro()\n\t\thideChip(intro) hideChip(hint) hideChip(callout)\n\t\tif action == "Winner" then\n\t\t\tlocal winnerText = type(text) == "string" and text or ""\n\t\t\tlocal localWinner = winnerText == player.Name or string.find(winnerText, player.Name, 1, true) ~= nil\n\t\t\tshowChip(callout, ICON_TROPHY, localWinner and "YOU WIN!" or "ROUND COMPLETE", localWinner and "LAST ONE STANDING!" or (winnerText ~= "" and winnerText or "NICE RUN!"), 2.5, 420)\n\t\telse\n\t\t\thideChip(callout)\n\t\t\ttable.clear(hits)\n\t\tend')

assert(string.find(roundClient.Source, '"ELIMINATED", "SPECTATING NOW"', 1, true), "elimination state cue missing")
assert(string.find(roundClient.Source, 'localWinner and "YOU WIN!"', 1, true), "winner state cue missing")
assert(string.find(roundClient.Source, 'ICON_TROPHY', 1, true), "winner trophy cue missing")
fs.writeFile(output, roblox.serializePlace(game))
print("Patched exact path:")
print(" - " .. roundClient:GetFullName() .. " (eliminated/spectating and winner state cues)")
print("Gameplay rules, server systems, economy, rewards, and protected paths unchanged")
