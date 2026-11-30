-- Survive On Pillars: item-arrival identity feedback.
-- Client-only: enables the existing NEW ITEM!/gift-hop/flash layer; server deadline and cadence are untouched.
local fs = require("@lune/fs")
local roblox = require("@lune/roblox")
local process = require("@lune/process")

local input = process.args[1]
local output = process.args[2]
assert(input and output, "usage: lune run apply_item_arrival_feedback.luau <input.rbxl> <output.rbxl>")

local game = roblox.deserializePlace(fs.readFile(input))
local node = game
for part in string.gmatch("StarterPlayer.StarterCharacterScripts.BackpackUI", "[^%.]+") do node = node and node:FindFirstChild(part) end
assert(node and node:IsA("LocalScript"), "missing exact BackpackUI LocalScript")
assert(node.Disabled ~= true, "BackpackUI is disabled")

local old = 'niState.popAt = -100 -- v265 (the owner: getting an item shows NOTHING): no "NEW ITEM!" flash, the countdown just restarts'
local new = 'niState.popAt = calmFx() and -100 or now -- item arrival cue: NEW ITEM! flash is enabled unless visual effects are reduced'
local src = node.Source
local firstAt, firstEnd = string.find(src, old, 1, true)
assert(firstAt, "item-arrival branches expected exactly two live anchors, got 0")
local secondAt, secondEnd = string.find(src, old, firstEnd + 1, true)
assert(secondAt, "item-arrival branches expected exactly two live anchors, got 1")
assert(not string.find(src, old, secondEnd + 1, true), "item-arrival branches expected exactly two live anchors, got at least 3")
src = string.sub(src, 1, secondAt - 1) .. new .. string.sub(src, secondEnd + 1)
src = string.sub(src, 1, firstAt - 1) .. new .. string.sub(src, firstEnd + 1)
node.Source = src

assert(string.find(node.Source, "calmFx() and -100 or now", 1, true), "item-arrival feedback anchor missing")
fs.writeFile(output, roblox.serializePlace(game))
print("Enabled existing item-arrival NEW ITEM!/flash/gift-hop feedback in normal visual mode")
print("Protected: server deadline, 10-second cadence, item grants, cap, odds, damage, movement, economy, rewards, saves")
