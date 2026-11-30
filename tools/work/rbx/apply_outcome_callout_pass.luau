-- Survive On Pillars: outcome callout readability pass.
-- Client-only presentation: no winner, elimination, round, reward, or server logic changes.
local fs = require("@lune/fs")
local roblox = require("@lune/roblox")
local process = require("@lune/process")
local input, output = process.args[1], process.args[2]
assert(input and output, "usage: lune run apply_outcome_callout_pass.luau <input.rbxl> <output.rbxl>")
local game = roblox.deserializePlace(fs.readFile(input))
local node = game
for part in string.gmatch("StarterPlayer.StarterPlayerScripts.SOPRoundStartV2Client", "[^%.]+") do node = node and node:FindFirstChild(part) end
assert(node and node:IsA("LocalScript") and node.Disabled ~= true, "missing enabled RoundStart client")
local replacements = {
    {
        'showChip(callout, ICON_SPLASH, "ELIMINATED", "SPECTATING NOW", 1.5, 360)',
        'showChip(callout, ICON_SPLASH, "ELIMINATED", "SPECTATING NOW", 2.2, 420)',
    },
    {
        'showChip(callout, ICON_TROPHY, localWinner and "YOU WIN!" or "ROUND COMPLETE", localWinner and "LAST ONE STANDING!" or (winnerText ~= "" and winnerText or "NICE RUN!"), 2.5, 420)',
        'showChip(callout, ICON_TROPHY, localWinner and "YOU WIN!" or "ROUND COMPLETE", localWinner and "LAST ONE STANDING!" or (winnerText ~= "" and winnerText or "NICE RUN!"), 3.2, 470)',
    },
}
for i, pair in ipairs(replacements) do
    local src = node.Source
    local at, ending = string.find(src, pair[1], 1, true)
    assert(at and not string.find(src, pair[1], ending + 1, true), "outcome callout anchor " .. tostring(i) .. " is not exact")
    node.Source = string.sub(src, 1, at - 1) .. pair[2] .. string.sub(src, ending + 1)
end
assert(string.find(node.Source, '"ELIMINATED", "SPECTATING NOW", 2.2, 420', 1, true), "elimination callout missing")
assert(string.find(node.Source, 'or "NICE RUN!"), 3.2, 470', 1, true), "winner callout missing")
fs.writeFile(output, roblox.serializePlace(game))
print("Improved client-only elimination and winner callout readability")
