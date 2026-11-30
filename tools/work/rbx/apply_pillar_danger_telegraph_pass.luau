-- Survive On Pillars: pillar danger telegraph pass.
-- Client-only Highlights driven by the existing WaterLevel event.
-- No collapse cadence, physics, server positions, remotes, or gameplay rules.
local fs = require("@lune/fs")
local roblox = require("@lune/roblox")
local process = require("@lune/process")
local input, output = process.args[1], process.args[2]
assert(input and output, "usage: lune run apply_pillar_danger_telegraph_pass.luau <input.rbxl> <output.rbxl>")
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

local crumble = required("StarterGui.SOPClientScripts.PillarCrumbling", "LocalScript")
replaceOnce(crumble, "pillar warning creation",
    'table.insert(pillars, {model = model, parts = parts})',
    'local warning = Instance.new("Highlight")\n            warning.Name = "ClientDangerWarning"\n            warning.Adornee = model\n            warning.FillColor = Color3.fromRGB(242, 66, 60)\n            warning.OutlineColor = Color3.fromRGB(255, 226, 58)\n            warning.FillTransparency = 1\n            warning.OutlineTransparency = 1\n            warning.DepthMode = Enum.HighlightDepthMode.Occluded\n            warning.Parent = model\n            table.insert(pillars, {model = model, parts = parts, warning = warning})')
replaceOnce(crumble, "pillar warning intensity",
    'local intensity = (waterLevel / 100) * 0.8\n            for _, p in ipairs(pillars) do\n                for _, part in ipairs(p.parts) do',
    'local danger = math.clamp(waterLevel / 100, 0, 1)\n            local intensity = danger * 0.8\n            for _, p in ipairs(pillars) do\n                if p.warning then\n                    p.warning.FillTransparency = 0.88 - danger * 0.48\n                    p.warning.OutlineTransparency = 0.34 - danger * 0.24\n                end\n                for _, part in ipairs(p.parts) do')
replaceOnce(crumble, "pillar warning reset",
    '        end\n        task.wait(0.05)\n    end\nend)',
    '        else\n            for _, p in ipairs(pillars) do\n                if p.warning then p.warning.FillTransparency = 1 p.warning.OutlineTransparency = 1 end\n            end\n        end\n        task.wait(0.05)\n    end\nend)')

assert(string.find(crumble.Source, "ClientDangerWarning", 1, true), "warning creation missing")
assert(string.find(crumble.Source, "HighlightDepthMode.Occluded", 1, true), "warning depth mode missing")
assert(string.find(crumble.Source, "local danger = math.clamp", 1, true), "water danger mapping missing")
fs.writeFile(output, roblox.serializePlace(game))
print("Patched exact path:")
print(" - " .. crumble:GetFullName() .. " (client-only pillar danger telegraph)")
print("PillarCollapse, RoundSystem, water cadence, physics, server positions, economy, and rewards unchanged")
