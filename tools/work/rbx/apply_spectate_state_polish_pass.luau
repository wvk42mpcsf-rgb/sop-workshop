-- Survive On Pillars: Spectate state polish pass.
-- Visual-only listener on the existing controller-owned Status label.
-- No camera, targets, inputs, remotes, streaming, or server logic.
local fs = require("@lune/fs")
local roblox = require("@lune/roblox")
local process = require("@lune/process")
local input, output = process.args[1], process.args[2]
assert(input and output, "usage: lune run apply_spectate_state_polish_pass.luau <input.rbxl> <output.rbxl>")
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

local skin = required("StarterGui.SpectateGUI.SpectateSkin", "LocalScript")
replaceOnce(skin, "dynamic spectate status palette",
    'K.grad(pill, "purple", 90)\nK.gloss(pill, 42, 21, 5)',
    'local statusGrad = K.grad(pill, "purple", 90)\nlocal function paintStatus()\n\tlocal t = string.upper(status.Text or "")\n\tlocal pal = "purple"\n\tif string.find(t, "LOADING", 1, true) then pal = "orange"\n\telseif string.find(t, "TARGET ELIMINATED", 1, true) then pal = "red"\n\telseif string.find(t, "NO PLAYERS", 1, true) or string.find(t, "WAITING", 1, true) then pal = "grey"\n\tend\n\tstatusGrad.Color = K.seq(K.cols3(pal), { 0, 0.55, 1 })\nend\nstatus:GetPropertyChangedSignal("Text"):Connect(paintStatus)\nK.gloss(pill, 42, 21, 5)')
replaceOnce(skin, "initial spectate status paint",
    'status.ZIndex = 6\nlocal ss = strokeOf(status)',
    'status.ZIndex = 6\npaintStatus()\nlocal ss = strokeOf(status)')

assert(string.find(skin.Source, "paintStatus", 1, true), "status palette function missing")
assert(string.find(skin.Source, 'string.find(t, "LOADING"', 1, true), "loading palette missing")
assert(string.find(skin.Source, 'string.find(t, "TARGET ELIMINATED"', 1, true), "elimination palette missing")
fs.writeFile(output, roblox.serializePlace(game))
print("Patched exact path:")
print(" - " .. skin:GetFullName() .. " (dynamic state palette only)")
print("SpectateController, camera, target selection, remotes, streaming, and server systems unchanged")
