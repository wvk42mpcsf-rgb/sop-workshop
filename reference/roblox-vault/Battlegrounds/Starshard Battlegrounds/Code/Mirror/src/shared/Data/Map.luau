--!strict
-- Neon Nexus layout data shared by the server (WorldService builds the graybox, spawns, dummies) and the
-- client (district arrival banners). Plain numbers so Lune tests can read it. Studs; +X east, -Z north.
export type District = {
	id: string,
	name: string,
	subtitle: string,
	x: number,
	z: number,
	radius: number,
	color: { number }, -- 0..255 trim/neon color
}

export type Point = { x: number, y: number, z: number }

export type DummyPad = {
	x: number,
	z: number,
	mode: "Standing" | "Blocking" | "Parry" | "Moving",
	label: string,
}

local Map = {}

Map.size = 640 -- the playable square
Map.groundY = 0

Map.districts = table.freeze({
	{
		id = "Plaza",
		name = "Starshard Spire",
		subtitle = "The glowing heart of Neon Nexus",
		x = 0,
		z = 0,
		radius = 70,
		color = { 190, 120, 255 },
	},
	{
		id = "Skyline",
		name = "Skyline District",
		subtitle = "Rooftops, billboards and long sightlines",
		x = -190,
		z = -40,
		radius = 120,
		color = { 70, 200, 255 },
	},
	{
		id = "Atomic",
		name = "Atomic District",
		subtitle = "Bubbling labs and humming reactors",
		x = 190,
		z = -40,
		radius = 120,
		color = { 120, 255, 140 },
	},
	{
		id = "Academy",
		name = "Hero Academy",
		subtitle = "Courtyards, columns and a big clock",
		x = 0,
		z = -210,
		radius = 110,
		color = { 255, 200, 80 },
	},
	{
		id = "Grove",
		name = "Training Grove",
		subtitle = "Practice on dummies. No KOs count here.",
		x = 0,
		z = 200,
		radius = 105,
		color = { 255, 140, 200 },
	},
} :: { District })

-- Respawn points spread around the plaza ring and the districts so nobody spawns into a fight.
Map.spawnPoints = table.freeze({
	{ x = 0, y = 4, z = 95 },
	{ x = 0, y = 4, z = -95 },
	{ x = 95, y = 4, z = 0 },
	{ x = -95, y = 4, z = 0 },
	{ x = -190, y = 4, z = 60 },
	{ x = 190, y = 4, z = 60 },
	{ x = -60, y = 4, z = -210 },
	{ x = 60, y = 4, z = -210 },
} :: { Point })

-- Where new players appear (in the Grove so they can practice first).
Map.firstSpawn = table.freeze({ x = 0, y = 4, z = 255 } :: Point)

Map.dummyPads = table.freeze({
	{ x = -48, z = 180, mode = "Standing", label = "Standing Dummy" },
	{ x = -16, z = 170, mode = "Blocking", label = "Blocking Dummy" },
	{ x = 16, z = 170, mode = "Parry", label = "Parry Dummy" },
	{ x = 48, z = 180, mode = "Moving", label = "Strafing Dummy" },
} :: { DummyPad })

-- Map fill (roblox-dev/map-fill): one open fight circle per district (>= 60 studs across) that cover never enters.
-- The Plaza's sits on the south-east diagonal past the benches and entrance posts (it spills onto the ring
-- street, which is open anyway); Atomic's is south of the dome.
export type Circle = { district: string, x: number, z: number, radius: number }
Map.fightCircles = table.freeze({
	{ district = "Plaza", x = 56, z = 41, radius = 31 },
	{ district = "Skyline", x = -190, z = -40, radius = 31 },
	{ district = "Atomic", x = 190, z = 25, radius = 31 },
	{ district = "Academy", x = 0, z = -188, radius = 31 },
	{ district = "Grove", x = 0, z = 205, radius = 31 },
} :: { Circle })

-- Fill clearances (studs). Cover keeps off the spoke roads and the street ring so dash-chases stay open, away
-- from every spawn, and well away from the training dummies (the Grove stays flat for practice).
Map.fillRules = table.freeze({
	roadClear = 13, -- from each spoke road's centre line (roads are 24 wide)
	ringInner = 77, -- the plaza street ring (tiles at r 75..99) stays clear between these radii
	ringOuter = 97,
	spawnClear = 14,
	dummyClear = 30,
	fightMargin = 2,
	minGap = 5, -- two cover pieces either touch or leave a walkable gap (no wedge slots for knockback)
	edgeBand = 16, -- the outer band reserved for the edge facades and containers
	chestHeight = 3.25, -- "cover" = solid at this height (above the 3-stud plaza tiers and curbs)
})

-- Which district a point is in (nearest center within its radius), or nil out in the streets.
function Map.districtAt(x: number, z: number): District?
	local best: District? = nil
	local bestDistance = math.huge
	for _, district in Map.districts do
		local dx, dz = x - district.x, z - district.z
		local distance = math.sqrt(dx * dx + dz * dz)
		if distance <= district.radius and distance < bestDistance then
			best, bestDistance = district, distance
		end
	end
	return best
end

-- The Grove is a no-KO-reward zone.
function Map.isTrainingZone(x: number, z: number): boolean
	local district = Map.districtAt(x, z)
	return district ~= nil and district.id == "Grove"
end

return table.freeze(Map)
