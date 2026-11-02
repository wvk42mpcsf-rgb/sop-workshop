--!strict
-- Builds the arena (workspace.StarshardCity; graphics-r1 renamed it from the neon-era "NeonNexus" in code) from the
-- shared layout with solid graybox routes and painted district trims, plus the world lighting.
-- graphics-r1: world paint comes only from Config.WorldPalette (concrete, rust, steel, warm dust): no pink, teal or
-- mint trims, signs or pads. Grove trees are bare, broken trunks of angled parts (no leaf balls). The dummy pad labels
-- are small placards (SurfaceGui, MaxDistance 60) at each pad's front edge, never a floating BillboardGui over the
-- dummy's own name tag. The look is resolved by Shared/Visual/LightingLook (Config.LightingVariant).
-- v0.14 (look-dev v3 golden storm, Lead Dev's pick): low warm sun under a storm deck (Config.Lighting), warm concrete
-- ground instead of the near-black slate, and NO Neon in the world (trims are painted SmoothPlastic; Neon stays on
-- heroes and VFX). Only colours and decor materials changed: every collidable part keeps its size, position,
-- collision and SmoothPlastic material (so friction and movement are unchanged).
-- map-fill: cover, edge facades, landmarks and rubble-ramp rooftops from Shared.Data.MapFill go under
-- StarshardCity.Fill.<group>, one atomic-streaming Model per prefab with Prefab/KitHook attributes for the kit swap.
-- The Plaza's Starshard crystal is Glass with its PointLight (was painted SmoothPlastic).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Lighting = game:GetService("Lighting")
local Map = require(ReplicatedStorage.Shared.Data.Map)
local MapFill = require(ReplicatedStorage.Shared.Data.MapFill)
local Config = require(ReplicatedStorage.Shared.Config)
local LightingLook = require(ReplicatedStorage.Shared.Visual.LightingLook)

local WorldService = {}
-- v0.14 warm daylight palette (look-dev v3): steel trims, worn-concrete buildings, warm concrete streets.
local slate = Color3.fromRGB(110, 116, 124)
local indigo = Color3.fromRGB(142, 138, 132)
local street = Color3.fromRGB(118, 116, 116) -- = WorldPalette.street (the darker paved bands)
-- 10:25 steer (TSB fight reference): a flat light-grey tiled arena floor (= WorldPalette.floorTile) with crisp grout
-- lines (tileFloor). Was a warm concrete 146, 136, 124.
local groundColor = Color3.fromRGB(170, 168, 168)
-- graphics-r1 materials pass: built-in materials from Config.Materials.World (no uploads). The world never uses Neon.
local function material(key: string): Enum.Material
	return (Enum.Material :: any)[(Config.Materials.World :: any)[key]] :: Enum.Material
end
local DECOR = material("trim") -- painted trim (Metal)
local BLOCK = material("block") -- buildings and walls (Concrete)
local STREET = material("street") -- the paved bands (Asphalt)
local ground = Map.groundY
WorldService.ROOT = "StarshardCity"

local function paint(key: string): Color3
	local triple = (Config.WorldPalette :: any)[key] :: { number }
	return Color3.fromRGB(triple[1], triple[2], triple[3])
end

local SIGN_TEXT = paint("signText")
local SIGN_STROKE = paint("signStroke")

type Props = {
	parent: Instance,
	name: string?,
	size: Vector3,
	cf: CFrame,
	color: Color3?,
	material: Enum.Material?,
	shape: Enum.PartType?,
	decor: boolean?,
	transparency: number?,
}

local function part(props: Props): BasePart
	local result = Instance.new("Part")
	result.Name = props.name or "Block"
	result.Anchored = true
	result.Size = props.size
	result.CFrame = props.cf
	result.Color = props.color or slate
	result.Material = props.material or BLOCK
	result.Shape = props.shape or Enum.PartType.Block
	result.Transparency = props.transparency or 0
	result.CanCollide = not props.decor
	result.CanQuery = not props.decor
	result.CanTouch = false
	result.CastShadow = not props.decor
	result.TopSurface = Enum.SurfaceType.Smooth
	result.BottomSurface = Enum.SurfaceType.Smooth
	result.Parent = props.parent
	return result
end

local function block(parent: Instance, size: Vector3, cf: CFrame, color: Color3?): BasePart
	return part({ parent = parent, size = size, cf = cf, color = color })
end

local function neon(parent: Instance, size: Vector3, cf: CFrame, color: Color3): BasePart
	-- Name kept from the neon era; v0.14 trims are painted (DECOR), not glowing.
	return part({ parent = parent, size = size, cf = cf, color = color, material = DECOR, decor = true })
end

-- Roblox cylinders run along local X; this turns their circular faces upward.
local function disc(
	parent: Instance,
	position: Vector3,
	radius: number,
	height: number,
	color: Color3,
	decor: boolean
): BasePart
	return part({
		parent = parent,
		size = Vector3.new(height, radius * 2, radius * 2),
		cf = CFrame.new(position) * CFrame.Angles(0, 0, math.pi / 2),
		color = color,
		shape = Enum.PartType.Cylinder,
		material = if decor then DECOR else BLOCK,
		decor = decor,
	})
end

local function label(parent: Instance, text: string): TextLabel
	local textLabel = Instance.new("TextLabel")
	textLabel.Size = UDim2.fromScale(1, 1)
	textLabel.BackgroundTransparency = 1
	textLabel.Text = text
	textLabel.TextColor3 = SIGN_TEXT
	textLabel.FontFace = Font.fromEnum(Enum.Font.FredokaOne)
	textLabel.TextScaled = true
	local stroke = Instance.new("UIStroke")
	stroke.Color = SIGN_STROKE
	stroke.Thickness = 2
	stroke.Parent = textLabel
	textLabel.Parent = parent
	return textLabel
end

local function rgb(triple: { number }): Color3
	return Color3.fromRGB(triple[1], triple[2], triple[3])
end

-- One named child of `parent` of class `className`, reused when present (a wrong class is replaced).
local function effect(parent: Instance, className: string, name: string): Instance
	local existing = parent:FindFirstChild(name)
	if existing and existing.ClassName ~= className then
		existing:Destroy()
		existing = nil
	end
	local made = existing or Instance.new(className :: any)
	made.Name = name
	return made
end

-- v0.14 golden storm (Config.Lighting = look-dev v3 goldenstorm-a). Names stay "Nexus*" so Controllers/Quality
-- still finds the Bloom it scales per tier. Phone-safe: built-in effects only, no textures or asset ids.
-- `variant` (a Config.LightingVariants key or "v3") defaults to Config.LightingVariant. Re-callable: every effect is
-- found by name and updated in place (the Studio dev hook uses that for the A/B).
local function applyLighting(variant: string?)
	local name = variant or Config.LightingVariant
	local look = LightingLook.resolve(Config.Lighting, Config.LightingVariants, name) :: typeof(Config.Lighting)
	Lighting:SetAttribute("LookVariant", if (Config.LightingVariants :: any)[name] then name else "v3")
	Lighting.ClockTime = look.ClockTime
	Lighting.GeographicLatitude = look.GeographicLatitude
	Lighting.Brightness = look.Brightness
	Lighting.Ambient = rgb(look.Ambient)
	Lighting.OutdoorAmbient = rgb(look.OutdoorAmbient)
	Lighting.ColorShift_Top = rgb(look.ColorShiftTop)
	Lighting.ColorShift_Bottom = rgb(look.ColorShiftBottom)
	Lighting.ExposureCompensation = look.ExposureCompensation
	Lighting.EnvironmentDiffuseScale = look.EnvironmentDiffuseScale
	Lighting.EnvironmentSpecularScale = look.EnvironmentSpecularScale
	Lighting.ShadowSoftness = look.ShadowSoftness
	Lighting.GlobalShadows = true

	local bloom = effect(Lighting, "BloomEffect", "NexusBloom") :: BloomEffect
	bloom.Intensity = look.Bloom.Intensity
	bloom.Size = look.Bloom.Size
	bloom.Threshold = look.Bloom.Threshold
	bloom.Parent = Lighting

	local air = effect(Lighting, "Atmosphere", "NexusAtmosphere") :: Atmosphere
	air.Density = look.Atmosphere.Density
	air.Offset = look.Atmosphere.Offset
	air.Color = rgb(look.Atmosphere.Color)
	air.Decay = rgb(look.Atmosphere.Decay)
	air.Glare = look.Atmosphere.Glare
	air.Haze = look.Atmosphere.Haze
	air.Parent = Lighting

	local correction = effect(Lighting, "ColorCorrectionEffect", "NexusGrade") :: ColorCorrectionEffect
	correction.TintColor = rgb(look.ColorCorrection.TintColor)
	correction.Saturation = look.ColorCorrection.Saturation
	correction.Contrast = look.ColorCorrection.Contrast
	correction.Brightness = look.ColorCorrection.Brightness
	correction.Parent = Lighting

	local rays = effect(Lighting, "SunRaysEffect", "NexusRays") :: SunRaysEffect
	rays.Intensity = look.SunRays.Intensity
	rays.Spread = look.SunRays.Spread
	rays.Parent = Lighting

	-- Built-in default skybox textures (no uploads); a big sun disc reads through cloud gaps; no stars.
	local sky = effect(Lighting, "Sky", "StarshardSky") :: Sky
	sky.SunAngularSize = look.Sky.SunAngularSize
	sky.MoonAngularSize = look.Sky.MoonAngularSize
	sky.StarCount = look.Sky.StarCount
	sky.CelestialBodiesShown = true
	sky.Parent = Lighting

	local terrain = workspace:FindFirstChildOfClass("Terrain")
	if terrain then
		local clouds = effect(terrain, "Clouds", "StarshardClouds") :: Clouds
		clouds.Cover = look.Clouds.Cover
		clouds.Density = look.Clouds.Density
		clouds.Color = rgb(look.Clouds.Color)
		clouds.Parent = terrain
	end
end

local function plaza(parent: Instance, district: Map.District, color: Color3)
	local center = Vector3.new(district.x, ground, district.z)
	for step = 1, 3 do
		disc(parent, center + Vector3.new(0, step - 0.5, 0), district.radius - step * 7, 1, indigo, false)
	end
	for level = 0, 5 do
		local width = 22 - level * 3
		block(
			parent,
			Vector3.new(width, 13, width),
			CFrame.new(center + Vector3.new(0, 9.5 + level * 13, 0)) * CFrame.Angles(0, level * 0.3, 0),
			indigo
		)
	end
	neon(parent, Vector3.new(4, 83, 4), CFrame.new(center + Vector3.new(0, 44.5, 0)), color)
	-- The Starshard crystal (Plaza landmark): Glass, lit from inside by its PointLight. Decor (no collision).
	-- graphics-r1: warm amber (WorldPalette.crystal), not the district purple.
	local amber = paint("crystal")
	local star = center + Vector3.new(0, 94, 0)
	local function crystal(size: Vector3, cf: CFrame): BasePart
		local shard = part({
			parent = parent,
			name = "Starshard",
			size = size,
			cf = cf,
			color = amber,
			material = Enum.Material.Glass,
			transparency = 0.2,
			decor = true,
		})
		return shard
	end
	local core = crystal(Vector3.new(7, 7, 7), CFrame.new(star) * CFrame.Angles(0, 0, math.pi / 4))
	core:SetAttribute("KitHook", "Starshard/CrystalMesh")
	for index = 0, 4 do
		local angle = index * math.pi * 2 / 5
		crystal(Vector3.new(3.4, 14, 3.4), CFrame.new(star) * CFrame.Angles(0, 0, angle) * CFrame.new(0, 6, 0))
	end
	local light = Instance.new("PointLight")
	light.Color = amber
	light.Brightness = 3
	light.Range = 60
	light.Parent = core
	for index = 0, 3 do
		local cf = CFrame.new(center) * CFrame.Angles(0, index * math.pi / 2, 0) * CFrame.new(0, 5, -39)
		block(parent, Vector3.new(23, 4, 4), cf, slate)
		neon(parent, Vector3.new(23, 0.3, 4.2), cf * CFrame.new(0, 2.2, 0), color)
	end
end

local function skyline(parent: Instance, district: Map.District, color: Color3, random: Random)
	for index = 1, 9 do
		local angle = (index - 1) * math.pi * 2 / 9
		local radius = district.radius * 0.65
		local x, z = district.x + math.cos(angle) * radius, district.z + math.sin(angle) * radius
		local height = random:NextInteger(40, 110)
		local width = random:NextInteger(20, 28)
		block(parent, Vector3.new(width, height, width), CFrame.new(x, ground + height / 2, z), indigo)
		for y = 20, height, 20 do
			for side = 0, 3 do
				local cf = CFrame.new(x, ground + y, z) * CFrame.Angles(0, side * math.pi / 2, 0)
				neon(parent, Vector3.new(width + 0.6, 0.7, 0.7), cf * CFrame.new(0, 0, width / 2), color)
			end
		end
		for side = 0, 3 do
			neon(
				parent,
				Vector3.new(width + 1, 1, 1),
				CFrame.new(x, ground + height + 0.2, z)
					* CFrame.Angles(0, side * math.pi / 2, 0)
					* CFrame.new(0, 0, width / 2),
				color
			)
		end
		if index <= 3 then
			for step = 1, 5 do
				block(
					parent,
					Vector3.new(13, step * 3, 8),
					CFrame.new(x, ground + step * 1.5, z + width / 2 + 44 - step * 8),
					slate
				)
			end
			block(parent, Vector3.new(20, 15, 18), CFrame.new(x, ground + 7.5, z + width / 2 + 9), slate)
			local board = CFrame.new(x, ground + 26, z + width / 2 + 1)
			neon(parent, Vector3.new(24, 12, 1), board, color)
			block(parent, Vector3.new(21, 9, 1.2), board, slate)
		end
	end
end

local function atomic(parent: Instance, district: Map.District, color: Color3)
	local origin = CFrame.new(district.x, ground, district.z)
	for side = -1, 1, 2 do
		block(parent, Vector3.new(34, 20, 40), origin * CFrame.new(side * 55, 10, 25), indigo)
		neon(parent, Vector3.new(35, 1, 41), origin * CFrame.new(side * 55, 20.6, 25), color)
	end
	for index = -1, 1 do
		local position = Vector3.new(district.x + index * 35, ground + 19, district.z - 53)
		local tank = disc(parent, position, 12, 36, paint("glass"), false)
		tank.Material = Enum.Material.Glass
		tank.Transparency = 0.65
		local liquid = disc(parent, position - Vector3.new(0, 4, 0), 10.5, 26, paint("murk"), true)
		liquid.Transparency = 0.25
		disc(parent, position + Vector3.new(0, 18, 0), 13, 2, color, true)
		disc(parent, position - Vector3.new(0, 18, 0), 13, 2, slate, false)
		part({
			parent = parent,
			size = Vector3.new(35, 4, 4),
			cf = origin * CFrame.new(index * 35, 7, -28),
			shape = Enum.PartType.Cylinder,
			color = street,
		})
	end
	block(parent, Vector3.new(42, 3, 42), origin * CFrame.new(0, 1.5, 12), slate)
	part({
		parent = parent,
		size = Vector3.new(36, 36, 36),
		cf = origin * CFrame.new(0, 3, 12),
		shape = Enum.PartType.Ball,
		color = color,
		material = Enum.Material.Glass,
		transparency = 0.5,
	})
	neon(parent, Vector3.new(5, 20, 5), origin * CFrame.new(0, 10, 12), color)
end

local function academy(parent: Instance, district: Map.District, color: Color3)
	local origin = CFrame.new(district.x, ground, district.z)
	block(parent, Vector3.new(115, 1, 95), origin * CFrame.new(0, 0.5, 0), street)
	block(parent, Vector3.new(78, 28, 28), origin * CFrame.new(0, 14, -37), indigo)
	for index = -3, 3 do
		disc(parent, Vector3.new(district.x + index * 11, ground + 12, district.z - 16), 2.4, 24, street, false)
	end
	for step = 1, 3 do
		block(parent, Vector3.new(92 - step * 8, 3, 46 - step * 5), origin * CFrame.new(0, 27 + step * 3, -31), slate)
		neon(
			parent,
			Vector3.new(92 - step * 8, 0.5, 1),
			origin * CFrame.new(0, 28.6 + step * 3, -8 - step * 2.5),
			color
		)
	end
	block(parent, Vector3.new(17, 58, 17), origin * CFrame.new(64, 29, -32), indigo)
	block(parent, Vector3.new(22, 4, 22), origin * CFrame.new(64, 59, -32), slate)
	local clock = disc(parent, Vector3.new(district.x + 64, ground + 47, district.z - 23), 6, 0.8, color, true)
	clock.CFrame = origin * CFrame.new(64, 47, -23) * CFrame.Angles(0, math.pi / 2, 0)
	block(parent, Vector3.new(0.7, 4, 0.8), origin * CFrame.new(64, 48.5, -22.3), slate)
	block(parent, Vector3.new(3, 0.7, 0.8), origin * CFrame.new(65, 47, -22.3), slate)
	for side = -1, 1, 2 do
		block(parent, Vector3.new(8, 5, 42), origin * CFrame.new(side * 48, 3, 18), paint("dustDark"))
	end
end

-- graphics-r1: a bare, storm-broken trunk from angled parts (no leaf balls). The collidable base keeps the old
-- trunk's footprint and height (radius 2.5, `height` studs) so movement and cover are unchanged; the leaning upper
-- trunk, two snapped limbs and the jagged crown wedge are decor (no collision, no query). Angles come from `index`
-- (no extra Random calls, so everything built after the Grove keeps its seed).
local function brokenTree(parent: Instance, base: Vector3, height: number, index: number)
	local bark, barkDark = paint("bark"), paint("barkDark")
	local trunk = disc(parent, base + Vector3.new(0, height / 2, 0), 2.5, height, barkDark, false)
	trunk.Material = Enum.Material.Wood
	local yaw = index * 2.4
	local lean = math.rad(10 + (index % 3) * 6)
	local topAt = CFrame.new(base + Vector3.new(0, height - 0.6, 0)) * CFrame.Angles(0, yaw, 0)
	local upper = height * 0.55
	local upperCf = topAt * CFrame.Angles(lean, 0, 0) * CFrame.new(0, upper / 2, 0)
	part({
		parent = parent,
		name = "TreeUpper",
		size = Vector3.new(3.2, upper, 3.2),
		cf = upperCf,
		color = bark,
		material = Enum.Material.Wood,
		decor = true,
	})
	for side = -1, 1, 2 do
		local length = 5 + (index + side) % 3
		local limbCf = upperCf
			* CFrame.new(0, upper * (if side < 0 then 0.05 else 0.3), 0)
			* CFrame.Angles(0, side * 1.2, side * math.rad(52))
			* CFrame.new(0, length / 2, 0)
		part({
			parent = parent,
			name = "TreeLimb",
			size = Vector3.new(1.2, length, 1.2),
			cf = limbCf,
			color = bark,
			material = Enum.Material.Wood,
			decor = true,
		})
	end
	local crown = Instance.new("WedgePart")
	crown.Name = "TreeSnap"
	crown.Anchored = true
	crown.CanCollide = false
	crown.CanQuery = false
	crown.CanTouch = false
	crown.CastShadow = false
	crown.Size = Vector3.new(3.2, 2.2, 3.2)
	crown.CFrame = upperCf * CFrame.new(0, upper / 2 + 1.1, 0)
	crown.Color = barkDark
	crown.Material = Enum.Material.Wood
	crown.Parent = parent
end

local function grove(parent: Instance, district: Map.District, color: Color3, random: Random)
	local lawn =
		disc(parent, Vector3.new(district.x, ground + 0.2, district.z), district.radius, 0.4, paint("dustDark"), false)
	lawn.Material = Enum.Material.Ground -- graphics-r1: dry dust yard (was a green lawn)
	for index = 1, 12 do
		local angle = index * math.pi * 2 / 12
		local radius = district.radius * 0.78
		local x, z = district.x + math.cos(angle) * radius, district.z + math.sin(angle) * radius
		local height = random:NextInteger(12, 19)
		brokenTree(parent, Vector3.new(x, ground, z), height, index)
	end
	for index = 0, 31 do
		-- Openings on both main approaches preserve access to the courtyard.
		if index % 16 > 1 and index % 16 < 14 then
			local angle = index * math.pi * 2 / 32
			local cf = CFrame.new(district.x, ground, district.z)
				* CFrame.Angles(0, angle, 0)
				* CFrame.new(0, 0, -district.radius + 4)
			block(parent, Vector3.new(2, 5, 2), cf * CFrame.new(0, 2.5, 0), slate)
			block(parent, Vector3.new(20, 1, 1), cf * CFrame.new(0, 3, 0), indigo)
		end
	end
	for index, pad in Map.dummyPads do
		local ring = disc(parent, Vector3.new(pad.x, ground + 0.55, pad.z), 5.3, 0.25, color, true)
		ring.Name = "DummyPad_" .. index
		local inset = disc(parent, Vector3.new(pad.x, ground + 0.7, pad.z), 4.5, 0.15, slate, true)
		inset.Material = material("inset")
		-- graphics-r1: the label is a small placard at the pad's front edge (toward the spawn side, +Z), tilted up to
		-- read from the third-person camera. A SurfaceGui (MaxDistance 60) instead of the R133 BillboardGui, so it
		-- never floats over the dummy's own Humanoid name / health tag or a sign behind it, and never covers a fight.
		local placard = part({
			parent = parent,
			name = "DummyPad_" .. index .. "_Placard",
			size = Vector3.new(6.4, 1.5, 0.3),
			cf = CFrame.lookAt(
				Vector3.new(pad.x, ground + 1.15, pad.z + 6.4),
				Vector3.new(pad.x, ground + 1.15, pad.z + 6.4) + Vector3.new(0, 0.55, 1)
			),
			color = paint("concreteDark"),
			material = Enum.Material.Concrete,
			decor = true,
		})
		local gui = Instance.new("SurfaceGui")
		gui.Face = Enum.NormalId.Front
		gui.CanvasSize = Vector2.new(400, 94)
		gui.MaxDistance = 60
		gui.LightInfluence = 0.4
		gui.Parent = placard
		label(gui, pad.label)
	end
end

local function entrance(parent: Instance, district: Map.District, color: Color3)
	local direction = Vector3.new(district.x, 0, district.z)
	if direction.Magnitude < 1 then
		direction = Vector3.new(0, 0, -1)
	end
	local position = Vector3.new(district.x, ground, district.z) - direction.Unit * (district.radius - 12)
	local cf = CFrame.lookAt(position, position - direction.Unit)
	for side = -1, 1, 2 do
		block(parent, Vector3.new(5, 20, 7), cf * CFrame.new(side * 22, 10, 0), indigo)
		neon(parent, Vector3.new(1, 18, 7.2), cf * CFrame.new(side * 22, 10, 0), color)
	end
	local sign = block(parent, Vector3.new(49, 8, 7), cf * CFrame.new(0, 22, 0), slate)
	neon(parent, Vector3.new(49, 1, 7.3), cf * CFrame.new(0, 26.5, 0), color)
	for _, face in { Enum.NormalId.Front, Enum.NormalId.Back } do
		local gui = Instance.new("SurfaceGui")
		gui.Face = face
		gui.CanvasSize = Vector2.new(600, 100)
		gui.Parent = sign
		label(gui, district.name)
	end
end

-- SmoothPlastic's physical properties (density, friction, elasticity), so fill cover in other materials feels the
-- same underfoot and on knockback as the v0.14 collidables.
local PLASTIC_FEEL = PhysicalProperties.new(0.7, 0.2, 0.5, 1, 1)

local function accentFor(group: string): Color3
	for _, district in Map.districts do
		if district.id == group then
			local base = Color3.fromRGB(150, 144, 136)
			-- graphics-r1: the district's WorldPalette trim over concrete (no district hue in world paint)
			return base:Lerp(paint((Config.WorldPalette.Trim :: any)[group] or "concrete"), 0.6)
		end
	end
	return paint("streetAccent") -- streets and edges
end

local function steam(parent: BasePart)
	local emitter = Instance.new("ParticleEmitter")
	emitter.Name = "Steam"
	emitter.Rate = 3 -- slow and low (a phone-FPS check in Studio decides whether Low tier drops it)
	emitter.Lifetime = NumberRange.new(6, 9)
	emitter.Speed = NumberRange.new(4, 6)
	emitter.SpreadAngle = Vector2.new(12, 12)
	emitter.EmissionDirection = Enum.NormalId.Right -- a cylinder's +X is up once it stands on end
	emitter.Size = NumberSequence.new(8, 22)
	emitter.Transparency = NumberSequence.new(0.55, 1)
	emitter.Color = ColorSequence.new(Color3.fromRGB(236, 232, 226))
	emitter.LightEmission = 0
	emitter.Parent = parent
end

local SHAPES: { [string]: Enum.PartType } = {
	Block = Enum.PartType.Block,
	Cylinder = Enum.PartType.Cylinder,
	Ball = Enum.PartType.Ball,
}

-- Builds Shared.Data.MapFill's layout: StarshardCity.Fill.<group>.<prefab Model>. Each Model streams atomically (a
-- crate never pops in half built) and carries Prefab + KitHook attributes: replace its parts with the named kit
-- mesh at the same pivot (keep the collidable footprint; ./check.sh re-checks coverage and clearances).
local function fill(root: Instance)
	local folder = Instance.new("Folder")
	folder.Name = "Fill"
	folder.Parent = root
	local groups: { [string]: Folder } = {}
	local models: { [number]: Model } = {}
	for index, placement in MapFill.layout.placements do
		local group = groups[placement.group]
		if not group then
			local made = Instance.new("Folder")
			made.Name = placement.group
			made.Parent = folder
			groups[placement.group] = made
			group = made
		end
		local model = Instance.new("Model")
		model.Name = placement.prefab
		model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
		model:SetAttribute("Prefab", placement.prefab)
		model:SetAttribute("KitHook", MapFill.PREFABS[placement.prefab].kitHook)
		model.WorldPivot = CFrame.new(placement.x, placement.y, placement.z)
			* CFrame.Angles(0, math.rad(placement.yaw), 0)
		model.Parent = group
		models[index] = model
	end
	for _, spec in MapFill.layout.parts do
		local fillPaint = MapFill.PAINTS[spec.paint]
		local color = if spec.paint == "accent" then accentFor(spec.group) else rgb(fillPaint.rgb)
		local fillMaterial = if spec.paint == "accent"
			then material("accent")
			else (Enum.Material :: any)[fillPaint.material] :: Enum.Material
		local p = spec.position
		local r = spec.rotation
		local cf = CFrame.new(p[1], p[2], p[3], r[1], r[2], r[3], r[4], r[5], r[6], r[7], r[8], r[9])
		local result: BasePart
		if spec.shape == "Wedge" then
			result = Instance.new("WedgePart")
		else
			local shaped = Instance.new("Part")
			shaped.Shape = SHAPES[spec.shape]
			result = shaped
		end
		result.Name = spec.prefab
		result.Anchored = true
		result.Size = Vector3.new(spec.size[1], spec.size[2], spec.size[3])
		result.CFrame = cf
		result.Color = color
		result.Material = fillMaterial
		result.CanCollide = not spec.decor
		result.CanQuery = not spec.decor
		result.CanTouch = false
		result.CastShadow = not spec.small
		result.TopSurface = Enum.SurfaceType.Smooth
		result.BottomSurface = Enum.SurfaceType.Smooth
		if not spec.decor then
			result.CustomPhysicalProperties = PLASTIC_FEEL
		end
		result.Parent = models[spec.placement]
		if spec.steam then
			steam(result)
		end
	end
end

-- graphics-r1: re-applies the world look with a Config.LightingVariants name ("v3" = base). Used at start() with the
-- configured variant, and by the Studio-only StarshardDev.SetLightingVariant hook for A/B shots.
function WorldService.applyLighting(variant: string?): ()
	applyLighting(variant)
end

function WorldService.groundHeightAt(x: number, z: number): number
	local folder = workspace:FindFirstChild(WorldService.ROOT)
	if not folder or not folder:IsA("Folder") then
		return ground
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { folder }
	local hit = workspace:Raycast(
		Vector3.new(x, 400, z),
		Vector3.new(0, -math.max(800, 401 - Config.Map.KillHeight), 0),
		params
	)
	return if hit then hit.Position.Y else ground
end

-- 10:25 steer: crisp grout lines over the whole ground, one thin dark strip per tile edge (Config.ArenaFloor). They sit
-- just above the ground (GroutHeight) and below every street / district disc, so they only show on open floor.
-- Decor: no collision, query, touch or shadow. 640 / 16 + 1 = 41 strips a side = 82 parts.
local function tileFloor(root: Instance)
	local folder = Instance.new("Folder")
	folder.Name = "ArenaFloor"
	folder.Parent = root
	local floor = Config.ArenaFloor
	local grout = paint("grout")
	local half = Map.size / 2
	local lines = math.floor(Map.size / floor.Tile)
	for index = 0, lines do
		local offset = -half + index * floor.Tile
		for axis = 0, 1 do
			local size = if axis == 0
				then Vector3.new(floor.GroutWidth, floor.GroutHeight, Map.size)
				else Vector3.new(Map.size, floor.GroutHeight, floor.GroutWidth)
			local at = if axis == 0
				then Vector3.new(offset, ground + floor.GroutHeight / 2, 0)
				else Vector3.new(0, ground + floor.GroutHeight / 2, offset)
			part({
				parent = folder,
				name = "Grout",
				size = size,
				cf = CFrame.new(at),
				color = grout,
				material = DECOR,
				decor = true,
			})
		end
	end
end

-- 10:25 steer: dark trees around the edge of the map (the reference's tree line). Each is a broken trunk (brokenTree)
-- plus a dark muted canopy of two tilted blocks (decor). Deterministic from the index: no Random calls, so the
-- seeded districts and the fill keep their layout.
WorldService.EDGE_TREES = 32
local function edgeTrees(root: Instance)
	local folder = Instance.new("Folder")
	folder.Name = "EdgeTrees"
	folder.Parent = root
	local canopy, canopyDark = paint("canopy"), paint("canopyDark")
	local inset = Map.size / 2 - 12
	local perSide = WorldService.EDGE_TREES / 4
	for side = 0, 3 do
		for step = 0, perSide - 1 do
			local index = side * perSide + step
			local along = -inset + (step + 0.5) * (2 * inset / perSide) + ((index * 7) % 5 - 2)
			local local2 = CFrame.Angles(0, side * math.pi / 2, 0) * CFrame.new(along, 0, inset)
			local base = Vector3.new(local2.Position.X, ground, local2.Position.Z)
			local height = 13 + (index * 5) % 7
			brokenTree(folder, base, height, index)
			for layer = 0, 1 do
				local size = if layer == 0 then Vector3.new(11, 6, 10) else Vector3.new(8, 5, 8)
				local leaves = part({
					parent = folder,
					name = "TreeCanopy",
					size = size,
					cf = CFrame.new(base + Vector3.new(0, height + 2.5 + layer * 3.2, 0))
						* CFrame.Angles(0, index * 0.9 + layer * 0.7, math.rad(if layer == 0 then 6 else -8)),
					color = if layer == 0 then canopyDark else canopy,
					material = Enum.Material.Grass,
					decor = true,
				})
				leaves.CastShadow = true -- soft canopy shadows on the light floor (decor otherwise)
			end
		end
	end
end

function WorldService.start(): ()
	applyLighting()
	local existing = workspace:FindFirstChild(WorldService.ROOT)
	if existing and existing:IsA("Folder") then
		return
	end
	local root = Instance.new("Folder")
	root.Name = WorldService.ROOT
	root.Parent = workspace
	-- R133: Workspace.FallenPartsDestroyHeight is set in default.project.json (= Config.Map.KillHeight, checked by
	-- tests/Project.spec.luau). Scripts can't write it (PluginOrOpenCloud); doing so crashed the v11 boot.
	local floor = block(root, Vector3.new(Map.size, 8, Map.size), CFrame.new(0, ground - 4, 0), groundColor)
	floor.Name = "ArenaGround"
	floor.Material = BLOCK -- Concrete
	tileFloor(root)
	edgeTrees(root)
	for index = 0, 47 do
		local angle = index * math.pi * 2 / 48
		local band = block(
			root,
			Vector3.new(15, 0.15, 24),
			CFrame.new(math.sin(angle) * 87, ground + 0.075, math.cos(angle) * 87) * CFrame.Angles(0, angle, 0),
			street
		)
		band.Material = STREET
	end
	for side = 0, 3 do
		part({
			parent = root,
			name = "Boundary",
			size = Vector3.new(Map.size + 8, 120, 4),
			cf = CFrame.new(0, ground + 60, 0)
				* CFrame.Angles(0, side * math.pi / 2, 0)
				* CFrame.new(0, 0, Map.size / 2 + 2),
			transparency = 1,
		})
	end
	local random = Random.new(7)
	for _, district in Map.districts do
		local folder = Instance.new("Folder")
		folder.Name = district.id
		folder.Parent = root
		local color = paint((Config.WorldPalette.Trim :: any)[district.id] or "concrete")
		if district.id ~= "Plaza" then
			local endpoint = Vector3.new(district.x, ground + 0.1, district.z)
			local start = Vector3.new(0, ground + 0.1, 0)
			local road = block(
				root,
				Vector3.new(24, 0.2, endpoint.Magnitude),
				CFrame.lookAt((start + endpoint) / 2, endpoint),
				street
			)
			road.Material = STREET
		end
		if district.id == "Plaza" then
			plaza(folder, district, color)
		elseif district.id == "Skyline" then
			skyline(folder, district, color, random)
		elseif district.id == "Atomic" then
			atomic(folder, district, color)
		elseif district.id == "Academy" then
			academy(folder, district, color)
		elseif district.id == "Grove" then
			grove(folder, district, color, random)
		end
		entrance(folder, district, color)
	end
	fill(root)
	for _, point in Map.spawnPoints do
		local y = WorldService.groundHeightAt(point.x, point.z)
		disc(root, Vector3.new(point.x, y + 0.12, point.z), 3, 0.2, paint("spawnPad"), true)
	end
end

return WorldService
