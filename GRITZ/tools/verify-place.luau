--[[
verify-place.luau — prints the numbers that prove a .rbxl is the real Survive On Pillars game.

Run with a command-line Luau runtime that has a Roblox place-file library, e.g.:
    lune run verify-place.luau path/to/place.rbxl
Optionally compare against the version you started from:
    lune run verify-place.luau candidate.rbxl pre-v567.rbxl

Expected for v567 (2026-10-30):
    bytes            ~31,580,000 (about 31 MB)
    scripts          1263
    kitrigs          17
    textured_mesh    374   (110 of them inside KitRigs)
    textured_decal   9
    textured_beam    20
If scripts, kitrigs or any textured_* count drops, DO NOT PUBLISH.
]]
local fs = require("@lune/fs")
local roblox = require("@lune/roblox")
local process = require("@lune/process")

local function hasTex(d)
	local ok, v = pcall(function() return d.TextureContent end)
	if not ok or v == nil then return false end
	local s = tostring(v)
	return string.find(s, "Uri=") ~= nil
end

local function measure(path)
	local bytes = fs.readFile(path)
	local game = roblox.deserializePlace(bytes)
	local m = { bytes = #bytes, scripts = 0, kitrigs = 0, textured_mesh = 0, textured_mesh_rigs = 0,
		textured_decal = 0, textured_beam = 0, services = {} }
	local ss = game:FindFirstChild("ServerStorage")
	local rigs = ss and ss:FindFirstChild("KitRigs")
	if rigs then m.kitrigs = #rigs:GetChildren() end
	for _, d in game:GetDescendants() do
		if d:IsA("LuaSourceContainer") then m.scripts += 1 end
		if d.ClassName == "MeshPart" and hasTex(d) then
			m.textured_mesh += 1
			if rigs and d:IsDescendantOf(rigs) then m.textured_mesh_rigs += 1 end
		elseif d.ClassName == "Decal" and hasTex(d) then
			m.textured_decal += 1
		elseif d.ClassName == "Beam" and hasTex(d) then
			m.textured_beam += 1
		end
	end
	for _, c in game:GetChildren() do
		m.services[c.Name] = #c:GetDescendants()
	end
	return m
end

local a = measure(process.args[1])
local keys = { "bytes", "scripts", "kitrigs", "textured_mesh", "textured_mesh_rigs", "textured_decal", "textured_beam" }
print("file", process.args[1])
for _, k in keys do print(string.format("  %-20s %d", k, a[k])) end
for _, s in { "Workspace", "ServerScriptService", "ReplicatedStorage", "StarterGui", "StarterPlayer", "ServerStorage" } do
	print(string.format("  objects in %-20s %d", s, a.services[s] or 0))
end

local bad = a.scripts < 1263 or a.kitrigs < 17 or a.textured_mesh < 374 or a.bytes < 20000000
if process.args[2] then
	local b = measure(process.args[2])
	print("compared with", process.args[2])
	for _, k in keys do
		local diff = a[k] - b[k]
		print(string.format("  %-20s %d -> %d (%+d)", k, b[k], a[k], diff))
		if k ~= "bytes" and diff < 0 then bad = true end
	end
end
print(bad and "RESULT: NOT SAFE TO PUBLISH (something is missing; see above)" or "RESULT: looks like the full game")
