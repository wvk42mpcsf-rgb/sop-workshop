-- Survive On Pillars: active water danger color pass.
-- Visual-only amber-to-red edge warning; no water or round logic.
local fs = require("@lune/fs")
local roblox = require("@lune/roblox")
local process = require("@lune/process")
local input, output = process.args[1], process.args[2]
assert(input and output, "usage: lune run apply_water_danger_color_pass.luau <input.rbxl> <output.rbxl>")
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

local fx = required("StarterGui.SOPClientScripts.WaterRisingEffects", "LocalScript")
replaceOnce(fx, "danger color mapping",
    'local function updateEffects(level)\n    local t = level / 100',
    'local function updateEffects(level)\n    local t = math.clamp(level / 100, 0, 1)\n    -- Visual-only urgency ramp: amber arrives before the established red high-danger pulse.\n    flashFrame.BackgroundColor3 = t >= 0.7 and Color3.fromRGB(200, 20, 20) or Color3.fromRGB(255, 166, 48)')
replaceOnce(fx, "amber warning band",
    'if active and waterLevel > 70 and Players.LocalPlayer:GetAttribute("InRound") == true then',
    'if active and waterLevel > 50 and Players.LocalPlayer:GetAttribute("InRound") == true then')
replaceOnce(fx, "danger pulse opacity",
    'TweenService:Create(flashFrame, info, { BackgroundTransparency = 0.55 }):Play()',
    'local opacity = waterLevel > 70 and 0.55 or 0.78\n            TweenService:Create(flashFrame, info, { BackgroundTransparency = opacity }):Play()')
assert(string.find(fx.Source, "Color3.fromRGB(255, 166, 48)", 1, true), "amber color missing")
assert(string.find(fx.Source, 'waterLevel > 50', 1, true), "mid-rise warning band missing")
assert(string.find(fx.Source, 'waterLevel > 70 and 0.55 or 0.78', 1, true), "danger opacity mapping missing")
fs.writeFile(output, roblox.serializePlace(game))
print("Patched exact path:")
print(" - " .. fx:GetFullName() .. " (amber mid-rise / red high-danger edge warning)")
print("Water height, kill plane, drown check, pacing, damage, rewards, economy, saves, and server systems unchanged")
