-- One-off SOP GUI test patch: add a display-only, locked blessing card.
-- This intentionally does not touch the catalog, roll pool, inventory, stats, abilities,
-- avatars, Index, or locked RollView.
local fs = require("@lune/fs")
local roblox = require("@lune/roblox")
local process = require("@lune/process")

local input = process.args[1]
local output = process.args[2]
assert(input and output, "usage: lune run apply_manus_test.luau <input.rbxl> <output.rbxl>")

local game = roblox.deserializePlace(fs.readFile(input))
local starterGui = game:FindFirstChild("StarterGui")
local blessingsGui = starterGui and starterGui:FindFirstChild("BlessingsGUI")
local view = blessingsGui and blessingsGui:FindFirstChild("BlessingsView")
assert(view and view:IsA("LocalScript"), "active StarterGui.BlessingsGUI.BlessingsView LocalScript not found")
assert(view.Disabled ~= true, "BlessingsView is disabled; refusing to edit an archive copy")

local source = view.Source
assert(not string.find(source, "Manus Test", 1, true), "Manus Test is already present; refusing a duplicate patch")

local chronos = string.find(source, 'name="Chronos", rarity="CELESTIAL", desc="Freeze time for everyone else for 7 s"', 1, true)
assert(chronos, "could not find the expected v1405 blessing-list anchor")
local lineEnd = string.find(source, "\n", chronos, true)
assert(lineEnd, "Chronos entry has no line ending")
local insertion = '\t{name="Manus Test", rarity="COMMON", desc="Display-only GUI test blessing"},\n'
local patched = string.sub(source, 1, lineEnd) .. insertion .. string.sub(source, lineEnd + 1)
view.Source = patched

fs.writeFile(output, roblox.serializePlace(game))
print("Patched exactly:", view:GetFullName())
print("Added GUI card: Manus Test")
print("Gameplay systems changed: none")
