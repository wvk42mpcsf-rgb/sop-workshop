local fs = require("@lune/fs")
local roblox = require("@lune/roblox")
local process = require("@lune/process")
local input = process.args[1]
assert(input, "usage: lune run inspect_live_improvement_targets.luau <input.rbxl>")
local game = roblox.deserializePlace(fs.readFile(input))
local targets = {
    "StarterPlayer.StarterPlayerScripts.SOPRoundStartV2Client",
    "ServerScriptService.SuddenDeathPacing",
    "StarterGui.IndexGUI.IndexView",
    "StarterGui.QuestsGUI.QuestsView",
}
local function find(path)
    local node = game
    for part in string.gmatch(path, "[^%.]+") do node = node and node:FindFirstChild(part) end
    return node
end
local function excerpt(src, needle, radius)
    local at = string.find(src, needle, 1, true)
    if not at then return "<not found: " .. needle .. ">" end
    local a = math.max(1, at - (radius or 280))
    local b = math.min(#src, at + #needle + (radius or 280))
    return string.sub(src, a, b)
end
for _, path in ipairs(targets) do
    local node = find(path)
    assert(node, "missing target: " .. path)
    print("=== " .. path .. " [" .. node.ClassName .. "] ===")
    local src = node:IsA("LuaSourceContainer") and node.Source or ""
    for _, needle in ipairs({
        "hookStartItem", "if true then return end", "local hint = makeChip", "makeChip(\"GoHint\"",
        "SuddenDeath", "WaterRising", "PROTECT_UNTIL", "Your profile, blessings, rewards and items.",
        "New quests every day",
    }) do
        if string.find(src, needle, 1, true) then
            print("--- match: " .. needle .. " ---")
            print(excerpt(src, needle, 520))
        end
    end
end
