-- Survive On Pillars: twelve-pillar color/readability pass.
-- Appearance only: recolors existing Outer1..Outer12 BaseParts; no geometry, layout, physics, scripts, or gameplay changes.
local fs = require("@lune/fs")
local roblox = require("@lune/roblox")
local process = require("@lune/process")

local input = process.args[1]
local output = process.args[2]
assert(input and output, "usage: lune run apply_pillar_color_pass.luau <input.rbxl> <output.rbxl>")

local game = roblox.deserializePlace(fs.readFile(input))
local arena = game:GetService("Workspace"):FindFirstChild("Arena")
assert(arena, "missing exact instance path: Workspace.Arena")

local palette = {
    Color3.fromRGB(242, 66, 60),   -- coral
    Color3.fromRGB(255, 190, 59),  -- mango
    Color3.fromRGB(36, 209, 154),  -- mint
    Color3.fromRGB(34, 199, 214),  -- lagoon
    Color3.fromRGB(33, 150, 243),  -- sky
    Color3.fromRGB(172, 84, 241),  -- violet
    Color3.fromRGB(255, 92, 168),  -- pink
    Color3.fromRGB(184, 225, 75),  -- lime
    Color3.fromRGB(255, 122, 61),  -- orange
    Color3.fromRGB(20, 184, 166),  -- teal
    Color3.fromRGB(78, 123, 255),  -- blue
    Color3.fromRGB(217, 76, 219),  -- magenta
}

local expectedNames = { "PlatformCover", "capital_geom", "shaft_geom", "abacus_geom" }
local changedParts = 0
for i = 1, 12 do
    local model = arena:FindFirstChild("Outer" .. tostring(i))
    assert(model and model:IsA("Model"), "missing exact pillar model: Workspace.Arena.Outer" .. tostring(i))
    local parts = {}
    for _, node in ipairs(model:GetDescendants()) do
        if node:IsA("BasePart") then
            parts[node.Name] = node
            assert(node.Material == Enum.Material.SmoothPlastic, node:GetFullName() .. " material changed from SmoothPlastic")
            assert(node.Transparency == 0, node:GetFullName() .. " transparency changed")
        end
    end
    for _, name in ipairs(expectedNames) do
        assert(parts[name], model:GetFullName() .. " missing expected surface part " .. name)
    end
    local count = 0
    for _ in pairs(parts) do count += 1 end
    assert(count == 4, model:GetFullName() .. " expected exactly 4 recolored BaseParts, got " .. tostring(count))
    for _, part in pairs(parts) do
        part.Color = palette[i]
        changedParts += 1
    end
end

-- The white center pillar is a separate lobby/readability landmark and must remain byte-equivalent in appearance.
local middle = arena:FindFirstChild("MiddlePillar")
assert(middle and middle:IsA("Model"), "missing exact middle pillar")

fs.writeFile(output, roblox.serializePlace(game))
print("Recolored 12 outer pillars with 12 distinct colors; changed BaseParts=" .. tostring(changedParts))
print("Protected: geometry, layout, materials, transparency, middle pillar, scripts, physics, and gameplay systems")
