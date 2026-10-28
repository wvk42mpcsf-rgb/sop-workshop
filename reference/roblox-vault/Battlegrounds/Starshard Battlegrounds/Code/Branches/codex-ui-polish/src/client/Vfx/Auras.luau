--!strict
-- Reusable showcase VFX built only from native Roblox pieces: neon ring segments spun with RunService, glyph
-- "rune circles" (SurfaceGui text on a flat disc, no uploaded decals), ParticleEmitters using Roblox's built-in
-- sparkle texture, Trails, Beams and PointLights, all lit by the Lighting Bloom. No web assets, no meshes.
-- Everything scales with the graphics tier (Controllers/Quality) and every handle cleans up after itself.
--
--   Auras.pedestal(cframe, hero)       character-select showcase: pedestal, rotating rings, runes, floating
--                                       particles and a smooth idle bob for a model placed with handle.setModel
--   Auras.surge(character, hero)       the Surge transformation aura (follows the character)
--   Auras.bossIntro(position)          the Sovereign Null arrival preview (self-cleaning, ~6 s)
--   Auras.confetti(position, color)    Skipstep's blink burst: blue star confetti (self-cleaning)
--   Auras.plate(character, color, t)   Ferrovane's surf plate under the feet for t seconds (visual only)
--   Auras.styled(hero, style)          the hero seen through an Aura Pack style (a motif swap; cosmetic only)
--   Auras.koEffect(effect, pos, color) the KO burst: the free sparkle poof or a KO Effects pass choice
--
-- Merged with Lead Dev's Codex AuraRigs (R023/R035): its approved concept colors now live in each hero's palette,
-- its per-motif particle styles are MOTIFS below (hero.motif picks one), and its dashed outer ring, crown ring
-- and one-shot SurgeBurst are part of Auras.surge. The "Cyclone" motif (Jadewind) swaps every ring for
-- spirals. One module, one RenderStepped driver; no second rig system.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local HeroLook = require(ReplicatedStorage.Shared.Visual.HeroLook)
local VfxBudget = require(script.Parent.VfxBudget)
local Types = require(ReplicatedStorage.Shared.Data.Types)

export type Handle = {
	model: Model,
	destroy: () -> (),
	setModel: (model: Model?) -> (),
	alive: () -> boolean,
}

type Spinner = { part: BasePart, offset: CFrame, speed: number, axis: Vector3 }

type Active = {
	model: Model,
	anchor: () -> CFrame?, -- where the effect sits this frame (nil = dead)
	spinners: { Spinner },
	update: ((t: number, dt: number, base: CFrame) -> ())?,
	dead: boolean,
}

local Auras = {}

local SPARKLE = "rbxasset://textures/particles/sparkles_main.dds" -- ships with the Roblox client

-- Per-motif particle styles (from AuraRigs EMITTERS; Halo renamed Sunburst; Cyclone added for Jadewind).
type MotifStyle = {
	rate: number,
	lifetime: NumberRange,
	speed: NumberRange,
	acceleration: Vector3,
	size: NumberSequence,
	drag: number,
	rotSpeed: NumberRange,
	spread: Vector2,
	spirals: boolean, -- true: never draw rings for this motif
}

local function sizes(a: number, b: number, c: number?): NumberSequence
	if c then
		return NumberSequence.new({
			NumberSequenceKeypoint.new(0, a),
			NumberSequenceKeypoint.new(0.5, b),
			NumberSequenceKeypoint.new(1, c),
		})
	end
	return NumberSequence.new({ NumberSequenceKeypoint.new(0, a), NumberSequenceKeypoint.new(1, b) })
end

local MOTIFS: { [Types.Motif]: MotifStyle } = {
	-- Warm sunrise sparks drifting up.
	Sunburst = {
		rate = 14,
		lifetime = NumberRange.new(1.2, 2),
		speed = NumberRange.new(1.5, 3),
		acceleration = Vector3.new(0, 1.5, 0),
		size = sizes(0.3, 0.05),
		drag = 0.5,
		rotSpeed = NumberRange.new(-30, 30),
		spread = Vector2.new(25, 25),
		spirals = false,
	},
	-- Fast rising embers (never red droplets).
	Ember = {
		rate = 30,
		lifetime = NumberRange.new(0.6, 1.1),
		speed = NumberRange.new(4, 7),
		acceleration = Vector3.new(0, 6, 0),
		size = sizes(0.25, 0),
		drag = 1,
		rotSpeed = NumberRange.new(-90, 90),
		spread = Vector2.new(25, 25),
		spirals = false,
	},
	-- Heavy, slow drifting shards.
	Stone = {
		rate = 8,
		lifetime = NumberRange.new(1.5, 2.5),
		speed = NumberRange.new(0.8, 1.6),
		acceleration = Vector3.new(0, -0.6, 0),
		size = sizes(0.45, 0.25),
		drag = 0.2,
		rotSpeed = NumberRange.new(-45, 45),
		spread = Vector2.new(25, 25),
		spirals = false,
	},
	-- Soft refracted stars.
	Prism = {
		rate = 16,
		lifetime = NumberRange.new(1.5, 2.2),
		speed = NumberRange.new(1, 2),
		acceleration = Vector3.new(0, 0.8, 0),
		size = sizes(0.2, 0.35, 0),
		drag = 0.4,
		rotSpeed = NumberRange.new(-20, 20),
		spread = Vector2.new(25, 25),
		spirals = false,
	},
	-- Jadewind: quick white-and-teal gust streaks swirling up a cyclone.
	Cyclone = {
		rate = 24,
		lifetime = NumberRange.new(0.7, 1.2),
		speed = NumberRange.new(5, 8),
		acceleration = Vector3.new(0, 5, 0),
		size = sizes(0.18, 0.4, 0),
		drag = 1.5,
		rotSpeed = NumberRange.new(-240, 240),
		spread = Vector2.new(70, 70),
		spirals = true,
	},
}
local active: { Active } = {}
local connection: RBXScriptConnection? = nil

local function effectsFolder(): Instance
	local folder = workspace:FindFirstChild("ClientFx")
	if not folder then
		local created = Instance.new("Folder")
		created.Name = "ClientFx"
		created.Parent = workspace
		folder = created
	end
	return folder :: Instance
end

local function decor(part: BasePart)
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
end

local function neonPart(parent: Instance, size: Vector3, color: Color3, shape: Enum.PartType?): Part
	local part = Instance.new("Part")
	part.Shape = shape or Enum.PartType.Block
	part.Size = size
	part.Color = color
	part.Material = Enum.Material.Neon
	decor(part)
	part.Parent = parent
	return part
end

local function step(dt: number)
	local t = os.clock()
	for index = #active, 1, -1 do
		local item = active[index]
		local base = if item.dead then nil else item.anchor()
		if not base or item.model.Parent == nil then
			item.dead = true
			item.model:Destroy()
			table.remove(active, index)
			continue
		end
		for _, spinner in item.spinners do
			spinner.part.CFrame = base * spinner.offset * CFrame.fromAxisAngle(spinner.axis, t * spinner.speed)
		end
		if item.update then
			item.update(t, dt, base)
		end
	end
	if #active == 0 and connection then
		connection:Disconnect()
		connection = nil
	end
end

local function track(item: Active)
	table.insert(active, item)
	if not connection then
		connection = RunService.RenderStepped:Connect(step)
	end
end

-- A ring of neon segments (reads as a glowing hoop; no mesh needed). Returns the ring's pivot part.
local function ring(
	parent: Instance,
	radius: number,
	thickness: number,
	color: Color3,
	segments: number,
	dashed: boolean?
): BasePart
	local pivot = Instance.new("Part")
	pivot.Size = Vector3.one * 0.2
	pivot.Transparency = 1
	decor(pivot)
	pivot.Parent = parent
	for index = 1, segments do
		local angle = index / segments * math.pi * 2
		local length = 2 * math.pi * radius / segments * (if dashed then 0.5 else 1.08)
		local segment = neonPart(parent, Vector3.new(length, thickness, thickness), color)
		segment.Anchored = false
		segment.Massless = true
		segment.CFrame = pivot.CFrame * CFrame.Angles(0, angle, 0) * CFrame.new(0, 0, -radius)
		local weld = Instance.new("WeldConstraint")
		weld.Part0 = pivot
		weld.Part1 = segment
		weld.Parent = segment
	end
	return pivot
end

-- A cyclone spiral: `strands` helixes of neon segments climbing `height` studs over `turns` turns, narrowing
-- toward the top. Used instead of rings for the Cyclone motif. Returns the pivot part (spin it like a ring).
local function spiral(
	parent: Instance,
	radius: number,
	height: number,
	turns: number,
	color: Color3,
	segments: number,
	strands: number
): BasePart
	local pivot = Instance.new("Part")
	pivot.Size = Vector3.one * 0.2
	pivot.Transparency = 1
	decor(pivot)
	pivot.Parent = parent
	for strand = 0, strands - 1 do
		local phase = strand / strands * math.pi * 2
		local previous: Vector3? = nil
		for index = 0, segments do
			local alpha = index / segments
			local angle = phase + alpha * turns * math.pi * 2
			local r = radius * (1 - alpha * 0.55)
			local point = Vector3.new(math.cos(angle) * r, alpha * height, math.sin(angle) * r)
			if previous then
				local length = (point - previous).Magnitude
				local segment = neonPart(parent, Vector3.new(0.14, 0.14, length * 1.05), color)
				segment.Anchored = false
				segment.Massless = true
				segment.Transparency = alpha * 0.6
				segment.CFrame = pivot.CFrame * CFrame.lookAt((point + previous) / 2, point)
				local weld = Instance.new("WeldConstraint")
				weld.Part0 = pivot
				weld.Part1 = segment
				weld.Parent = segment
			end
			previous = point
		end
	end
	return pivot
end

-- Particle settings for a hero's motif (AuraRigs styles), scaled by `rateScale` and the quality tier.
local function motifProps(hero: Types.Hero, rateScale: number): { [string]: any }
	local fallback: Types.Motif = "Prism"
	local style = MOTIFS[hero.motif] or MOTIFS[fallback]
	return {
		Rate = VfxBudget.emitterRate(style.rate * rateScale), -- R139: 100/s ceiling, tier scale once
		Lifetime = style.lifetime,
		Speed = style.speed,
		Acceleration = style.acceleration,
		Size = style.size,
		Drag = style.drag,
		RotSpeed = style.rotSpeed,
		SpreadAngle = style.spread,
		EmissionDirection = Enum.NormalId.Top,
	}
end

local function usesSpirals(hero: Types.Hero): boolean
	local style = MOTIFS[hero.motif]
	return style ~= nil and style.spirals
end

-- A flat disc with glyphs around its edge, drawn with SurfaceGui text (no uploaded decal).
local function runeCircle(parent: Instance, radius: number, color: Color3, glyphs: string): BasePart
	local disc = Instance.new("Part")
	disc.Size = Vector3.new(radius * 2, 0.05, radius * 2)
	disc.Transparency = 1
	decor(disc)
	disc.Parent = parent
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Top
	gui.CanvasSize = Vector2.new(512, 512)
	gui.LightInfluence = 0
	gui.Brightness = 2
	gui.Parent = disc
	local circle = Instance.new("Frame")
	circle.Size = UDim2.fromScale(0.96, 0.96)
	circle.Position = UDim2.fromScale(0.02, 0.02)
	circle.BackgroundTransparency = 1
	circle.Parent = gui
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.5, 0)
	corner.Parent = circle
	local stroke = Instance.new("UIStroke")
	stroke.Color = color
	stroke.Thickness = 6
	stroke.Parent = circle
	local inner = circle:Clone()
	inner.Size = UDim2.fromScale(0.7, 0.7)
	inner.Position = UDim2.fromScale(0.15, 0.15)
	inner.Parent = gui
	local chars = {}
	for _, code in utf8.codes(glyphs) do
		table.insert(chars, utf8.char(code))
	end
	local count = 12
	for index = 1, count do
		local angle = index / count * math.pi * 2
		local label = Instance.new("TextLabel")
		label.BackgroundTransparency = 1
		label.Size = UDim2.fromOffset(56, 56)
		label.AnchorPoint = Vector2.new(0.5, 0.5)
		label.Position = UDim2.fromScale(0.5 + math.cos(angle) * 0.415, 0.5 + math.sin(angle) * 0.415)
		label.Rotation = math.deg(angle) + 90
		label.Text = chars[(index - 1) % math.max(1, #chars) + 1] or "✦"
		label.TextColor3 = color
		label.TextScaled = true
		label.FontFace = Font.fromEnum(Enum.Font.FredokaOne)
		label.Parent = gui
	end
	return disc
end

local function emitter(parent: Instance, colors: { Color3 }, rate: number, props: { [string]: any }?): ParticleEmitter
	local particles = Instance.new("ParticleEmitter")
	particles.Texture = SPARKLE
	particles.LightEmission = 1
	particles.LightInfluence = 0
	particles.Color = if #colors > 1 then ColorSequence.new(colors[1], colors[2]) else ColorSequence.new(colors[1])
	particles.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.1),
		NumberSequenceKeypoint.new(0.3, 0.5),
		NumberSequenceKeypoint.new(1, 0),
	})
	particles.Transparency = NumberSequence.new(0.1, 1)
	particles.Lifetime = NumberRange.new(1.2, 2.2)
	particles.Speed = NumberRange.new(1, 3)
	particles.SpreadAngle = Vector2.new(180, 180)
	particles.Rate = VfxBudget.emitterRate(rate)
	particles.RotSpeed = NumberRange.new(-90, 90)
	particles.Rotation = NumberRange.new(0, 360)
	particles.Acceleration = Vector3.new(0, 1.5, 0)
	if props then
		for key, value in props do
			(particles :: any)[key] = value
		end
	end
	particles.Parent = parent
	return particles
end

local function light(parent: Instance, color: Color3, brightness: number, range: number): PointLight
	local point = Instance.new("PointLight")
	point.Color = color
	point.Brightness = brightness
	point.Range = range
	point.Shadows = false
	point.Parent = parent
	return point
end

-- Orbiting glow orbs with trails (the "floating particles" read even on Low, where emitters are thin).
local function orb(parent: Instance, color: Color3, withTrail: boolean): BasePart
	local ball = neonPart(parent, Vector3.one * 0.5, color, Enum.PartType.Ball)
	if withTrail then
		local a0 = Instance.new("Attachment")
		a0.Position = Vector3.new(0, 0.2, 0)
		a0.Parent = ball
		local a1 = Instance.new("Attachment")
		a1.Position = Vector3.new(0, -0.2, 0)
		a1.Parent = ball
		local trail = Instance.new("Trail")
		trail.Attachment0 = a0
		trail.Attachment1 = a1
		trail.Lifetime = 0.45
		trail.LightEmission = 1
		trail.Color = ColorSequence.new(color)
		trail.Transparency = NumberSequence.new(0.2, 1)
		trail.FaceCamera = true
		trail.Parent = ball
	end
	return ball
end

local function heroColors(hero: Types.Hero): (Color3, Color3)
	return HeroLook.paletteColor(hero, "glow"), HeroLook.paletteColor(hero, "aura")
end

local function newHandle(item: Active, setModel: ((Model?) -> ())?): Handle
	return {
		model = item.model,
		destroy = function()
			item.dead = true
			if item.model.Parent then
				item.model:Destroy()
			end
		end,
		setModel = setModel or function() end,
		alive = function()
			return not item.dead
		end,
	}
end

-- ───────── 1. character-select showcase pedestal ─────────
-- codex/ui-polish: `motion` (Shared/Logic/MotionPolicy.pedestal) holds the stage still on Low (0 animated auras)
-- and under Reduced Motion / Camera Motion 0: rings and orbs stop, the hero stops bobbing and turning, and Reduced
-- Effects drops the sparkles. Omitted = full motion (the old behaviour).
export type PedestalMotion = { spin: boolean, bob: boolean, particles: boolean }

function Auras.pedestal(cframe: CFrame, hero: Types.Hero, motion: PedestalMotion?): Handle
	local moving: PedestalMotion = motion or { spin = true, bob = true, particles = true }
	local glow, aura = heroColors(hero)
	local budget = VfxBudget.budget()
	local model = Instance.new("Model")
	model.Name = `Pedestal_{hero.id}`

	-- Stepped pedestal with neon trims.
	local base = Instance.new("Part")
	base.Shape = Enum.PartType.Cylinder
	base.Size = Vector3.new(1.4, 9, 9)
	base.Color = Color3.fromRGB(40, 26, 70)
	base.Material = Enum.Material.SmoothPlastic
	decor(base)
	base.CFrame = cframe * CFrame.new(0, -0.7, 0) * CFrame.Angles(0, 0, math.pi / 2)
	base.Parent = model
	local trim = neonPart(model, Vector3.new(0.3, 9.4, 9.4), glow, Enum.PartType.Cylinder)
	trim.CFrame = cframe * CFrame.new(0, -0.05, 0) * CFrame.Angles(0, 0, math.pi / 2)
	local cyclone = usesSpirals(hero)
	-- Cyclone heroes get a spiral floor sigil instead of the circular rune disc.
	local runes = if cyclone
		then spiral(model, 4.6, 0.05, 1.25, aura, 28, 3)
		else runeCircle(model, 5.5, aura, "✦◇✧◆✶✷")
	local center = Instance.new("Part")
	center.Size = Vector3.one * 0.2
	center.Transparency = 1
	decor(center)
	center.Parent = model
	center.CFrame = cframe * CFrame.new(0, 3, 0)
	light(center, glow, 2.5, 18)

	local spinners: { Spinner } = {
		{ part = runes, offset = CFrame.new(0, 0.02, 0), speed = 0.35, axis = Vector3.yAxis },
	}
	local rings = if budget.particleScale < 0.5 then 2 else 3
	for index = 1, rings do
		if cyclone then
			-- Rising wind spirals around the hero (no rings anywhere for this motif).
			local pivot = spiral(model, 3.6 + index * 0.4, 5.5, 1.5, if index % 2 == 0 then aura else glow, 24, 1)
			table.insert(spinners, {
				part = pivot,
				offset = CFrame.new(0, 0.2, 0) * CFrame.Angles(0, index * 2.1, 0),
				speed = 1.6 + index * 0.35,
				axis = Vector3.yAxis,
			})
			continue
		end
		local pivot = ring(model, 3.4 + index * 0.55, 0.16, if index % 2 == 0 then aura else glow, 24)
		table.insert(spinners, {
			part = pivot,
			offset = CFrame.new(0, 1.2 + index * 1.1, 0) * CFrame.Angles(math.rad(12 * index), 0, math.rad(-9 * index)),
			speed = if index % 2 == 0 then -0.8 else 0.6 + index * 0.15,
			axis = Vector3.yAxis,
		})
	end
	local orbs = if budget.particleScale < 0.5 then 3 else 6
	local orbParts: { BasePart } = {}
	for index = 1, orbs do
		table.insert(orbParts, orb(model, if index % 2 == 0 then aura else glow, budget.auras and moving.spin))
	end
	if moving.particles then
		emitter(center, { glow, aura }, 0, motifProps(hero, 1))
	end
	if not moving.spin then
		for _, spinner in spinners do
			spinner.speed = 0
		end
	end

	model.Parent = effectsFolder()
	local shown: Model? = nil
	local item: Active = {
		model = model,
		anchor = function()
			return cframe
		end,
		spinners = spinners,
		dead = false,
	}
	item.update = function(now: number, _dt: number, pivot: CFrame)
		local t = if moving.spin then now else 0
		for index, ball in orbParts do
			local angle = t * 0.9 + index / #orbParts * math.pi * 2
			local height = 1.5 + math.sin(t * 1.3 + index) * 1.4 + 1.5
			ball.CFrame = pivot * CFrame.new(math.cos(angle) * 3.6, height, math.sin(angle) * 3.6)
		end
		-- Smooth idle bob and slow turn for the showcased hero.
		local current = shown
		if current and current.Parent then
			local b = if moving.bob then now else 0
			local bob = math.sin(b * 1.8) * 0.22
			current:PivotTo(pivot * CFrame.new(0, 3.1 + bob, 0) * CFrame.Angles(0, b * 0.45, 0))
		end
	end
	track(item)
	return newHandle(item, function(model2: Model?)
		if shown and shown ~= model2 then
			shown:Destroy()
		end
		shown = model2
		if model2 then
			for _, part in model2:GetDescendants() do
				if part:IsA("BasePart") then
					part.Anchored = part.Name == "HumanoidRootPart"
					part.CanCollide = false
					part.CanQuery = false
				end
			end
			model2.Parent = model
		end
	end)
end

-- ───────── 2. Surge transformation aura ─────────
function Auras.surge(character: Model, hero: Types.Hero): Handle?
	local root = character:FindFirstChild("HumanoidRootPart")
	if not root or not root:IsA("BasePart") then
		return nil
	end
	local glow, aura = heroColors(hero)
	local budget = VfxBudget.budget()
	local model = Instance.new("Model")
	model.Name = "SurgeAura"
	local spinners: { Spinner } = {}
	local feet: BasePart
	if usesSpirals(hero) then
		-- Cyclone: a twin-strand updraft spiral from the feet past the head, and a floor spiral.
		feet = spiral(model, 3.4, 7.5, 2.2, glow, if budget.auras then 36 else 20, 2)
		table.insert(spinners, { part = feet, offset = CFrame.new(0, -2.8, 0), speed = 3, axis = Vector3.yAxis })
		local floor = spiral(model, 4.4, 0.05, 1.2, aura, 24, 3)
		table.insert(spinners, { part = floor, offset = CFrame.new(0, -2.95, 0), speed = 1.2, axis = Vector3.yAxis })
	else
		feet = ring(model, 3.2, 0.14, glow, 20)
		table.insert(spinners, { part = feet, offset = CFrame.new(0, -2.8, 0), speed = 1.4, axis = Vector3.yAxis })
		local runes = runeCircle(model, 4.2, aura, "✦✧◆◇")
		table.insert(spinners, { part = runes, offset = CFrame.new(0, -2.95, 0), speed = -0.6, axis = Vector3.yAxis })
		if budget.auras then
			local orbit = ring(model, 2.3, 0.1, aura, 16)
			table.insert(spinners, {
				part = orbit,
				offset = CFrame.new(0, 0.2, 0) * CFrame.Angles(math.rad(70), 0, 0),
				speed = 2.2,
				axis = Vector3.yAxis,
			})
			-- From AuraRigs SURGE_RINGS: a dashed outer floor ring and a small crown ring.
			local outer = ring(model, 4.4, 0.14, aura, 36, true)
			table.insert(
				spinners,
				{ part = outer, offset = CFrame.new(0, -2.8, 0), speed = -0.45, axis = Vector3.yAxis }
			)
			local crown = ring(model, 1.4, 0.12, glow, 16)
			table.insert(spinners, { part = crown, offset = CFrame.new(0, 3.4, 0), speed = 1.6, axis = Vector3.yAxis })
		end
	end
	-- Rising sparks and a body glow: attachments inside the (local) character; removed on cleanup.
	local attachment = Instance.new("Attachment")
	attachment.Name = "SurgeAuraAttachment"
	attachment.Position = Vector3.new(0, -1.5, 0)
	attachment.Parent = root
	local sparks = emitter(attachment, { glow, aura }, 0, motifProps(hero, 2.5))
	-- One-shot SurgeBurst when the transformation starts (AuraRigs: burst:Emit(40)).
	local burst = emitter(attachment, { aura, glow }, 0, {
		Speed = NumberRange.new(10, 16),
		Lifetime = NumberRange.new(0.5, 0.9),
		Rate = 0,
	})
	burst:Emit(VfxBudget.burst(40, 8))
	local glowLight = light(attachment, glow, 3, 14)
	-- Two vertical beams spiral with the feet ring.
	if budget.auras then
		for index = 1, 2 do
			local a0 = Instance.new("Attachment")
			a0.Parent = feet
			a0.Position = Vector3.new(if index == 1 then 3.2 else -3.2, 0, 0)
			local a1 = Instance.new("Attachment")
			a1.Parent = feet
			a1.Position = Vector3.new(if index == 1 then 1 else -1, 7, 0)
			local beam = Instance.new("Beam")
			beam.Attachment0 = a0
			beam.Attachment1 = a1
			beam.Color = ColorSequence.new(glow, aura)
			beam.LightEmission = 1
			beam.Transparency = NumberSequence.new(0.3, 1)
			beam.Width0 = 0.6
			beam.Width1 = 0.05
			beam.CurveSize0 = 2
			beam.CurveSize1 = -2
			beam.FaceCamera = true
			beam.Parent = feet
		end
	end
	model.Parent = effectsFolder()
	local item: Active = {
		model = model,
		anchor = function()
			if root.Parent == nil or character.Parent == nil then
				return nil
			end
			local position = root.Position
			return CFrame.new(position)
		end,
		spinners = spinners,
		dead = false,
	}
	track(item)
	local handle = newHandle(item, nil)
	local destroy = handle.destroy
	handle.destroy = function()
		destroy()
		sparks.Enabled = false
		glowLight:Destroy()
		task.delay(2, function()
			attachment:Destroy()
		end)
	end
	return handle
end

-- ───────── 3. Sovereign Null arrival preview ─────────
-- A dark-violet rune circle opens, light pillars rise, and a crowned silhouette made of simple parts floats
-- up through it, then everything fades. Dramatic but kid-friendly (no gore, nothing jump-scary).
function Auras.bossIntro(position: Vector3, onTitle: (() -> ())?): Handle
	local budget = VfxBudget.budget()
	local violet = Color3.fromRGB(150, 70, 255)
	local cold = Color3.fromRGB(120, 230, 255)
	local model = Instance.new("Model")
	model.Name = "SovereignNullIntro"
	local base = CFrame.new(position)

	local runes = runeCircle(model, 14, violet, "◆◇✦✧✶✷")
	runes.Size = Vector3.new(1, 0.05, 1)
	local outer = ring(model, 13, 0.3, violet, 36)
	local inner = ring(model, 8, 0.22, cold, 28)
	local spinners: { Spinner } = {
		{ part = runes, offset = CFrame.new(0, 0.1, 0), speed = 0.5, axis = Vector3.yAxis },
		{ part = outer, offset = CFrame.new(0, 0.3, 0), speed = -0.4, axis = Vector3.yAxis },
		{ part = inner, offset = CFrame.new(0, 0.5, 0), speed = 0.9, axis = Vector3.yAxis },
	}

	-- Light pillars.
	local pillars: { BasePart } = {}
	local pillarCount = if budget.particleScale < 0.5 then 4 else 6
	for index = 1, pillarCount do
		local angle = index / pillarCount * math.pi * 2
		local pillar = neonPart(model, Vector3.new(0.1, 1.2, 1.2), violet, Enum.PartType.Cylinder)
		pillar.Transparency = 0.25
		pillar.CFrame = base
			* CFrame.new(math.cos(angle) * 11, 0, math.sin(angle) * 11)
			* CFrame.Angles(0, 0, math.pi / 2)
		table.insert(pillars, pillar)
	end

	-- The silhouette: a tall caped figure with a floating crown (simple blocks, wedges and balls).
	local figure = Instance.new("Model")
	figure.Name = "Silhouette"
	local dark = Color3.fromRGB(24, 16, 40)
	local function body(size: Vector3, offset: CFrame, color: Color3, shape: Enum.PartType?): BasePart
		local part = Instance.new("Part")
		part.Shape = shape or Enum.PartType.Block
		part.Size = size
		part.Color = color
		part.Material = Enum.Material.SmoothPlastic
		decor(part)
		part.CFrame = base * CFrame.new(0, -14, 0) * offset
		part.Parent = figure
		return part
	end
	local torso = body(Vector3.new(4, 6, 2.4), CFrame.new(0, 7, 0), dark)
	body(Vector3.new(6.5, 9, 0.6), CFrame.new(0, 5.5, 1.4), Color3.fromRGB(40, 20, 70))
	body(Vector3.new(2.6, 2.6, 2.6), CFrame.new(0, 11.2, 0), dark, Enum.PartType.Ball)
	for index = -2, 2 do
		local spike = Instance.new("WedgePart")
		spike.Size = Vector3.new(0.4, 1.4, 0.8)
		spike.Color = cold
		spike.Material = Enum.Material.Neon
		decor(spike)
		spike.CFrame = base
			* CFrame.new(0, -14, 0)
			* CFrame.new(index * 0.55, 13.2, 0)
			* CFrame.Angles(0, math.rad(index * 18), 0)
		spike.Parent = figure
	end
	local eyes = neonPart(figure, Vector3.new(1.6, 0.25, 0.2), cold)
	eyes.CFrame = base * CFrame.new(0, -14, 0) * CFrame.new(0, 11.3, -1.2)
	figure.PrimaryPart = torso
	figure.Parent = model

	local core = Instance.new("Attachment")
	core.Parent = workspace.Terrain
	core.WorldPosition = position + Vector3.new(0, 1, 0)
	emitter(core, { violet, cold }, 60, {
		Speed = NumberRange.new(6, 12),
		SpreadAngle = Vector2.new(20, 20),
		EmissionDirection = Enum.NormalId.Top,
		Lifetime = NumberRange.new(1, 2),
	})
	local glow = light(core, violet, 0, 40)

	model.Parent = effectsFolder()
	local startedAt = os.clock()
	local titled = false
	local item: Active = {
		model = model,
		anchor = function()
			return if os.clock() - startedAt < 7 then base else nil
		end,
		spinners = spinners,
		dead = false,
	}
	item.update = function(t: number)
		local age = t - startedAt
		local open = math.clamp(age / 1.2, 0, 1)
		local eased = 1 - (1 - open) ^ 3
		runes.Size = Vector3.new(28 * eased + 0.1, 0.05, 28 * eased + 0.1)
		glow.Brightness = 4 * eased * math.clamp((7 - age) / 1.5, 0, 1)
		for index, pillar in pillars do
			local rise = math.clamp((age - 0.6 - index * 0.12) / 0.8, 0, 1)
			local height = 40 * rise
			local angle = index / #pillars * math.pi * 2 + age * 0.3
			pillar.Size = Vector3.new(math.max(height, 0.1), 1.2, 1.2)
			pillar.CFrame = base
				* CFrame.new(math.cos(angle) * 11, height / 2, math.sin(angle) * 11)
				* CFrame.Angles(0, 0, math.pi / 2)
		end
		local lift = math.clamp((age - 1.4) / 2.4, 0, 1)
		local figureLift = (1 - (1 - lift) ^ 2) * 15 + math.sin(age * 1.5) * 0.4 * lift
		figure:PivotTo(base * CFrame.new(0, -14 + figureLift + 7, 0) * CFrame.Angles(0, math.sin(age * 0.5) * 0.3, 0))
		if age > 3.6 and not titled then
			titled = true
			if onTitle then
				task.spawn(onTitle)
			end
		end
		if age > 5.5 then
			local fade = math.clamp((age - 5.5) / 1.4, 0, 1)
			for _, part in model:GetDescendants() do
				if part:IsA("BasePart") then
					part.LocalTransparencyModifier = fade
				end
			end
		end
	end
	track(item)
	local handle = newHandle(item, nil)
	local destroy = handle.destroy
	handle.destroy = function()
		destroy()
		core:Destroy()
	end
	task.delay(7.2, function()
		core:Destroy()
	end)
	return handle
end

-- Aura Pack (R047): the chosen style swaps which existing motif the Surge aura and showcase use. "Hero" (the
-- free default) or anything unknown keeps the hero's own motif. Purely visual: hero data is never changed.
function Auras.styled(hero: Types.Hero, style: any): Types.Hero
	if type(style) ~= "string" or style == "Hero" or MOTIFS[style :: Types.Motif] == nil then
		return hero
	end
	local copy = table.clone(hero)
	copy.motif = style :: Types.Motif
	return copy
end

-- Blue star confetti for blinks (R050, Skipstep). Star-shaped glyph flecks on tiny billboards plus sparkles.
function Auras.confetti(position: Vector3, color: Color3)
	local attachment = Instance.new("Attachment")
	attachment.Parent = workspace.Terrain
	attachment.WorldPosition = position
	local particles = emitter(attachment, { color, Color3.fromRGB(200, 225, 255), Color3.new(1, 1, 1) }, 0, {
		Speed = NumberRange.new(6, 12),
		Lifetime = NumberRange.new(0.5, 0.8),
		Size = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.45),
			NumberSequenceKeypoint.new(1, 0),
		}),
		Acceleration = Vector3.new(0, -14, 0),
		Drag = 3,
	})
	particles:Emit(VfxBudget.burst(26) + (if VfxBudget.reducedEffects() then 0 else 6))
	local stars = math.max(2, math.floor(6 * VfxBudget.budget().particleScale))
	for _ = 1, stars do
		local fleck = Instance.new("Part")
		fleck.Anchored = true
		fleck.CanCollide = false
		fleck.CanQuery = false
		fleck.CanTouch = false
		fleck.Transparency = 1
		fleck.Size = Vector3.new(0.2, 0.2, 0.2)
		fleck.Position = position
		local gui = Instance.new("BillboardGui")
		gui.Size = UDim2.fromScale(1.1, 1.1)
		gui.AlwaysOnTop = false
		gui.LightInfluence = 0
		local label = Instance.new("TextLabel")
		label.BackgroundTransparency = 1
		label.Size = UDim2.fromScale(1, 1)
		label.Text = "★"
		label.TextScaled = true
		label.TextColor3 = color
		label.Parent = gui
		gui.Parent = fleck
		fleck.Parent = effectsFolder()
		local goal = position
			+ Vector3.new(math.random(-30, 30) / 10, math.random(10, 35) / 10, math.random(-30, 30) / 10)
		TweenService
			:Create(fleck, TweenInfo.new(0.7, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Position = goal })
			:Play()
		TweenService:Create(label, TweenInfo.new(0.7), { TextTransparency = 1 }):Play()
		task.delay(0.8, function()
			fleck:Destroy()
		end)
	end
	task.delay(1.2, function()
		attachment:Destroy()
	end)
end

-- Ferrovane's surf plate: a glowing metal plate that rides under the character (visual only; the server owns
-- the path in Shared/Logic/Traverse.platePath).
function Auras.plate(character: Model, color: Color3, duration: number)
	-- The effect's own container (the Active driver destroys `model` when done; never the character).
	local container = Instance.new("Model")
	container.Name = "SurfPlate"
	container.Parent = effectsFolder()
	local plate = neonPart(container, Vector3.new(4.6, 0.35, 3.2), color)
	plate.Material = Enum.Material.Metal
	plate.Color = Color3.fromRGB(150, 168, 188)
	local rim = neonPart(plate, Vector3.new(4.8, 0.12, 3.4), color)
	local started = os.clock()
	local item: Active = {
		model = container,
		anchor = function()
			if character.Parent == nil or os.clock() - started > duration then
				return nil
			end
			return character:GetPivot()
		end,
		spinners = {},
		update = function(_t, _dt, base)
			local flat = CFrame.new(base.Position) * CFrame.Angles(0, select(2, base:ToEulerAnglesYXZ()), 0)
			plate.CFrame = flat * CFrame.new(0, -3.2, 0)
			rim.CFrame = plate.CFrame * CFrame.new(0, -0.15, 0)
		end,
		dead = false,
	}
	track(item)
	task.delay(duration + 0.5, function()
		if container.Parent then
			container:Destroy()
		end
	end)
end

-- A quick sparkle poof (KO "bonk" and respawn), self-cleaning.
function Auras.poof(position: Vector3, color: Color3)
	local attachment = Instance.new("Attachment")
	attachment.Parent = workspace.Terrain
	attachment.WorldPosition = position
	local particles = emitter(attachment, { color, Color3.new(1, 1, 1) }, 0, {
		Speed = NumberRange.new(8, 16),
		Lifetime = NumberRange.new(0.5, 0.9),
		Size = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.6),
			NumberSequenceKeypoint.new(1, 0),
		}),
		Drag = 4,
	})
	particles:Emit(VfxBudget.burst(40) + (if VfxBudget.reducedEffects() then 0 else 8))
	local flash = light(attachment, color, 6, 16)
	TweenService:Create(flash, TweenInfo.new(0.6), { Brightness = 0 }):Play()
	task.delay(1.5, function()
		attachment:Destroy()
	end)
end

-- The KO burst (R047 KO Effects). "Poof" is free for everyone; the others need the KO Effects pass, which the
-- server checks before it ever sends them. Unknown names fall back to the poof.
function Auras.koEffect(effect: string, position: Vector3, color: Color3)
	if effect == "Confetti" then
		Auras.poof(position, color)
		Auras.confetti(position, color)
		Auras.confetti(position + Vector3.new(0, 1.5, 0), Color3.fromRGB(255, 214, 80))
	elseif effect == "Starburst" then
		Auras.poof(position, Color3.fromRGB(255, 230, 140))
		local burst = Instance.new("Attachment")
		burst.Parent = workspace.Terrain
		burst.WorldPosition = position
		local rays = emitter(burst, { Color3.fromRGB(255, 240, 180), color }, 0, {
			Speed = NumberRange.new(22, 30),
			Lifetime = NumberRange.new(0.25, 0.4),
			Size = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 0.9),
				NumberSequenceKeypoint.new(1, 0),
			}),
			Drag = 6,
		})
		rays:Emit(VfxBudget.burst(24) + (if VfxBudget.reducedEffects() then 0 else 6))
		task.delay(1, function()
			burst:Destroy()
		end)
	elseif effect == "PrismShatter" then
		Auras.poof(position, Color3.fromRGB(255, 140, 220))
		Auras.poof(position + Vector3.new(0, 1, 0), Color3.fromRGB(120, 220, 255))
		Auras.poof(position + Vector3.new(0, 2, 0), Color3.fromRGB(255, 240, 140))
	else
		Auras.poof(position, color)
	end
end

return Auras
