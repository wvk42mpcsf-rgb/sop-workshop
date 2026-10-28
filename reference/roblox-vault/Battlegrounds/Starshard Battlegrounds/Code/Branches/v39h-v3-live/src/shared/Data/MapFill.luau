--!strict
-- Map fill pass (roblox-dev/map-fill): cover clusters, edge facades, district landmarks and rubble-ramp rooftops for
-- Neon Nexus, as plain data. Keep 640 x 640 and fill it (Visual Direction/Map Size Comparison + Map Polish Ideas,
-- 2026-10-22): chest-height cover goes from ~4% to ~12-15% of the floor, with an open fight circle per district.
--
-- Everything is built from a small set of reusable primitive prefabs (Parts and WedgeParts). Each prefab names a
-- `kitHook`: the free kit piece (Roblox city packs / Quaternius CC0) that can replace it once Lead Dev inserts or
-- uploads the kits in Studio. WorldService tags every prefab Model with the attributes `Prefab` and `KitHook`; to
-- swap, drop the kit mesh into the Model at the same pivot and keep the collidable footprint (MapFill.spec checks
-- the footprints, so re-run ./check.sh after any change here).
--
-- Deterministic: a fixed-seed integer LCG, no Random and no clock, so the server, the tests and the top-down
-- render all see the same placements. Units are studs; +X east, -Z north; yaw in degrees about +Y.
local Map = require("./Map")

export type Shape = "Block" | "Wedge" | "Cylinder" | "Ball"

-- A prefab piece in prefab space (origin on the ground). `rot` is degrees, applied like CFrame.Angles(x, y, z).
-- Cylinders run along their local X like Roblox's. Wedges rise toward local +Z like Roblox's WedgePart.
export type PrefabPart = {
	shape: Shape,
	size: { number },
	pos: { number },
	rot: { number }?,
	paint: string,
	decor: boolean?, -- no collision, no queries, no touch, no shadow
	steam: boolean?, -- a slow, low-rate steam emitter (cooling tower)
}

export type Prefab = {
	id: string,
	kitHook: string,
	parts: { PrefabPart },
}

export type Kind = "Landmark" | "Rooftop" | "District" | "Street" | "Edge"

export type Placement = {
	prefab: string,
	x: number,
	y: number,
	z: number,
	yaw: number,
	group: string, -- streaming group / folder: a district id, "Streets" or "Edge"
	kind: Kind,
	tint: string?, -- replaces the prefab's "body" paint (car colours)
	cluster: number?, -- street cluster index
}

-- A resolved world-space part. rotation is the row-major 3x3 matrix (CFrame.new(x, y, z, r00, ..., r22) order).
export type WorldPart = {
	placement: number,
	prefab: string,
	group: string,
	kind: Kind,
	shape: Shape,
	size: { number },
	position: { number },
	rotation: { number },
	paint: string,
	decor: boolean,
	small: boolean, -- CastShadow off
	steam: boolean,
}

export type Point2 = { x: number, z: number }

local MapFill = {}

MapFill.SEED = 20261023

-- RGB 0..255 and a stock material (no MaterialVariants or uploads yet). Nothing near-black, no Neon. Collidable
-- fill parts keep SmoothPlastic's physical properties (WorldService) so footing and friction match v0.14.
-- "accent" is the district's Config.WorldPalette trim at ~60% over concrete (paint, not glow). graphics-r1: the world
-- is concrete, rust, steel and warm dust only (no green, teal or blue paints).
MapFill.PAINTS = table.freeze({
	concrete = { rgb = { 152, 146, 138 }, material = "Concrete" },
	concreteDark = { rgb = { 122, 117, 112 }, material = "Concrete" },
	rubble = { rgb = { 140, 132, 122 }, material = "Slate" },
	asphalt = { rgb = { 106, 102, 100 }, material = "Asphalt" },
	steel = { rgb = { 126, 132, 140 }, material = "Metal" },
	rust = { rgb = { 150, 98, 72 }, material = "CorrodedMetal" },
	hazard = { rgb = { 206, 172, 74 }, material = "SmoothPlastic" },
	white = { rgb = { 212, 208, 200 }, material = "SmoothPlastic" },
	tire = { rgb = { 92, 90, 94 }, material = "SmoothPlastic" },
	window = { rgb = { 150, 170, 184 }, material = "Glass" },
	bark = { rgb = { 114, 88, 74 }, material = "Wood" },
	scrub = { rgb = { 138, 122, 92 }, material = "Ground" }, -- dry hedge scrub (was green leaf)
	steamTower = { rgb = { 176, 172, 166 }, material = "Concrete" },
	carRed = { rgb = { 164, 86, 74 }, material = "SmoothPlastic" },
	carSteel = { rgb = { 110, 118, 128 }, material = "SmoothPlastic" },
	carCream = { rgb = { 204, 192, 160 }, material = "SmoothPlastic" },
	carDust = { rgb = { 176, 150, 112 }, material = "SmoothPlastic" },
	containerRed = { rgb = { 156, 84, 70 }, material = "Metal" },
	containerSteel = { rgb = { 96, 106, 116 }, material = "Metal" },
	containerRust = { rgb = { 128, 92, 70 }, material = "CorrodedMetal" },
	containerOrange = { rgb = { 186, 120, 64 }, material = "Metal" },
} :: { [string]: { rgb: { number }, material: string } })

local CAR_TINTS = { "carRed", "carSteel", "carCream", "carDust" }
local CONTAINER_TINTS = { "containerRed", "containerSteel", "containerRust", "containerOrange" }

-- ───────── prefabs ─────────

local function piece(
	shape: Shape,
	size: { number },
	pos: { number },
	paint: string,
	rot: { number }?,
	decor: boolean?
): PrefabPart
	return { shape = shape, size = size, pos = pos, rot = rot, paint = paint, decor = decor }
end

local PREFABS: { [string]: Prefab } = {}
local function prefab(id: string, kitHook: string, parts: { PrefabPart })
	PREFABS[id] = { id = id, kitHook = kitHook, parts = parts }
end

-- Street cover (chest to head high, 4-9 studs). Few parts each: the kit meshes bring the detail later.
prefab("barrier", "CityPropsPack/ConcreteBarrier", {
	piece("Block", { 12, 4.2, 2.8 }, { 0, 2.1, 0 }, "concrete"),
	piece("Block", { 12.1, 0.5, 2.9 }, { 0, 3.2, 0 }, "hazard", nil, true),
})
prefab("car", "QuaterniusDowntownCity/CarHatchback", {
	piece("Block", { 12, 3, 6 }, { 0, 2, 0 }, "body"),
	piece("Block", { 6.5, 2.4, 5.6 }, { -0.5, 4.7, 0 }, "window"),
	piece("Cylinder", { 6.4, 2.6, 2.6 }, { 3.8, 1.3, 0 }, "tire", { 0, 90, 0 }, true),
	piece("Cylinder", { 6.4, 2.6, 2.6 }, { -3.8, 1.3, 0 }, "tire", { 0, 90, 0 }, true),
})
prefab("bus", "QuaterniusDowntownCity/BusWrecked", {
	piece("Block", { 26, 8, 7.5 }, { 0, 5, 0 }, "body", { 0, 0, 4 }),
	piece("Block", { 22, 2, 7.7 }, { 1, 7, 0 }, "window", { 0, 0, 4 }, true),
	piece("Cylinder", { 8, 3, 3 }, { -8, 1.5, 0 }, "tire", { 0, 90, 0 }, true),
})
prefab("slab", "QuaterniusModularRuins/BrokenFloorSlab", {
	piece("Block", { 16, 1.8, 10 }, { 0, 3, 0 }, "concrete", { 0, 0, 18 }),
	piece("Block", { 5, 4.4, 5 }, { 5.5, 2.2, 2 }, "rubble", { 0, 25, 0 }),
})
prefab("rubble", "QuaterniusModularRuins/RubblePile", {
	piece("Block", { 9, 4.4, 8 }, { 0, 2.2, 0 }, "rubble", { 0, 15, 0 }),
	piece("Wedge", { 8, 3, 4 }, { -6.2, 1.5, 0.6 }, "rubble", { 0, 90, 0 }),
})
prefab("container", "QuaterniusPostApocalypse/ShippingContainer", {
	piece("Block", { 20, 8.6, 8 }, { 0, 4.3, 0 }, "body"),
	piece("Block", { 0.6, 8.8, 8.3 }, { -7, 4.3, 0 }, "steel", nil, true),
})
prefab("spools", "QuaterniusPostApocalypse/CableSpool", {
	piece("Cylinder", { 4, 8, 8 }, { 0, 4, 0 }, "bark"),
	piece("Cylinder", { 4, 7, 7 }, { 0.6, 3.5, 10 }, "bark", { 0, 20, 0 }),
})

-- Edge lining. Local +Z is the boundary side: the back face sits on z = 0, so placing the origin on the +/-320 line
-- leaves no gap behind it (no wedge slot between the cover and the invisible wall).
prefab("facade", "RobloxModularBuildingKit/FacadeBroken", {
	piece("Block", { 40, 26, 6 }, { 0, 13, -3 }, "concreteDark"),
	piece("Block", { 16, 8, 6 }, { -8, 29, -3 }, "concrete", { 0, 0, 10 }, true),
	piece("Wedge", { 40, 5, 8 }, { 0, 2.5, -10 }, "rubble"),
})
prefab("facadeLow", "RobloxModularBuildingKit/FacadeBrokenLow", {
	piece("Block", { 32, 18, 6 }, { 0, 9, -3 }, "concrete"),
	piece("Block", { 32.2, 1.2, 6.2 }, { 0, 7, -3.1 }, "accent", nil, true),
	piece("Wedge", { 32, 4.5, 7 }, { 0, 2.25, -9.5 }, "rubble"),
})
prefab("containerStack", "QuaterniusPostApocalypse/ContainerStack", {
	piece("Block", { 20, 8.6, 8 }, { 0, 4.3, -4 }, "body"),
	piece("Block", { 19, 8.6, 7.6 }, { 0.4, 12.9, -3.9 }, "steel"),
})

-- Landmarks (one per district; the Plaza's Starshard crystal is rebuilt in WorldService's plaza as Glass + light).
-- Skyline: a collapsed office tower leaning ~9 degrees toward local +X (onto its neighbours).
local LEAN = 9
local leanRad = math.rad(LEAN)
local function leanAt(h: number): { number }
	-- a point on the tower axis `h` studs above its centre, for the tilted window bands
	return { math.sin(leanRad) * h, 58 + math.cos(leanRad) * h, 0 }
end
do
	local parts = {
		piece("Block", { 24, 120, 24 }, { 0, 58, 0 }, "concreteDark", { 0, 0, -LEAN }),
		piece("Block", { 14, 10, 18 }, { leanAt(64)[1] - 3, leanAt(64)[2], 0 }, "concrete", { 0, 0, -LEAN - 14 }, true),
	}
	for _, h in { -30, -6, 18, 42 } do
		table.insert(parts, piece("Block", { 24.6, 1.4, 24.6 }, leanAt(h), "accent", { 0, 0, -LEAN }, true))
	end
	prefab("leaningTower", "RobloxModularBuildingKit/OfficeTowerCollapsed", parts)
end
-- Atomic: substation cooling towers (stacked cylinders = a waisted hyperboloid). The big one steams.
local function coolingTower(id: string, radii: { number }, steam: boolean)
	local parts: { PrefabPart } = {}
	local y = 0
	for index, radius in radii do
		local height = 12
		table.insert(
			parts,
			piece("Cylinder", { height, radius * 2, radius * 2 }, { 0, y + height / 2, 0 }, "steamTower", { 0, 0, 90 })
		)
		y += height
		if index == #radii then
			local rim = piece(
				"Cylinder",
				{ 1.2, radius * 2 + 1, radius * 2 + 1 },
				{ 0, y + 0.6, 0 },
				"hazard",
				{ 0, 0, 90 },
				true
			)
			rim.steam = steam
			table.insert(parts, rim)
		end
	end
	table.insert(parts, piece("Block", { 1, 30, radii[2] * 2 + 0.6 }, { 0, 22, 0 }, "concreteDark", nil, true))
	prefab(id, "QuaterniusPostApocalypse/CoolingTower", parts)
end
coolingTower("coolingTower", { 18, 15.5, 14, 15 }, true)
coolingTower("coolingTowerSmall", { 13, 11, 10 }, false)
-- Academy: crown for the existing stopped clock tower (61 studs) plus its fallen face panel. Origin = tower axis.
prefab("clockCrown", "RobloxModularBuildingKit/ClockTowerSpire", {
	piece("Block", { 13, 8, 13 }, { 0, 65, 0 }, "concrete", nil, true),
	piece("Block", { 9, 6, 9 }, { 0, 72, 0 }, "accent", { 0, 45, 0 }, true),
	piece("Cylinder", { 14, 2.4, 2.4 }, { 0, 82, 0 }, "steel", { 0, 0, 90 }, true),
	-- the missing face panel's dark recess on the east face, and the stopped hands' crack line
	piece("Block", { 0.6, 9, 9 }, { 8.6, 47, 0 }, "concreteDark", nil, true),
	piece("Block", { 0.3, 7, 0.4 }, { 1.5, 47, 9.3 }, "concreteDark", { 0, 0, 35 }, true),
})
-- Grove: the one big (non-ruin) tree. graphics-r1: bare and storm-broken (angled limbs, a snapped top), no leaf balls.
prefab("bigTree", "QuaterniusNature/BigOak", {
	piece("Cylinder", { 34, 9, 9 }, { 0, 17, 0 }, "bark", { 0, 0, 90 }),
	piece("Block", { 12, 3, 3 }, { 5, 1.5, 0 }, "bark", { 0, 0, 12 }, true),
	piece("Block", { 12, 3, 3 }, { -2.5, 1.5, 4.4 }, "bark", { 0, 120, 12 }, true),
	piece("Block", { 12, 3, 3 }, { -2.5, 1.5, -4.4 }, "bark", { 0, -120, 12 }, true),
	piece("Block", { 16, 2.6, 2.6 }, { 6, 27, 0 }, "bark", { 0, 0, 30 }, true),
	piece("Block", { 18, 3.4, 3.4 }, { 4, 38, 0 }, "bark", { 0, 0, 62 }, true),
	piece("Block", { 14, 2.4, 2.4 }, { -6, 30, 3 }, "bark", { 0, 150, 25 }, true),
	piece("Block", { 11, 2, 2 }, { 2, 28, -6 }, "bark", { 0, -110, 30 }, true),
	piece("Block", { 8, 1.6, 1.6 }, { 7, 43, 3 }, "bark", { 0, 40, 40 }, true),
	piece("Wedge", { 3.6, 4, 3.6 }, { 8.4, 47.4, 0 }, "bark", { 0, 0, -28 }, true),
})
prefab("fallenLog", "QuaterniusNature/FallenLog", {
	piece("Cylinder", { 18, 3.8, 3.8 }, { 0, 1.9, 0 }, "bark"),
	piece("Block", { 5, 1.4, 1.4 }, { 3, 3.6, 0.8 }, "bark", { 0, 40, 30 }, true),
})
prefab("hedge", "QuaterniusNature/HedgeLong", {
	piece("Block", { 20, 5, 5 }, { 0, 2.5, 0 }, "scrub"),
})
prefab("statueBase", "QuaterniusModularRuins/PlinthToppled", {
	piece("Block", { 10, 4, 10 }, { 0, 2, 0 }, "white"),
	piece("Block", { 5, 3.6, 9 }, { 8, 1.8, 2 }, "white", { 0, 20, 0 }),
	piece("Block", { 2.5, 2, 2.5 }, { -6.5, 1, -4 }, "white", { 0, 30, 0 }, true),
})

-- Rooftop with a rubble ramp (Skyline, Academy): a 24-stud roof with a 2-stud lip on every side and a 10-stud gap
-- where the ramp lands, so knockback can't trap anyone up there and the way down is always open. The ramp climbs
-- from local -Z (ground) to the roof's front face at z = -13 (28.6 degree slope).
local function rooftop(id: string, height: number, kitHook: string)
	local w, d = 30, 26
	local top = height
	local parts: { PrefabPart } = {
		piece("Block", { w, height, d }, { 0, height / 2, 0 }, "concreteDark"),
		piece("Block", { w, 0.4, d }, { 0, top + 0.2, 0 }, "asphalt", nil, true),
		-- lip: back and sides, then the two front pieces either side of the ramp gap
		piece("Block", { w, 2, 1.2 }, { 0, top + 1, d / 2 - 0.6 }, "concrete"),
		piece("Block", { 1.2, 2, d - 2.4 }, { w / 2 - 0.6, top + 1, 0 }, "concrete"),
		piece("Block", { 1.2, 2, d - 2.4 }, { -w / 2 + 0.6, top + 1, 0 }, "concrete"),
		piece("Block", { 10, 2, 1.2 }, { -10, top + 1, -d / 2 + 0.6 }, "concrete"),
		piece("Block", { 10, 2, 1.2 }, { 10, top + 1, -d / 2 + 0.6 }, "concrete"),
		piece("Block", { w + 0.4, 1.4, d + 0.4 }, { 0, top - 4, 0 }, "accent", nil, true),
		piece("Wedge", { 10, height, height / math.tan(math.rad(28.6)) }, {
			0,
			height / 2,
			-d / 2 - height / math.tan(math.rad(28.6)) / 2,
		}, "rubble"),
		piece("Block", { 4, 3, 5 }, { 7.4, 1.5, -d / 2 - 8 }, "rubble", { 0, 20, 0 }, true),
		piece("Block", { 3, 2.4, 4 }, { -7.2, 1.2, -d / 2 - 18 }, "concrete", { 0, -25, 6 }, true),
	}
	prefab(id, kitHook, parts)
end
rooftop("rooftop24", 24, "RobloxModularBuildingKit/LowRiseShellRamp")
rooftop("rooftop28", 28, "RobloxModularBuildingKit/LowRiseShellRamp")

MapFill.PREFABS = table.freeze(PREFABS)

-- ───────── maths (plain numbers so Lune can run it) ─────────

local function matmul(a: { number }, b: { number }): { number }
	local out = table.create(9, 0)
	for row = 0, 2 do
		for col = 0, 2 do
			local sum = 0
			for k = 0, 2 do
				sum += a[row * 3 + k + 1] * b[k * 3 + col + 1]
			end
			out[row * 3 + col + 1] = sum
		end
	end
	return out
end

local function rx(deg: number): { number }
	local c, s = math.cos(math.rad(deg)), math.sin(math.rad(deg))
	return { 1, 0, 0, 0, c, -s, 0, s, c }
end
local function ry(deg: number): { number }
	local c, s = math.cos(math.rad(deg)), math.sin(math.rad(deg))
	return { c, 0, s, 0, 1, 0, -s, 0, c }
end
local function rz(deg: number): { number }
	local c, s = math.cos(math.rad(deg)), math.sin(math.rad(deg))
	return { c, -s, 0, s, c, 0, 0, 0, 1 }
end

-- Same matrix as CFrame.Angles(x, y, z) (= Rx * Ry * Rz), degrees.
function MapFill.angles(x: number, y: number, z: number): { number }
	return matmul(matmul(rx(x), ry(y)), rz(z))
end

local function apply(m: { number }, v: { number }): { number }
	return {
		m[1] * v[1] + m[2] * v[2] + m[3] * v[3],
		m[4] * v[1] + m[5] * v[2] + m[6] * v[3],
		m[7] * v[1] + m[8] * v[2] + m[9] * v[3],
	}
end

-- World-space parts of one placement.
function MapFill.resolve(placement: Placement, index: number): { WorldPart }
	local def = PREFABS[placement.prefab]
	assert(def, `unknown prefab {placement.prefab}`)
	local yaw = ry(placement.yaw)
	local out = {}
	for _, p in def.parts do
		local r = p.rot or { 0, 0, 0 }
		local rotation = matmul(yaw, MapFill.angles(r[1], r[2], r[3]))
		local offset = apply(yaw, p.pos)
		local paint = p.paint
		if paint == "body" then
			paint = placement.tint or "concrete"
		end
		local largest = math.max(p.size[1], p.size[2], p.size[3])
		table.insert(out, {
			placement = index,
			prefab = placement.prefab,
			group = placement.group,
			kind = placement.kind,
			shape = p.shape,
			size = p.size,
			position = { placement.x + offset[1], placement.y + offset[2], placement.z + offset[3] },
			rotation = rotation,
			paint = paint,
			decor = p.decor == true,
			small = p.decor == true or largest < 6,
			steam = p.steam == true,
		})
	end
	return out
end

-- The 8 corners of a part's box.
function MapFill.corners(part: WorldPart): { { number } }
	local out = {}
	for _, sx in { -1, 1 } do
		for _, sy in { -1, 1 } do
			for _, sz in { -1, 1 } do
				local v = apply(part.rotation, { sx * part.size[1] / 2, sy * part.size[2] / 2, sz * part.size[3] / 2 })
				table.insert(out, { part.position[1] + v[1], part.position[2] + v[2], part.position[3] + v[3] })
			end
		end
	end
	return out
end

-- Lowest and highest Y of a part's box.
function MapFill.yRange(part: WorldPart): (number, number)
	local low, high = math.huge, -math.huge
	for _, c in MapFill.corners(part) do
		low, high = math.min(low, c[2]), math.max(high, c[2])
	end
	return low, high
end

local function cross(o: Point2, a: Point2, b: Point2): number
	return (a.x - o.x) * (b.z - o.z) - (a.z - o.z) * (b.x - o.x)
end

-- Convex hull (counter-clockwise in x/z) of a part's top-down shadow.
function MapFill.footprint(part: WorldPart): { Point2 }
	local points: { Point2 } = {}
	for _, c in MapFill.corners(part) do
		table.insert(points, { x = c[1], z = c[3] })
	end
	table.sort(points, function(a, b)
		return if a.x == b.x then a.z < b.z else a.x < b.x
	end)
	local hull: { Point2 } = {}
	for _, p in points do
		while #hull >= 2 and cross(hull[#hull - 1], hull[#hull], p) <= 1e-9 do
			table.remove(hull)
		end
		table.insert(hull, p)
	end
	local lower = #hull + 1
	for i = #points - 1, 1, -1 do
		local p = points[i]
		while #hull >= lower and cross(hull[#hull - 1], hull[#hull], p) <= 1e-9 do
			table.remove(hull)
		end
		table.insert(hull, p)
	end
	table.remove(hull)
	return hull
end

local function segmentDistance(p: Point2, a: Point2, b: Point2): number
	local dx, dz = b.x - a.x, b.z - a.z
	local len2 = dx * dx + dz * dz
	local t = if len2 > 0 then math.clamp(((p.x - a.x) * dx + (p.z - a.z) * dz) / len2, 0, 1) else 0
	local qx, qz = a.x + t * dx - p.x, a.z + t * dz - p.z
	return math.sqrt(qx * qx + qz * qz)
end

function MapFill.pointInPolygon(p: Point2, poly: { Point2 }): boolean
	for i = 1, #poly do
		if cross(poly[i], poly[i % #poly + 1], p) < 0 then
			return false
		end
	end
	return true
end

-- Distance from a point to a convex polygon (0 inside).
function MapFill.pointDistance(p: Point2, poly: { Point2 }): number
	if MapFill.pointInPolygon(p, poly) then
		return 0
	end
	local best = math.huge
	for i = 1, #poly do
		best = math.min(best, segmentDistance(p, poly[i], poly[i % #poly + 1]))
	end
	return best
end

-- Distance between a segment and a convex polygon (0 when they touch or cross).
function MapFill.segmentPolygonDistance(a: Point2, b: Point2, poly: { Point2 }): number
	if MapFill.pointInPolygon(a, poly) or MapFill.pointInPolygon(b, poly) then
		return 0
	end
	local best = math.huge
	for i = 1, #poly do
		local c, d = poly[i], poly[i % #poly + 1]
		local d1, d2 = cross(a, b, c), cross(a, b, d)
		local d3, d4 = cross(c, d, a), cross(c, d, b)
		if ((d1 > 0 and d2 < 0) or (d1 < 0 and d2 > 0)) and ((d3 > 0 and d4 < 0) or (d3 < 0 and d4 > 0)) then
			return 0
		end
		best = math.min(best, segmentDistance(c, a, b), segmentDistance(a, c, d), segmentDistance(b, c, d))
	end
	return best
end

-- Distance between two convex polygons (0 when they overlap or touch).
function MapFill.polygonDistance(a: { Point2 }, b: { Point2 }): number
	local best = math.huge
	for i = 1, #a do
		local d = MapFill.segmentPolygonDistance(a[i], a[i % #a + 1], b)
		if d == 0 then
			return 0
		end
		best = math.min(best, d)
	end
	if MapFill.pointInPolygon(b[1], a) then
		return 0
	end
	return best
end

-- Is world point (x, h, z) inside this part's solid? (Box, cylinder along local X, ball, Roblox wedge.)
function MapFill.contains(part: WorldPart, x: number, h: number, z: number): boolean
	local m = part.rotation
	local gx, gy, gz = x - part.position[1], h - part.position[2], z - part.position[3]
	-- local = R^T * g
	local lx = m[1] * gx + m[4] * gy + m[7] * gz
	local ly = m[2] * gx + m[5] * gy + m[8] * gz
	local lz = m[3] * gx + m[6] * gy + m[9] * gz
	local sx, sy, sz = part.size[1] / 2, part.size[2] / 2, part.size[3] / 2
	if part.shape == "Ball" then
		return lx * lx + ly * ly + lz * lz <= sx * sx
	elseif part.shape == "Cylinder" then
		local r = math.min(sy, sz)
		return math.abs(lx) <= sx and ly * ly + lz * lz <= r * r
	end
	if math.abs(lx) > sx or math.abs(ly) > sy or math.abs(lz) > sz then
		return false
	end
	if part.shape == "Wedge" then
		-- solid under the slope that rises from the front (-Z, height 0) to the back (+Z, full height)
		return (ly + sy) / (2 * sy) <= (lz + sz) / (2 * sz)
	end
	return true
end

-- ───────── layout ─────────

local rules = Map.fillRules

local function districtById(id: string): Map.District
	for _, district in Map.districts do
		if district.id == id then
			return district
		end
	end
	error(`no district {id}`)
end

local function spokes(): { { Point2 } }
	local out = {}
	for _, district in Map.districts do
		if district.id ~= "Plaza" then
			table.insert(out, { { x = 0, z = 0 }, { x = district.x, z = district.z } })
		end
	end
	return out
end
local SPOKES = spokes()

-- Hand-placed pieces, in district-local studs (x, z from the district centre), yaw in degrees.
type Local = { prefab: string, x: number, z: number, yaw: number?, y: number?, tint: string? }
local DISTRICT_PIECES: { [string]: { Local } } = {
	-- Plaza (r70): the most open space. Broken monument chunks on the top tier (y = 3) on three diagonals (the
	-- fourth holds the fight circle), plus low cover where the tiers meet the street.
	Plaza = {
		{ prefab = "rubble", x = -24, z = -30, yaw = 20, y = 3 },
		{ prefab = "slab", x = -27, z = 27, yaw = -35, y = 3 },
		{ prefab = "rubble", x = 24, z = -30, yaw = 70, y = 3 },
		{ prefab = "barrier", x = -50, z = 50, yaw = 45 },
		{ prefab = "car", x = -50.2, z = 29.0, yaw = -240, y = 1, tint = "carDust" },
		{ prefab = "car", x = -19.8, z = -54.5, yaw = 20, y = 1, tint = "carRed" },
		{ prefab = "car", x = 19.8, z = -54.5, yaw = -20, y = 1, tint = "carCream" },
		{ prefab = "barrier", x = -50, z = -50, yaw = -45 },
		{ prefab = "barrier", x = 50, z = -50, yaw = 45 },
		{ prefab = "barrier", x = -67.6, z = 18.1, yaw = -255 },
		{ prefab = "barrier", x = -29.6, z = -63.4, yaw = 25 },
		{ prefab = "barrier", x = 29.6, z = -63.4, yaw = -25 },
		{ prefab = "barrier", x = 56.3, z = -32.5, yaw = -60 },
	},
	-- Skyline (already ~15% from the towers): the leaning tower on the west edge, two rubble-ramp rooftops and a
	-- few wrecks between the towers.
	Skyline = {
		{ prefab = "leaningTower", x = -108.7, z = 0, yaw = 0 },
		{ prefab = "rooftop24", x = -10, z = -110, yaw = 0 },
		{ prefab = "rooftop28", x = -60, z = 98, yaw = 180 },
		{ prefab = "car", x = 44, z = 30, yaw = 110, tint = "carSteel" },
		{ prefab = "rubble", x = -44, z = 42, yaw = 0 },
		{ prefab = "slab", x = 42, z = -38, yaw = 60 },
		{ prefab = "barrier", x = -46, z = -36, yaw = -40 },
	},
	-- Atomic (substation yard): two cooling towers, a container maze either side of the fight circle and spools.
	Atomic = {
		{ prefab = "coolingTower", x = -82, z = -44, yaw = 0 },
		{ prefab = "coolingTowerSmall", x = 86, z = -58, yaw = 0 },
		{ prefab = "container", x = -60, z = 66, yaw = 90, tint = "containerOrange" },
		{ prefab = "container", x = -72, z = 90, yaw = 0, tint = "containerSteel" },
		{ prefab = "container", x = -46, z = 98, yaw = 20, tint = "containerRust" },
		{ prefab = "container", x = 60, z = 66, yaw = 90, tint = "containerRed" },
		{ prefab = "container", x = 74, z = 88, yaw = 0, tint = "containerRust" },
		{ prefab = "container", x = 50, z = 100, yaw = -15, tint = "containerSteel" },
		{ prefab = "spools", x = -96, z = -12, yaw = 30 },
		{ prefab = "spools", x = 100, z = 22, yaw = -20 },
		{ prefab = "barrier", x = -36, z = -86, yaw = 0 },
		{ prefab = "barrier", x = 36, z = -86, yaw = 0 },
	},
	-- Academy (courtyard duel ring): the clock tower's crown, one rubble-ramp rooftop and courtyard rubble.
	Academy = {
		{ prefab = "clockCrown", x = 64, z = -32, yaw = 0 },
		{ prefab = "rooftop24", x = -80, z = -50, yaw = 90 },
		{ prefab = "statueBase", x = 86, z = 28, yaw = 15, y = 1 },
		{ prefab = "rubble", x = -86, z = 22, yaw = 40, y = 1 },
		{ prefab = "slab", x = 64, z = 40, yaw = -20, y = 1 },
		{ prefab = "rubble", x = -64, z = 44, yaw = -30, y = 1 },
		{ prefab = "car", x = 84, z = 64, yaw = 30, tint = "carCream" },
		{ prefab = "barrier", x = -42, z = 76, yaw = 20 },
		{ prefab = "barrier", x = 42, z = 76, yaw = -20 },
	},
	-- Grove (calm park, dummies stay on clean flat ground): the big tree, fallen logs and a toppled plinth.
	Grove = {
		{ prefab = "bigTree", x = 46, z = 32, yaw = 0 },
		{ prefab = "fallenLog", x = -52, z = 44, yaw = 35 },
		{ prefab = "fallenLog", x = 86, z = 10, yaw = 20 },
		{ prefab = "statueBase", x = -46, z = 60, yaw = 10 },
		{ prefab = "fallenLog", x = -84, z = 8, yaw = -70 },
		{ prefab = "hedge", x = 62.2, z = 62.2, yaw = -135 },
		{ prefab = "hedge", x = 62.2, z = -62.2, yaw = -45 },
		{ prefab = "hedge", x = -62.2, z = -62.2, yaw = 45 },
		{ prefab = "hedge", x = 85.0, z = -22.8, yaw = -75 },
		{ prefab = "hedge", x = -85.0, z = -22.8, yaw = 75 },
		{ prefab = "statueBase", x = 32.5, z = 56.3, yaw = -20 },
	},
}

local LANDMARK_PREFABS = {
	leaningTower = true,
	coolingTower = true,
	clockCrown = true,
	bigTree = true,
}
local ROOFTOP_PREFABS = { rooftop24 = true, rooftop28 = true }

local function lcg(seed: number): () -> number
	local state = seed % 2147483647
	if state <= 0 then
		state += 2147483646
	end
	return function(): number
		state = (state * 16807) % 2147483647
		return state / 2147483647
	end
end

type Poly = { points: { Point2 }, x0: number, x1: number, z0: number, z1: number }
type Accepted = { placement: Placement, parts: { WorldPart }, polys: { Poly } }

export type Layout = {
	placements: { Placement },
	parts: { WorldPart },
	rejected: { { placement: Placement, reason: string } },
	clusters: { Point2 },
}

local function boxed(points: { Point2 }): Poly
	local x0, x1, z0, z1 = math.huge, -math.huge, math.huge, -math.huge
	for _, p in points do
		x0, x1 = math.min(x0, p.x), math.max(x1, p.x)
		z0, z1 = math.min(z0, p.z), math.max(z1, p.z)
	end
	return { points = points, x0 = x0, x1 = x1, z0 = z0, z1 = z1 }
end

-- Why a placement can't go here (nil = fine). `edge` pieces may touch each other; `street` pieces must also stay
-- out of the districts (those are hand-placed) and out of the edge band.
local function violation(parts: { WorldPart }, accepted: { Accepted }, kind: Kind): (string?, { Poly })
	local half = Map.size / 2
	local polys: { Poly } = {}
	for _, part in parts do
		local low = MapFill.yRange(part)
		local foot = MapFill.footprint(part)
		if not part.decor then
			table.insert(polys, boxed(foot))
		end
		for _, p in foot do
			if math.abs(p.x) > half + 1e-6 or math.abs(p.z) > half + 1e-6 then
				return "out of bounds", polys
			end
		end
		if low < 10 then -- decor up high (canopies, crowns) may hang over open ground
			for _, circle in Map.fightCircles do
				if MapFill.pointDistance({ x = circle.x, z = circle.z }, foot) < circle.radius + rules.fightMargin then
					return `in the {circle.district} fight circle`, polys
				end
			end
			for _, spawn in Map.spawnPoints do
				if MapFill.pointDistance({ x = spawn.x, z = spawn.z }, foot) < rules.spawnClear then
					return "too close to a spawn", polys
				end
			end
			if MapFill.pointDistance({ x = Map.firstSpawn.x, z = Map.firstSpawn.z }, foot) < rules.spawnClear then
				return "too close to the first spawn", polys
			end
			for _, pad in Map.dummyPads do
				if MapFill.pointDistance({ x = pad.x, z = pad.z }, foot) < rules.dummyClear then
					return "too close to a training dummy", polys
				end
			end
			for _, road in SPOKES do
				if MapFill.segmentPolygonDistance(road[1], road[2], foot) < rules.roadClear then
					return "on a spoke road", polys
				end
			end
			for _, p in foot do
				local r = math.sqrt(p.x * p.x + p.z * p.z)
				if r > rules.ringInner and r < rules.ringOuter then
					return "on the street ring", polys
				end
			end
		end
		if kind == "Street" then
			for _, p in foot do
				if math.abs(p.x) > half - rules.edgeBand or math.abs(p.z) > half - rules.edgeBand then
					return "in the edge band", polys
				end
				for _, district in Map.districts do
					local dx, dz = p.x - district.x, p.z - district.z
					if dx * dx + dz * dz < (district.radius + 12) ^ 2 then
						return `inside {district.id} (hand-placed there)`, polys
					end
				end
			end
		end
	end
	local gapRule = rules.minGap
	for _, other in accepted do
		local touching = kind == "Edge" and other.placement.kind == "Edge"
		for _, a in polys do
			for _, b in other.polys do
				if
					a.x0 - b.x1 < gapRule
					and b.x0 - a.x1 < gapRule
					and a.z0 - b.z1 < gapRule
					and b.z0 - a.z1 < gapRule
					and not touching
					and MapFill.polygonDistance(a.points, b.points) < gapRule
				then
					return `within {gapRule} studs of {other.placement.prefab}`, polys
				end
			end
		end
	end
	return nil, polys
end

-- A cheap centre-only test for generated street pieces before resolving any geometry.
local function streetCentreBlocked(x: number, z: number): boolean
	local half = Map.size / 2
	if math.abs(x) > half - rules.edgeBand - 4 or math.abs(z) > half - rules.edgeBand - 4 then
		return true
	end
	for _, district in Map.districts do
		local dx, dz = x - district.x, z - district.z
		if dx * dx + dz * dz < (district.radius + 14) ^ 2 then
			return true
		end
	end
	return false
end

-- Builds the whole fill layout. Pure and deterministic.
function MapFill.build(seed: number?): Layout
	local random = lcg(seed or MapFill.SEED)
	local accepted: { Accepted } = {}
	local rejected = {}
	local clusters: { Point2 } = {}

	local function try(placement: Placement): boolean
		if placement.kind == "Street" and streetCentreBlocked(placement.x, placement.z) then
			table.insert(rejected, { placement = placement, reason = "centre outside the streets" })
			return false
		end
		local parts = MapFill.resolve(placement, #accepted + 1)
		local why, polys = violation(parts, accepted, placement.kind)
		if why then
			table.insert(rejected, { placement = placement, reason = why })
			return false
		end
		table.insert(accepted, { placement = placement, parts = parts, polys = polys })
		return true
	end

	-- 1. districts: landmarks, rooftops and hand-placed cover
	for _, district in Map.districts do
		local pieces: { Local } = DISTRICT_PIECES[district.id] or {}
		for _, item in pieces do
			try({
				prefab = item.prefab,
				x = district.x + item.x,
				y = item.y or 0,
				z = district.z + item.z,
				yaw = item.yaw or 0,
				group = district.id,
				kind = if LANDMARK_PREFABS[item.prefab]
					then "Landmark"
					elseif ROOFTOP_PREFABS[item.prefab] then "Rooftop"
					else "District",
				tint = item.tint,
			})
		end
	end

	-- 2. edges: collapsed facades and container stacks flush against the invisible walls, corner to corner, with
	-- either no gap or a walkable 7-10 stud notch between pieces.
	local half = Map.size / 2
	local edges = {
		-- along-axis start/end, a function from (along) to the boundary point, and the yaw that faces local +Z out
		{
			name = "N",
			point = function(t: number): (number, number)
				return t, -half
			end,
			yaw = 180,
		},
		{
			name = "S",
			point = function(t: number): (number, number)
				return t, half
			end,
			yaw = 0,
		},
		{
			name = "E",
			point = function(t: number): (number, number)
				return half, t
			end,
			yaw = 90,
		},
		{
			name = "W",
			point = function(t: number): (number, number)
				return -half, t
			end,
			yaw = -90,
		},
	}
	local lengths = { facade = 40, facadeLow = 32, containerStack = 20 }
	local order = { "facade", "containerStack", "facadeLow", "facade", "facadeLow", "containerStack" }
	for _, edge in edges do
		-- N/S run the full width; E/W start inside the N/S pieces' depth so the corners don't overlap
		local inset = if edge.name == "N" or edge.name == "S" then 0 else 9
		local t = -half + inset
		local stop = half - inset
		while t < stop - 12 do
			local pick = order[math.floor(random() * #order) + 1]
			local length = lengths[pick]
			if t + length > stop then
				pick = "containerStack"
				length = lengths.containerStack
				if t + length > stop then
					break
				end
			end
			local x, z = edge.point(t + length / 2)
			local tint = CONTAINER_TINTS[math.floor(random() * #CONTAINER_TINTS) + 1]
			local placed = try({
				prefab = pick,
				x = x,
				y = 0,
				z = z,
				yaw = edge.yaw,
				group = "Edge",
				kind = "Edge",
				tint = tint,
			})
			t += length
			if not placed then
				t += 4
			elseif random() < 0.3 then
				t += 7 + math.floor(random() * 4)
			end
		end
	end

	-- 3. streets: a cluster of 2-3 cover pieces every ~50 studs (jittered grid) wherever the rules allow
	local street = { "car", "barrier", "slab", "rubble", "car", "container", "bus", "barrier" }
	local index = 0
	for gz = -275, 275, 50 do
		for gx = -275, 275, 50 do
			local cx = gx + (random() - 0.5) * 16
			local cz = gz + (random() - 0.5) * 16
			local placedHere = 0
			index += 1
			local count = 2 + (if random() < 0.45 then 1 else 0)
			for n = 1, count do
				local pick = street[math.floor(random() * #street) + 1]
				for attempt = 0, 4 do
					local angle = random() * math.pi * 2
					local reach = if n == 1 and attempt == 0 then 0 else 9 + random() * 6
					local placement: Placement = {
						prefab = pick,
						x = cx + math.cos(angle) * reach,
						y = 0,
						z = cz + math.sin(angle) * reach,
						yaw = math.floor(random() * 36) * 10,
						group = "Streets",
						kind = "Street",
						tint = if pick == "car" then CAR_TINTS[math.floor(random() * #CAR_TINTS) + 1] else nil,
						cluster = index,
					}
					if try(placement) then
						placedHere += 1
						break
					end
				end
			end
			if placedHere > 0 then
				table.insert(clusters, { x = cx, z = cz })
			end
		end
	end

	local placements, parts = {}, {}
	for i, item in accepted do
		placements[i] = item.placement
		for _, part in item.parts do
			table.insert(parts, part)
		end
	end
	return { placements = placements, parts = parts, rejected = rejected, clusters = clusters }
end

MapFill.layout = MapFill.build()

-- A hand-placed piece the rules refused (a typo would otherwise vanish silently); the spec asserts there are none.
function MapFill.handRejects(layout: Layout): { string }
	local out = {}
	for _, item in layout.rejected do
		if item.placement.kind ~= "Street" and item.placement.kind ~= "Edge" then
			table.insert(
				out,
				`{item.placement.group} {item.placement.prefab} at ({item.placement.x}, {item.placement.z}): {item.reason}`
			)
		end
	end
	return out
end

MapFill.districtById = districtById

return MapFill
