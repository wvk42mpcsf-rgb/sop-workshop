-- Neon Nexus "fill the city" pass (roblox-dev/map-fill): the REAL WorldService map with the fill built in.
-- Cover = floor where a collidable part occupies chest height (Map.fillRules.chestHeight), sampled on a 2-stud grid.
local cases = {}

local STEP = 2
-- Measured on the branch (1-stud grid): Whole 12.7, Streets 11.7, Plaza 9.8, Skyline 19.4, Atomic 17.2,
-- Academy 13.4, Grove 5.3 (before the fill: 4.2 whole, 0 streets). Bands leave room for kit swaps.
local BANDS = {
	Whole = { 12, 15 },
	Streets = { 10.5, 16 },
	Plaza = { 8.5, 13 },
	Skyline = { 15, 21 },
	Atomic = { 14, 19 },
	Academy = { 12, 17 },
	Grove = { 4.5, 9 },
}

local function build(world)
	local WorldService = world.require("ServerScriptService.Server.Services.WorldService")
	WorldService.start()
	local Map = world.require("ReplicatedStorage.Shared.Data.Map")
	local MapFill = world.require("ReplicatedStorage.Shared.Data.MapFill")
	return world.workspace.StarshardCity, Map, MapFill
end

-- A BasePart as MapFill's WorldPart shape so MapFill.contains can test points against it.
local function asWorldPart(part: any): any
	local x, y, z, r00, r01, r02, r10, r11, r12, r20, r21, r22 = part.CFrame:GetComponents()
	local shape = if part.ClassName == "WedgePart" then "Wedge" else part.Shape.Name
	return {
		shape = shape,
		size = { part.Size.X, part.Size.Y, part.Size.Z },
		position = { x, y, z },
		rotation = { r00, r01, r02, r10, r11, r12, r20, r21, r22 },
	}
end

-- Collidable cells at height h: a set keyed by "i,j" on the STEP grid.
local function coverCells(root: any, h: number, MapFill: any): ({ [number]: boolean }, number)
	local n = math.floor(640 / STEP)
	local cells: { [number]: boolean } = {}
	for _, item in root:GetDescendants() do
		if item:IsA("BasePart") and item.CanCollide and item.Name ~= "Boundary" then
			local spec = asWorldPart(item)
			local m = spec.rotation
			local ex = 0.5
				* (math.abs(m[1]) * spec.size[1] + math.abs(m[2]) * spec.size[2] + math.abs(m[3]) * spec.size[3])
			local ey = 0.5
				* (math.abs(m[4]) * spec.size[1] + math.abs(m[5]) * spec.size[2] + math.abs(m[6]) * spec.size[3])
			local ez = 0.5
				* (math.abs(m[7]) * spec.size[1] + math.abs(m[8]) * spec.size[2] + math.abs(m[9]) * spec.size[3])
			local px, py, pz = spec.position[1], spec.position[2], spec.position[3]
			if h >= py - ey and h <= py + ey then
				local i0 = math.max(0, math.floor((px - ex + 320) / STEP))
				local i1 = math.min(n - 1, math.floor((px + ex + 320) / STEP))
				local j0 = math.max(0, math.floor((pz - ez + 320) / STEP))
				local j1 = math.min(n - 1, math.floor((pz + ez + 320) / STEP))
				for i = i0, i1 do
					local cx = -320 + (i + 0.5) * STEP
					for j = j0, j1 do
						local key = i * n + j
						if not cells[key] and MapFill.contains(spec, cx, h, -320 + (j + 0.5) * STEP) then
							cells[key] = true
						end
					end
				end
			end
		end
	end
	return cells, n
end

cases["map fill: cover per district and in the streets lands in the planned bands (about 4% -> 12-15%)"] = function(
	world
)
	local root, Map, MapFill = build(world)
	local cells, n = coverCells(root, Map.fillRules.chestHeight, MapFill)
	local total: { [string]: number } = {}
	local hit: { [string]: number } = {}
	local function add(region: string, covered: boolean)
		total[region] = (total[region] or 0) + 1
		hit[region] = (hit[region] or 0) + (if covered then 1 else 0)
	end
	for i = 0, n - 1 do
		local x = -320 + (i + 0.5) * STEP
		for j = 0, n - 1 do
			local z = -320 + (j + 0.5) * STEP
			local covered = cells[i * n + j] == true
			add("Whole", covered)
			local region = "Streets"
			for _, district in Map.districts do
				if (x - district.x) ^ 2 + (z - district.z) ^ 2 <= district.radius ^ 2 then
					region = district.id
					break
				end
			end
			add(region, covered)
		end
	end
	local report = {}
	for region, band in BANDS do
		local pct = 100 * (hit[region] or 0) / (total[region] or 1)
		table.insert(report, `{region} {string.format("%.1f", pct)}%`)
		assert(pct >= band[1] and pct <= band[2], `{region} cover {pct}% is outside {band[1]}-{band[2]}%`)
	end
end

cases["map fill: fight circles have no collidable cover at chest height; the fill keeps spawns clear"] = function(world)
	local root, Map, MapFill = build(world)
	local cells, n = coverCells(root, Map.fillRules.chestHeight, MapFill)
	local function covered(x: number, z: number): boolean
		local i, j = math.floor((x + 320) / STEP), math.floor((z + 320) / STEP)
		return cells[i * n + j] == true
	end
	for _, circle in Map.fightCircles do
		for dx = -circle.radius, circle.radius, STEP do
			for dz = -circle.radius, circle.radius, STEP do
				if dx * dx + dz * dz <= (circle.radius - STEP) ^ 2 then
					assert(
						not covered(circle.x + dx, circle.z + dz),
						`{circle.district} fight circle blocked at {dx},{dz}`
					)
				end
			end
		end
	end
	-- Spawns: the fill must keep 6 studs clear (Atomic's existing entrance post already stands 4 studs from the
	-- (95, 0) spawn; that predates the fill and is listed for the Studio pass instead).
	local fillCells = coverCells(root:FindFirstChild("Fill"), Map.fillRules.chestHeight, MapFill)
	local function filled(x: number, z: number): boolean
		local i, j = math.floor((x + 320) / STEP), math.floor((z + 320) / STEP)
		return fillCells[i * n + j] == true
	end
	local spots = table.clone(Map.spawnPoints)
	table.insert(spots, Map.firstSpawn)
	for _, spawn in spots do
		for dx = -6, 6, STEP do
			for dz = -6, 6, STEP do
				assert(not filled(spawn.x + dx, spawn.z + dz), `spawn at {spawn.x},{spawn.z} is covered`)
			end
		end
	end
end

cases["map fill: fill parts are anchored, decor is untouchable and unqueryable, no Neon or near-black"] = function(
	world
)
	local root = build(world)
	local fill = root:FindFirstChild("Fill")
	assert(fill, "StarshardCity.Fill exists")
	local parts, decor = 0, 0
	for _, item in fill:GetDescendants() do
		if item:IsA("BasePart") then
			parts += 1
			assert(item.Anchored, `{item:GetFullName()} is not anchored`)
			assert(item.CanTouch == false, `{item:GetFullName()} has CanTouch on (no traps)`)
			assert(item.Material.Name ~= "Neon", `{item:GetFullName()} is Neon`)
			local c = item.Color
			assert(c.R + c.G + c.B >= 0.35, `{item:GetFullName()} is near-black`)
			if not item.CanCollide then
				decor += 1
				assert(item.CanQuery == false, `decor {item:GetFullName()} still answers queries`)
			end
		end
	end
	assert(parts > 300 and parts <= 650, `fill parts {parts} outside 300-650`)
	assert(decor > 0, "some decor exists")
end

cases["map fill: one atomic, kit-hooked Model per prefab placement; the cooling tower steams"] = function(world)
	local root = build(world)
	local fill = root:FindFirstChild("Fill")
	local models, steam = 0, 0
	for _, item in fill:GetDescendants() do
		if item:IsA("Model") then
			models += 1
			assert(item.ModelStreamingMode.Name == "Atomic", `{item.Name} streams in pieces`)
			local hook = item:GetAttribute("KitHook")
			assert(type(hook) == "string" and #hook > 0, `{item.Name} has no KitHook`)
			assert(item:GetAttribute("Prefab") == item.Name, `{item.Name} Prefab attribute`)
		elseif item:IsA("ParticleEmitter") then
			steam += 1
			assert(item.Rate <= 5, "steam stays low-rate")
		end
	end
	assert(models >= 150, `only {models} fill models`)
	assert(steam >= 1, "the Atomic cooling tower has a steam emitter")
end

cases["map fill: Plaza's Starshard crystal is Glass with a PointLight, not Neon"] = function(world)
	local root = build(world)
	local found = false
	for _, item in root:GetDescendants() do
		if item:IsA("BasePart") and item:GetAttribute("KitHook") == "Starshard/CrystalMesh" then
			found = true
			assert(item.Material.Name == "Glass", "crystal core is Glass")
			local light = false
			for _, child in item:GetDescendants() do
				light = light or child:IsA("PointLight")
			end
			for _, child in (item.Parent :: any):GetDescendants() do
				light = light or child:IsA("PointLight")
			end
			assert(light, "the crystal keeps its PointLight")
		end
	end
	assert(found, "the Plaza crystal core exists")
end

return cases
