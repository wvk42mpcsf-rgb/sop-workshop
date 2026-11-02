-- Neon Nexus "fill the city" pass (roblox-dev/map-fill): the generated cover layout in src/shared/Data/MapFill.
-- Pure data checks; tests/runtime/mapfill.scenario.luau checks the built map (coverage, flags, streaming).
local Map = require("../src/shared/Data/Map")
local MapFill = require("../src/shared/Data/MapFill")
local expect = require("./lib/expect")

local rules = Map.fillRules
local layout = MapFill.layout
local PART_BUDGET = 650

local function solidLow(part): boolean
	local low = MapFill.yRange(part)
	return not part.decor and low < 10
end

local function nearestPoint(x: number, z: number, part): number
	return MapFill.pointDistance({ x = x, z = z }, MapFill.footprint(part))
end

local cases = {}

cases["map fill: build is deterministic (same seed, same parts in the same order)"] = function()
	local again = MapFill.build()
	expect.equal(#again.parts, #layout.parts, "part count")
	expect.equal(#again.placements, #layout.placements, "placement count")
	for i, part in layout.parts do
		local other = again.parts[i]
		expect.equal(other.prefab, part.prefab, `part {i} prefab`)
		for k = 1, 3 do
			expect.equal(other.position[k], part.position[k], `part {i} position`)
			expect.equal(other.size[k], part.size[k], `part {i} size`)
		end
		for k = 1, 9 do
			expect.equal(other.rotation[k], part.rotation[k], `part {i} rotation`)
		end
	end
	-- A different seed moves the street clusters (the seed is really used).
	local other = MapFill.build(MapFill.SEED + 1)
	local moved = false
	for i, placement in other.placements do
		local mine = layout.placements[i]
		if not mine or mine.x ~= placement.x or mine.z ~= placement.z then
			moved = true
			break
		end
	end
	expect.truthy(moved, "another seed should give another street layout")
end

cases["map fill: part budget stays modest (<= 650 added parts)"] = function()
	expect.truthy(#layout.parts > 300, `suspiciously few fill parts: {#layout.parts}`)
	expect.truthy(#layout.parts <= PART_BUDGET, `fill adds {#layout.parts} parts, budget {PART_BUDGET}`)
end

cases["map fill: every part is inside the 640-stud map"] = function()
	local half = Map.size / 2
	for _, part in layout.parts do
		for _, p in MapFill.footprint(part) do
			expect.truthy(
				math.abs(p.x) <= half + 1e-6 and math.abs(p.z) <= half + 1e-6,
				`{part.prefab} pokes out of bounds at ({p.x}, {p.z})`
			)
		end
		-- tilted pieces (the leaning tower) bury a corner in the 8-deep ground slab; nothing may dig past it
		local low = MapFill.yRange(part)
		expect.truthy(low >= -6, `{part.prefab} sinks through the ground slab ({low})`)
	end
end

cases["map fill: every district keeps an open fight circle at least 60 studs across"] = function()
	expect.equal(#Map.fightCircles, #Map.districts, "one fight circle per district")
	for _, circle in Map.fightCircles do
		expect.truthy(circle.radius * 2 >= 60, `{circle.district} circle is {circle.radius * 2} across`)
		for _, part in layout.parts do
			if solidLow(part) then
				local d = nearestPoint(circle.x, circle.z, part)
				expect.truthy(d >= circle.radius, `{part.prefab} intrudes {circle.district}'s fight circle ({d})`)
			end
		end
	end
end

cases["map fill: spawns, the first spawn and the training dummies stay clear"] = function()
	for _, part in layout.parts do
		if solidLow(part) then
			for _, spawn in Map.spawnPoints do
				expect.truthy(nearestPoint(spawn.x, spawn.z, part) >= rules.spawnClear, `{part.prefab} by a spawn`)
			end
			expect.truthy(
				nearestPoint(Map.firstSpawn.x, Map.firstSpawn.z, part) >= rules.spawnClear,
				`{part.prefab} by the first spawn`
			)
			for _, pad in Map.dummyPads do
				expect.truthy(nearestPoint(pad.x, pad.z, part) >= rules.dummyClear, `{part.prefab} by a dummy`)
			end
		end
	end
end

cases["map fill: spoke roads and the street ring stay open (rush lanes)"] = function()
	for _, part in layout.parts do
		if solidLow(part) then
			local foot = MapFill.footprint(part)
			for _, district in Map.districts do
				if district.id ~= "Plaza" then
					local d = MapFill.segmentPolygonDistance({ x = 0, z = 0 }, { x = district.x, z = district.z }, foot)
					expect.truthy(d >= rules.roadClear, `{part.prefab} on the {district.id} road ({d})`)
				end
			end
			for _, p in foot do
				local r = math.sqrt(p.x * p.x + p.z * p.z)
				expect.truthy(r <= rules.ringInner or r >= rules.ringOuter, `{part.prefab} on the ring ({r})`)
			end
		end
	end
end

cases["map fill: no hand-placed piece was silently dropped"] = function()
	local rejects = MapFill.handRejects(layout)
	expect.equal(#rejects, 0, `hand-placed pieces refused: {table.concat(rejects, "; ")}`)
end

cases["map fill: one landmark per district (Plaza's crystal lives in WorldService)"] = function()
	local count: { [string]: number } = {}
	for _, placement in layout.placements do
		if placement.kind == "Landmark" then
			count[placement.group] = (count[placement.group] or 0) + 1
		end
	end
	for _, district in Map.districts do
		if district.id ~= "Plaza" then
			expect.equal(count[district.id], 1, `{district.id} landmarks`)
		end
	end
	expect.equal(count.Plaza, nil, "Plaza's landmark is the WorldService crystal")
end

cases["map fill: Skyline and Academy have climbable 20-30 stud rooftops with a ramp"] = function()
	local roofs: { [string]: number } = {}
	for index, placement in layout.placements do
		if placement.kind == "Rooftop" then
			roofs[placement.group] = (roofs[placement.group] or 0) + 1
			local top, ramp = 0, false
			for _, part in layout.parts do
				if part.placement == index and not part.decor then
					local _, high = MapFill.yRange(part)
					top = math.max(top, high)
					ramp = ramp or part.shape == "Wedge"
				end
			end
			expect.truthy(top >= 20 and top <= 30, `{placement.prefab} top is {top}`)
			expect.truthy(ramp, `{placement.prefab} has no rubble ramp`)
		end
	end
	expect.truthy((roofs.Skyline or 0) >= 1, "Skyline rooftop")
	expect.truthy((roofs.Academy or 0) >= 1, "Academy rooftop")
end

cases["map fill: street cover comes in clusters every 40-60 studs"] = function()
	local clusters = layout.clusters
	expect.truthy(#clusters >= 40, `only {#clusters} street clusters`)
	local good = 0
	for i, a in clusters do
		local best = math.huge
		for j, b in clusters do
			if i ~= j then
				best = math.min(best, math.sqrt((a.x - b.x) ^ 2 + (a.z - b.z) ^ 2))
			end
		end
		if best >= 34 and best <= 66 then
			good += 1
		end
	end
	expect.truthy(good / #clusters >= 0.8, `{good}/{#clusters} clusters have a neighbour 34-66 studs away`)
end

cases["map fill: the ±320 edges are lined with facades and container stacks"] = function()
	local half = Map.size / 2
	local sides = { N = 0, S = 0, E = 0, W = 0 }
	for _, placement in layout.placements do
		if placement.kind == "Edge" then
			if placement.z < -half + 30 then
				sides.N += 1
			elseif placement.z > half - 30 then
				sides.S += 1
			elseif placement.x > half - 30 then
				sides.E += 1
			elseif placement.x < -half + 30 then
				sides.W += 1
			end
		end
	end
	for side, n in sides do
		expect.truthy(n >= 8, `{side} edge has only {n} pieces`)
	end
end

cases["map fill: decor flags, kit hooks and kid-safe paints"] = function()
	for id, prefab in MapFill.PREFABS do
		expect.truthy(type(prefab.kitHook) == "string" and #prefab.kitHook > 0, `{id} has no kit hook`)
	end
	for _, part in layout.parts do
		if part.paint ~= "accent" and part.paint ~= "body" then
			local paint = MapFill.PAINTS[part.paint]
			expect.truthy(paint, `{part.prefab} uses unknown paint {part.paint}`)
			expect.truthy(paint.material ~= "Neon", `{part.prefab} is Neon`)
			local rgb = paint.rgb
			expect.truthy(rgb[1] + rgb[2] + rgb[3] >= 90, `{part.prefab} paint {part.paint} is near-black`)
		end
	end
end

return cases
