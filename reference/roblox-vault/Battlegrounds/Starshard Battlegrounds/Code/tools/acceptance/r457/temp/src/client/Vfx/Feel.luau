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
--   impact frames live in Vfx/ImpactFrames (R177: server Ender / guard break only, 2 per second, VfxBudget slot)
--   Feel.debris(position, normal, count, color?) / Feel.shockwave(position, radius, color)
--   Feel.windup(model, seconds, color)   anticipation light + dust at the feet
--   Feel.onHit(info)                     the entry point CombatFx calls for every HitFx
--   Feel.setReducedShake(on) / Feel.setReducedEffects(on)
--   graphics-r1 feel pass: Feel.shakeShaped(shake, origin?) (quadratic decay, fixed detuned sines, Camera Motion
--   scaled, none under Reduced Motion), combo-scaled hit-stop with an attacker share, Feel.dim (finisher grade, no
--   white) and Feel.watchLanding (own landing dust + 0.4 degree dip; the sound stays MoveAudio's).
-- R139: every effect here is budgeted by Vfx/VfxBudget (the one client budget owner): concurrent-effect slots,
-- particle rates and bursts, the shadow gate, the quality tier and Reduced Effects all come from it.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local DebrisService = game:GetService("Debris")

local Config = require(ReplicatedStorage.Shared.Config)
local FeelLogic = require(ReplicatedStorage.Shared.Logic.FeelLogic)
local FloorDebris = require(script.Parent.FloorDebris)
local ImpactFrames = require(script.Parent.ImpactFrames)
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

local ReplayProbe = if RunService:IsStudio() and workspace:GetAttribute("R457ReplayProbe") == true
	then require(script.Parent.Parent.Test.ReplayProbe) else nil

local Feel = {}
local tune = Config.Feel :: FeelLogic.FeelConfig
local SPARKLE = "rbxasset://textures/particles/sparkles_main.dds"
local DUST = Color3.fromRGB(196, 178, 150)

local random = Random.new()
local bound = false
local reducedShake = false
local shakeUntil = 0
local shakeDirection = Vector2.zero
-- graphics-r1 feel pass: the shake on screen (FeelLogic.shakeAt: quadratic decay, fixed detuned sines).
local shakeNow: FeelLogic.Shake = { peak = 0, duration = 0, freq = 18, bias = 0 }
local shakeStart = 0
local applied = CFrame.identity
local written: CFrame? = nil
local writtenCamera: Camera? = nil -- R449: never unshake a replacement camera
local tracks: { [Animator]: { [AnimationTrack]: number } } = {}
local frozenUntil: { [Model]: number } = {}
-- graphics-r1 feel pass: the finisher dim (Feel.dim) and its tween back.
local dimToken = 0
local dimTween: Tween? = nil
local function stopDim()
	dimToken += 1
	if dimTween then
		dimTween:Cancel()
		dimTween = nil
	end
end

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
	if
		camera
		and written
		and camera.CFrame == written
		and (not Config.Feel.DashCamera.Enabled or camera == writtenCamera)
	then
		camera.CFrame = camera.CFrame * applied:Inverse()
	end
	applied = CFrame.identity
	written = nil
	writtenCamera = nil
end

-- After the camera module: apply this frame's rotation-only shake.
local function applyShake()
	local camera = workspace.CurrentCamera
	local now = os.clock()
	-- R449: only decorate the normal follow camera, never a Scriptable/other holder.
	if Config.Feel.DashCamera.Enabled and camera and camera.CameraType ~= Enum.CameraType.Custom then
		shakeUntil = 0 -- discard the old beat; it must not resume after a holder releases
		return
	end
	if not camera or reducedShake or now >= shakeUntil or VfxBudget.reducedMotion() then
		return
	end
	local pitch, yaw, roll =
		FeelLogic.shakeAt(now - shakeStart, shakeNow, shakeDirection.X, shakeDirection.Y, VfxBudget.cameraMotion())
	applied = CFrame.Angles(math.rad(pitch), math.rad(yaw), math.rad(roll))
	camera.CFrame = camera.CFrame * applied
	written = camera.CFrame
	writtenCamera = camera
end

function Feel.start()
	if bound then
		return
	end
	bound = true
	VfxBudget.start()
	ImpactFrames.start()
	FloorDebris.start()
	RunService:BindToRenderStep("StarshardFeelUnshake", Enum.RenderPriority.Camera.Value - 1, removeShake)
	RunService:BindToRenderStep("StarshardFeelShake", Enum.RenderPriority.Camera.Value + 1, applyShake)
	local player = Players.LocalPlayer
	if player then
		player.CharacterAdded:Connect(Feel.watchLanding)
		if player.Character then
			Feel.watchLanding(player.Character)
		end
	end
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
	if ReplayProbe then ReplayProbe.mark("deadline", model, nil, nil, untilTime, Config.Feel.HitStopResume.Enabled) end
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	local animator = humanoid and humanoid:FindFirstChildOfClass("Animator")
	if animator and not tracks[animator] then
		-- R444: one policy for the lifetime of this hold.
		local preserveResume = Config.Feel.HitStopResume.Enabled
		local saved: { [AnimationTrack]: number } = {}
		tracks[animator] = saved
		-- R423 (Lead Dev's Codex): a track started (or a cached one replayed at a new speed) during the freeze is
		-- frozen too; subscribe before enumerating so none slips between the two. Restore only tracks still at 0.
		local function pause(track: AnimationTrack)
			if saved[track] == nil then
				saved[track] = track.Speed
				if ReplayProbe then ReplayProbe.mark("pause_before", model, track, saved[track], frozenUntil[model], preserveResume) end
				track:AdjustSpeed(0)
				if ReplayProbe then ReplayProbe.mark("pause_after", model, track, saved[track], frozenUntil[model], preserveResume) end
			end
		end
		local played = animator.AnimationPlayed:Connect(function(track: AnimationTrack)
			if ReplayProbe then ReplayProbe.mark("replay_entry", model, track, saved[track], frozenUntil[model], preserveResume) end
			if Feel.frozen(model) then
				-- Preserve our owned resume speed when replay is observed at zero.
				-- A nonzero replay replaces it; an initially paused track remains paused.
				if not preserveResume or saved[track] == nil or track.Speed ~= 0 then
					saved[track] = nil
				end
				pause(track)
			end
		end)
		for _, track in animator:GetPlayingAnimationTracks() do
			pause(track)
		end
		task.spawn(function()
			while os.clock() < (frozenUntil[model] or 0) and model.Parent do
				task.wait()
			end
			if ReplayProbe then ReplayProbe.mark("worker_release", model, nil, nil, frozenUntil[model], preserveResume) end
			played:Disconnect()
			for track, speed in saved do
				if track.IsPlaying and track.Speed == 0 then
					if ReplayProbe then ReplayProbe.mark("restore_before", model, track, speed, frozenUntil[model], preserveResume) end
					track:AdjustSpeed(speed)
					if ReplayProbe then ReplayProbe.mark("restore_after", model, track, speed, frozenUntil[model], preserveResume) end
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

-- graphics-r1 feel pass: start (or keep) a shaped shake. A weaker shake never cuts a stronger one still running;
-- a stronger one restarts the decay. Reduced Motion / Camera Motion 0 are applied per frame in applyShake.
function Feel.shakeShaped(shape: FeelLogic.Shake, origin: Vector3?)
	Feel.start()
	local camera = workspace.CurrentCamera
	local falloff = 1
	local direction = Vector2.zero
	if origin and camera then
		local delta = origin - camera.CFrame.Position
		falloff = FeelLogic.shakeFalloff(delta.Magnitude, tune.ShakeFalloff.near, tune.ShakeFalloff.far)
		local localDelta = camera.CFrame:VectorToObjectSpace(delta)
		local planar = Vector2.new(localDelta.X, localDelta.Y)
		direction = if planar.Magnitude > 1e-3 then planar.Unit else Vector2.zero
	end
	local peak = math.clamp(shape.peak * falloff, 0, tune.ShakeEnder)
	local now = os.clock()
	local remaining = if now < shakeUntil then shakeNow.peak * (1 - (now - shakeStart) / shakeNow.duration) ^ 2 else 0
	if peak <= 0 or peak < remaining then
		return
	end
	shakeNow = { peak = peak, duration = shape.duration, freq = shape.freq, bias = shape.bias }
	shakeDirection = direction
	shakeStart = now
	shakeUntil = now + shape.duration
end

-- Older call sites (degrees, seconds): a plain 18 Hz shake, half its energy along the hit direction.
function Feel.shake(intensity: number, duration: number, origin: Vector3?)
	local shaped: FeelLogic.Shake = {
		peak = intensity,
		duration = math.clamp(duration, 0, 0.28),
		freq = 18,
		bias = if origin then 0.5 else 0,
	}
	Feel.shakeShaped(shaped, origin)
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
	-- graphics-r1 feel pass: the stop shrinks along a combo (Enders never) and the attacker holds a share of it.
	local stop = FeelLogic.hitStopForWeight(weight, info.kind, tune)
		* FeelLogic.comboStopScale(weight, info.combo, tune)
	-- Both bodies pause on a hit you are part of (Claude's recipe: attacker and victim both freeze).
	if info.attacker then
		Feel.hitStop(info.attacker, stop * FeelLogic.attackerShare(weight, tune))
	end
	if info.victim then
		Feel.hitStop(info.victim, stop)
	end
	Feel.shakeShaped(FeelLogic.shakeProfile(weight, info.kind, tune), info.position)
	-- Finisher dim (no white): only when no impact frame holds the shared grade this hit.
	local dim =
		FeelLogic.finisherDim(weight, info.kind, info.big, VfxBudget.reducedMotion(), VfxBudget.reducedEffects(), tune)
	-- R177: the server's own Weight and Kind only (never damage or `big`); ImpactFrames applies the cap, the
	-- Flashing Lights / Reduced Effects switch and the VfxBudget slot.
	if dimTween and ImpactFrames.flashingLights() then
		stopDim() -- a dim tween never writes over a new impact frame
	end
	local framed = ImpactFrames.onHit(info.weight, info.kind, info.attacker)
	if dim and not framed then
		Feel.dim(dim)
	end
	-- graphics-r1: Heavy / Ender / guard-break hits near the floor kick up pooled floor chunks (FloorDebris).
	FloorDebris.onHit(info.weight, info.kind, info.position)
	if info.big then
		Feel.debris(info.position, Vector3.yAxis, FeelLogic.debrisBudget("High", tune), nil)
		Feel.shockwave(info.position - Vector3.new(0, 2.5, 0), 7, Color3.fromRGB(255, 198, 126))
	end
end

-- The finisher dim on VfxBudget's one grade effect, then a tween back to neutral. Skipped while an impact frame
-- owns the grade (ImpactFrames.busy) so the two never fight.
function Feel.dim(grade: FeelLogic.Grade)
	if ImpactFrames.busy() then
		return
	end
	local effect = VfxBudget.gradeEffect(true)
	if not effect then
		return
	end
	stopDim()
	local token = dimToken
	effect.TintColor = Color3.new(1, 1, 1)
	effect.Brightness = grade.brightness
	effect.Contrast = grade.contrast
	effect.Saturation = grade.saturation
	task.delay(grade.hold, function()
		if token ~= dimToken or ImpactFrames.busy() then
			return
		end
		local tween = TweenService:Create(
			effect,
			TweenInfo.new(grade.back, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
			{ Brightness = 0, Contrast = 0, Saturation = 0 }
		)
		dimTween = tween
		tween:Play()
	end)
end

-- Landing beat for the local character (Config.Feel.Landing): dust ring + a tiny own-camera dip. The land SOUND
-- stays MoveAudio's (Move.Land), so nothing doubles.
local landingWatch: RBXScriptConnection? = nil
function Feel.watchLanding(character: Model)
	if landingWatch then
		landingWatch:Disconnect()
		landingWatch = nil
	end
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local root = character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not humanoid or not root then
		return
	end
	local lastVy, lastBeat = 0, 0
	local landingParams = RaycastParams.new()
	landingParams.FilterType = Enum.RaycastFilterType.Exclude
	landingWatch = RunService.Heartbeat:Connect(function()
		if not root.Parent then
			if landingWatch then
				landingWatch:Disconnect()
				landingWatch = nil
			end
			return
		end
		local vy = root.AssemblyLinearVelocity.Y
		local state = humanoid:GetState()
		local onGround = state == Enum.HumanoidStateType.Landed or state == Enum.HumanoidStateType.Running
		local now = os.clock()
		if onGround and lastVy < 0 and now - lastBeat >= (tune.Landing and tune.Landing.cooldown or 0.35) then
			-- codex/fx-cull (R355 read #12): one RaycastParams per watched character, not one per landing
			landingParams.FilterDescendantsInstances = { character }
			local hit = workspace:Raycast(root.Position, Vector3.new(0, -(humanoid.HipHeight + 4), 0), landingParams)
			local floor = if hit
				then math.max(0, (root.Position - hit.Position).Y - humanoid.HipHeight - root.Size.Y / 2)
				else nil
			local beat = FeelLogic.landingBeat(
				lastVy,
				floor,
				VfxBudget.tier(),
				VfxBudget.reducedMotion(),
				VfxBudget.reducedEffects(),
				VfxBudget.cameraMotion(),
				tune
			)
			if beat and hit then
				lastBeat = now
				if beat.dust > 0 then
					Feel.landDust(hit.Position, beat.dust)
				end
				if beat.shake > 0 then
					Feel.shakeShaped({ peak = beat.shake, duration = 0.12, freq = 22, bias = 1 }, nil)
				end
			end
		end
		lastVy = vy
	end)
end

function Feel.landDust(position: Vector3, count: number)
	if not claimFx(0.4) then
		return
	end
	local att = Instance.new("Attachment")
	att.Name = "LocalLandDust"
	att.WorldPosition = position + Vector3.new(0, 0.1, 0)
	att.Parent = workspace.Terrain
	local dust = Instance.new("ParticleEmitter")
	dust.Texture = SPARKLE
	dust.Color = ColorSequence.new(DUST)
	dust.LightInfluence = 1
	dust.Lifetime = NumberRange.new(0.2, 0.35)
	dust.Speed = NumberRange.new(3, 6)
	dust.SpreadAngle = Vector2.new(180, 10)
	dust.Rate = 0
	dust.Parent = att
	dust:Emit(count) -- already tier-halved / Reduced Effects-zeroed by FeelLogic.landingBeat
	DebrisService:AddItem(att, 0.5)
end

function Feel.setReducedShake(on: boolean)
	reducedShake = on
end

function Feel.reducedShake(): boolean
	return reducedShake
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
