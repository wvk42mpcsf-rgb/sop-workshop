-- Look-dev place builder (Lune). Separate from the main build: lighting + Atmosphere + arena blockout only.
-- Usage: lune run build-v3.luau <goldenstorm-a|goldenstorm-b> <out.rbxlx>   (v3; v1/v2 builders untouched)
local roblox = require("@lune/roblox")
local fs = require("@lune/fs")
local process = require("@lune/process")
local Instance, Vector3, CFrame, Color3, Enum = roblox.Instance, roblox.Vector3, roblox.CFrame, roblox.Color3, roblox.Enum

local preset = process.args[1] or "goldenstorm-a"
local out = process.args[2] or "lookdev.rbxlx"
local game = Instance.new("DataModel")
local Lighting = game:GetService("Lighting")
local Workspace = game:GetService("Workspace")

local function rgb(r, g, b) return Color3.fromRGB(r, g, b) end
local P = {
	concrete = rgb(142, 138, 132), sand = rgb(201, 183, 156), slate = rgb(74, 83, 97), asphalt = rgb(70, 70, 74),
	rust = rgb(160, 82, 45), busYellow = rgb(222, 170, 50), steel = rgb(110, 116, 124), brick = rgb(156, 98, 74),
	glass = rgb(150, 180, 200), rift = rgb(255, 214, 150), smoke = rgb(110, 106, 102),
	street = rgb(146, 136, 124), dirt = rgb(164, 144, 118), lane = rgb(214, 196, 150),
}

-- v3 (R137): Lead Dev picked "golden but make more stormy" (~7:44 AM local). A warm, low orange sun breaking
-- through dark, heavy storm clouds, with dusty warm haze and visible sun rays. Two variants:
--   goldenstorm-a: ClockTime 17.6, sun on the horizon under the storm deck, Clouds Cover 0.72
--   goldenstorm-b: ClockTime 17.5, sun a little higher, Clouds Cover 0.66 (more gaps)
local shared = {
	-- warm low sun (ColorShift_Top) against cool storm-slate shade (OutdoorAmbient / ColorShift_Bottom / Atmosphere.Decay)
	bright = 3.6, ambient = rgb(82, 80, 86), outdoor = rgb(132, 124, 124), exposure = 0.25,
	shiftTop = rgb(255, 172, 104), shiftBottom = rgb(64, 70, 92),
	airDensity = 0.34, airOffset = 0.12, airColor = rgb(236, 142, 96), airDecay = rgb(100, 84, 92), glare = 1.4, haze = 2.4,
	tint = rgb(255, 228, 202), sat = 0.08, contrast = 0.18, ccBright = 0.02, rays = 0.35, raysSpread = 0.5,
	smoke = rgb(92, 88, 90), bloomThreshold = 1.4,
}
local VARIANTS = {
	["goldenstorm-a"] = { clock = 17.6, cloudCover = 0.72, cloudDensity = 0.95, cloudColor = rgb(104, 96, 98) },
	["goldenstorm-b"] = { clock = 17.5, cloudCover = 0.66, cloudDensity = 0.92, cloudColor = rgb(108, 100, 102) },
}
for _, v in VARIANTS do
	for k, val in shared do
		if v[k] == nil then v[k] = val end
	end
end
local S = VARIANTS[preset] or error("unknown preset " .. preset .. " (goldenstorm-a|goldenstorm-b)")

Lighting.Technology = Enum.Technology.Future -- deprecated; kept so older Studio builds still open it as Future
Lighting.LightingStyle = Enum.LightingStyle.Realistic -- place property (game scripts can't write it)
Lighting.PrioritizeLightingQuality = true
Lighting.ClockTime = S.clock
Lighting.GeographicLatitude = 35
Lighting.Brightness = S.bright
Lighting.Ambient = S.ambient
Lighting.OutdoorAmbient = S.outdoor
Lighting.EnvironmentDiffuseScale = 1
Lighting.EnvironmentSpecularScale = 1
Lighting.ShadowSoftness = 0.15
Lighting.ExposureCompensation = S.exposure
Lighting.GlobalShadows = true
Lighting.ColorShift_Top = S.shiftTop -- warm sun tint on sunlit faces
Lighting.ColorShift_Bottom = S.shiftBottom

local air = Instance.new("Atmosphere")
air.Name = "LookdevAtmosphere"; air.Density = S.airDensity; air.Offset = S.airOffset
air.Color = S.airColor; air.Decay = S.airDecay; air.Glare = S.glare; air.Haze = S.haze; air.Parent = Lighting
local bloom = Instance.new("BloomEffect")
bloom.Name = "LookdevBloom"; bloom.Intensity = 0.4; bloom.Size = 24; bloom.Threshold = S.bloomThreshold or 1.6; bloom.Parent = Lighting
local cc = Instance.new("ColorCorrectionEffect")
cc.Name = "LookdevGrade"; cc.Saturation = S.sat; cc.Contrast = S.contrast; cc.TintColor = S.tint; cc.Brightness = S.ccBright; cc.Parent = Lighting
local rays = Instance.new("SunRaysEffect")
rays.Name = "LookdevRays"; rays.Intensity = S.rays; rays.Spread = S.raysSpread; rays.Parent = Lighting
-- Sky: default built-in skybox textures (no uploads); a bigger sun disc so it reads through the cloud gaps, no stars
local sky = Instance.new("Sky")
sky.Name = "LookdevSky"; sky.SunAngularSize = 26; sky.MoonAngularSize = 8; sky.StarCount = 0; sky.CelestialBodiesShown = true
sky.Parent = Lighting
local terrain = Workspace:FindFirstChildOfClass("Terrain")
if not terrain then
	terrain = Instance.new("Terrain"); terrain.Parent = Workspace
end
local clouds = Instance.new("Clouds")
clouds.Cover = S.cloudCover; clouds.Density = S.cloudDensity; clouds.Color = S.cloudColor; clouds.Parent = terrain

local root = Instance.new("Model"); root.Name = "LookdevCity"; root.Parent = Workspace
local destructible = Instance.new("Folder"); destructible.Name = "Destructible"; destructible.Parent = root

local function part(parent, name, size, cf, color, material, shape)
	local p = Instance.new("Part")
	p.Name = name; p.Anchored = true; p.Size = size; p.CFrame = cf; p.Color = color
	p.Material = material or Enum.Material.Concrete
	if shape then p.Shape = shape end
	p.TopSurface = Enum.SurfaceType.Smooth; p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end
local function breakable(name, size, cf, color, material, shape)
	local p = part(destructible, name, size, cf, color, material, shape)
	p:SetAttribute("Destructible", true)
	return p
end

-- seeded pseudo-random so both presets share one layout
local seed = 1337
local function rand(a, b) seed = (seed * 1103515245 + 12345) % 2147483648; return a + (b - a) * (seed / 2147483648) end

-- ground: asphalt street ring around a cracked stone plaza (arena ~200 studs across)
-- v3 ground fix: v1/v2 used one 520-stud Asphalt part coloured (70,70,74). Asphalt's dark albedo times that dark grey, under a
-- low sun that barely lights flat ground, rendered almost black, and its edge cut off against the sky in wide shots.
-- Now: warm dusty concrete streets plus sandy dirt beyond them, 1040 studs across in 130-stud tiles, over a dirt underlay that runs out to ~5100 studs, so the edge sits in the haze.
local ground = Instance.new("Folder"); ground.Name = "Ground"; ground.Parent = root
for gx = -4, 3 do
	for gz = -4, 3 do
		local cx, cz = gx * 130 + 65, gz * 130 + 65
		local inner = math.max(math.abs(cx), math.abs(cz)) < 260
		part(ground, if inner then "Street" else "Dirt", Vector3.new(130, 2, 130), CFrame.new(cx, -1, cz),
			if inner then P.street else P.dirt, if inner then Enum.Material.Concrete else Enum.Material.Sand)
	end
end
-- outskirts underlay out to 2048 studs so nothing but haze shows past the city edge (top sits 0.1 below the tiles)
-- plus a ring of 2048-stud tiles out to ~5100 studs: past ~1000 studs the default skybox showed as a cyan band below the horizon
for ox = -2, 2 do
	for oz = -2, 2 do
		part(ground, "Outskirts", Vector3.new(2048, 2, 2048), CFrame.new(ox * 2048, -1.1, oz * 2048), P.dirt, Enum.Material.Sand)
	end
end
-- a few lane strips so the street still reads as a road
for i = -1, 1, 2 do
	part(ground, "Lane", Vector3.new(500, 0.1, 1.2), CFrame.new(0, 0.05, i * 140), P.lane, Enum.Material.SmoothPlastic)
	part(ground, "Lane", Vector3.new(1.2, 0.1, 500), CFrame.new(i * 140, 0.05, 0), P.lane, Enum.Material.SmoothPlastic)
end
local plaza = Instance.new("Folder"); plaza.Name = "CrackedPlaza"; plaza.Parent = root
for ix = -5, 5 do
	for iz = -5, 5 do
		local d = math.sqrt(ix * ix + iz * iz)
		if d <= 5.4 then
			local tilt = if d > 1.2 and rand(0, 1) < 0.25 then rand(-0.12, 0.12) else 0
			local lift = if tilt ~= 0 then rand(0.2, 1.4) else 0
			part(plaza, "Slab", Vector3.new(17.6, 1.2, 17.6),
				CFrame.new(ix * 18, 0.6 + lift, iz * 18) * CFrame.Angles(tilt, 0, rand(-1, 1) * tilt),
				if (ix + iz) % 2 == 0 then P.sand else P.concrete, Enum.Material.Slate)
		end
	end
end
-- impact crater in the centre with a pale-gold sky rift above it (the ONLY glowing element)
part(root, "CraterRim", Vector3.new(4, 30, 30), CFrame.new(0, 1.4, 0) * CFrame.Angles(0, 0, math.pi / 2), P.slate, Enum.Material.Basalt, Enum.PartType.Cylinder)
part(root, "CraterFloor", Vector3.new(4.2, 24, 24), CFrame.new(0, 1.2, 0) * CFrame.Angles(0, 0, math.pi / 2), rgb(60, 56, 54), Enum.Material.Ground, Enum.PartType.Cylinder)
for i = 0, 5 do
	local seg = part(root, "SkyRift", Vector3.new(3, 40, 1), CFrame.new(rand(-6, 6) + i * 4, 320 + i * 34, -260) * CFrame.Angles(0, 0, rand(-0.5, 0.5)), P.rift, Enum.Material.Glass)
	seg.CastShadow = false; seg.CanCollide = false
end

-- Crater Plaza landmark (Claude, R132): a skyscraper top frozen mid-fall over the plaza, held by a Starshard crystal.
local landmark = Instance.new("Model"); landmark.Name = "FrozenTowerTop"; landmark.Parent = root
part(landmark, "TowerTop", Vector3.new(34, 70, 34), CFrame.new(-30, 120, -30) * CFrame.Angles(0.35, 0.4, -0.5), P.concrete)
part(landmark, "TowerTopWindows", Vector3.new(34.6, 60, 34.6), CFrame.new(-30, 120, -30) * CFrame.Angles(0.35, 0.4, -0.5), P.glass, Enum.Material.Glass).Transparency = 0.5
local crystal = part(landmark, "StarshardCrystal", Vector3.new(10, 120, 10), CFrame.new(-14, 58, -14) * CFrame.Angles(0.25, 0.8, -0.3), rgb(255, 224, 170), Enum.Material.Glass)
crystal.Transparency = 0.15; crystal.Reflectance = 0.2
local glow = Instance.new("PointLight"); glow.Color = rgb(255, 214, 150); glow.Brightness = 1.5; glow.Range = 40; glow.Parent = crystal

-- broken skyscrapers ring the arena: floors with missing chunks, exposed beams, shattered tops
-- polish pass: glowing embers drifting up from fires (built-in particle texture; ~10/s, inside the phone budget)
local function embers(parentPart, rate)
	local e = Instance.new("ParticleEmitter")
	e.Name = "Embers"; e.Rate = rate; e.Lifetime = roblox.NumberRange.new(3, 5); e.Speed = roblox.NumberRange.new(3, 7)
	e.SpreadAngle = roblox.Vector2.new(30, 30); e.Acceleration = Vector3.new(2, 1.5, 0)
	e.Color = roblox.ColorSequence.new(rgb(255, 196, 110), rgb(255, 110, 40)); e.LightEmission = 1; e.LightInfluence = 0
	e.Size = roblox.NumberSequence.new(0.22, 0.05)
	e.Transparency = roblox.NumberSequence.new(0.1, 1)
	e.Parent = parentPart
	return e
end

local function tower(name, x, z, w, floors, brokenFrom, color)
	local m = Instance.new("Model"); m.Name = name; m.Parent = root
	for f = 0, floors - 1 do
		local y = 6 + f * 12
		if f >= brokenFrom and rand(0, 1) < 0.55 then
			-- shattered floor: a leaning half-slab and dangling beams
			part(m, "BrokenFloor", Vector3.new(w * rand(0.4, 0.7), 2, w), CFrame.new(x + rand(-4, 4), y, z) * CFrame.Angles(rand(-0.25, 0.25), 0, rand(-0.3, 0.3)), color)
			for b = 1, 3 do
				part(m, "Beam", Vector3.new(1, rand(6, 14), 1), CFrame.new(x + rand(-w / 2, w / 2), y + 4, z + rand(-w / 2, w / 2)) * CFrame.Angles(rand(-0.4, 0.4), 0, rand(-0.4, 0.4)), P.steel, Enum.Material.CorrodedMetal)
			end
		else
			part(m, "Floor", Vector3.new(w, 10, w), CFrame.new(x, y, z), color)
			part(m, "Windows", Vector3.new(w + 0.4, 4, w + 0.4), CFrame.new(x, y + 1, z), P.glass, Enum.Material.Glass).Transparency = 0.3
			part(m, "Slab", Vector3.new(w + 1, 2, w + 1), CFrame.new(x, y + 6, z), P.concrete)
		end
		if f >= brokenFrom + 2 then break end
	end
	-- smoke column from the break
	local emitter = part(m, "SmokeSource", Vector3.new(2, 2, 2), CFrame.new(x, 6 + (brokenFrom + 1) * 12, z), P.smoke)
	emitter.Transparency = 1; emitter.CanCollide = false
	local smoke = Instance.new("Smoke")
	smoke.Color = S.smoke; smoke.Opacity = 0.35; smoke.RiseVelocity = 18; smoke.Size = 30; smoke.Parent = emitter
	embers(emitter, 10)
	return m
end
tower("TowerNW", -150, -150, 46, 14, 9, P.concrete)
tower("TowerNE", 150, -160, 40, 18, 12, P.brick)
tower("TowerSE", 160, 150, 50, 10, 6, P.sand)
tower("TowerSW", -160, 150, 38, 12, 4, P.concrete)
tower("FarSkyline1", -40, -300, 60, 22, 16, P.slate)
tower("FarSkyline2", 120, -330, 50, 26, 20, P.concrete)
tower("FarSkyline3", -220, -320, 44, 16, 11, P.brick)

-- collapsed skyscraper lying across the north edge: a cover ridge and a ramp onto it
part(root, "FallenTower", Vector3.new(30, 26, 150), CFrame.new(-20, 10, -110) * CFrame.Angles(0.06, math.rad(78), 0.1), P.concrete)
part(root, "FallenTowerRamp", Vector3.new(26, 2, 40), CFrame.new(40, 9, -96) * CFrame.Angles(0.42, math.rad(78), 0), P.concrete)

-- interactive / destructible set dressing (attribute Destructible = true)
breakable("OverturnedBus", Vector3.new(10, 9, 36), CFrame.new(70, 4.5, 40) * CFrame.Angles(0, math.rad(30), math.rad(80)), P.busYellow, Enum.Material.Metal)
breakable("WaterTowerTank", Vector3.new(16, 18, 18), CFrame.new(-70, 8, 60) * CFrame.Angles(0, math.rad(20), math.rad(15)), P.rust, Enum.Material.WoodPlanks, Enum.PartType.Cylinder)
for i = 1, 3 do
	breakable("WaterTowerLeg", Vector3.new(1.2, 20, 1.2), CFrame.new(-84 + i * 4, 6, 70) * CFrame.Angles(0, 0, 1.2), P.steel, Enum.Material.CorrodedMetal)
end
for i = 1, 6 do
	local a = i * math.pi / 3
	breakable("Pillar", Vector3.new(5, 22, 5), CFrame.new(math.cos(a) * 62, 11, math.sin(a) * 62), P.sand, Enum.Material.Limestone)
end
for i = 1, 8 do
	breakable("JerseyBarrier", Vector3.new(10, 3.5, 2.5), CFrame.new(rand(-90, 90), 1.75, rand(-90, 90)) * CFrame.Angles(0, rand(0, 3.1), 0), rgb(205, 200, 190))
	breakable("Car", Vector3.new(7, 5, 14), CFrame.new(rand(-180, 180), 2.5, rand(-180, 180)) * CFrame.Angles(0, rand(0, 3.1), 0), rgb(math.floor(rand(90, 200)), 90, 80), Enum.Material.Metal)
end
for i = 1, 40 do
	local r = rand(30, 120); local a = rand(0, 6.28)
	part(root, "Rubble", Vector3.new(rand(2, 7), rand(1.5, 5), rand(2, 7)), CFrame.new(math.cos(a) * r, 1.5, math.sin(a) * r) * CFrame.Angles(rand(-0.6, 0.6), rand(0, 3), rand(-0.6, 0.6)), P.concrete)
end

-- distant city ring in the haze (radius 1300-2100, kept low so the setting sun still shows under the cloud deck): depth,
-- and it hides the default skybox's cyan horizon band. Own RNG so the arena layout matches v2.
local seed2 = 4242
local function rand2(a, b) seed2 = (seed2 * 1103515245 + 12345) % 2147483648; return a + (b - a) * (seed2 / 2147483648) end
local farCity = Instance.new("Model"); farCity.Name = "DistantCity"; farCity.Parent = root
for i = 1, 72 do
	local a = (i / 72) * math.pi * 2 + rand2(-0.03, 0.03)
	local r = rand2(1300, 2100)
	local w, h = rand2(50, 120), rand2(40, 110)
	local block = part(farCity, "FarBlock", Vector3.new(w, h, rand2(50, 120)),
		CFrame.new(math.cos(a) * r, h / 2 - 1, math.sin(a) * r) * CFrame.Angles(0, rand2(0, 3.1), if rand2(0, 1) < 0.2 then rand2(-0.15, 0.15) else 0),
		if i % 3 == 0 then P.brick elseif i % 3 == 1 then P.concrete else P.slate)
	block.CastShadow = false
end

-- dust in the air over the arena (built-in particle texture; no uploaded assets)
local dustSource = part(root, "DustVolume", Vector3.new(220, 1, 220), CFrame.new(0, 14, 0), P.sand)
dustSource.Transparency = 1; dustSource.CanCollide = false; dustSource.CastShadow = false
local dust = Instance.new("ParticleEmitter")
dust.Name = "Dust"; dust.Rate = 40; dust.Lifetime = roblox.NumberRange.new(6, 10); dust.Speed = roblox.NumberRange.new(0.5, 2)
dust.Color = roblox.ColorSequence.new(rgb(240, 214, 170)); dust.LightEmission = 0.2; dust.LightInfluence = 1
dust.Size = roblox.NumberSequence.new(0.25); dust.Transparency = roblox.NumberSequence.new(0.55)
dust.SpreadAngle = roblox.Vector2.new(180, 180); dust.Parent = dustSource

-- ===== Polish pass (Owner's art direction, 8:06 AM; R137) =====
-- Own RNG so the arena layout above stays identical to v2.
local seed3 = 777
local function rand3(a, b) seed3 = (seed3 * 1103515245 + 12345) % 2147483648; return a + (b - a) * (seed3 / 2147483648) end

-- MaterialVariants: worn-city slots on the built-in materials. No texture maps (we use no outside asset IDs), so they only
-- set tiling and pattern; Lead Dev can drop PBR maps from a licensed kit into these same variants later.
local MaterialService = game:GetService("MaterialService")
local function variant(name, base, studs)
	local mv = Instance.new("MaterialVariant")
	mv.Name = name; mv.BaseMaterial = base; mv.StudsPerTile = studs
	mv.MaterialPattern = Enum.MaterialPattern.Organic
	mv.Parent = MaterialService
	return mv
end
variant("SS_WornConcrete", Enum.Material.Concrete, 14)
variant("SS_CrackedAsphalt", Enum.Material.Asphalt, 18)
variant("SS_PlazaSlate", Enum.Material.Slate, 12)
variant("SS_Rust", Enum.Material.CorrodedMetal, 6)
variant("SS_DustyGlass", Enum.Material.Glass, 10)

local ruins = Instance.new("Model"); ruins.Name = "RuinDetail"; ruins.Parent = root
local function wedge(parent, name, size, cf, color, material)
	local w = Instance.new("WedgePart")
	w.Name = name; w.Anchored = true; w.Size = size; w.CFrame = cf; w.Color = color
	w.Material = material or Enum.Material.Concrete
	w.TopSurface = Enum.SurfaceType.Smooth; w.BottomSurface = Enum.SurfaceType.Smooth
	w.Parent = parent
	return w
end
-- rebar: thin rusty cylinders poking out of a broken edge, bent at random angles
local function rebar(parent, origin, dir, count, len)
	for i = 1, count do
		local off = Vector3.new(rand3(-1, 1), rand3(-0.6, 0.6), rand3(-1, 1)) * 3
		local L = len * rand3(0.6, 1.2)
		local cf = CFrame.lookAt(origin + off, origin + off + dir) * CFrame.Angles(rand3(-0.5, 0.5), rand3(-0.5, 0.5), 0)
		local bar = part(parent, "Rebar", Vector3.new(L, 0.22, 0.22), cf * CFrame.new(0, 0, -L / 2) * CFrame.Angles(0, math.rad(90), 0),
			P.rust, Enum.Material.CorrodedMetal, Enum.PartType.Cylinder)
		bar.CanCollide = false; bar.CastShadow = false
	end
end
-- jagged broken top: a crown of wedges so towers stop ending in flat boxes
local function brokenCrown(parent, x, y, z, w, color)
	for i = 1, 7 do
		local a = rand3(0, 6.28); local r = rand3(0, w * 0.35)
		local h = rand3(3, 11)
		wedge(parent, "BrokenEdge", Vector3.new(rand3(4, w * 0.4), h, rand3(4, w * 0.35)),
			CFrame.new(x + math.cos(a) * r, y + h / 2, z + math.sin(a) * r) * CFrame.Angles(0, rand3(0, 6.28), 0), color)
	end
	rebar(parent, Vector3.new(x, y + 2, z), Vector3.new(rand3(-0.4, 0.4), 1, rand3(-0.4, 0.4)), 6, 9)
end
-- rubble pile: a mound of chunks and wedges, darker at the base, with a few bars sticking out
local function rubblePile(x, z, radius, n)
	local pile = Instance.new("Model"); pile.Name = "RubblePile"; pile.Parent = ruins
	for i = 1, n do
		local a = rand3(0, 6.28); local r = radius * math.sqrt(rand3(0, 1))
		local hgt = (1 - r / radius) * radius * 0.45
		local sz = Vector3.new(rand3(1.5, 5), rand3(1, 3.5), rand3(1.5, 5))
		local cf = CFrame.new(x + math.cos(a) * r, hgt + sz.Y * 0.3, z + math.sin(a) * r) * CFrame.Angles(rand3(-0.7, 0.7), rand3(0, 6.28), rand3(-0.7, 0.7))
		local c = if rand3(0, 1) < 0.5 then P.concrete elseif rand3(0, 1) < 0.5 then P.sand else rgb(120, 112, 104)
		if rand3(0, 1) < 0.35 then wedge(pile, "Chunk", sz, cf, c) else part(pile, "Chunk", sz, cf, c) end
	end
	rebar(pile, Vector3.new(x, radius * 0.35, z), Vector3.new(rand3(-1, 1), 0.8, rand3(-1, 1)), 4, 6)
	return pile
end

-- broken crowns on the four corner towers (tops are approximate: base + floors-above-break * 12)
brokenCrown(ruins, -150, 6 + 11 * 12, -150, 46, P.concrete)
brokenCrown(ruins, 150, 6 + 14 * 12, -160, 40, P.brick)
brokenCrown(ruins, 160, 6 + 8 * 12, 150, 50, P.sand)
brokenCrown(ruins, -160, 6 + 6 * 12, 150, 38, P.concrete)
-- slanted slabs: floor plates that fell and lean against things
for i = 1, 6 do
	local a = i * math.pi / 3 + 0.5; local r = rand3(105, 135)
	local slab = part(ruins, "LeaningSlab", Vector3.new(rand3(14, 22), 1.6, rand3(18, 28)),
		CFrame.new(math.cos(a) * r, 6, math.sin(a) * r) * CFrame.Angles(0, -a, 0) * CFrame.Angles(rand3(0.5, 0.9), 0, rand3(-0.15, 0.15)), P.concrete)
	rebar(ruins, slab.CFrame.Position + Vector3.new(0, 4, 0), Vector3.new(math.cos(a), 0.6, math.sin(a)), 5, 5)
end
-- rubble piles around the plaza edge and at the foot of the fallen tower
for i = 1, 10 do
	local a = rand3(0, 6.28); local r = rand3(70, 150)
	rubblePile(math.cos(a) * r, math.sin(a) * r, rand3(5, 10), 22)
end
rubblePile(10, -88, 12, 30)
rubblePile(-60, -96, 10, 24)
-- cracks in the plaza: dark thin wedges radiating from the crater
for i = 1, 14 do
	local a = rand3(0, 6.28); local len = rand3(14, 40)
	local crack = part(ruins, "Crack", Vector3.new(0.7, 0.12, len), CFrame.new(math.cos(a) * (16 + len / 2), 1.26, math.sin(a) * (16 + len / 2)) * CFrame.Angles(0, -a + math.pi / 2, 0), rgb(48, 42, 40), Enum.Material.Ground)
	crack.CanCollide = false; crack.CastShadow = false
end
-- (Variants are NOT assigned to parts: in Studio a MaterialVariant with no texture maps renders flat and untextured,
-- which looked worse than the stock materials in the R137 test shot. They stay as ready slots for licensed PBR maps.)

-- dust shafts: Beams slanting down from the cloud gaps, warm and faint (no texture ID: plain fading light bands)
local shafts = Instance.new("Folder"); shafts.Name = "DustShafts"; shafts.Parent = Workspace
for i = 1, 6 do
	local x, z = rand3(-140, 140), rand3(-160, 120)
	local anchor = part(shafts, "ShaftAnchor", Vector3.new(1, 1, 1), CFrame.new(x, 0, z), P.sand)
	anchor.Transparency = 1; anchor.CanCollide = false; anchor.CastShadow = false; anchor.CanQuery = false
	local top = Instance.new("Attachment"); top.CFrame = CFrame.new(90, 280, rand3(-20, 20)); top.Parent = anchor
	local bottom = Instance.new("Attachment"); bottom.CFrame = CFrame.new(); bottom.Parent = anchor
	local b = Instance.new("Beam")
	b.Attachment0 = top; b.Attachment1 = bottom; b.FaceCamera = true
	b.Width0 = rand3(30, 50); b.Width1 = rand3(18, 30); b.Segments = 1
	b.Color = roblox.ColorSequence.new(rgb(255, 214, 150), rgb(255, 186, 120))
	b.LightEmission = 0.5; b.LightInfluence = 0
	b.Transparency = roblox.NumberSequence.new({
		roblox.NumberSequenceKeypoint.new(0, 1), roblox.NumberSequenceKeypoint.new(0.25, 0.86),
		roblox.NumberSequenceKeypoint.new(0.8, 0.9), roblox.NumberSequenceKeypoint.new(1, 1),
	})
	b.Parent = anchor
end
-- embers over the crater too
embers(dustSource, 8)

-- scale references: 5-stud blocks the size of an R15 hero, and a spawn
for i = 1, 2 do
	part(root, "ScaleHero", Vector3.new(2, 5, 1), CFrame.new(-6 + i * 4, 3.7, 26), if i == 1 then rgb(255, 140, 60) else rgb(90, 140, 70), Enum.Material.SmoothPlastic)
end
local spawn = Instance.new("SpawnLocation"); spawn.Anchored = true; spawn.Size = Vector3.new(8, 1, 8)
spawn.CFrame = CFrame.new(0, 2, 40); spawn.Color = P.sand; spawn.Material = Enum.Material.Slate; spawn.Parent = root

-- screenshot cameras for Claude: select one and use View > Camera, or copy its CFrame to workspace.CurrentCamera
local cams = Instance.new("Folder"); cams.Name = "ScreenshotCams"; cams.Parent = Workspace
local function cam(name, from, to)
	local v = Instance.new("CFrameValue"); v.Name = name; v.Value = CFrame.lookAt(from, to); v.Parent = cams
end
-- v3: the evening sun sits low toward +X (checked in Studio with probe shots), so the wide shot now looks into it
-- (sun behind the arena, rays visible) and the fight shot keeps it ~60 degrees off to the right for rim light.
cam("1_Wide_SunBehind", Vector3.new(-190, 45, -20), Vector3.new(120, 32, 10))
cam("2_Fight_Height", Vector3.new(-8, 7, 50), Vector3.new(6, 5, 22))
cam("3_Skyline_Rift", Vector3.new(0, 10, 60), Vector3.new(0, 200, -260))
cam("4_Bus_Cover", Vector3.new(110, 12, 90), Vector3.new(60, 4, 30))
cam("5_Wide_v2Angle", Vector3.new(0, 40, 170), Vector3.new(0, 30, -120)) -- the v1/v2 wide angle, for side-by-side comparisons

local readme = Instance.new("StringValue"); readme.Name = "README"; readme.Parent = Workspace
readme.Value = "Starshard look-dev v3 golden-storm (" .. preset .. "): Shattered Skyline, daytime half-wrecked city. Lighting, Atmosphere, Clouds, Bloom, ColorCorrection and SunRays are in Lighting/Terrain; the arena blockout is LookdevCity; parts with attribute Destructible=true are the planned breakables. ScreenshotCams holds 5 camera CFrames. Not the main build: nothing here is wired to gameplay. Built-in Roblox materials and particles only; no uploaded or third-party assets."

fs.writeFile(out, roblox.serializePlace(game, true))
print("wrote", out)
