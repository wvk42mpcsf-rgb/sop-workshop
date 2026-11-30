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

local controller = required("StarterGui.SpectateGUI.SpectateController", "LocalScript")
replaceOnce(controller, "dynamic spectate status palette",
    'if not (status and targetLabel and prevBtn and nextBtn and exitBtn) then return end',
    'if not (status and targetLabel and prevBtn and nextBtn and exitBtn) then return end\n\n-- Visual-only state tint; the controller still owns all spectate behavior.\nlocal statusPill = main:FindFirstChild("StatusPill")\nlocal statusGrad = statusPill and statusPill:FindFirstChildOfClass("UIGradient")\nlocal function paintStatus()\n\tlocal t = string.upper(status.Text or "")\n\tlocal top, mid, bottom = "D98CFF", "A95CF5", "8240E8"\n\tif string.find(t, "LOADING", 1, true) then top, mid, bottom = "FFC56B", "FF9A2E", "F0700F"\n\telseif string.find(t, "TARGET ELIMINATED", 1, true) then top, mid, bottom = "FF8A78", "F2423C", "C8172E"\n\telseif string.find(t, "NO PLAYERS", 1, true) or string.find(t, "WAITING", 1, true) then top, mid, bottom = "F4F6FB", "DCE1EC", "B9C0D0" end\n\tif statusGrad then\n\t\tstatusGrad.Color = ColorSequence.new({\n\t\t\tColorSequenceKeypoint.new(0, Color3.fromHex(top)),\n\t\t\tColorSequenceKeypoint.new(0.55, Color3.fromHex(mid)),\n\t\t\tColorSequenceKeypoint.new(1, Color3.fromHex(bottom)),\n\t\t})\n\telse\n\t\tstatus.TextColor3 = Color3.fromHex(mid)\n\tend\nend\nstatus:GetPropertyChangedSignal("Text"):Connect(paintStatus)\npaintStatus()')

assert(string.find(controller.Source, "paintStatus", 1, true), "status palette function missing")
assert(string.find(controller.Source, 'string.find(t, "LOADING"', 1, true), "loading palette missing")
assert(string.find(controller.Source, 'string.find(t, "TARGET ELIMINATED"', 1, true), "elimination palette missing")
fs.writeFile(output, roblox.serializePlace(game))
print("Patched exact path:")
print(" - " .. controller:GetFullName() .. " (dynamic state palette only)")
print("SpectateController, camera, target selection, remotes, streaming, and server systems unchanged")
