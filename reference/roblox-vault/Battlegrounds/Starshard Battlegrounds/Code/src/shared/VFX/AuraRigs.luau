--!strict
-- Builds the starter heroes' aura, Surge and character-select pedestal VFX rigs from engine
-- primitives only: rings are neon part segments and particles use the built-in sparkle texture.
-- No meshes, decals or uploaded textures, so nothing here needs a THIRD_PARTY.md entry.
-- Visual only: the server never reads these rigs for gameplay.

local RunService = game:GetService("RunService")

export type Motif = "Halo" | "Ember" | "Stone" | "Prism"
export type Kind = "Aura" | "Surge"
export type Tier = "Low" | "High"

export type Look = {
	DisplayName: string,
	SurgeName: string,
	Glow: Color3,
	Accent: Color3,
	Motif: Motif,
}

export type Options = {
	Tier: Tier?,
}

type RingSpec = {
	Name: string,
	Radius: number,
	Height: number,
	Tilt: number, -- degrees around X
	Speed: number, -- degrees per second; 0 = static
	Segments: number,
	Thickness: number,
	Dashed: boolean,
	Transparency: number,
}

type EmitterStyle = {
	Rate: number,
	Lifetime: NumberRange,
	Speed: NumberRange,
	Acceleration: Vector3,
	Size: NumberSequence,
	Drag: number,
	RotSpeed: NumberRange,
	Colors: (look: Look) -> ColorSequence,
}

local SPARKLE_TEXTURE = "rbxasset://textures/particles/sparkles_main.dds"
local ROOT_HEIGHT = 3 -- HumanoidRootPart sits about 3 studs above the floor

local AuraRigs = {}

-- Colors match VFX Mockups/Starter Auras.html (the approved concept).
AuraRigs.Looks = {
	Shieldwright = { DisplayName = "Shieldwright", SurgeName = "Golden Hour", Glow = Color3.fromHex("ffd45c"), Accent = Color3.fromHex("fff3c4"), Motif = "Halo" },
	Cinderstreak = { DisplayName = "Cinderstreak", SurgeName = "Wildfire", Glow = Color3.fromHex("ff683d"), Accent = Color3.fromHex("ffc27a"), Motif = "Ember" },
	Rubblefist = { DisplayName = "Rubblefist", SurgeName = "Landslide", Glow = Color3.fromHex("70e2ad"), Accent = Color3.fromHex("c9b48a"), Motif = "Stone" },
	Prismshade = { DisplayName = "Prismshade", SurgeName = "Clear Sky", Glow = Color3.fromHex("75e8ff"), Accent = Color3.fromHex("d9b8ff"), Motif = "Prism" },
} :: { [string]: Look }

local function twoColor(a: Color3, b: Color3): ColorSequence
	return ColorSequence.new(a, b)
end

local EMITTERS: { [Motif]: EmitterStyle } = {
	-- Warm shield halo, bright sunrise sparks drifting up.
	Halo = {
		Rate = 14,
		Lifetime = NumberRange.new(1.2, 2),
		Speed = NumberRange.new(1.5, 3),
		Acceleration = Vector3.new(0, 1.5, 0),
		Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.3), NumberSequenceKeypoint.new(1, 0.05) }),
		Drag = 0.5,
		RotSpeed = NumberRange.new(-30, 30),
		Colors = function(look)
			return twoColor(look.Accent, look.Glow)
		end,
	},
	-- Fast rising embers, orange into deep amber (never red droplets).
	Ember = {
		Rate = 30,
		Lifetime = NumberRange.new(0.6, 1.1),
		Speed = NumberRange.new(4, 7),
		Acceleration = Vector3.new(0, 6, 0),
		Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.25), NumberSequenceKeypoint.new(1, 0) }),
		Drag = 1,
		RotSpeed = NumberRange.new(-90, 90),
		Colors = function(look)
			return ColorSequence.new({
				ColorSequenceKeypoint.new(0, look.Accent),
				ColorSequenceKeypoint.new(0.5, look.Glow),
				ColorSequenceKeypoint.new(1, Color3.fromHex("c25a12")),
			})
		end,
	},
	-- Heavy, slow drifting shards with a jade fissure glow.
	Stone = {
		Rate = 8,
		Lifetime = NumberRange.new(1.5, 2.5),
		Speed = NumberRange.new(0.8, 1.6),
		Acceleration = Vector3.new(0, -0.6, 0),
		Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.45), NumberSequenceKeypoint.new(1, 0.25) }),
		Drag = 0.2,
		RotSpeed = NumberRange.new(-45, 45),
		Colors = function(look)
			return twoColor(look.Glow, look.Accent)
		end,
	},
	-- Soft refracted stars cycling cyan, violet, white.
	Prism = {
		Rate = 16,
		Lifetime = NumberRange.new(1.5, 2.2),
		Speed = NumberRange.new(1, 2),
		Acceleration = Vector3.new(0, 0.8, 0),
		Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(0.5, 0.35), NumberSequenceKeypoint.new(1, 0) }),
		Drag = 0.4,
		RotSpeed = NumberRange.new(-20, 20),
		Colors = function(look)
			return ColorSequence.new({
				ColorSequenceKeypoint.new(0, look.Glow),
				ColorSequenceKeypoint.new(0.5, look.Accent),
				ColorSequenceKeypoint.new(1, Color3.new(1, 1, 1)),
			})
		end,
	},
}

-- Floor ring plus a tilted orbit line, as in the concept; Surge adds a dashed outer ring and a crown ring.
local AURA_RINGS: { RingSpec } = {
	{ Name = "FloorRing", Radius = 3.2, Height = -2.8, Tilt = 0, Speed = 40, Segments = 28, Thickness = 0.18, Dashed = false, Transparency = 0.15 },
	{ Name = "OrbitRing", Radius = 2.6, Height = 0.2, Tilt = 64, Speed = -70, Segments = 22, Thickness = 0.12, Dashed = false, Transparency = 0.3 },
}

local SURGE_RINGS: { RingSpec } = {
	{ Name = "OuterRing", Radius = 4.4, Height = -2.8, Tilt = 0, Speed = -25, Segments = 36, Thickness = 0.14, Dashed = true, Transparency = 0.2 },
	{ Name = "CrownRing", Radius = 1.4, Height = 3.4, Tilt = 0, Speed = 90, Segments = 16, Thickness = 0.12, Dashed = false, Transparency = 0.1 },
}

local function newPart(name: string, size: Vector3, color: Color3, transparency: number): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Size = size
	part.Color = color
	part.Material = Enum.Material.Neon
	part.Transparency = transparency
	part.Anchored = false
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Massless = true
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	return part
end

local function getLook(heroId: string): Look
	local look = AuraRigs.Looks[heroId]
	assert(look, `AuraRigs: no look for hero "{heroId}"`)
	return look
end

-- A ring is an invisible RingRoot with neon segments welded to it. RingRoot is joined to the rig
-- root by a Weld named "Spin"; Animate turns its C0 so the whole ring rotates.
local function buildRing(parent: Instance, root: BasePart, spec: RingSpec, color: Color3, tier: Tier): Model
	local ring = Instance.new("Model")
	ring.Name = spec.Name

	local offset = CFrame.new(0, spec.Height, 0) * CFrame.Angles(math.rad(spec.Tilt), 0, 0)
	local ringRoot = newPart("RingRoot", Vector3.one * 0.2, color, 1)
	ringRoot.CFrame = root.CFrame * offset
	ringRoot.Parent = ring

	local segments = if tier == "Low" then math.max(8, spec.Segments // 2) else spec.Segments
	local step = 2 * math.pi / segments
	local fill = if spec.Dashed then 0.5 else 0.95
	local chord = 2 * spec.Radius * math.sin(step / 2)
	for i = 0, segments - 1 do
		local segment = newPart("Segment", Vector3.new(spec.Thickness, spec.Thickness, chord * fill), color, spec.Transparency)
		-- Local X points out from the center, so local Z (the segment's length) runs along the ring.
		segment.CFrame = ringRoot.CFrame * CFrame.Angles(0, i * step, 0) * CFrame.new(spec.Radius * math.cos(step / 2), 0, 0)
		segment.Parent = ring
		local weld = Instance.new("WeldConstraint")
		weld.Part0 = ringRoot
		weld.Part1 = segment
		weld.Parent = segment
	end

	local spin = Instance.new("Weld")
	spin.Name = "Spin"
	spin.Part0 = root
	spin.Part1 = ringRoot
	spin.C0 = offset
	spin:SetAttribute("BaseC0", offset)
	spin:SetAttribute("SpinSpeed", spec.Speed)
	spin.Parent = ringRoot

	ring.PrimaryPart = ringRoot
	ring.Parent = parent
	return ring
end

local function addEmitter(volume: BasePart, name: string, look: Look, rateScale: number): ParticleEmitter
	local style = EMITTERS[look.Motif]
	local emitter = Instance.new("ParticleEmitter")
	emitter.Name = name
	emitter.Texture = SPARKLE_TEXTURE
	emitter.Rate = style.Rate * rateScale
	emitter.Lifetime = style.Lifetime
	emitter.Speed = style.Speed
	emitter.Acceleration = style.Acceleration
	emitter.Size = style.Size
	emitter.Drag = style.Drag
	emitter.RotSpeed = style.RotSpeed
	emitter.Rotation = NumberRange.new(0, 360)
	emitter.Color = style.Colors(look)
	emitter.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(0.8, 0.4), NumberSequenceKeypoint.new(1, 1) })
	emitter.LightEmission = 1
	emitter.LightInfluence = 0
	emitter.SpreadAngle = Vector2.new(25, 25)
	emitter.EmissionDirection = Enum.NormalId.Top
	emitter.Shape = Enum.ParticleEmitterShape.Box
	emitter.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
	emitter.Parent = volume
	return emitter
end

--[=[
	Builds one aura or Surge rig for a hero. The rig is unanchored, with every part welded to
	`Root`; put it on a character with AttachTo, or on a pedestal with BuildPedestal.
	Low tier halves ring segments, cuts particles to 40% and skips the light.
]=]
function AuraRigs.Build(heroId: string, kind: Kind, options: Options?): Model
	local look = getLook(heroId)
	local tier: Tier = if options and options.Tier then options.Tier else "High"
	local isSurge = kind == "Surge"

	local rig = Instance.new("Model")
	rig.Name = `{kind}_{heroId}`
	rig:SetAttribute("HeroId", heroId)
	rig:SetAttribute("VfxKind", kind)
	rig:SetAttribute("Tier", tier)

	local root = newPart("Root", Vector3.new(2, 2, 1), look.Glow, 1)
	root.CFrame = CFrame.new(0, ROOT_HEIGHT, 0)
	root.Parent = rig
	rig.PrimaryPart = root

	for _, spec in AURA_RINGS do
		buildRing(rig, root, spec, look.Glow, tier)
	end
	if isSurge then
		for _, spec in SURGE_RINGS do
			buildRing(rig, root, spec, look.Accent, tier)
		end
	end

	-- Particles spawn throughout a body-sized box around the hero.
	local volume = newPart("EmitVolume", Vector3.new(3.5, 5.5, 3.5), look.Glow, 1)
	volume.CFrame = root.CFrame
	volume.Parent = rig
	local volumeWeld = Instance.new("WeldConstraint")
	volumeWeld.Part0 = root
	volumeWeld.Part1 = volume
	volumeWeld.Parent = volume

	local rateScale = (if isSurge then 2.5 else 1) * (if tier == "Low" then 0.4 else 1)
	addEmitter(volume, "Sparks", look, rateScale)
	if isSurge then
		-- Rate 0: the client fires burst:Emit(40) once when the Surge cinematic starts.
		local burst = addEmitter(volume, "SurgeBurst", look, 0)
		burst.Speed = NumberRange.new(10, 16)
		burst.SpreadAngle = Vector2.new(180, 180)
		burst.Lifetime = NumberRange.new(0.5, 0.9)
	end

	if tier == "High" then
		local light = Instance.new("PointLight")
		light.Color = look.Glow
		light.Brightness = if isSurge then 3 else 1.2
		light.Range = if isSurge then 16 else 10
		light.Shadows = false
		light.Parent = root
	end

	return rig
end

-- Welds a rig to a character's HumanoidRootPart. Run on the client: auras are local visuals.
function AuraRigs.AttachTo(rig: Model, character: Model): WeldConstraint
	local hrp = character:FindFirstChild("HumanoidRootPart")
	assert(hrp and hrp:IsA("BasePart"), "AuraRigs.AttachTo: character has no HumanoidRootPart")
	local root = rig.PrimaryPart :: BasePart
	rig:PivotTo(hrp.CFrame)
	local weld = Instance.new("WeldConstraint")
	weld.Name = "AuraWeld"
	weld.Part0 = hrp
	weld.Part1 = root
	weld.Parent = root
	rig.Parent = character
	return weld
end

-- Character-select pedestal: an anchored base, a neon trim, a slow rune ring and the hero's aura on top.
function AuraRigs.BuildPedestal(heroId: string, options: Options?): Model
	local look = getLook(heroId)
	local tier: Tier = if options and options.Tier then options.Tier else "High"

	local pedestal = Instance.new("Model")
	pedestal.Name = `Pedestal_{heroId}`
	pedestal:SetAttribute("HeroId", heroId)
	pedestal:SetAttribute("VfxKind", "Pedestal")

	local base = Instance.new("Part")
	base.Name = "Base"
	base.Shape = Enum.PartType.Cylinder
	base.Size = Vector3.new(1.2, 8, 8) -- cylinders run along X, so X is the height
	base.CFrame = CFrame.new(0, 0.6, 0) * CFrame.Angles(0, 0, math.rad(90))
	base.Color = Color3.fromHex("1a1730")
	base.Material = Enum.Material.SmoothPlastic
	base.Anchored = true
	base.CanCollide = true
	base.TopSurface = Enum.SurfaceType.Smooth
	base.BottomSurface = Enum.SurfaceType.Smooth
	base.Parent = pedestal

	-- The base is rotated, so an upright, invisible Top part is the pivot. The trim, runes and
	-- aura hang off it, and PivotTo(cf) puts the pedestal's top surface at cf.
	local top = newPart("Top", Vector3.one * 0.2, look.Glow, 1)
	top.Anchored = true
	top.CFrame = CFrame.new(0, 1.2, 0)
	top.Parent = pedestal
	pedestal.PrimaryPart = top

	buildRing(pedestal, top, { Name = "Trim", Radius = 4.05, Height = 0.02, Tilt = 0, Speed = 0, Segments = 40, Thickness = 0.16, Dashed = false, Transparency = 0 }, look.Glow, tier)
	buildRing(pedestal, top, { Name = "Runes", Radius = 3.3, Height = 0.03, Tilt = 0, Speed = 12, Segments = 24, Thickness = 0.1, Dashed = true, Transparency = 0.35 }, look.Accent, tier)

	local aura = AuraRigs.Build(heroId, "Aura", options)
	local auraRoot = aura.PrimaryPart :: BasePart
	aura:PivotTo(top.CFrame * CFrame.new(0, ROOT_HEIGHT, 0))
	local weld = Instance.new("WeldConstraint")
	weld.Part0 = top
	weld.Part1 = auraRoot
	weld.Parent = auraRoot
	aura.Parent = pedestal

	local billboard = Instance.new("BillboardGui")
	billboard.Name = "Nameplate"
	billboard.Size = UDim2.fromOffset(220, 44)
	billboard.StudsOffsetWorldSpace = Vector3.new(0, 7.5, 0)
	billboard.AlwaysOnTop = false
	billboard.LightInfluence = 0
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Text = look.DisplayName
	label.Font = Enum.Font.FredokaOne
	label.TextScaled = true
	label.TextColor3 = look.Glow
	label.TextStrokeColor3 = Color3.fromHex("090916")
	label.TextStrokeTransparency = 0
	label.Parent = billboard
	billboard.Adornee = top
	billboard.Parent = pedestal

	return pedestal
end

--[=[
	Builds every starter's pedestal in a row, with each Surge rig standing behind it, under one
	Folder. Used in Studio to make the export file (see Code/README.md).
]=]
function AuraRigs.BuildShowcase(parent: Instance, origin: CFrame?, options: Options?): Folder
	local start = origin or CFrame.new()
	local folder = Instance.new("Folder")
	folder.Name = "StarterVfxRigs"
	local order = { "Shieldwright", "Cinderstreak", "Rubblefist", "Prismshade" }
	for i, heroId in order do
		local x = (i - 1) * 14
		local pedestal = AuraRigs.BuildPedestal(heroId, options)
		pedestal:PivotTo(start * CFrame.new(x, 1.2, 0))
		pedestal.Parent = folder

		local surge = AuraRigs.Build(heroId, "Surge", options)
		surge:PivotTo(start * CFrame.new(x, ROOT_HEIGHT, 16))
		-- Loose Surge rigs need a fixed anchor so they don't fall in Play mode.
		local surgeRoot = surge.PrimaryPart :: BasePart
		surgeRoot.Anchored = true
		surge.Parent = folder
	end
	folder.Parent = parent
	return folder
end

--[=[
	Spins every "Spin" weld in the rig. Client only. Returns a stop function; the loop also stops
	when the rig is destroyed.
]=]
function AuraRigs.Animate(rig: Instance): () -> ()
	local spins: { Weld } = {}
	for _, descendant in rig:GetDescendants() do
		if descendant:IsA("Weld") and descendant.Name == "Spin" then
			table.insert(spins, descendant)
		end
	end

	local elapsed = 0
	local heartbeat = RunService.Heartbeat:Connect(function(dt)
		elapsed += dt
		for _, weld in spins do
			local base = weld:GetAttribute("BaseC0")
			local speed = weld:GetAttribute("SpinSpeed")
			if typeof(base) == "CFrame" and typeof(speed) == "number" and speed ~= 0 then
				weld.C0 = base * CFrame.Angles(0, math.rad(speed * elapsed), 0)
			end
		end
	end)

	local destroying: RBXScriptConnection? = nil
	local function stop()
		heartbeat:Disconnect()
		if destroying then
			destroying:Disconnect()
		end
	end
	destroying = rig.Destroying:Connect(stop)
	return stop
end

return AuraRigs
