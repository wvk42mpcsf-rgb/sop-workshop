-- Throwaway mid-fight shot copy for look-dev v3 (never the original place). Reads hero palettes and gear from the repo's
-- hero data (read-only) and dresses hand-posed R15-proportioned rigs the same way HeroLook.apply does.
-- Usage: lune run fightshot.luau <in.rbxlx> <out.rbxlx>
local roblox = require("@lune/roblox")
local fs = require("@lune/fs")
local process = require("@lune/process")
local Instance, Vector3, CFrame, Color3, Enum = roblox.Instance, roblox.Vector3, roblox.CFrame, roblox.Color3, roblox.Enum
local Stone = require("../roblox/starshard-battlegrounds/src/shared/Data/Heroes/Stone")
local Ember = require("../roblox/starshard-battlegrounds/src/shared/Data/Heroes/Ember")

local game = roblox.deserializePlace(fs.readFile(process.args[1]))
local Workspace = game:GetService("Workspace")
local rad = math.rad
local function rgb(r, g, b) return Color3.fromRGB(r, g, b) end

-- hide the 5-stud scale blocks (they stand where the fight happens)
for _, d in Workspace.LookdevCity:GetChildren() do
	if d.Name == "ScaleHero" then d.Transparency = 1; d.CanCollide = false end
end

-- R15 block proportions: name -> {parent, size, rest centre, joint name, joint pivot}
local RIG = {
	{ "LowerTorso", nil, Vector3.new(2, 0.4, 1), Vector3.new(0, 2.9, 0), "Root", Vector3.new(0, 2.9, 0) },
	{ "UpperTorso", "LowerTorso", Vector3.new(2, 1.6, 1), Vector3.new(0, 3.9, 0), "Waist", Vector3.new(0, 3.1, 0) },
	{ "Head", "UpperTorso", Vector3.new(1.2, 1.2, 1.2), Vector3.new(0, 5.3, 0), "Neck", Vector3.new(0, 4.7, 0) },
	{ "RightUpperArm", "UpperTorso", Vector3.new(1, 1.17, 1), Vector3.new(1.5, 4.0, 0), "RightShoulder", Vector3.new(1.5, 4.5, 0) },
	{ "RightLowerArm", "RightUpperArm", Vector3.new(1, 1.05, 1), Vector3.new(1.5, 2.95, 0), "RightElbow", Vector3.new(1.5, 3.45, 0) },
	{ "RightHand", "RightLowerArm", Vector3.new(1, 0.3, 1), Vector3.new(1.5, 2.27, 0), "RightWrist", Vector3.new(1.5, 2.42, 0) },
	{ "LeftUpperArm", "UpperTorso", Vector3.new(1, 1.17, 1), Vector3.new(-1.5, 4.0, 0), "LeftShoulder", Vector3.new(-1.5, 4.5, 0) },
	{ "LeftLowerArm", "LeftUpperArm", Vector3.new(1, 1.05, 1), Vector3.new(-1.5, 2.95, 0), "LeftElbow", Vector3.new(-1.5, 3.45, 0) },
	{ "LeftHand", "LeftLowerArm", Vector3.new(1, 0.3, 1), Vector3.new(-1.5, 2.27, 0), "LeftWrist", Vector3.new(-1.5, 2.42, 0) },
	{ "RightUpperLeg", "LowerTorso", Vector3.new(1, 1.2, 1), Vector3.new(0.5, 2.1, 0), "RightHip", Vector3.new(0.5, 2.7, 0) },
	{ "RightLowerLeg", "RightUpperLeg", Vector3.new(1, 1.2, 1), Vector3.new(0.5, 0.9, 0), "RightKnee", Vector3.new(0.5, 1.5, 0) },
	{ "RightFoot", "RightLowerLeg", Vector3.new(1, 0.3, 1), Vector3.new(0.5, 0.15, -0.1), "RightAnkle", Vector3.new(0.5, 0.3, 0) },
	{ "LeftUpperLeg", "LowerTorso", Vector3.new(1, 1.2, 1), Vector3.new(-0.5, 2.1, 0), "LeftHip", Vector3.new(-0.5, 2.7, 0) },
	{ "LeftLowerLeg", "LeftUpperLeg", Vector3.new(1, 1.2, 1), Vector3.new(-0.5, 0.9, 0), "LeftKnee", Vector3.new(-0.5, 1.5, 0) },
	{ "LeftFoot", "LeftLowerLeg", Vector3.new(1, 0.3, 1), Vector3.new(-0.5, 0.15, -0.1), "LeftAnkle", Vector3.new(-0.5, 0.3, 0) },
}
local SLOT = { Head = "skin", LeftHand = "skin", RightHand = "skin", UpperTorso = "primary", LeftUpperArm = "primary", RightUpperArm = "primary",
	LeftLowerArm = "primary", RightLowerArm = "primary" }

local function paletteColor(hero, key)
	local c = hero.palette[key]
	return if c then rgb(c[1], c[2], c[3]) else Color3.new(1, 1, 1)
end

-- pose: joint name -> CFrame rotation (Motor6D-style, in the parent's frame at the joint pivot)
local function buildHero(hero, rootCF, pose, name)
	local model = Instance.new("Model"); model.Name = name; model.Parent = Workspace
	local delta = {}
	local parts = {}
	for _, j in RIG do
		local pname, parent, size, rest, joint, pivot = j[1], j[2], j[3], j[4], j[5], j[6]
		local rot = pose[joint] or CFrame.new()
		local local_ = CFrame.new(pivot) * rot * CFrame.new(-pivot)
		delta[pname] = (if parent then delta[parent] else rootCF) * local_
		local p = Instance.new("Part")
		p.Name = pname; p.Size = size; p.Anchored = true; p.CanCollide = false
		p.CFrame = delta[pname] * CFrame.new(rest)
		p.Color = paletteColor(hero, SLOT[pname] or "secondary"); p.Material = Enum.Material.SmoothPlastic
		p.TopSurface = Enum.SurfaceType.Smooth; p.BottomSurface = Enum.SurfaceType.Smooth
		p.Parent = model
		parts[pname] = p
	end
	-- gear, exactly like HeroLook.apply (anchor.CFrame * offset * rotation)
	local gearFolder = Instance.new("Folder"); gearFolder.Name = "HeroGear"; gearFolder.Parent = model
	for _, g in hero.gear do
		local anchor = parts[g.attach]
		if anchor then
			local gp
			if g.shape == "Wedge" then gp = Instance.new("WedgePart") else
				gp = Instance.new("Part")
				gp.Shape = if g.shape == "Ball" then Enum.PartType.Ball elseif g.shape == "Cylinder" then Enum.PartType.Cylinder else Enum.PartType.Block
			end
			local r = g.rotation or { 0, 0, 0 }
			gp.Name = "Gear"; gp.Size = Vector3.new(g.size[1], g.size[2], g.size[3]); gp.Anchored = true; gp.CanCollide = false
			gp.Color = paletteColor(hero, g.color)
			gp.Material = if g.neon then Enum.Material.Neon else Enum.Material.SmoothPlastic -- Neon only on heroes
			gp.Transparency = g.transparency or 0; gp.CastShadow = false
			gp.CFrame = anchor.CFrame * CFrame.new(g.offset[1], g.offset[2], g.offset[3]) * CFrame.Angles(rad(r[1]), rad(r[2]), rad(r[3]))
			gp.Parent = gearFolder
		end
	end
	model:SetAttribute("HeroId", hero.id)
	return model, parts
end

-- Set dressing for the shot only: flatten the tilted slabs and clear loose rubble between the cameras and the fighters
for _, d in Workspace.LookdevCity:GetDescendants() do
	if d:IsA("BasePart") then
		local p = d.CFrame.Position
		if p.X > -16 and p.X < 18 and p.Z > 12 and p.Z < 52 then
			if d.Name == "Slab" and d.Parent and d.Parent.Name == "CrackedPlaza" then
				d.CFrame = CFrame.new(p.X, 0.6, p.Z)
			elseif d.Name == "Rubble" or d.Name == "Chunk" or d.Name == "Rebar" or d.Name == "JerseyBarrier" then
				d.Transparency = 1; d.CanCollide = false; d.CastShadow = false
			end
		end
	end
end

-- Fight centre on the plaza (slab tops ~1.2), side-on to the fight cameras. Attacker faces +X, victim faces -X.
local GROUND = 1.2
-- RUBBLEFIST, M1 4 "Landslide Punch" at the contact frame: deep lunge, hips and shoulders wound through, right boulder
-- fist fully extended, left arm chambered back. (Timing/posing reference: TSB/JJS-style ender contact frame; nothing copied.)
local attackerCF = CFrame.new(-3.4, GROUND - 0.55, 28) * CFrame.Angles(0, rad(-90), 0) * CFrame.Angles(rad(-12), 0, 0)
local _, atk = buildHero(Stone, attackerCF, {
	Waist = CFrame.Angles(rad(-10), rad(38), 0),
	Neck = CFrame.Angles(rad(8), rad(-30), 0),
	RightShoulder = CFrame.Angles(rad(98), 0, rad(-12)),
	RightElbow = CFrame.Angles(rad(6), 0, 0),
	LeftShoulder = CFrame.Angles(rad(-35), 0, rad(-25)),
	LeftElbow = CFrame.Angles(rad(95), 0, 0),
	RightHip = CFrame.Angles(rad(-38), 0, rad(6)),
	RightKnee = CFrame.Angles(rad(-28), 0, 0),
	RightAnkle = CFrame.Angles(rad(40), 0, 0),
	LeftHip = CFrame.Angles(rad(52), 0, rad(-4)),
	LeftKnee = CFrame.Angles(rad(-62), 0, 0),
	LeftAnkle = CFrame.Angles(rad(10), 0, 0),
}, "Rubblefist_Pose")
-- CINDERSTREAK, heavy flinch at the same frame: folded over the hit, knocked off the ground, head whipping, arms flung.
local victimCF = CFrame.new(1.9, GROUND + 0.9, 27.5) * CFrame.Angles(0, rad(90), 0) * CFrame.Angles(rad(24), rad(-8), rad(6))
local victim = buildHero(Ember, victimCF, {
	Waist = CFrame.Angles(rad(-28), rad(10), 0),
	Neck = CFrame.Angles(rad(30), rad(-15), 0),
	RightShoulder = CFrame.Angles(rad(35), 0, rad(75)),
	RightElbow = CFrame.Angles(rad(30), 0, 0),
	LeftShoulder = CFrame.Angles(rad(55), 0, rad(-80)),
	LeftElbow = CFrame.Angles(rad(20), 0, 0),
	RightHip = CFrame.Angles(rad(40), 0, rad(8)),
	RightKnee = CFrame.Angles(rad(-55), 0, 0),
	LeftHip = CFrame.Angles(rad(15), 0, rad(-6)),
	LeftKnee = CFrame.Angles(rad(-25), 0, 0),
}, "Cinderstreak_Pose")

-- Highlight only on the fighter taking the hit (the impact-frame flash), as the art direction asks
local hl = Instance.new("Highlight")
hl.Adornee = victim; hl.FillColor = rgb(255, 250, 235); hl.FillTransparency = 0.78
hl.OutlineColor = rgb(255, 226, 160); hl.OutlineTransparency = 0; hl.DepthMode = Enum.HighlightDepthMode.Occluded
hl.Parent = victim

-- Frozen impact (Neon is fine here: it's VFX). Contact point = the front of Rubblefist's right fist.
local fist = atk.RightHand
local P = (fist.CFrame * CFrame.new(0, -0.6, 0)).Position + Vector3.new(0.9, 0, 0)
local fx = Instance.new("Model"); fx.Name = "HitImpact_Frozen"; fx.Parent = Workspace
local jade = paletteColor(Stone, "glow")
local function fxPart(name, size, cf, color, material, transparency, shape)
	local p = Instance.new("Part")
	p.Name = name; p.Size = size; p.CFrame = cf; p.Color = color; p.Anchored = true; p.CanCollide = false; p.CastShadow = false
	p.Material = material or Enum.Material.Neon; p.Transparency = transparency or 0
	if shape then p.Shape = shape end
	p.TopSurface = Enum.SurfaceType.Smooth; p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = fx
	return p
end
-- 1) impact flash: hot core + soft halo + a warm light
local core = fxPart("FlashCore", Vector3.new(1.5, 1.5, 1.5), CFrame.new(P), rgb(255, 250, 230), nil, 0.05, Enum.PartType.Ball)
fxPart("FlashHalo", Vector3.new(3, 3, 3), CFrame.new(P), rgb(255, 222, 160), nil, 0.78, Enum.PartType.Ball)
local light = Instance.new("PointLight"); light.Color = rgb(255, 226, 170); light.Brightness = 6; light.Range = 18; light.Parent = core
-- 2) impact star: sharp jade spikes in the plane facing the punch (punch travels +X)
local seed = 99
local function r(a, b) seed = (seed * 1103515245 + 12345) % 2147483648; return a + (b - a) * (seed / 2147483648) end
for i = 1, 10 do
	local a = i * (math.pi * 2 / 10) + r(-0.15, 0.15)
	local L = if i % 2 == 0 then r(2.8, 4.2) else r(1.4, 2.2)
	fxPart("ImpactSpike", Vector3.new(0.18, L, 0.18 + (i % 2) * 0.12),
		CFrame.new(P) * CFrame.Angles(a, 0, 0) * CFrame.new(0, L / 2 + 0.5, 0), if i % 2 == 0 then rgb(255, 244, 214) else jade, nil, 0.1)
end
-- 3) shock ring around the contact (segments on a circle in the YZ plane)
for i = 1, 28 do
	local a = i * (math.pi * 2 / 28)
	fxPart("ShockRing", Vector3.new(0.18, 0.18, 0.62), CFrame.new(P) * CFrame.Angles(a, 0, 0) * CFrame.new(0, 2.3, 0), jade, nil, 0.4)
end
-- 4) swing smear behind the fist: fading jade blades along the punch path
for i = 1, 5 do
	fxPart("Smear", Vector3.new(1.2, 1.5 - i * 0.18, 0.08), CFrame.new(P - Vector3.new(1.2 + i * 0.9, 0.15 * i, 0)) * CFrame.Angles(0, rad(90), 0), jade, nil, 0.35 + i * 0.12)
end
-- 5) debris burst: granite chunks thrown off the victim and the ground, frozen mid-air
for i = 1, 8 do
	local dir = Vector3.new(r(0.5, 1), r(-0.1, 0.9), r(-1, 0.1)).Unit
	local d = r(2.5, 7)
	local s = r(0.3, 0.8)
	fxPart("Debris", Vector3.new(s, s * r(0.6, 1), s * r(0.6, 1.2)), CFrame.new(P + dir * d) * CFrame.Angles(r(0, 6), r(0, 6), r(0, 6)),
		if i % 3 == 0 then rgb(140, 150, 120) else rgb(150, 140, 126), Enum.Material.Slate, 0)
end
for i = 1, 5 do
	local a = r(-1.2, 1.2); local d = r(3, 5.5)
	local s = r(0.4, 1)
	fxPart("GroundDebris", Vector3.new(s, s, s), CFrame.new(1.9 + math.cos(a) * d, GROUND + r(0.5, 3.5), 27.5 + math.sin(a) * d) * CFrame.Angles(r(0, 6), r(0, 6), r(0, 6)),
		rgb(176, 160, 136), Enum.Material.Concrete, 0)
end
-- 6) dust ring on the ground under the victim + a cracked dent where Rubblefist planted his front foot
for i = 1, 14 do
	local a = i * (math.pi * 2 / 14) + r(-0.1, 0.1); local d = r(4.4, 5.6)
	local s = r(2.2, 3.4)
	fxPart("DustRing", Vector3.new(s, s * 0.3, s), CFrame.new(1.2 + math.cos(a) * d, GROUND + 0.4, 27.5 + math.sin(a) * d),
		rgb(222, 196, 156), Enum.Material.SmoothPlastic, 0.72, Enum.PartType.Ball)
end
for i = 1, 7 do
	local a = r(0, 6.28); local L = r(2, 4.5)
	fxPart("FootCrack", Vector3.new(0.3, 0.08, L), CFrame.new(-1.6 + math.cos(a) * L / 2, GROUND + 0.04, 28 + math.sin(a) * L / 2) * CFrame.Angles(0, -a + math.pi / 2, 0),
		rgb(40, 36, 34), Enum.Material.SmoothPlastic, 0)
end
-- dust particles puffing from the ring (built-in texture)
local puff = fxPart("DustPuffSource", Vector3.new(8, 0.5, 8), CFrame.new(1.2, GROUND + 0.5, 27.5), rgb(220, 196, 156), Enum.Material.SmoothPlastic, 1)
local e = Instance.new("ParticleEmitter")
e.Rate = 30; e.Lifetime = roblox.NumberRange.new(1.5, 2.5); e.Speed = roblox.NumberRange.new(2, 5); e.SpreadAngle = roblox.Vector2.new(70, 70)
e.Color = roblox.ColorSequence.new(rgb(230, 206, 166)); e.Size = roblox.NumberSequence.new(1.2, 3.5); e.Transparency = roblox.NumberSequence.new(0.5, 1)
e.LightInfluence = 1; e.Parent = puff

print("contact", P)
fs.writeFile(process.args[2], roblox.serializePlace(game, true))
print("wrote", process.args[2])
