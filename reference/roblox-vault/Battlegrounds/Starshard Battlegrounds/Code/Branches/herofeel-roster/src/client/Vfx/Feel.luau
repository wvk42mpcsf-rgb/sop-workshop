--!strict
-- Combat feel, client-only (Lead Dev's Codex combat-feel drop, R134; integrated on branch feel-integration, not main).
-- Hit-stop, rotation-only camera shake with distance falloff, a capped impact frame, debris, shockwaves and a
-- wind-up cue. Never touches physics, HumanoidRootPart velocity, input, damage or anything on the server.
-- Built-in particle texture and plain parts only; no asset ids.
--
--   Feel.start()                         binds the camera steps once (idempotent)
--   Feel.hitStop(model, seconds)         pauses the model's Animator tracks; CombatFx holds its procedural pose
--                                        while Feel.frozen(model) is true
--   Feel.shake(degrees, seconds, origin?) rotation-only, removed before the camera module runs (no drift)
--   Feel.impactFrame(color, strength)    one short ColorCorrection pulse, capped well below white
--   Feel.debris(position, normal, count, color?) / Feel.shockwave(position, radius, color)
--   Feel.windup(model, seconds, color)   anticipation light + dust at the feet
--   Feel.onHit(info)                     the entry point CombatFx calls for every HitFx
--   Feel.setReducedShake(on) / Feel.setReducedEffects(on)
-- R139: every effect here is budgeted by Vfx/VfxBudget (the one client budget owner): concurrent-effect slots,
-- particle rates and bursts, the shadow gate, the quality tier and Reduced Effects all come from it.
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local DebrisService = game:GetService("Debris")

local Config = require(ReplicatedStorage.Shared.Config)
local FeelLogic = require(ReplicatedStorage.Shared.Logic.FeelLogic)
local VfxBudget = require(script.Parent.VfxBudget)

export type HitInfo = {
	position: Vector3,
	damage: number,
	kind: number,
	combo: number,
	big: boolean,
	victim: Model?,
	attacker: Model?,
	mine: boolean, -- the local player's character was hit
	mineAttacker: boolean, -- the local player landed it (HitFx.Attacker == LocalPlayer.Character, R136)
	weight: FeelLogic.Weight?, -- HitFx.Weight, set by the server from move data (R136); nil = infer from damage
}

local Feel = {}
local tune = Config.Feel :: FeelLogic.FeelConfig
local SPARKLE = "rbxasset://textures/particles/sparkles_main.dds"
local DUST = Color3.fromRGB(196, 178, 150)

local random = Random.new()
local bound = false
local reducedShake = false
local shakeUntil, shakeIntensity = 0, 0
local shakeDirection = Vector2.zero
local applied = CFrame.identity
local written: CFrame? = nil
local colorEffect: ColorCorrectionEffect? = nil
local impactToken = 0
local tracks: { [Animator]: { [AnimationTrack]: number } } = {}
local frozenUntil: { [Model]: number } = {}

local function fxFolder(): Instance
	local existing = workspace:FindFirstChild("ClientFx")
	if existing then
		return existing
	end
	local created = Instance.new("Folder")
	created.Name = "ClientFx"
	created.Parent = workspace
	return created
end

-- Concurrent effects, Reduced Effects and the tier cap are VfxBudget's (R139); this is the one call site here.
local function claimFx(life: number): boolean
	return VfxBudget.claim(life)
end

-- Before the camera module: take last frame's shake back off, but only if nobody else moved the camera since.
local function removeShake()
	local camera = workspace.CurrentCamera
	if camera and written and camera.CFrame == written then
		camera.CFrame = camera.CFrame * applied:Inverse()
	end
	applied = CFrame.identity
	written = nil
end

-- After the camera module: apply this frame's rotation-only shake.
local function applyShake()
	local camera = workspace.CurrentCamera
	local now = os.clock()
	if not camera or reducedShake or now >= shakeUntil then
		if now >= shakeUntil then
			shakeIntensity = 0
		end
		return
	end
	local fade = math.clamp((shakeUntil - now) / tune.ShakeDuration, 0, 1)
	local a = math.rad(shakeIntensity * fade)
	local jitter = random:NextNumber(-0.25, 0.25)
	applied = CFrame.Angles((-shakeDirection.Y + jitter) * a, (shakeDirection.X + jitter) * a, jitter * a * 0.5)
	camera.CFrame = camera.CFrame * applied
	written = camera.CFrame
end

function Feel.start()
	if bound then
		return
	end
	bound = true
	VfxBudget.start()
	RunService:BindToRenderStep("StarshardFeelUnshake", Enum.RenderPriority.Camera.Value - 1, removeShake)
	RunService:BindToRenderStep("StarshardFeelShake", Enum.RenderPriority.Camera.Value + 1, applyShake)
end

function Feel.frozen(model: Model): boolean
	local untilTime = frozenUntil[model]
	return untilTime ~= nil and os.clock() < untilTime
end

function Feel.hitStop(model: Model, seconds: number)
	local length = math.clamp(seconds, 0, tune.HitStopMax)
	if length <= 0 then
		return
	end
	local untilTime = math.max(frozenUntil[model] or 0, os.clock() + length)
	frozenUntil[model] = untilTime
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	local animator = humanoid and humanoid:FindFirstChildOfClass("Animator")
	if animator and not tracks[animator] then
		local saved: { [AnimationTrack]: number } = {}
		tracks[animator] = saved
		for _, track in animator:GetPlayingAnimationTracks() do
			saved[track] = track.Speed
			track:AdjustSpeed(0)
		end
		task.spawn(function()
			while os.clock() < (frozenUntil[model] or 0) and model.Parent do
				task.wait()
			end
			for track, speed in saved do
				if track.IsPlaying then
					track:AdjustSpeed(speed)
				end
			end
			tracks[animator] = nil
		end)
	end
	task.delay(length + 0.05, function()
		if frozenUntil[model] and os.clock() >= frozenUntil[model] then
			frozenUntil[model] = nil
		end
	end)
end

function Feel.shake(intensity: number, duration: number, origin: Vector3?)
	Feel.start()
	local camera = workspace.CurrentCamera
	local falloff = 1
	if origin and camera then
		local delta = origin - camera.CFrame.Position
		falloff = FeelLogic.shakeFalloff(delta.Magnitude, tune.ShakeFalloff.near, tune.ShakeFalloff.far)
		local localDelta = camera.CFrame:VectorToObjectSpace(delta)
		local planar = Vector2.new(localDelta.X, localDelta.Y)
		shakeDirection = if planar.Magnitude > 1e-3 then planar.Unit else Vector2.zero
	end
	shakeIntensity = math.max(shakeIntensity, math.clamp(intensity * falloff, 0, tune.ShakeEnder))
	shakeUntil = math.max(shakeUntil, os.clock() + math.clamp(duration, 0, tune.ShakeDuration))
end

function Feel.impactFrame(color: Color3, strength: number)
	if VfxBudget.reducedEffects() or VfxBudget.tier() == "Low" then
		return
	end
	local existing = colorEffect
	local effect: ColorCorrectionEffect
	if existing and existing.Parent then
		effect = existing
	else
		effect = Instance.new("ColorCorrectionEffect")
		effect.Name = "LocalImpactFrame"
		effect.Parent = Lighting
		colorEffect = effect
	end
	local s = math.clamp(strength, 0, tune.ImpactFrameMax)
	effect.TintColor = color:Lerp(Color3.new(1, 1, 1), 0.55)
	effect.Contrast = math.min(s * 0.2, tune.ImpactFrameContrastMax)
	effect.Brightness = math.min(s * 0.1, tune.ImpactFrameBrightnessMax)
	impactToken += 1
	local token = impactToken
	task.delay(tune.ImpactFrameTime, function()
		if token == impactToken and effect.Parent then
			effect.TintColor = Color3.new(1, 1, 1)
			effect.Contrast = 0
			effect.Brightness = 0
		end
	end)
end

function Feel.debris(position: Vector3, normal: Vector3, count: number, color: Color3?)
	if VfxBudget.reducedEffects() then
		return
	end
	local up = if normal.Magnitude > 1e-3 then normal.Unit else Vector3.yAxis
	local n = math.min(math.max(0, math.floor(count)), FeelLogic.debrisBudget(VfxBudget.tier(), tune))
	if n == 0 or not claimFx(tune.DebrisLife) then
		return
	end
	local parent = fxFolder()
	local shadows = VfxBudget.shadowsEnabled() -- cosmetic shadows: High tier only, never under Reduced Effects
	for _ = 1, n do
		local p = Instance.new("Part")
		p.Name = "LocalFeelDebris"
		p.Size = Vector3.new(random:NextNumber(0.15, 0.4), random:NextNumber(0.12, 0.3), random:NextNumber(0.2, 0.5))
		p.Material = Enum.Material.Slate
		p.Color = color or DUST
		p.Anchored = true
		p.CanCollide = false
		p.CanTouch = false
		p.CanQuery = false
		p.CastShadow = shadows
		p.CFrame = CFrame.new(position + up * 0.12 + Vector3.new(random:NextNumber(-1, 1), 0, random:NextNumber(-1, 1)))
		p.Parent = parent
		task.delay(0.03, function()
			if not p.Parent then
				return
			end
			p.Anchored = false
			p.AssemblyLinearVelocity = up * random:NextNumber(4, 8) + Vector3.new(0, random:NextNumber(2, 5), 0)
			p.AssemblyAngularVelocity =
				Vector3.new(random:NextNumber(-5, 5), random:NextNumber(-5, 5), random:NextNumber(-5, 5))
		end)
		TweenService:Create(p, TweenInfo.new(0.6, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Transparency = 1 })
			:Play()
		DebrisService:AddItem(p, math.min(tune.DebrisLife, 0.7))
	end
end

function Feel.shockwave(position: Vector3, radius: number, color: Color3)
	if not claimFx(0.5) then
		return
	end
	local ring = Instance.new("Part")
	ring.Name = "LocalFeelShockwave"
	ring.Shape = Enum.PartType.Cylinder
	ring.Size = Vector3.new(0.1, 1, 1)
	ring.Material = Enum.Material.SmoothPlastic
	ring.Color = color
	ring.Anchored = true
	ring.CanCollide = false
	ring.CanTouch = false
	ring.CanQuery = false
	ring.CastShadow = false
	ring.Transparency = 0.25
	ring.CFrame = CFrame.new(position) * CFrame.Angles(0, 0, math.pi / 2)
	ring.Parent = fxFolder()
	TweenService:Create(
		ring,
		TweenInfo.new(0.28, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
		{ Size = Vector3.new(0.1, radius * 2, radius * 2), Transparency = 1 }
	):Play()
	local dust = Instance.new("ParticleEmitter")
	dust.Texture = SPARKLE
	dust.Color = ColorSequence.new(DUST)
	dust.LightInfluence = 1
	dust.Lifetime = NumberRange.new(0.2, 0.35)
	dust.Speed = NumberRange.new(3, 7)
	dust.SpreadAngle = Vector2.new(180, 15)
	dust.Rate = 0
	dust.Parent = ring
	dust:Emit(VfxBudget.burst(12, 1))
	DebrisService:AddItem(ring, 0.5)
end

function Feel.windup(model: Model, seconds: number, color: Color3)
	local root = model:FindFirstChild("HumanoidRootPart")
	if not root or seconds <= 0 or not claimFx(seconds) then
		return
	end
	local life = math.max(0.05, seconds)
	local light = Instance.new("PointLight")
	light.Name = "LocalWindupCue"
	light.Color = color
	light.Brightness = 0.8
	light.Range = 8
	light.Parent = root
	local att = Instance.new("Attachment")
	att.Name = "LocalWindupDust"
	att.Position = Vector3.new(0, -2.6, 0)
	att.Parent = root
	local dust = Instance.new("ParticleEmitter")
	dust.Texture = SPARKLE
	dust.Color = ColorSequence.new(DUST)
	dust.LightInfluence = 1
	dust.Lifetime = NumberRange.new(0.2, 0.4)
	dust.Speed = NumberRange.new(0.5, 2)
	VfxBudget.configureEmitter(dust, 12) -- 100/s ceiling, tier particleScale once, Reduced Effects
	dust.Parent = att
	DebrisService:AddItem(light, life)
	DebrisService:AddItem(att, life)
end

function Feel.onHit(info: HitInfo)
	if not (info.mine or info.mineAttacker) then
		return
	end
	local weight: FeelLogic.Weight = FeelLogic.hitWeight(info.damage, info.kind, info.big, info.weight, tune)
	local stop = FeelLogic.hitStopForWeight(weight, info.kind, tune)
	-- Both bodies pause on a hit you are part of (Claude's recipe: attacker and victim both freeze).
	if info.attacker then
		Feel.hitStop(info.attacker, stop)
	end
	if info.victim then
		Feel.hitStop(info.victim, stop)
	end
	local shake = FeelLogic.shakeForWeight(weight, info.kind, tune)
	Feel.shake(shake, tune.ShakeDuration, info.position)
	if info.damage >= tune.ImpactFrameMinDamage then
		Feel.impactFrame(Color3.new(1, 1, 1), shake / tune.ShakeEnder)
	end
	if info.big then
		Feel.debris(info.position, Vector3.yAxis, FeelLogic.debrisBudget("High", tune), nil)
		Feel.shockwave(info.position - Vector3.new(0, 2.5, 0), 7, Color3.fromRGB(255, 198, 126))
	end
end

function Feel.setReducedShake(on: boolean)
	reducedShake = on
end

-- One Reduced Effects toggle (R139: owned by VfxBudget). Visual only: hit audio is not muted by it (R142).
function Feel.setReducedEffects(on: boolean)
	VfxBudget.setReducedEffects(on)
end

-- Not wired: the drop's Feel.surgeCinematic is kept out of this branch (re-reviewed R135). Its beats are
-- 0.10 / 0.70 / 0.30 / 0.10 s with no desaturation, FOV push, name card or skip, and the shockwave lands at 0.8 s
-- instead of the release beat, so it doesn't follow Claude's 1.2 s four-beat template (Visual Direction Plan §6).
-- The Surge camera stays in CombatFx (owner: Codex Roblox Developer) and gets that template in its own pass.

return Feel
