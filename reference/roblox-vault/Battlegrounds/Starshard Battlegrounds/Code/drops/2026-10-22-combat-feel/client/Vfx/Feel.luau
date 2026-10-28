--!strict
-- Client-only impact presentation. Never changes physics, input, damage, or server state.
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local DebrisService = game:GetService("Debris")
local Config = require(script.Parent.Parent.Parent.shared.ConfigFeel)
local Logic = require(script.Parent.Parent.Parent.shared.FeelLogic)

export type HitInfo = {
	position: Vector3,
	damage: number,
	kind: number,
	combo: number,
	big: boolean,
	victim: Model?,
	attacker: Model?,
	mine: boolean,
	mineAttacker: boolean,
}
local Feel = {}
local random = Random.new()
local bound = false
local reducedShake, reducedEffects = false, false
local qualityTier = "High"
local shakeUntil, shakeIntensity = 0, 0
local shakeDirection = Vector2.zero
local previousOffset = CFrame.identity
local colorEffect: ColorCorrectionEffect? = nil
local tracks: { [Animator]: { [AnimationTrack]: number } } = {}
local stopUntil: { [Animator]: number } = {}

local function cameraStep()
	local camera = workspace.CurrentCamera
	if not camera then
		return
	end
	camera.CFrame = camera.CFrame * previousOffset:Inverse()
	previousOffset = CFrame.identity
	local now = os.clock()
	if now < shakeUntil and not reducedShake then
		local fade = math.clamp((shakeUntil - now) / Config.Feel.ShakeDuration, 0, 1)
		local a = math.rad(shakeIntensity * fade)
		local jitter = random:NextNumber(-0.25, 0.25)
		previousOffset = CFrame.Angles(
			(-shakeDirection.Y + jitter) * a,
			(shakeDirection.X + jitter) * a,
			(-shakeDirection.X + jitter) * a
		)
		camera.CFrame = camera.CFrame * previousOffset
	elseif now >= shakeUntil then
		shakeIntensity = 0
	end
end
function Feel.start()
	if bound then
		return
	end
	bound = true
	RunService:BindToRenderStep("StarshardFeel", Enum.RenderPriority.Camera.Value + 1, cameraStep)
end
function Feel.hitStop(model: Model, seconds: number)
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	local animator = humanoid and humanoid:FindFirstChildOfClass("Animator")
	if not animator then
		return
	end
	local saved = tracks[animator]
	if not saved then
		saved = {}
		tracks[animator] = saved
		for _, track in animator:GetPlayingAnimationTracks() do
			saved[track] = track.Speed
			track:AdjustSpeed(0)
		end
	end
	local captured = saved
	stopUntil[animator] =
		math.max(stopUntil[animator] or 0, os.clock() + math.clamp(seconds, 0, Config.Feel.HitStopEnder))
	task.spawn(function()
		while tracks[animator] == captured and os.clock() < (stopUntil[animator] or 0) do
			task.wait()
		end
		if tracks[animator] ~= captured then
			return
		end
		for track, speed in captured do
			if track.IsPlaying then
				track:AdjustSpeed(speed)
			end
		end
		tracks[animator] = nil
		stopUntil[animator] = nil
	end)
end
function Feel.shake(intensity: number, duration: number, origin: Vector3?)
	local camera = workspace.CurrentCamera
	local falloff = 1
	if origin and camera then
		local delta = origin - camera.CFrame.Position
		falloff = Logic.shakeFalloff(delta.Magnitude, Config.Feel.ShakeFalloff.near, Config.Feel.ShakeFalloff.far)
		local localDelta = camera.CFrame:VectorToObjectSpace(delta)
		local planar = Vector2.new(localDelta.X, localDelta.Y)
		if planar.Magnitude > 0 then
			shakeDirection = planar.Unit
		else
			shakeDirection = Vector2.zero
		end
	end
	shakeIntensity = math.max(shakeIntensity, math.clamp(intensity * falloff, 0, Config.Feel.ShakeEnder))
	shakeUntil = math.max(shakeUntil, os.clock() + math.clamp(duration, 0, Config.Feel.ShakeDuration))
	Feel.start()
end
function Feel.impactFrame(color: Color3, strength: number)
	if reducedEffects or qualityTier == "Low" then
		return
	end
	if not colorEffect or not colorEffect.Parent then
		colorEffect = Instance.new("ColorCorrectionEffect")
		colorEffect.Name = "LocalImpactFrame"
		colorEffect.Parent = game:GetService("Lighting")
	end
	local s = math.clamp(strength, 0, Config.Feel.ImpactFrameMax)
	colorEffect.TintColor = color:Lerp(Color3.new(1, 1, 1), 0.55)
	colorEffect.Contrast = math.min(s * 0.2, Config.Feel.ImpactFrameContrastMax)
	colorEffect.Brightness = math.min(s * 0.1, Config.Feel.ImpactFrameBrightnessMax)
	task.delay(Config.Feel.ImpactFrameTime, function()
		if colorEffect then
			colorEffect.TintColor = Color3.new(1, 1, 1)
			colorEffect.Contrast = 0
			colorEffect.Brightness = 0
		end
	end)
end
function Feel.debris(position: Vector3, normal: Vector3, count: number, color: Color3?)
	if reducedEffects then
		return
	end
	local tier = Logic.debrisBudget(qualityTier, Config.Feel)
	local n = math.min(math.max(0, count), tier)
	for _ = 1, n do
		local p = Instance.new("Part")
		p.Name = "LocalFeelDebris"
		p.Size = Vector3.new(random:NextNumber(0.15, 0.4), random:NextNumber(0.12, 0.3), random:NextNumber(0.2, 0.5))
		p.Material = Enum.Material.Slate
		p.Color = color or Color3.fromRGB(151, 137, 117)
		p.Anchored = true
		p.CanCollide = false
		p.CanTouch = false
		p.CanQuery = false
		p.CFrame = CFrame.new(
			position + normal.Unit * 0.12 + Vector3.new(random:NextNumber(-1, 1), 0, random:NextNumber(-1, 1))
		)
		p.Parent = workspace
		task.delay(0.03, function()
			if not p.Parent then
				return
			end
			p.Anchored = false
			p.AssemblyLinearVelocity = normal.Unit * random:NextNumber(4, 8)
				+ Vector3.new(0, random:NextNumber(2, 5), 0)
			p.AssemblyAngularVelocity =
				Vector3.new(random:NextNumber(-5, 5), random:NextNumber(-5, 5), random:NextNumber(-5, 5))
		end)
		TweenService
			:Create(p, TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Transparency = 1 })
			:Play()
		DebrisService:AddItem(p, Config.Feel.DebrisLife)
	end
end
function Feel.shockwave(position: Vector3, radius: number, color: Color3)
	if reducedEffects then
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
	ring.Transparency = 0.25
	ring.CFrame = CFrame.new(position) * CFrame.Angles(0, 0, math.pi / 2)
	ring.Parent = workspace
	TweenService:Create(
		ring,
		TweenInfo.new(0.28, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
		{ Size = Vector3.new(0.1, radius * 2, radius * 2), Transparency = 1 }
	):Play()
	DebrisService:AddItem(ring, Config.Feel.DebrisLife)
	local dust = Instance.new("ParticleEmitter")
	dust.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	dust.Color = ColorSequence.new(color)
	dust.Lifetime = NumberRange.new(0.2, 0.35)
	dust.Speed = NumberRange.new(3, 7)
	dust.SpreadAngle = Vector2.new(180, 15)
	dust.Rate = 0
	dust.Parent = ring
	dust:Emit(12)
end
function Feel.windup(model: Model, seconds: number, color: Color3)
	local root = model:FindFirstChild("HumanoidRootPart")
	if not root or reducedEffects then
		return
	end
	local light = Instance.new("PointLight")
	light.Name = "LocalWindupCue"
	light.Color = color
	light.Brightness = 0.8
	light.Range = 8
	light.Parent = root
	local att = Instance.new("Attachment")
	att.Parent = root
	local dust = Instance.new("ParticleEmitter")
	dust.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	dust.Color = ColorSequence.new(color)
	dust.Lifetime = NumberRange.new(0.2, 0.4)
	dust.Speed = NumberRange.new(0.5, 2)
	dust.Rate = 12
	dust.Parent = att
	DebrisService:AddItem(light, math.max(0.05, seconds))
	DebrisService:AddItem(att, math.max(0.05, seconds))
end
function Feel.surgeCinematic(model: Model, color: Color3)
	-- Call only from the local player's SurgeCinematic handler. Camera ownership remains local.
	local camera = workspace.CurrentCamera
	local root = model:FindFirstChild("HumanoidRootPart")
	if not camera or not root then
		return
	end
	local oldType, oldSubject, oldCFrame, oldFov =
		camera.CameraType, camera.CameraSubject, camera.CFrame, camera.FieldOfView
	Feel.hitStop(model, 0.1)
	Feel.impactFrame(color, 0.45)
	camera.CameraType = Enum.CameraType.Scriptable
	local function tweenTo(target: CFrame, duration: number)
		local tween = TweenService:Create(
			camera,
			TweenInfo.new(duration, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut),
			{ CFrame = target }
		)
		tween:Play()
		tween.Completed:Wait()
	end
	pcall(function()
		-- 0.00–0.10 freeze/flash; 0.10–0.80 camera push; 0.80–1.10 pose + burst; 1.10–1.20 return.
		task.wait(0.1)
		local focus = root.Position + Vector3.new(0, 2, 0)
		local start = CFrame.lookAt(focus + Vector3.new(0, 3, 9), focus)
		local close = CFrame.lookAt(focus + Vector3.new(4, 2.5, 6), focus)
		camera.CFrame = start
		tweenTo(close, 0.7)
		Feel.shockwave(root.Position, 14, color)
		Feel.debris(root.Position, Vector3.yAxis, 6, color)
		task.wait(0.3)
		tweenTo(oldCFrame, 0.1)
	end)
	camera.CameraType = oldType
	camera.CameraSubject = oldSubject
	camera.CFrame = oldCFrame
	camera.FieldOfView = oldFov
end
function Feel.onHit(info: HitInfo)
	local stop = Logic.hitStopForDamage(info.damage, info.kind, info.big, Config.Feel)
	if info.mineAttacker and info.attacker then
		Feel.hitStop(info.attacker, stop)
	end
	if info.mine and info.victim then
		Feel.hitStop(info.victim, stop)
	end
	if info.mine or info.mineAttacker then
		local weight = Logic.shakeForDamage(info.damage, info.kind, info.big, Config.Feel)
		Feel.shake(weight, Config.Feel.ShakeDuration, info.position)
		if info.mine and info.damage >= Config.Feel.ImpactFrameMinDamage then
			Feel.impactFrame(Color3.new(1, 1, 1), weight / Config.Feel.ShakeEnder)
		end
		if info.big then
			Feel.debris(info.position, Vector3.yAxis, Logic.debrisBudget("High", Config.Feel), nil)
			Feel.shockwave(info.position, 7, Color3.fromRGB(255, 198, 126))
		end
	end
end
function Feel.setReducedShake(on: boolean)
	reducedShake = on
end
function Feel.setReducedEffects(on: boolean)
	reducedEffects = on
end
function Feel.setQualityTier(tier: string)
	if tier == "Low" or tier == "Medium" or tier == "High" then
		qualityTier = tier
	end
end
return Feel
