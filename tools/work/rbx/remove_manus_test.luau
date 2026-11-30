-- One-off SOP GUI test cleanup: remove the display-only Manus Test blessing card.
-- This intentionally does not touch the catalog, roll pool, inventory, stats, abilities,
-- avatars, Index, or locked RollView.
local fs = require("@lune/fs")
local roblox = require("@lune/roblox")
local process = require("@lune/process")

local input = process.args[1]
local output = process.args[2]
assert(input and output, "usage: lune run remove_manus_test.luau <input.rbxl> <output.rbxl>")

local game = roblox.deserializePlace(fs.readFile(input))
local starterGui = game:FindFirstChild("StarterGui")
local blessingsGui = starterGui and starterGui:FindFirstChild("BlessingsGUI")
local view = blessingsGui and blessingsGui:FindFirstChild("BlessingsView")
assert(view and view:IsA("LocalScript"), "active StarterGui.BlessingsGUI.BlessingsView LocalScript not found")
assert(view.Disabled ~= true, "BlessingsView is disabled; refusing to edit an archive copy")

local source = view.Source
assert(string.find(source, "Manus Test", 1, true), "Manus Test is not present; refusing a no-op cleanup")
local pattern = '\n%s*%{name="Manus Test", rarity="COMMON", desc="Display%-only GUI test blessing"%},'
local patched, count = string.gsub(source, pattern, "", 1)
assert(count == 1, "could not remove exactly one Manus Test GUI entry")
assert(not string.find(patched, "Manus Test", 1, true), "Manus Test remains after removal")
view.Source = patched

fs.writeFile(output, roblox.serializePlace(game))
print("Patched exactly:", view:GetFullName())
print("Removed GUI card: Manus Test")
print("Gameplay systems changed: none")
