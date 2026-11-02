-- Dev tool: writes the fill layout overlay (fight circles, spawns, clusters, landmarks) for render.py.
-- lune run tools/mapfill/layout.luau <out.json>
local fs = require("@lune/fs")
local process = require("@lune/process")
local serde = require("@lune/serde")
local Map = require("../../src/shared/Data/Map")
local MapFill = require("../../src/shared/Data/MapFill")

local spawns = {}
for _, s in Map.spawnPoints do
	table.insert(spawns, { x = s.x, z = s.z })
end
table.insert(spawns, { x = Map.firstSpawn.x, z = Map.firstSpawn.z })
local landmarks = { { x = 0, z = -12, label = "Starshard crystal" } }
local names = {
	leaningTower = "Leaning tower",
	coolingTower = "Cooling tower",
	clockCrown = "Stopped clock",
	bigTree = "Big tree",
}
local rooftops = {}
for _, p in MapFill.layout.placements do
	if names[p.prefab] then
		table.insert(landmarks, { x = p.x, z = p.z, label = names[p.prefab] })
	elseif p.kind == "Rooftop" then
		table.insert(rooftops, { x = p.x, z = p.z })
	end
end
local fights = {}
for _, f in Map.fightCircles do
	table.insert(fights, { x = f.x, z = f.z, radius = f.radius })
end
fs.writeFile(
	process.args[1] or "layout.json",
	serde.encode("json", {
		fightCircles = fights,
		spawns = spawns,
		clusters = MapFill.layout.clusters,
		landmarks = landmarks,
		rooftops = rooftops,
	})
)
