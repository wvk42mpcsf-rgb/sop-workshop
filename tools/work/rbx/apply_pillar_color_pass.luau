-- Survive On Pillars: twelve-pillar color/readability pass.
-- Appearance only: recolors existing Outer1..Outer12 BaseParts; no geometry, layout, physics, scripts, or gameplay changes.
local fs = require("@lune/fs")
local roblox = require("@lune/roblox")
local process = require("@lune/process")
local Color3 = roblox.Color3
local Enum = roblox.Enum

local input = process.args[1]
local output = process.args[2]
assert(input and output, "usage: lune run apply_pillar_color_pass.luau <input.rbxl> <output.rbxl>")

local game = roblox.deserializePlace(fs.readFile(input))
local arena = game:GetService("Workspace"):FindFirstChild("Arena")
assert(arena, "missing exact instance path: Workspace.Arena")

local function c(r, g, b) return Color3.new(r / 255, g / 255, b / 255) end
local palette = {
    c(232, 62, 140),  -- berry
    c(0, 194, 168),   -- aqua
    c(36, 209, 154),  -- mint
    c(255, 138, 61),  -- tangerine
    c(0, 184, 217),   -- lagoon blue
    c(139, 92, 246),  -- violet
    c(255, 92, 168),  -- pink
    c(184, 225, 75),  -- lime
    c(255, 122, 61),  -- orange
    c(20, 184, 166),  -- teal
    c(78, 123, 255),  -- blue
    c(217, 76, 219),  -- magenta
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
