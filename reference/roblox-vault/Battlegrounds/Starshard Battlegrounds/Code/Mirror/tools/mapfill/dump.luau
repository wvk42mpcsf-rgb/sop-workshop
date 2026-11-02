-- Dev tool (not part of the game or check.sh): builds the REAL Neon Nexus map with WorldService on the fake Roblox
-- from tests/runtime/harness and writes every BasePart to JSON for the top-down render and coverage numbers.
-- Run from the repo root: rojo sourcemap default.project.json -o sourcemap.json && lune run tools/mapfill/dump.luau <out.json>
local fs = require("@lune/fs")
local process = require("@lune/process")
local serde = require("@lune/serde")
local World = require("../../tests/runtime/harness/World")

local world = World.new()
local WorldService = world.require("ServerScriptService.Server.Services.WorldService")
WorldService.start()
local out = {}
for _, item in world.workspace.StarshardCity:GetDescendants() do
	if item:IsA("BasePart") then
		local cf = item.CFrame
		local rx, ry, rz = cf:ToEulerAnglesXYZ()
		local x, y, z, r00, r01, r02, r10, r11, r12, r20, r21, r22 = cf:GetComponents()
		table.insert(out, {
			name = item.Name,
			path = item:GetFullName(),
			class = item.ClassName,
			shape = if item.ClassName == "Part" then item.Shape.Name else item.ClassName,
			size = { item.Size.X, item.Size.Y, item.Size.Z },
			cf = { x, y, z, r00, r01, r02, r10, r11, r12, r20, r21, r22 },
			euler = { rx, ry, rz },
			collide = item.CanCollide,
			query = item.CanQuery,
			touch = item.CanTouch,
			shadow = item.CastShadow,
			anchored = item.Anchored,
			material = item.Material.Name,
			color = { item.Color.R, item.Color.G, item.Color.B },
			transparency = item.Transparency,
		})
	end
end
fs.writeFile(process.args[1] or "map-dump.json", serde.encode("json", out))
print(`{#out} parts`)
