--!strict
-- Meridian City (Lead Dev's playtest 2026-10-25: "just the one area and everyone's fighting ... like New York", JJS
-- style). ONE walled city block built from parts: a north-south avenue crossing an east-west street, four paved lots
-- with one low climbable building each (a ramp up the side, so rooftops are part of the fight), tall brick and
-- sandstone facades all round as the arena wall, parked and crashed cars as cover, lamps, crosswalks, a subway stair
-- and a newsstand. Original names only. Layout numbers live in Map.city; the Training Grove south of the city is
-- still built by WorldService (its north gate lines up with the avenue's south opening).
-- Built under StarshardCity.City by WorldService.start when Map.layout == "City". No Neon (the world never uses it).
-- Collidables get the SmoothPlastic feel (PLASTIC_FEEL), so friction and knockback match the old map.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.Config)
local Map = require(ReplicatedStorage.Shared.Data.Map)

local CityArena = {}

local PLASTIC_FEEL = PhysicalProperties.new(0.7, 0.2, 0.5, 1, 1)
local G = Map.groundY
local C = Map.city
local PAVE = G + 0.6 -- top of the lot / sidewalk slabs (the curb)
local ROAD = G + 0.2 -- top of the asphalt

local function paint(key: string): Color3
	local triple = (Config.WorldPalette.City :: any)[key] :: { number }
	return Color3.fromRGB(triple[1], triple[2], triple[3])
end

type Spec = {
	name: string,
	size: Vector3,
	cf: CFrame,
	color: string,
	material: Enum.Material,
	decor: boolean?,
	shape: Enum.PartType?,
	wedge: boolean?,
}

local function make(parent: Instance, spec: Spec): BasePart
	local result: BasePart
	if spec.wedge then
		result = Instance.new("WedgePart")
	else
		local shaped = Instance.new("Part")
		shaped.Shape = spec.shape or Enum.PartType.Block
		result = shaped
	end
	result.Name = spec.name
	result.Anchored = true
	result.Size = spec.size
	result.CFrame = spec.cf
	result.Color = paint(spec.color)
	result.Material = spec.material
	result.CanCollide = not spec.decor
	result.CanQuery = not spec.decor
	result.CanTouch = false
	result.CastShadow = not spec.decor
	result.TopSurface = Enum.SurfaceType.Smooth
	result.BottomSurface = Enum.SurfaceType.Smooth
	if not spec.decor then
		result.CustomPhysicalProperties = PLASTIC_FEEL
	end
	result.Parent = parent
	return result
end

-- An axis-aligned box from its bounds.
local function box(
	parent: Instance,
	name: string,
	x0: number,
	x1: number,
	z0: number,
	z1: number,
	y0: number,
	y1: number,
	color: string,
	material: Enum.Material,
	decor: boolean?
): BasePart
	return make(parent, {
		name = name,
		size = Vector3.new(x1 - x0, y1 - y0, z1 - z0),
		cf = CFrame.new((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2),
		color = color,
		material = material,
		decor = decor,
	})
end

-- Tags a part for Services/Breakables. Parts with the same `group` break and come back together.
local function breakable(part: BasePart, group: string?): BasePart
	if group then
		part:SetAttribute("BreakGroup", group) -- before the tag: Breakables registers on the tag and reads the group then
	end
	part:AddTag("Breakable")
	return part
end

local function sign(parent: BasePart, face: Enum.NormalId, text: string)
	local gui = Instance.new("SurfaceGui")
	gui.Face = face
	gui.CanvasSize = Vector2.new(800, 140)
	gui.LightInfluence = 0.6
	gui.MaxDistance = 400
	gui.Parent = parent
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Text = text
	label.TextScaled = true
	label.FontFace = Font.fromEnum(Enum.Font.FredokaOne)
	label.TextColor3 = paint("signText")
	label.Parent = gui
end

-- ───────── buildings ─────────

-- `face` is the side that looks onto the street: N = -Z, S = +Z, W = -X, E = +X.
type Building = {
	x0: number,
	x1: number,
	z0: number,
	z1: number,
	h: number,
	color: string,
	face: string, -- "N" | "S" | "E" | "W"
	awning: string?,
	name: string?,
	solid: boolean?, -- no breakable lobby front (garages, the tower podium's sides)
}

local LOBBY_H = 12 -- the ground floor of every street building: a walk-in arcade behind a breakable front wall
local LOBBY_D = 8 -- how deep the arcade goes before the solid core

local FLOOR = 11 -- studs per storey above the shop floor
local SHOP = 9 -- shop-front height

-- Storefront glass + awning, ribbon windows per storey, brick piers over them (reads as a window grid for ~16 parts),
-- and a cornice. All decor, laid just in front of the street face.
local function facadeDetail(parent: Instance, b: Building)
	local alongX = b.face == "N" or b.face == "S"
	local out = if b.face == "S" or b.face == "E" then 1 else -1
	local plane = if alongX then (if out > 0 then b.z1 else b.z0) else (if out > 0 then b.x1 else b.x0)
	local a0, a1 = if alongX then b.x0 else b.z0, if alongX then b.x1 else b.z1
	if alongX then
		-- Corner pieces run behind the side walls; only detail the part that shows.
		a0, a1 = math.max(a0, C.minX + C.wallDepth), math.min(a1, C.maxX - C.wallDepth)
	end
	local length = a1 - a0
	if length < 8 then
		return
	end
	local mid = (a0 + a1) / 2
	-- `solid`: a collidable piece (the breakable front blocks); everything else here is decor.
	local function piece(name: string, along: number, y: number, ahead: number, w: number, h: number, depth: number, color: string, material: Enum.Material, solid: boolean?): BasePart
		local p = plane + out * ahead
		return make(parent, {
			name = name,
			size = if alongX then Vector3.new(w, h, depth) else Vector3.new(depth, h, w),
			cf = CFrame.new(if alongX then Vector3.new(along, y, p) else Vector3.new(p, y, along)),
			color = color,
			material = material,
			decor = not solid,
		})
	end
	local bays = math.max(2, math.floor(length / 10))
	if b.solid then
		-- Shop glass is one breakable pane per bay (Breakables), so a body through the window smashes one shop only.
		local pane = (length - 4) / bays
		for index = 0, bays - 1 do
			local glass = piece("Shopfront", a0 + 2 + (index + 0.5) * pane, PAVE + SHOP / 2, 0.2, pane - 0.4, SHOP - 0.6, 0.4, "glass", Enum.Material.Glass)
			breakable(glass)
		end
	else
		-- JJS-style front (Lead Dev 2026-10-25: "buildings that break when made contact with like jjs"): the ground floor is
		-- a wall of breakable blocks (brick / glass / brick rows) in front of a walk-in arcade. A body slammed into it
		-- punches a hole into the arcade; the blocks come back after Breakables.Respawn.
		local cols = math.max(1, math.floor(length / 4 + 0.5))
		local w = length / cols
		local rowH = LOBBY_H / 3
		for row = 0, 2 do
			for col = 0, cols - 1 do
				local glassRow = row == 1
				breakable(piece(
					if glassRow then "FrontGlass" else "FrontBrick",
					a0 + (col + 0.5) * w,
					PAVE + (row + 0.5) * rowH,
					-0.75, -- inside the face: the wall sits in the facade plane, 1.5 thick
					w,
					rowH,
					1.5,
					if glassRow then "glass" else b.color,
					if glassRow then Enum.Material.Glass else Enum.Material.Brick,
					true
				))
			end
		end
	end
	piece("Awning", mid, PAVE + LOBBY_H + 0.5, 1.6, length - 6, 0.5, 3.2, b.awning or "awningRed", Enum.Material.Fabric)
	local floors = 0
	while PAVE + SHOP + 3 + (floors + 1) * FLOOR <= G + b.h - 3 do
		local y = PAVE + SHOP + 3 + floors * FLOOR + FLOOR / 2
		piece("Windows", mid, y, 0.15, length - 6, 5, 0.3, "glass", Enum.Material.Glass)
		floors += 1
	end
	if floors > 0 then
		local span = floors * FLOOR
		for index = 1, bays - 1 do
			piece("Pier", a0 + index * length / bays, PAVE + SHOP + 3 + span / 2, 0.35, 1.6, span, 0.7, b.color, Enum.Material.Brick)
		end
	end
	piece("Cornice", mid, G + b.h - 0.6, 0.6, length, 1.2, 1.6, "stoneGrey", Enum.Material.Concrete)
end

local function building(parent: Instance, b: Building): BasePart
	if b.solid then
		local mass = box(parent, b.name or "Building", b.x0, b.x1, b.z0, b.z1, G, G + b.h, b.color, Enum.Material.Brick)
		facadeDetail(parent, b)
		return mass
	end
	-- Upper floors are one solid mass; the ground floor's core is set back LOBBY_D from the street face, leaving the
	-- arcade behind the breakable front (facadeDetail). The arcade floor is the slab at PAVE.
	local top = PAVE + LOBBY_H
	local mass = box(parent, b.name or "Building", b.x0, b.x1, b.z0, b.z1, top, G + b.h, b.color, Enum.Material.Brick)
	local x0, x1, z0, z1 = b.x0, b.x1, b.z0, b.z1
	if b.face == "S" then
		z1 -= LOBBY_D
	elseif b.face == "N" then
		z0 += LOBBY_D
	elseif b.face == "E" then
		x1 -= LOBBY_D
	else
		x0 += LOBBY_D
	end
	box(parent, "Core", x0, x1, z0, z1, G, top, b.color, Enum.Material.Brick)
	box(parent, "ArcadeFloor", b.x0, b.x1, b.z0, b.z1, G, PAVE, "pavement", Enum.Material.Concrete)
	facadeDetail(parent, b)
	return mass
end

-- The hero HQ (Lead Dev 2026-10-25: a superhero city "with the [heroes'] tower (no name on it)"). ORIGINAL design, not a
-- copy of any film / comic tower: a concrete podium with a breakable glass lobby, three stepped glass shafts (New York
-- setbacks), four full-height steel fins, a crown band and a lit star lantern on a mast (the Starshard motif). No text,
-- no logos. It closes the avenue's north end; the shafts run back past the arena wall (that part is out of reach).
local function heroTower(parent: Instance, n0: number, n1: number)
	local folder = Instance.new("Model")
	folder.Name = "HeroTower"
	folder.Parent = parent
	local a = C.avenueHalf
	building(folder, { x0 = -a, x1 = a, z0 = n0, z1 = n1, h = 30, color = "tower", face = "S", name = "TowerPodium" })
	-- Stepped shafts: {half width, back z, front z, bottom, top}.
	local tiers = {
		{ 20, n0 - 12, n1 - 4, 30, 140 },
		{ 17, n0 - 8, n1 - 8, 140, 230 },
		{ 13, n0 - 3, n1 - 13, 230, 300 },
	}
	for index, t in tiers do
		local hw, zb, zf, y0, y1 = t[1], t[2], t[3], t[4], t[5]
		box(folder, `TowerShaft{index}`, -hw, hw, zb, zf, G + y0, G + y1, "glass", Enum.Material.Glass)
		-- A spandrel band every 10 studs reads as floors on the glass (decor, front and sides only).
		for y = y0 + 10, y1 - 4, 10 do
			box(folder, "TowerBand", -hw - 0.2, hw + 0.2, zb, zf + 0.2, G + y, G + y + 0.8, "metal", Enum.Material.Metal, true)
		end
		box(folder, `TowerSetback{index}`, -hw - 1, hw + 1, zb - 1, zf + 1, G + y1, G + y1 + 1.5, "stoneGrey", Enum.Material.Concrete)
	end
	-- Four steel fins up the front corners, the tower's silhouette from the street.
	for side = -1, 1, 2 do
		box(folder, "TowerFin", side * 21 - 1, side * 21 + 1, n1 - 6, n1 - 2, G + 30, G + 150, "metal", Enum.Material.Metal)
		box(folder, "TowerFin", side * 18 - 1, side * 18 + 1, n1 - 10, n1 - 6, G + 150, G + 240, "metal", Enum.Material.Metal, true)
	end
	-- Crown: an open band around the top tier, a mast and the star lantern (two crossed glass blades, a warm light).
	box(folder, "TowerCrown", -15, 15, n0 - 5, n1 - 11, G + 306, G + 310, "metal", Enum.Material.Metal, true)
	local mz = (n0 - 3 + n1 - 13) / 2
	box(folder, "TowerMast", -0.8, 0.8, mz - 0.8, mz + 0.8, G + 310, G + 345, "metal", Enum.Material.Metal, true)
	for turn = 0, 1 do
		local blade = make(folder, {
			name = "TowerStar",
			size = Vector3.new(1.2, 10, 3),
			cf = CFrame.new(0, G + 350, mz) * CFrame.Angles(0, 0, math.rad(45 + turn * 90)),
			color = "lampGlass",
			material = Enum.Material.Glass,
			decor = true,
		})
		if turn == 0 then
			local light = Instance.new("PointLight")
			light.Range = 40
			light.Brightness = 2
			light.Color = paint("lampLight")
			light.Shadows = false
			light.Parent = blade
		end
	end
end

-- A Manhattan skyline outside the arena walls (decor only: no collision, query or shadow), stepped like New York
-- setback towers so the arena reads as one block inside a big city. Deterministic from the index (no Random).
local SKYLINE_COLORS = { "tower", "stoneGrey", "sandstone", "brickDark", "glass", "brick" }
local function skyline(parent: Instance)
	local folder = Instance.new("Folder")
	folder.Name = "Skyline"
	folder.Parent = parent
	local function tower(index: number, cx: number, cz: number)
		local w = 26 + (index * 7) % 22
		local d = 24 + (index * 11) % 20
		local h = 110 + (index * 37) % 170
		local color = SKYLINE_COLORS[index % #SKYLINE_COLORS + 1]
		local material = if color == "glass" then Enum.Material.Glass else Enum.Material.Concrete
		local tiers = 1 + index % 3
		local y = G
		for tier = 1, tiers do
			local shrink = (tier - 1) * 5
			local top = if tier == tiers then G + h else y + h / tiers
			make(folder, {
				name = "SkylineTower",
				size = Vector3.new(w - shrink * 2, top - y, d - shrink * 2),
				cf = CFrame.new(cx, (y + top) / 2, cz),
				color = color,
				material = material,
				decor = true,
			})
			y = top
		end
	end
	local index = 0
	-- North (behind the hero tower) and the two sides, two rows deep, leaving the tower's own sightline clear.
	for x = -330, 330, 48 do
		if math.abs(x) > 40 then
			index += 1
			tower(index, x, C.minZ - 60 - (index % 2) * 40)
		end
		index += 1
		tower(index, x + 20, C.minZ - 150)
	end
	for side = -1, 1, 2 do
		for z = C.minZ, C.maxZ - 20, 46 do
			index += 1
			tower(index, side * (C.maxX + 60 + (index % 2) * 45), z)
		end
	end
end

-- The arena wall: facades on all four sides (Map.city bounds, wallDepth deep), the avenue's south end left open as
-- the gate to the Grove, the north end capped by the landmark tower, the street's ends by low garages.
local function perimeter(parent: Instance)
	local w = C.wallDepth
	local n0, n1 = C.minZ, C.minZ + w
	local s0, s1 = C.maxZ - w, C.maxZ
	local cz0, cz1 = C.centerZ - C.streetHalf, C.centerZ + C.streetHalf
	local list: { Building } = {
		{ x0 = C.minX, x1 = -110, z0 = n0, z1 = n1, h = 90, color = "brick", face = "S", awning = "awningOlive" },
		{ x0 = -110, x1 = -C.avenueHalf, z0 = n0, z1 = n1, h = 70, color = "sandstone", face = "S" },
		{ x0 = C.avenueHalf, x1 = 110, z0 = n0, z1 = n1, h = 80, color = "brickDark", face = "S", awning = "awningMaroon" },
		{ x0 = 110, x1 = C.maxX, z0 = n0, z1 = n1, h = 100, color = "sandstone", face = "S" },
		{ x0 = C.minX, x1 = -90, z0 = s0, z1 = s1, h = 60, color = "sandstone", face = "N", awning = "awningMaroon" },
		{ x0 = -90, x1 = -C.gate, z0 = s0, z1 = s1, h = 75, color = "brick", face = "N" },
		{ x0 = C.gate, x1 = 90, z0 = s0, z1 = s1, h = 70, color = "brickDark", face = "N", awning = "awningOlive" },
		{ x0 = 90, x1 = C.maxX, z0 = s0, z1 = s1, h = 55, color = "sandstone", face = "N" },
		{ x0 = C.minX, x1 = C.minX + w, z0 = n1, z1 = cz0, h = 85, color = "brickDark", face = "E" },
		{ x0 = C.minX, x1 = C.minX + w, z0 = cz0, z1 = cz1, h = 40, color = "stoneGrey", face = "E", name = "Garage", solid = true },
		{ x0 = C.minX, x1 = C.minX + w, z0 = cz1, z1 = s0, h = 70, color = "brick", face = "E", awning = "awningOlive" },
		{ x0 = C.maxX - w, x1 = C.maxX, z0 = n1, z1 = cz0, h = 75, color = "brick", face = "W", awning = "awningMaroon" },
		{ x0 = C.maxX - w, x1 = C.maxX, z0 = cz0, z1 = cz1, h = 45, color = "stoneGrey", face = "W", name = "Garage", solid = true },
		{ x0 = C.maxX - w, x1 = C.maxX, z0 = cz1, z1 = s0, h = 90, color = "brickDark", face = "W" },
	}
	for _, b in list do
		building(parent, b)
	end
	heroTower(parent, n0, n1)
end

-- One low building per lot, tucked in the lot's outer corner with a 14-stud alley behind it, and a ramp up its
-- avenue-side wall so its roof is in play. A WedgePart rises toward its local +Z (back), hence the 180 degree yaw
-- for the north lots, whose ramps rise to the north (-Z).
type Lot = {
	x0: number,
	x1: number,
	z0: number,
	z1: number,
	h: number,
	color: string,
	north: boolean,
	east: boolean,
	roof: string,
	shop: string?, -- set = a hollow, enterable shop with this sign, walls of breakable blocks (JJS-style holes)
}

local WALL = 1.5 -- shop wall thickness
local BRICK = 4 -- shop wall block size (studs along the wall)

-- A hollow one-room shop: a solid roof slab (still a rooftop to fight on), four walls of breakable blocks with a door
-- in the street side, a counter and shelves inside. Knock someone into a wall and the blocks they hit pop out (a few
-- per impact, Breakables.MaxPerImpact), leaving a hole you can fight through; they come back after Respawn.
local function shopBuilding(parent: Instance, lot: Lot, name: string)
	local folder = Instance.new("Model")
	folder.Name = "Shop"
	folder.Parent = parent
	local top = G + lot.h
	local wallTop = top - WALL
	box(folder, "ShopRoof", lot.x0, lot.x1, lot.z0, lot.z1, wallTop, top, "stoneGrey", Enum.Material.Concrete)
	local rows = math.max(1, math.floor((wallTop - PAVE) / BRICK + 0.5))
	local rowH = (wallTop - PAVE) / rows
	local streetZ = if lot.north then lot.z1 else lot.z0
	local cx = (lot.x0 + lot.x1) / 2
	-- `alongX` walls run the full width; the side walls fit between them.
	local function wall(alongX: boolean, fixed: number, a0: number, a1: number, street: boolean)
		local cols = math.max(1, math.floor((a1 - a0) / BRICK + 0.5))
		local w = (a1 - a0) / cols
		for row = 0, rows - 1 do
			local y0 = PAVE + row * rowH
			for col = 0, cols - 1 do
				local mid = a0 + (col + 0.5) * w
				local door = street and math.abs(mid - cx) <= BRICK + 0.1 and y0 + rowH / 2 < PAVE + 8
				if not door then
					local block = if alongX
						then box(folder, "ShopWall", mid - w / 2, mid + w / 2, fixed - WALL / 2, fixed + WALL / 2, y0, y0 + rowH, lot.color, Enum.Material.Brick)
						else box(folder, "ShopWall", fixed - WALL / 2, fixed + WALL / 2, mid - w / 2, mid + w / 2, y0, y0 + rowH, lot.color, Enum.Material.Brick)
					breakable(block)
				end
			end
		end
	end
	local zIn0, zIn1 = lot.z0 + WALL / 2, lot.z1 - WALL / 2
	wall(true, zIn0, lot.x0, lot.x1, streetZ == lot.z0)
	wall(true, zIn1, lot.x0, lot.x1, streetZ == lot.z1)
	wall(false, lot.x0 + WALL / 2, lot.z0 + WALL, lot.z1 - WALL, false)
	wall(false, lot.x1 - WALL / 2, lot.z0 + WALL, lot.z1 - WALL, false)
	-- Sign + awning over the door, on the street side.
	local out = if streetZ == lot.z0 then -1 else 1
	local signBoard = box(folder, "ShopSign", cx - 9, cx + 9, streetZ + out * 0.2 - 0.3, streetZ + out * 0.2 + 0.3, PAVE + 9.5, PAVE + 12, "metal", Enum.Material.Metal, true)
	sign(signBoard, if out < 0 then Enum.NormalId.Front else Enum.NormalId.Back, name)
	local awningZ = streetZ + out * 2
	box(folder, "Awning", cx - 8, cx + 8, awningZ - 1.6, awningZ + 1.6, PAVE + 8.6, PAVE + 9.1, if lot.east then "awningRed" else "awningOlive", Enum.Material.Fabric, true)
	-- Inside: a counter facing the door and three shelves along the back wall (all breakable cover).
	local backZ = if streetZ == lot.z0 then lot.z1 - WALL else lot.z0 + WALL
	local inward = -out
	local counterZ = streetZ + inward * 10
	breakable(box(folder, "Counter", cx - 7, cx + 7, counterZ - 1.5, counterZ + 1.5, PAVE, PAVE + 3.5, "wood", Enum.Material.WoodPlanks))
	for index = -1, 1 do
		local sx = cx + index * 12
		local sz = backZ + inward * -2 -- 2 studs off the back wall, toward the room
		breakable(box(folder, "Shelf", sx - 4, sx + 4, sz - 1, sz + 1, PAVE, PAVE + 7, "metal", Enum.Material.Metal))
	end
end

local function lotBuilding(parent: Instance, lot: Lot)
	if lot.shop then
		shopBuilding(parent, lot, lot.shop)
	else
		building(parent, {
			x0 = lot.x0,
			x1 = lot.x1,
			z0 = lot.z0,
			z1 = lot.z1,
			h = lot.h,
			color = lot.color,
			face = if lot.north then "S" else "N",
			awning = if lot.east then "awningRed" else "awningOlive",
			name = "LotBuilding",
		})
	end
	local rampX = if lot.east then lot.x0 - 4 else lot.x1 + 4
	make(parent, {
		name = "RoofRamp",
		size = Vector3.new(8, lot.h - 0.6, lot.z1 - lot.z0),
		cf = CFrame.new(rampX, PAVE + (lot.h - 0.6) / 2, (lot.z0 + lot.z1) / 2) * CFrame.Angles(0, if lot.north then math.pi else 0, 0),
		color = "stoneGrey",
		material = Enum.Material.Concrete,
		wedge = true,
	})
	local top = G + lot.h
	local cx, cz = (lot.x0 + lot.x1) / 2, (lot.z0 + lot.z1) / 2
	if lot.roof == "water" then
		-- Rooftop water tank on four legs: the tank is cover, the legs are decor. Breaks as one.
		local tank = `Tank{cx}_{cz}`
		for dx = -1, 1, 2 do
			for dz = -1, 1, 2 do
				breakable(box(parent, "TankLeg", cx + dx * 3.5 - 0.5, cx + dx * 3.5 + 0.5, cz + dz * 3.5 - 0.5, cz + dz * 3.5 + 0.5, top, top + 6, "metal", Enum.Material.Metal, true), tank)
			end
		end
		breakable(make(parent, {
			name = "WaterTank",
			size = Vector3.new(9, 11, 11),
			cf = CFrame.new(cx, top + 6 + 4.5, cz) * CFrame.Angles(0, 0, math.pi / 2),
			color = "wood",
			material = Enum.Material.WoodPlanks,
			shape = Enum.PartType.Cylinder,
		}), tank)
	else
		-- Two AC units: chest-high rooftop cover.
		for index = -1, 1, 2 do
			breakable(box(parent, "RoofAC", cx + index * 9 - 2.5, cx + index * 9 + 2.5, cz - 2, cz + 2, top, top + 3.5, "metal", Enum.Material.Metal))
		end
	end
end

-- ───────── streets ─────────

local function streets(parent: Instance)
	local n1, s1 = C.minZ + C.wallDepth, C.maxZ
	local e0 = C.minX + C.wallDepth
	local e1 = C.maxX - C.wallDepth
	local cz, r = C.centerZ, C.roadHalf
	-- Asphalt: the street runs the full width (through the crossing), the avenue stops at it, so nothing z-fights.
	box(parent, "Street", e0, e1, cz - r, cz + r, G, ROAD, "asphalt", Enum.Material.Asphalt)
	box(parent, "Avenue", -r, r, n1, cz - r, G, ROAD, "asphalt", Enum.Material.Asphalt)
	box(parent, "Avenue", -r, r, cz + r, s1, G, ROAD, "asphalt", Enum.Material.Asphalt)
	-- The four paved lots; their road edges are the curbs.
	box(parent, "Lot", r, e1, n1, cz - r, G, PAVE, "pavement", Enum.Material.Concrete)
	box(parent, "Lot", -e1, -r, n1, cz - r, G, PAVE, "pavement", Enum.Material.Concrete)
	box(parent, "Lot", r, e1, cz + r, C.maxZ - C.wallDepth, G, PAVE, "pavement", Enum.Material.Concrete)
	box(parent, "Lot", -e1, -r, cz + r, C.maxZ - C.wallDepth, G, PAVE, "pavement", Enum.Material.Concrete)
	-- Sidewalk between the south facades' ends and the avenue, out to the gate.
	box(parent, "Sidewalk", r, C.gate, C.maxZ - C.wallDepth, C.maxZ, G, PAVE, "pavement", Enum.Material.Concrete)
	box(parent, "Sidewalk", -C.gate, -r, C.maxZ - C.wallDepth, C.maxZ, G, PAVE, "pavement", Enum.Material.Concrete)
	-- Centre dashes (decor), skipping the crossing.
	local lane = ROAD + 0.03
	local z = n1 + 6
	while z < s1 - 6 do
		if math.abs(z - cz) > r + 10 then
			box(parent, "LaneDash", -0.4, 0.4, z - 3, z + 3, ROAD, lane, "lane", Enum.Material.SmoothPlastic, true)
		end
		z += 12
	end
	local x = e0 + 6
	while x < e1 - 6 do
		if math.abs(x) > r + 10 then
			box(parent, "LaneDash", x - 3, x + 3, cz - 0.4, cz + 0.4, ROAD, lane, "lane", Enum.Material.SmoothPlastic, true)
		end
		x += 12
	end
	-- Zebra crossings on all four arms of the crossing.
	for stripe = -(r - 3), r - 3, 4 do
		for side = -1, 1, 2 do
			local zc = cz + side * (r + 4)
			box(parent, "Crosswalk", stripe - 1, stripe + 1, zc - 3.5, zc + 3.5, ROAD, lane, "crosswalk", Enum.Material.SmoothPlastic, true)
			local xc = side * (r + 4)
			box(parent, "Crosswalk", xc - 3.5, xc + 3.5, cz + stripe - 1, cz + stripe + 1, ROAD, lane, "crosswalk", Enum.Material.SmoothPlastic, true)
		end
	end
	-- The gate: a short paved walk from the avenue's south end to the Grove's north entrance, walled both sides.
	box(parent, "GateWalk", -C.gate, C.gate, C.maxZ, C.gateWalkTo, G, PAVE, "pavement", Enum.Material.Concrete)
	for side = -1, 1, 2 do
		local x0 = side * C.gate + (if side < 0 then -2 else 0)
		box(parent, "GateWall", x0, x0 + 2, C.maxZ, C.gateWalkTo, G, G + 14, "brickDark", Enum.Material.Brick)
	end
end

-- ───────── street props ─────────

-- A car: body + cabin collide (chest-high cover); wheels are decor. `yaw` in degrees.
local function car(parent: Instance, x: number, z: number, yaw: number, color: string)
	local model = Instance.new("Model")
	model.Name = "Car"
	model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	model.Parent = parent
	local base = CFrame.new(x, ROAD, z) * CFrame.Angles(0, math.rad(yaw), 0)
	make(model, { name = "Body", size = Vector3.new(7, 3, 15), cf = base * CFrame.new(0, 2.5, 0), color = color, material = Enum.Material.SmoothPlastic })
	-- The cabin glass breaks (the car stays as cover).
	breakable(make(model, { name = "Cabin", size = Vector3.new(6.2, 2.4, 8), cf = base * CFrame.new(0, 5.2, 0.5), color = "glass", material = Enum.Material.Glass }))
	if color == "taxi" then
		make(model, { name = "RoofLight", size = Vector3.new(2.4, 0.8, 1), cf = base * CFrame.new(0, 6.8, 0.5), color = "carWhite", material = Enum.Material.SmoothPlastic, decor = true })
	end
	for dx = -1, 1, 2 do
		for dz = -1, 1, 2 do
			make(model, {
				name = "Wheel",
				size = Vector3.new(1.2, 2.6, 2.6),
				cf = base * CFrame.new(dx * 3.2, 1.3, dz * 4.6),
				color = "tire",
				material = Enum.Material.Rubber,
				shape = Enum.PartType.Cylinder,
				decor = true,
			})
		end
	end
	model.WorldPivot = base
end

local function lamp(parent: Instance, x: number, z: number, towardX: number, towardZ: number)
	local group = `Lamp{x}_{z}` -- pole and head break together; the light goes out with them
	breakable(make(parent, { name = "LampPole", size = Vector3.new(0.8, 16, 0.8), cf = CFrame.new(x, PAVE + 8, z), color = "metal", material = Enum.Material.Metal, decor = true }), group)
	local head = breakable(make(parent, {
		name = "LampHead",
		size = Vector3.new(1.6, 0.8, 1.6),
		cf = CFrame.new(x + towardX * 2.5, PAVE + 15.6, z + towardZ * 2.5),
		color = "lampGlass",
		material = Enum.Material.Glass,
		decor = true,
	}), group)
	local light = Instance.new("PointLight")
	light.Range = 18
	light.Brightness = 1.2
	light.Color = paint("lampLight")
	light.Shadows = false
	light.Parent = head
end

local function props(parent: Instance)
	local cz, r = C.centerZ, C.roadHalf
	local park = r - 3.5 -- parking lane, just off the curb
	-- Parked along the curbs, plus two crashed ones angled in the roads (all clear of the centre fight circle).
	car(parent, park, -190, 0, "taxi")
	car(parent, -park, -180, 180, "carRed")
	car(parent, park, -30, 0, "taxi")
	car(parent, -park, 30, 180, "carSteel")
	car(parent, -120, cz - park, 90, "carGrey")
	car(parent, 70, cz + park, -90, "taxi")
	car(parent, 130, cz - park, 90, "carWhite")
	car(parent, 2, -135, 25, "taxi")
	car(parent, 45, cz + 3, 70, "carRed")
	-- Lamps on the curbs, heads leaning over the road.
	for _, z in { -200, -160, -125, -45, -5, 35, 70 } do
		lamp(parent, r + 1.5, z, -1, 0)
		lamp(parent, -r - 1.5, z, 1, 0)
	end
	for _, x in { 40, 80, 120 } do
		for side = -1, 1, 2 do
			lamp(parent, side * x, cz - r - 1.5, 0, 1)
			lamp(parent, side * x, cz + r + 1.5, 0, -1)
		end
	end
	-- Hydrants (decor, breakable).
	for _, spot in { { r + 3, -150 }, { -r - 3, -20 }, { 95, cz - r - 3 }, { -60, cz + r + 3 } } do
		breakable(make(parent, {
			name = "Hydrant",
			size = Vector3.new(2.4, 1.2, 1.2),
			cf = CFrame.new(spot[1], PAVE + 1.2, spot[2]) * CFrame.Angles(0, 0, math.pi / 2),
			color = "hydrant",
			material = Enum.Material.Metal,
			shape = Enum.PartType.Cylinder,
			decor = true,
		}))
	end
	-- Newsstand (cover, breakable as one) in the south-west lot.
	breakable(box(parent, "Newsstand", -49, -41, 16, 22, PAVE, PAVE + 8, "awningOlive", Enum.Material.Metal), "Newsstand")
	breakable(box(parent, "NewsstandRoof", -50.5, -39.5, 14.5, 23.5, PAVE + 8, PAVE + 8.6, "metal", Enum.Material.Metal, true), "Newsstand")
	-- Subway stair in the north-west lot: a dark well behind a U of railings (chest-high cover) with a post sign.
	box(parent, "SubwayWell", -56, -44, -186, -170, PAVE, PAVE + 0.05, "asphalt", Enum.Material.Slate, true)
	breakable(box(parent, "SubwayRail", -57, -56, -186, -170, PAVE, PAVE + 3.4, "metal", Enum.Material.Metal))
	breakable(box(parent, "SubwayRail", -44, -43, -186, -170, PAVE, PAVE + 3.4, "metal", Enum.Material.Metal))
	breakable(box(parent, "SubwayRail", -57, -43, -187, -186, PAVE, PAVE + 3.4, "metal", Enum.Material.Metal))
	box(parent, "SubwayPost", -58.5, -57.5, -169, -168, PAVE, PAVE + 9, "metal", Enum.Material.Metal, true)
	local board = box(parent, "SubwaySign", -61, -55, -169, -168.6, PAVE + 9, PAVE + 11, "awningOlive", Enum.Material.Metal, true)
	sign(board, Enum.NormalId.Back, "METRO")
end

-- Invisible walls: the city's outer edge (tall, so fliers can't leave over the facades) and a box round the Grove,
-- joined at the gate. Same idea as WorldService's Boundary parts.
local function bounds(parent: Instance)
	local height = 600
	local function wall(x0: number, x1: number, z0: number, z1: number)
		local p = box(parent, "CityBoundary", x0, x1, z0, z1, G, G + height, "asphalt", Enum.Material.SmoothPlastic)
		p.Transparency = 1
		p.CastShadow = false
	end
	local g = C.grove
	wall(C.minX - 4, C.maxX + 4, C.minZ - 4, C.minZ) -- north
	wall(C.minX - 4, C.minX, C.minZ, C.maxZ) -- west
	wall(C.maxX, C.maxX + 4, C.minZ, C.maxZ) -- east
	wall(C.minX - 4, g.minX, C.maxZ, C.maxZ + 4) -- south, west of the Grove box
	wall(g.maxX, C.maxX + 4, C.maxZ, C.maxZ + 4) -- south, east of the Grove box
	wall(g.minX, -C.gate - 2, C.maxZ, C.maxZ + 4) -- behind the south facades, up to the gate walls
	wall(C.gate + 2, g.maxX, C.maxZ, C.maxZ + 4)
	wall(g.minX - 4, g.minX, C.maxZ, g.maxZ) -- Grove west
	wall(g.maxX, g.maxX + 4, C.maxZ, g.maxZ) -- Grove east
	wall(g.minX - 4, g.maxX + 4, g.maxZ, g.maxZ + 4) -- Grove south
end

function CityArena.build(root: Instance): Folder
	local folder = Instance.new("Folder")
	folder.Name = "City"
	folder.Parent = root
	streets(folder)
	perimeter(folder)
	local cz = C.centerZ
	local lots: { Lot } = {
		{ x0 = 92, x1 = 136, z0 = cz - 121, z1 = cz - 85, h = 30, color = "sandstone", north = true, east = true, roof = "water" },
		{ x0 = -136, x1 = -92, z0 = cz - 121, z1 = cz - 85, h = 22, color = "brick", north = true, east = false, roof = "ac" },
		{ x0 = 92, x1 = 136, z0 = cz + 85, z1 = cz + 121, h = 16, color = "brickDark", north = false, east = true, roof = "ac", shop = "CORNER MART" },
		{ x0 = -136, x1 = -92, z0 = cz + 85, z1 = cz + 121, h = 16, color = "sandstone", north = false, east = false, roof = "water", shop = "NOODLE BAR" },
	}
	for _, lot in lots do
		lotBuilding(folder, lot)
	end
	props(folder)
	skyline(folder)
	bounds(folder)
	return folder
end

return CityArena
