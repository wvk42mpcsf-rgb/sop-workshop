local fs = require("@lune/fs")
local roblox = require("@lune/roblox")
local process = require("@lune/process")
local input = process.args[1]
assert(input, "usage: lune run inspect_live_visual_targets.luau <input.rbxl>")
local game = roblox.deserializePlace(fs.readFile(input))
local targets = {
    "StarterPlayer.StarterPlayerScripts.SOPRoundStartV2Client",
    "StarterPlayer.StarterCharacterScripts.BackpackUI",
    "StarterGui.QuestsGUI.QuestsView",
    "StarterGui.SpectateGUI.SpectateSkin",
    "StarterGui.SettingsGUI.SettingsView",
    "StarterGui.BlessingsGUI.BlessingsView",
}
local needles = {
    "WATER RISING!", "local function makeChip", "local function showChip", "local NI_ATTR = \"SOPNextItemAt\"", "local PARCH",
    "DailyQuestUpdate", "local function buildQuests", "SopUI", "ScreenGui", "StatusPill", "ReducedMotion", "InRound", "Cooldown", "Ability",
    "LastHitBy", "KillFeed", "WaterDeath", "AliveCount", "PillarCollapse", "Collapse", "showHit", "hit",
}
local function find(path)
    local node = game
    for part in string.gmatch(path, "[^%.]+") do node = node and node:FindFirstChild(part) end
    return node
end
local function excerpt(src, needle, radius)
    local at = string.find(src, needle, 1, true)
    if not at then return nil end
    local a = math.max(1, at - (radius or 260))
    local b = math.min(#src, at + #needle + (radius or 260))
    return string.sub(src, a, b)
end
for _, path in ipairs(targets) do
    local node = find(path)
    assert(node, "missing target: " .. path)
    print("=== " .. path .. " [" .. node.ClassName .. "] ===")
    local src = node:IsA("LuaSourceContainer") and node.Source or ""
    print("SOURCE_BYTES=" .. tostring(#src))
    if path == "StarterPlayer.StarterPlayerScripts.SOPRoundStartV2Client" then
        print("--- FULL_SOURCE_BEGIN ---")
        print(src)
        print("--- FULL_SOURCE_END ---")
    end
    for _, needle in ipairs(needles) do
        local radius = 360
        if needle == "local NI_ATTR = \"SOPNextItemAt\"" then radius = 2600 end
        if needle == "local function makeChip" or needle == "local function showChip" then radius = 1600 end
        local x = excerpt(src, needle, radius)
        if x then
            print("--- match: " .. needle .. " ---")
            print(x)
        end
    end
end

local workspace = game:GetService("Workspace")
print("=== Workspace arena candidates ===")
for _, node in ipairs(workspace:GetDescendants()) do
    local n = string.lower(node.Name)
    if n:find("arena", 1, true) or n:find("pillar", 1, true) or n:find("outer", 1, true) then
        local line = node:GetFullName() .. " [" .. node.ClassName .. "]"
        if node:IsA("BasePart") then
            line ..= string.format(" size=(%.1f,%.1f,%.1f) color=%s material=%s", node.Size.X, node.Size.Y, node.Size.Z, tostring(node.Color), tostring(node.Material))
        end
        print(line)
    end
end
local arena = workspace:FindFirstChild("Arena")
assert(arena, "missing Workspace.Arena")
print("=== Arena pillar BaseParts ===")
for _, model in ipairs(arena:GetChildren()) do
    if model:IsA("Model") and (model.Name:match("^Outer%d+$") or model.Name == "MiddlePillar") then
        for _, node in ipairs(model:GetDescendants()) do
            if node:IsA("BasePart") then
                print(string.format("%s size=(%.1f,%.1f,%.1f) color=%s material=%s transparency=%.2f", node:GetFullName(), node.Size.X, node.Size.Y, node.Size.Z, tostring(node.Color), tostring(node.Material), node.Transparency))
            end
        end
    end
end
