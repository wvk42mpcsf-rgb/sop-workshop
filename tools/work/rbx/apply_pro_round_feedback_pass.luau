-- Survive On Pillars: pro round-feedback pass.
-- Client-only response cues using existing RoundUIEvent and LastHitBy data.
-- No gameplay rules, rewards, item/ability logic, or protected systems.
local fs = require("@lune/fs")
local roblox = require("@lune/roblox")
local process = require("@lune/process")
local input, output = process.args[1], process.args[2]
assert(input and output, "usage: lune run apply_pro_round_feedback_pass.luau <input.rbxl> <output.rbxl>")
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

-- The existing water callout becomes an unmistakable visual danger state without adding a loop or remote.
replaceOnce(roundClient, "water pulse cue",
    'c.frame.BackgroundTransparency = 0\n\tlocal b = baseScale()',
    'c.frame.BackgroundTransparency = 0\n\tif c == callout and titleText == "WATER RISING!" and not (F and F.reduced()) then\n\t\ttask.spawn(function()\n\t\t\tfor _ = 1, 2 do\n\t\t\t\tif c.seq ~= my then return end\n\t\t\t\ttw(c.scale, 0.12, { Scale = 1.08 * baseScale() }, Enum.EasingStyle.Sine)\n\t\t\t\ttask.wait(0.12)\n\t\t\t\ttw(c.scale, 0.16, { Scale = baseScale() }, Enum.EasingStyle.Sine)\n\t\t\t\ttask.wait(0.16)\n\t\t\tend\n\t\tend)\n\tend\n\tlocal b = baseScale()')

-- Round-start challenge cue: short, icon-led, and only for actual fighters.
replaceOnce(roundClient, "fight state cue",
    'elseif action == "RoundStart" then\n\t\tlive = true\n\t\twasFighter = inRound()\n\t\tendIntro()',
    'elseif action == "RoundStart" then\n\t\tlive = true\n\t\twasFighter = inRound()\n\t\tif wasFighter then showChip(hint, ICON_ALIVE, "FIGHT!", "KNOCK OTHERS OFF", 1.1, 300) end\n\t\tendIntro()')

-- Personal action response: the server already records LastHitBy, so this only celebrates a confirmed knockoff.
replaceOnce(roundClient, "callout opt-in gate",
    'if not live or not optIn("Callouts") or not (inRound() or wasFighter) then return end',
    'if not live or not (inRound() or wasFighter) then return end')
replaceOnce(roundClient, "personal cue placement",
    '\toutNames[victim] = true\n\tif victim == player.Name then firstDone = true return end -- you get ELIMINATED! instead',
    '\toutNames[victim] = true\n\tif victim == player.Name then firstDone = true return end -- you get ELIMINATED! instead\n\tif hits[victim] == player.Name then showChip(hint, ICON_SPLASH, "KNOCKED OFF!", victim, 1.2, 330) end\n\tif not optIn("Callouts") then return "out" end')
replaceOnce(roundClient, "personal knockback success cue",
    'showChip(callout, ICON_SPLASH, by and "FIRST KNOCKOFF!" or "FIRST ONE OUT!", subText, 1.8)\n\t\tif F then pcall(F.sound, "BodyImpact2", 0.5, "SFX", { var = 0.05 }) end',
    'showChip(callout, ICON_SPLASH, by and "FIRST KNOCKOFF!" or "FIRST ONE OUT!", subText, 1.8)\n\t\tif F then pcall(F.sound, "BodyImpact2", 0.5, "SFX", { var = 0.05 }) end')

assert(string.find(roundClient.Source, 'showChip(hint, ICON_ALIVE, "FIGHT!"', 1, true), "fight cue missing")
assert(string.find(roundClient.Source, 'showChip(hint, ICON_SPLASH, "KNOCKED OFF!"', 1, true), "personal success cue missing")
assert(string.find(roundClient.Source, 'titleText == "WATER RISING!"', 1, true), "water pulse cue missing")
fs.writeFile(output, roblox.serializePlace(game))
print("Patched exact path:")
print(" - " .. roundClient:GetFullName() .. " (FIGHT, personal knockoff, water pulse cues)")
print("Gameplay rules, server systems, economy, rewards, and protected paths unchanged")
