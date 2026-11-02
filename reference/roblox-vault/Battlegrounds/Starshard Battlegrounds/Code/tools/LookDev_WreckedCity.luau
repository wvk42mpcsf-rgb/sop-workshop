-- Starshard look-dev test scene (R131): a daytime battle in a half-wrecked city.
-- Written by Lead Dev's Claude, 2026-10-22. Not run in Studio yet.
--
-- HOW TO USE (Studio, Lead Dev's PC):
--   1. File > New > Baseplate. Do NOT open the v11/v12 game place: this script rewrites Lighting.
--   2. View > Command Bar, paste this whole file, press Enter.
--   3. In the Properties panel set Lighting.LightingStyle to Realistic (the old "Future"); scripts can't set it.
--   (Codex Roblox Developer's ready-made places in Documents\Starshard Battlegrounds\lookdev\ are the main
--    starting point. This script is a second, standalone variant: more towers, cars, craters and fires.)
--   4. For screenshots, run one line per shot in the command bar, e.g.
--        workspace.CurrentCamera.CFrame = workspace.LookDev_WreckedCity.Shots.Shot1.CFrame
--      then press the Screenshot button (or Win+Shift+S). Save them to
--      Roblox/Battlegrounds/Starshard Battlegrounds/VFX Mockups/ as lookdev-1.png ... lookdev-4.png.
--   5. Save the place as a NEW file, e.g. Documents\Starshard Battlegrounds\exports\lookdev-wrecked-city.rbxlx.
--
-- Change MOOD below to "storm" for the stormy-sky variant. Engine assets only: Parts, built-in
-- particle textures (rbxasset://), Atmosphere, Clouds. Nothing is uploaded, bought or published.

local MOOD = "golden" -- "golden" or "storm"

local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

if #ReplicatedStorage:GetChildren() > 0 or #ServerScriptService:GetChildren() > 0 then
	error("LookDev: this looks like a game place (ReplicatedStorage or ServerScriptService isn't empty). Open a new Baseplate and run it there.")
end

local MOODS = {
	golden = {
		ClockTime = 17.4, Brightness = 3.2, ExposureCompensation = 0.1,
		Ambient = Color3.fromRGB(70, 60, 55), OutdoorAmbient = Color3.fromRGB(150, 125, 110),
		ShiftTop = Color3.fromRGB(255, 200, 140), ShiftBottom = Color3.fromRGB(60, 40, 30),
		AtmoColor = Color3.fromRGB(245, 190, 140), AtmoDecay = Color3.fromRGB(120, 85, 70),
		Density = 0.34, Haze = 2.2, Glare = 1.4,
		CloudCover = 0.6, CloudDensity = 0.5, CloudColor = Color3.fromRGB(255, 214, 180),
		Tint = Color3.fromRGB(255, 240, 222), Saturation = 0.1,
	},
	storm = {
		ClockTime = 15.2, Brightness = 2.2, ExposureCompensation = 0,
		Ambient = Color3.fromRGB(60, 62, 70), OutdoorAmbient = Color3.fromRGB(115, 118, 128),
		ShiftTop = Color3.fromRGB(255, 220, 180), ShiftBottom = Color3.fromRGB(40, 40, 50),
		AtmoColor = Color3.fromRGB(170, 160, 150), AtmoDecay = Color3.fromRGB(80, 80, 90),
		Density = 0.42, Haze = 2.8, Glare = 0.6,
		CloudCover = 0.86, CloudDensity = 0.8, CloudColor = Color3.fromRGB(150, 150, 160),
		Tint = Color3.fromRGB(240, 238, 235), Saturation = -0.05,
	},
}
local M = MOODS[MOOD] or MOODS.golden

---------------------------------------------------------------- lighting
for _, child in Lighting:GetChildren() do
	if child:IsA("PostEffect") or child:IsA("Atmosphere") or child:IsA("Sky") then
		child:Destroy()
	end
end
Lighting.ClockTime = M.ClockTime
Lighting.GeographicLatitude = 30
Lighting.Brightness = M.Brightness
Lighting.ExposureCompensation = M.ExposureCompensation
Lighting.Ambient = M.Ambient
Lighting.OutdoorAmbient = M.OutdoorAmbient
Lighting.ColorShift_Top = M.ShiftTop
Lighting.ColorShift_Bottom = M.ShiftBottom
Lighting.EnvironmentDiffuseScale = 1
Lighting.EnvironmentSpecularScale = 0.6
Lighting.GlobalShadows = true
Lighting.ShadowSoftness = 0.15

local atmosphere = Instance.new("Atmosphere")
atmosphere.Density = M.Density
atmosphere.Offset = 0.2
atmosphere.Color = M.AtmoColor
atmosphere.Decay = M.AtmoDecay
atmosphere.Glare = M.Glare
atmosphere.Haze = M.Haze
atmosphere.Parent = Lighting

local sky = Instance.new("Sky") -- default skybox textures
sky.SunAngularSize = 16
sky.Parent = Lighting

local bloom = Instance.new("BloomEffect") -- subtle: daytime, no neon look
bloom.Intensity = 0.35
bloom.Size = 28
bloom.Threshold = 1.6
bloom.Parent = Lighting

local grade = Instance.new("ColorCorrectionEffect")
grade.Brightness = 0.02
grade.Contrast = 0.12
grade.Saturation = M.Saturation
grade.TintColor = M.Tint
grade.Parent = Lighting

local rays = Instance.new("SunRaysEffect")
rays.Intensity = 0.1
rays.Spread = 0.7
rays.Parent = Lighting

local clouds = workspace.Terrain:FindFirstChildOfClass("Clouds") or Instance.new("Clouds")
clouds.Cover = M.CloudCover
clouds.Density = M.CloudDensity
clouds.Color = M.CloudColor
clouds.Parent = workspace.Terrain

---------------------------------------------------------------- helpers
local old = workspace:FindFirstChild("LookDev_WreckedCity")
if old then
	old:Destroy()
end
local root = Instance.new("Folder")
root.Name = "LookDev_WreckedCity"
local rng = Random.new(1331)

local function part(parent: Instance, size: Vector3, cf: CFrame, material: Enum.Material, color: Color3, name: string?): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Size = size
	p.CFrame = cf
	p.Material = material
	p.Color = color
	p.Name = name or "Part"
	p.Parent = parent
	return p
end

local function folder(name: string): Folder
	local f = Instance.new("Folder")
	f.Name = name
	f.Parent = root
	return f
end

local CONCRETE = { Color3.fromRGB(150, 143, 132), Color3.fromRGB(128, 122, 114), Color3.fromRGB(168, 158, 142), Color3.fromRGB(112, 108, 104) }
local BRICK = { Color3.fromRGB(150, 92, 70), Color3.fromRGB(128, 84, 66) }
local GLASS = Color3.fromRGB(70, 82, 96)
local function pick(list)
	return list[rng:NextInteger(1, #list)]
end

---------------------------------------------------------------- streets
local streets = folder("Streets")
part(streets, Vector3.new(700, 0.2, 700), CFrame.new(0, 0.1, 0), Enum.Material.Concrete, Color3.fromRGB(132, 126, 118), "Ground")
part(streets, Vector3.new(36, 0.25, 700), CFrame.new(0, 0.15, 0), Enum.Material.Asphalt, Color3.fromRGB(62, 60, 58), "AvenueNS")
part(streets, Vector3.new(700, 0.25, 36), CFrame.new(0, 0.15, 0), Enum.Material.Asphalt, Color3.fromRGB(62, 60, 58), "AvenueEW")
for i = -16, 16 do
	if math.abs(i) > 1 then
		part(streets, Vector3.new(0.6, 0.05, 6), CFrame.new(0, 0.3, i * 20), Enum.Material.SmoothPlastic, Color3.fromRGB(214, 186, 96), "LaneMark")
		part(streets, Vector3.new(6, 0.05, 0.6), CFrame.new(i * 20, 0.3, 0), Enum.Material.SmoothPlastic, Color3.fromRGB(214, 186, 96), "LaneMark")
	end
end
-- craters on the road
for _ = 1, 6 do
	local x, z = rng:NextNumber(-14, 14), rng:NextNumber(-160, 160)
	if rng:NextNumber() < 0.5 then x, z = z, x end
	if math.abs(x) > 22 or math.abs(z) > 22 then
		local r = rng:NextNumber(6, 12)
		part(streets, Vector3.new(0.3, r, r), CFrame.new(x, 0.2, z) * CFrame.Angles(0, 0, math.rad(90)), Enum.Material.Slate, Color3.fromRGB(48, 44, 42), "Crater").Shape = Enum.PartType.Cylinder
	end
end

---------------------------------------------------------------- buildings
local buildings = folder("Buildings")
local function windowBands(model: Instance, cf: CFrame, w: number, d: number, top: number)
	local y = 6
	while y < top - 3 do
		part(model, Vector3.new(w + 0.3, 2.6, d + 0.3), cf * CFrame.new(0, y, 0), Enum.Material.Glass, GLASS, "Windows").Reflectance = 0.08
		y += 8
	end
end

local function building(x: number, z: number)
	local model = Instance.new("Model")
	model.Name = "Building"
	model.Parent = buildings
	local w, d = rng:NextNumber(22, 34), rng:NextNumber(22, 34)
	local h = rng:NextNumber(40, 150)
	local mat = rng:NextNumber() < 0.7 and Enum.Material.Concrete or Enum.Material.Brick
	local color = mat == Enum.Material.Brick and pick(BRICK) or pick(CONCRETE)
	local base = CFrame.new(x, 0, z) * CFrame.Angles(0, math.rad(rng:NextInteger(-6, 6)), 0)
	local roll = rng:NextNumber()

	if roll < 0.25 then
		-- intact
		part(model, Vector3.new(w, h, d), base * CFrame.new(0, h / 2, 0), mat, color, "Tower")
		windowBands(model, base, w, d, h)
	elseif roll < 0.6 then
		-- broken top: stops at a ragged line with stubs and a tilted slab
		local cut = h * rng:NextNumber(0.55, 0.8)
		part(model, Vector3.new(w, cut, d), base * CFrame.new(0, cut / 2, 0), mat, color, "Tower")
		windowBands(model, base, w, d, cut)
		for _ = 1, rng:NextInteger(3, 6) do
			local sw, sd, sh = rng:NextNumber(3, w * 0.4), rng:NextNumber(3, d * 0.4), rng:NextNumber(4, 18)
			local ox, oz = rng:NextNumber(-w / 2 + sw / 2, w / 2 - sw / 2), rng:NextNumber(-d / 2 + sd / 2, d / 2 - sd / 2)
			part(model, Vector3.new(sw, sh, sd), base * CFrame.new(ox, cut + sh / 2 - 1, oz) * CFrame.Angles(math.rad(rng:NextNumber(-8, 8)), 0, math.rad(rng:NextNumber(-8, 8))), mat, color, "Stub")
		end
		part(model, Vector3.new(w * 0.8, 2.5, d * 0.6), base * CFrame.new(rng:NextNumber(-3, 3), cut + 2, 0) * CFrame.Angles(math.rad(rng:NextNumber(-25, 25)), 0, math.rad(rng:NextNumber(-25, 25))), Enum.Material.Concrete, pick(CONCRETE), "FallenSlab")
	elseif roll < 0.8 then
		-- sheared: the top block slid and leans on the lower block
		local cut = h * rng:NextNumber(0.4, 0.6)
		part(model, Vector3.new(w, cut, d), base * CFrame.new(0, cut / 2, 0), mat, color, "Tower")
		windowBands(model, base, w, d, cut)
		local upper = h - cut
		part(model, Vector3.new(w, upper, d), base * CFrame.new(rng:NextNumber(3, 6), cut + upper / 2 - 1, 0) * CFrame.Angles(0, 0, math.rad(-rng:NextNumber(8, 14))), mat, color, "LeaningTop")
	else
		-- collapsed: a low rubble mound with big slabs
		part(model, Vector3.new(w, 10, d), base * CFrame.new(0, 5, 0), Enum.Material.Slate, pick(CONCRETE), "Mound")
		for _ = 1, 8 do
			part(model, Vector3.new(rng:NextNumber(6, 16), rng:NextNumber(1.5, 3), rng:NextNumber(5, 12)), base * CFrame.new(rng:NextNumber(-w / 2, w / 2), rng:NextNumber(8, 14), rng:NextNumber(-d / 2, d / 2)) * CFrame.Angles(math.rad(rng:NextNumber(-40, 40)), math.rad(rng:NextNumber(0, 180)), math.rad(rng:NextNumber(-40, 40))), Enum.Material.Concrete, pick(CONCRETE), "Slab")
		end
	end
end

for _, gx in { -160, -110, -60, 60, 110, 160 } do
	for _, gz in { -160, -110, -60, 60, 110, 160 } do
		building(gx + rng:NextNumber(-6, 6), gz + rng:NextNumber(-6, 6))
	end
end
-- one tall landmark tower snapped in half, visible from the plaza
part(buildings, Vector3.new(30, 120, 30), CFrame.new(-75, 60, -75), Enum.Material.Concrete, Color3.fromRGB(176, 168, 154), "LandmarkBase")
part(buildings, Vector3.new(30, 90, 30), CFrame.new(-55, 128, -70) * CFrame.Angles(0, 0, math.rad(-24)), Enum.Material.Concrete, Color3.fromRGB(176, 168, 154), "LandmarkTop")

---------------------------------------------------------------- street clutter (plaza centre is kept clear, radius 20)
local clutter = folder("Clutter")
for _ = 1, 140 do
	local a, r = rng:NextNumber(0, math.pi * 2), rng:NextNumber(22, 75)
	local s = rng:NextNumber(1, 6)
	local p = part(clutter, Vector3.new(s * rng:NextNumber(0.6, 1.6), s * rng:NextNumber(0.3, 0.8), s * rng:NextNumber(0.6, 1.6)),
		CFrame.new(math.cos(a) * r, s * 0.2, math.sin(a) * r) * CFrame.Angles(math.rad(rng:NextNumber(-30, 30)), math.rad(rng:NextNumber(0, 360)), math.rad(rng:NextNumber(-30, 30))),
		rng:NextNumber() < 0.6 and Enum.Material.Concrete or Enum.Material.Slate, pick(CONCRETE), "Rubble")
	p.CanCollide = s > 2.5
end
-- toppled columns and a fallen billboard
for i = 1, 3 do
	local a = i * 2.1
	part(clutter, Vector3.new(26, 4, 4), CFrame.new(math.cos(a) * 34, 2, math.sin(a) * 34) * CFrame.Angles(0, a, 0) * CFrame.Angles(math.rad(90), 0, 0), Enum.Material.Concrete, Color3.fromRGB(182, 174, 160), "Column").Shape = Enum.PartType.Cylinder
end
part(clutter, Vector3.new(30, 14, 1), CFrame.new(28, 5, -30) * CFrame.Angles(math.rad(-62), math.rad(30), 0), Enum.Material.SmoothPlastic, Color3.fromRGB(214, 168, 96), "Billboard")
-- wrecked cars (plain blocks, no brands)
for i = 1, 4 do
	local car = Instance.new("Model")
	car.Name = "WreckedCar"
	car.Parent = clutter
	local flipped = i == 2 -- one car on its roof (raised so the cabin rests on the road)
	local cf = CFrame.new(rng:NextNumber(-12, 12), flipped and 5.2 or 0, (i % 2 == 0 and 1 or -1) * rng:NextNumber(30, 70))
		* CFrame.Angles(0, math.rad(rng:NextNumber(0, 360)), 0)
		* CFrame.Angles(0, 0, math.rad(flipped and 175 or rng:NextNumber(-8, 8)))
	local paint = ({ Color3.fromRGB(160, 60, 50), Color3.fromRGB(60, 90, 140), Color3.fromRGB(200, 190, 170), Color3.fromRGB(80, 110, 80) })[i]
	part(car, Vector3.new(7, 2.4, 14), cf * CFrame.new(0, 2, 0), Enum.Material.Metal, paint, "Body")
	part(car, Vector3.new(6, 2, 7), cf * CFrame.new(0, 4.1, -1), Enum.Material.Glass, GLASS, "Cabin")
	for _, o in { Vector3.new(-3.6, 1, 4.5), Vector3.new(3.6, 1, 4.5), Vector3.new(-3.6, 1, -4.5), Vector3.new(3.6, 1, -4.5) } do
		part(car, Vector3.new(1, 2.4, 2.4), cf * CFrame.new(o) * CFrame.Angles(0, 0, 0), Enum.Material.SmoothPlastic, Color3.fromRGB(30, 30, 30), "Wheel").Shape = Enum.PartType.Cylinder
	end
end

---------------------------------------------------------------- smoke columns, fires and dust
local fx = folder("Effects")
local function seq(points)
	local kp = {}
	for _, p in points do
		table.insert(kp, NumberSequenceKeypoint.new(p[1], p[2]))
	end
	return NumberSequence.new(kp)
end

local function smokeColumn(pos: Vector3, scale: number)
	local src = part(fx, Vector3.new(6, 1, 6), CFrame.new(pos), Enum.Material.SmoothPlastic, Color3.new(0, 0, 0), "SmokeSource")
	src.Transparency = 1
	src.CanCollide = false
	src.CanQuery = false
	src.CastShadow = false

	local smoke = Instance.new("ParticleEmitter")
	smoke.Name = "Smoke"
	smoke.Texture = "rbxasset://textures/particles/smoke_main.dds"
	smoke.Color = ColorSequence.new(Color3.fromRGB(64, 58, 54), Color3.fromRGB(150, 140, 130))
	smoke.Transparency = seq({ { 0, 0.35 }, { 0.7, 0.55 }, { 1, 1 } })
	smoke.Size = seq({ { 0, 6 * scale }, { 1, 30 * scale } })
	smoke.Lifetime = NumberRange.new(10, 16)
	smoke.Rate = 6
	smoke.Speed = NumberRange.new(6, 10)
	smoke.Acceleration = Vector3.new(2.5, 0.6, 1) -- wind drift
	smoke.Rotation = NumberRange.new(0, 360)
	smoke.RotSpeed = NumberRange.new(-12, 12)
	smoke.SpreadAngle = Vector2.new(8, 8)
	smoke.LightInfluence = 1 -- lit by the sun, no glow
	smoke.LightEmission = 0
	smoke.EmissionDirection = Enum.NormalId.Top
	smoke.Parent = src

	local fire = Instance.new("ParticleEmitter")
	fire.Name = "Fire"
	fire.Texture = "rbxasset://textures/particles/fire_main.dds"
	fire.Color = ColorSequence.new(Color3.fromRGB(255, 190, 90), Color3.fromRGB(255, 90, 40))
	fire.Transparency = seq({ { 0, 0.2 }, { 1, 1 } })
	fire.Size = seq({ { 0, 3 * scale }, { 1, 0.5 } })
	fire.Lifetime = NumberRange.new(0.6, 1.2)
	fire.Rate = 22
	fire.Speed = NumberRange.new(4, 8)
	fire.LightEmission = 0.8
	fire.EmissionDirection = Enum.NormalId.Top
	fire.Parent = src

	local light = Instance.new("PointLight")
	light.Color = Color3.fromRGB(255, 150, 80)
	light.Range = 24
	light.Brightness = 2
	light.Parent = src
end

smokeColumn(Vector3.new(-110, 72, -60), 1.4)
smokeColumn(Vector3.new(60, 48, -160), 1.6)
smokeColumn(Vector3.new(160, 40, 60), 1.2)
smokeColumn(Vector3.new(-60, 20, 110), 1.0)
smokeColumn(Vector3.new(32, 1, -42), 0.6) -- a small street fire near the plaza

local dustSrc = part(fx, Vector3.new(140, 1, 140), CFrame.new(0, 2, 0), Enum.Material.SmoothPlastic, Color3.new(0, 0, 0), "DustSource")
dustSrc.Transparency = 1
dustSrc.CanCollide = false
dustSrc.CanQuery = false
dustSrc.CastShadow = false
local dust = Instance.new("ParticleEmitter")
dust.Name = "Dust"
dust.Texture = "rbxasset://textures/particles/smoke_main.dds"
dust.Color = ColorSequence.new(Color3.fromRGB(235, 205, 170))
dust.Transparency = seq({ { 0, 1 }, { 0.3, 0.8 }, { 1, 1 } })
dust.Size = NumberSequence.new(0.4, 1.2)
dust.Lifetime = NumberRange.new(6, 10)
dust.Rate = 40
dust.Speed = NumberRange.new(0.3, 1)
dust.Acceleration = Vector3.new(1, 0.15, 0.5)
dust.SpreadAngle = Vector2.new(180, 180)
dust.LightInfluence = 1
dust.Parent = dustSrc

---------------------------------------------------------------- hero spot and camera shots
local spot = part(root, Vector3.new(1, 16, 16), CFrame.new(0, 0.3, 0) * CFrame.Angles(0, 0, math.rad(90)), Enum.Material.Concrete, Color3.fromRGB(190, 182, 168), "HeroSpot")
spot.Shape = Enum.PartType.Cylinder

local shots = folder("Shots")
local function shot(name: string, from: Vector3, to: Vector3)
	local p = part(shots, Vector3.new(1, 1, 2), CFrame.lookAt(from, to), Enum.Material.SmoothPlastic, Color3.fromRGB(255, 200, 0), name)
	p.Transparency = 1
	p.CanCollide = false
	p.CanQuery = false
	p.CastShadow = false
end
shot("Shot1", Vector3.new(0, 7, 70), Vector3.new(0, 30, -140)) -- down the avenue toward the broken skyline
shot("Shot2", Vector3.new(26, 3, 26), Vector3.new(-75, 110, -75)) -- low angle up at the snapped landmark
shot("Shot3", Vector3.new(90, 95, 90), Vector3.new(0, 0, 0)) -- aerial over the intersection
shot("Shot4", Vector3.new(0, 6, 20), Vector3.new(0, 4, 0)) -- close on the hero spot (stand a character there)

root.Parent = workspace
print("LookDev: built", #root:GetDescendants(), "instances, mood =", MOOD .. ". Shots are in Workspace.LookDev_WreckedCity.Shots.")
