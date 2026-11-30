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

-- Visual water cue: saturated danger disc and warning gradient; event/timing stays unchanged.
replaceOnce(roundClient, "water callout outline",
    'new("UIStroke", { Color = Color3.fromHex("15131F"), Thickness = 4, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, chip)',
    'new("UIStroke", { Color = Color3.fromHex("15131F"), Thickness = 4, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, chip)')
replaceOnce(roundClient, "water callout disc color",
    'Size = UDim2.fromOffset(h - 22, h - 22), BackgroundColor3 = GOLD }, chip)',
    'Size = UDim2.fromOffset(h - 22, h - 22), BackgroundColor3 = name == "CalloutChip" and Color3.fromHex("F2423C") or GOLD }, chip)\n\tnew("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.fromHex(name == "CalloutChip" and "FF9A2E" or "FFE23A"), Color3.fromHex(name == "CalloutChip" and "C8172E" or "F08A00")) }, disc)')

-- Visual next-item cue: retain the same server deadline and interval, strengthen Shop-family contrast.
replaceOnce(backpack, "next-item urgent color", "local NI_URGENT = NI_GOLD", "local NI_URGENT = RED")
replaceOnce(backpack, "next-item face fill",
    'Name = "NextItemTimer",\n\tAnchorPoint = Vector2.new(0.5, 1),\n\tPosition = UDim2.new(0.5, 0, 1, -76),\n\tSize = UDim2.fromOffset(NI_W, NI_H),\n\tBackgroundColor3 = SLOT_INK,',
    'Name = "NextItemTimer",\n\tAnchorPoint = Vector2.new(0.5, 1),\n\tPosition = UDim2.new(0.5, 0, 1, -76),\n\tSize = UDim2.fromOffset(NI_W, NI_H),\n\tBackgroundColor3 = WHITE,')
replaceOnce(backpack, "next-item outline weight", "local niStroke = stroke(niPill, 1.5, OUTLINE, 0)", "local niStroke = stroke(niPill, 3, OUTLINE, 0)\nlocal niGrad = mk(\"UIGradient\", { Rotation = 90, Color = ColorSequence.new(Color3.fromRGB(255, 255, 255), Color3.fromRGB(235, 241, 250)), Parent = niPill })")

-- Quests modernization: replace parchment colors with a clean white/blue surface; layout/data/claiming unchanged.
replaceOnce(quests, "quests surface palette",
    'local PARCH = { hex("FFF6D6"), hex("F6E2A8"), hex("DDBB72") } -- the rolled ends',
    'local PARCH = { hex("FFFFFF"), hex("F3F7FF"), hex("DDE8FA") } -- clean Shop-family white/blue surface')
replaceOnce(quests, "quests scroll accent",
    'ScrollBarImageColor3 = hex("C9B27A")',
    'ScrollBarImageColor3 = hex("6CAAF4")')

assert(string.find(roundClient.Source, 'name == "CalloutChip" and Color3.fromHex("F2423C")', 1, true), "water visual cue missing")
assert(string.find(backpack.Source, "local NI_URGENT = RED", 1, true), "next-item urgent cue missing")
assert(string.find(quests.Source, 'local PARCH = { hex("FFFFFF")', 1, true), "quests surface modernization missing")

fs.writeFile(output, roblox.serializePlace(game))
print("Patched exact paths:")
print(" - " .. roundClient:GetFullName() .. " (water warning visual cue)")
print(" - " .. backpack:GetFullName() .. " (next-item visual cue)")
print(" - " .. quests:GetFullName() .. " (Shop-family surface)")
print("Protected game systems unchanged")
