-- Survive On Pillars: second-wave visual/gameplay feedback pass.
-- Visual-only feedback changes: warning treatment, next-item cue, Quests surface.
-- No round timing, item grants, ability logic, economy, rewards, saves, or protected systems.
local fs = require("@lune/fs")
local roblox = require("@lune/roblox")
local process = require("@lune/process")

local input = process.args[1]
local output = process.args[2]
assert(input and output, "usage: lune run apply_visual_gameplay_pass.luau <input.rbxl> <output.rbxl>")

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
local backpack = required("StarterPlayer.StarterCharacterScripts.BackpackUI", "LocalScript")
local quests = required("StarterGui.QuestsGUI.QuestsView", "LocalScript")

-- Visual water cue: the live v1413 source already has the saturated red danger disc and its gradient.
-- Warm the callout's white face so the existing red disc reads as one coherent danger treatment.
replaceOnce(roundClient, "water callout face gradient",
    'ColorSequence.new(WHITE, Color3.fromHex(name == "GoHint" and "FFF4DC" or name == "CalloutChip" and "F0E8FF" or "E6F2FF"))',
    'ColorSequence.new(WHITE, Color3.fromHex(name == "GoHint" and "FFF4DC" or name == "CalloutChip" and "FFF1E8" or "E6F2FF"))')

-- Visual next-item cue: v1413 already has the white Shop-family pill, thick outline, and red urgent state.
-- Improve only the readable footprint/type; the server deadline and 10-second cadence remain untouched.
replaceOnce(backpack, "next-item pill readability", "local NI_W, NI_H = 170, 32", "local NI_W, NI_H = 180, 34")
replaceOnce(backpack, "next-item text readability", "local NI_TEXT = 17", "local NI_TEXT = 18")

-- Quests modernization: v1413 already has the clean white/blue surface; shift only its rolled-edge tint toward the tropical world palette.
replaceOnce(quests, "quests surface palette",
    'local PARCH = { hex("FFFFFF"), hex("F3F7FF"), hex("DDE8FA") } -- clean Shop-family white/blue surface',
    'local PARCH = { hex("FFFFFF"), hex("F3FBFF"), hex("D8F3F1") } -- clean Shop-family white/aqua surface')

assert(string.find(roundClient.Source, 'name == "CalloutChip" and Color3.fromHex("F2423C")', 1, true), "water visual cue missing")
assert(string.find(backpack.Source, "local NI_URGENT = RED", 1, true), "next-item urgent cue missing")
assert(string.find(quests.Source, 'local PARCH = { hex("FFFFFF")', 1, true), "quests surface modernization missing")

fs.writeFile(output, roblox.serializePlace(game))
print("Patched exact paths:")
print(" - " .. roundClient:GetFullName() .. " (water warning visual cue)")
print(" - " .. backpack:GetFullName() .. " (next-item visual cue)")
print(" - " .. quests:GetFullName() .. " (Shop-family surface)")
print("Protected game systems unchanged")
