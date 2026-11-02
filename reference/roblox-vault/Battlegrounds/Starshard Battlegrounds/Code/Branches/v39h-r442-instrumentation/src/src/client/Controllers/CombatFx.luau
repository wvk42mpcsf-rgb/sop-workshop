--!strict
-- Everything players SEE in a fight, driven only by server events: procedural attack poses (Motor6D
-- transforms; no uploaded animations needed), swing arcs, hit sparks and damage pops, projectiles drawn
-- locally from one spawn event, KO poofs, Fade translucency, Surge auras (the Surge camera is Controllers/SurgeCamera).
-- Kid-friendly hit language: stars, rings and comic words in the hero's colors, never blood.
-- R139: cosmetic extras (swing arcs, shock rings, projectile trails and lights) are budgeted by Vfx/VfxBudget, the
-- one client budget owner; the hit flash and damage numbers are combat readability and always show.
-- R178: projectile flight Trails and lights are capped across every shot in flight (VfxBudget.requestFlight).
-- codex/ui-polish: damage numbers, hit words, combo counts and BONKED! share VfxBudget's popup pool (Low 4 /
-- Medium 6 / High 8 live; your own hits outrank a crowd's); an enemy in Surge on Low / Reduced Effects gets a steady
-- outline.
local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Auras = require(script.Parent.Parent.Vfx.Auras)
local Feel = require(script.Parent.Parent.Vfx.Feel)
local FeelLogic = require(ReplicatedStorage.Shared.Logic.FeelLogic)
local FxPartPool = require(ReplicatedStorage.Shared.Logic.FxPartPool)
local HitAudio = require(script.Parent.Parent.Vfx.HitAudio)
local MoveAudio = require(script.Parent.Parent.Vfx.MoveAudio)
local HitAudioLogic = require(ReplicatedStorage.Shared.Logic.HitAudioLogic)
local HitVfx = require(script.Parent.Parent.Vfx.HitVfx)
local M1Anim = require(script.Parent.Parent.Vfx.M1Anim)
local NeonImpact = require(script.Parent.Parent.Vfx.NeonImpact)
local NeonImpactLogic = require(ReplicatedStorage.Shared.Logic.NeonImpactLogic)
local MotionPolicy = require(ReplicatedStorage.Shared.Logic.MotionPolicy)
local MoveFeel = require(script.Parent.Parent.Vfx.MoveFeel)
local MoveLookup = require(ReplicatedStorage.Shared.Logic.MoveLookup)
local MovementFeel = require(ReplicatedStorage.Shared.Logic.MovementFeel)
local Config = require(ReplicatedStorage.Shared.Config)
local ConfirmBeat = require(script.Parent.Parent.Vfx.ConfirmBeat)
local ConfirmLogic = require(ReplicatedStorage.Shared.Logic.ConfirmLogic)
local HeroLook = require(ReplicatedStorage.Shared.Visual.HeroLook)
local HeroRegistry = require(ReplicatedStorage.Shared.Data.HeroRegistry)
local Net = require(script.Parent.Parent.Net)
local Palette = require(ReplicatedStorage.Shared.Visual.Palette)
local PopupPool = require(ReplicatedStorage.Shared.Logic.PopupPool)
local OwnerAck = require(ReplicatedStorage.Shared.Logic.OwnerAck)
local PredictLogic = require(ReplicatedStorage.Shared.Logic.PredictLogic)
local StanceLogic = require(ReplicatedStorage.Shared.Logic.StanceLogic)
local PoseCurveLogic = require(ReplicatedStorage.Shared.Logic.PoseCurveLogic)
local ProjectilePath = require(ReplicatedStorage.Shared.Logic.ProjectilePath)
local State = require(script.Parent.Parent.State)
local Stance = require(script.Parent.Parent.Vfx.Stance)
local SurgeCamera = require(script.Parent.SurgeCamera)
local SurgeCameraLogic = require(ReplicatedStorage.Shared.Logic.SurgeCameraLogic)
local Types = require(ReplicatedStorage.Shared.Data.Types)
local VfxBudget = require(script.Parent.Parent.Vfx.VfxBudget)

local Probe = require(script.Parent.Parent.Test.OwnerAckProbe)

local CombatFx = {}

local player = Players.LocalPlayer

-- ───────── helpers ─────────

local function folder(): Instance
	local existing = workspace:FindFirstChild("ClientFx")
	if existing then
		return existing
	end
	local created = Instance.new("Folder")
	created.Name = "ClientFx"
	created.Parent = workspace
	return created
end

local function heroOf(model: Instance?): Types.Hero?
	if not model then
		return nil
	end
	local id = model:GetAttribute("HeroId")
	return if type(id) == "string" then HeroRegistry.get(id) else nil
end

local function moveById(hero: Types.Hero, id: string): Types.Move?
	for _, move in hero.skills do
		if move.id == id then
			return move
		end
	end
	for _, move in hero.surge.skills do
		if move.id == id then
			return move
		end
	end
	for _, move in hero.m1.chain do
		if move.id == id then
			return move
		end
	end
	if hero.m1.launcher.id == id then
		return hero.m1.launcher
	elseif hero.m1.slam.id == id then
		return hero.m1.slam
	end
	return nil
end

local function flash(position: Vector3, color: Color3, size: number, duration: number)
	local ball = Instance.new("Part")
	ball.Shape = Enum.PartType.Ball
	ball.Material = Enum.Material.Neon
	ball.Color = color
	ball.Size = Vector3.one * size * 0.3
	ball.Anchored = true
	ball.CanCollide = false
	ball.CanQuery = false
	ball.CanTouch = false
	ball.CastShadow = false
	ball.Position = position
	ball.Transparency = 0.1
	ball.Parent = folder()
	TweenService:Create(ball, TweenInfo.new(duration, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Size = Vector3.one * size,
		Transparency = 1,
	}):Play()
	Debris:AddItem(ball, duration + 0.05)
end

-- r309-polish-2 (R355 #11): the steady glow and the shock ring reuse parked parts (Shared/Logic/FxPartPool, at
-- most FxPartPool.CAP spare parts per kind) instead of building a new Part and handing it to Debris each call.
local glowPool = FxPartPool.new() :: FxPartPool.Pool<Part>
local ringPool = FxPartPool.new() :: FxPartPool.Pool<Part>

local function pooledPart(pool: FxPartPool.Pool<Part>, shape: Enum.PartType, material: Enum.Material): Part
	local part = FxPartPool.take(pool)
	if part then
		return part
	end
	FxPartPool.made(pool)
	local made = Instance.new("Part")
	made.Shape = shape
	made.Material = material
	made.Anchored = true
	made.CanCollide = false
	made.CanQuery = false
	made.CanTouch = false
	made.CastShadow = false
	return made
end

-- After the effect: park the part for reuse, or destroy it when the free list is full. A part whose folder was
-- cleared under it (Parent nil) is dropped, never parked.
local function parkLater(pool: FxPartPool.Pool<Part>, part: Part, after: number)
	task.delay(after, function()
		if part.Parent == nil then
			return
		end
		part.Parent = nil
		if not FxPartPool.give(pool, part) then
			part:Destroy()
		end
	end)
end

-- R178 review: the Flashing Lights OFF stand-in for a big flash: no size burst, starts dim, fades linearly.
local function steadyGlow(position: Vector3, color: Color3, size: number, duration: number)
	local ball = pooledPart(glowPool, Enum.PartType.Ball, Enum.Material.SmoothPlastic)
	ball.Color = color
	ball.Size = Vector3.one * size
	ball.CFrame = CFrame.new(position)
	ball.Transparency = 0.75
	ball.Parent = folder()
	TweenService:Create(ball, TweenInfo.new(duration, Enum.EasingStyle.Linear), { Transparency = 1 }):Play()
	parkLater(glowPool, ball, duration + 0.05)
end

-- R447: optional contact feedback uses the existing world-flash/accessibility policy.
-- One admitted ball only; sounds, sparks and the victim Highlight have their own owners.
local function contactFlash(position: Vector3, color: Color3, big: boolean)
	local duration, size = 0.22, if big then 6 else 3.5
	if not Config.Feel.ContactFeedback.Enabled then
		if VfxBudget.claim(duration) then
			flash(position, color, size, duration)
		end
		return
	end
	local mode = VfxBudget.worldFlashMode()
	if mode == "none" then
		return
	end
	if mode == "flash" and VfxBudget.reducedMotion() then
		mode = "steady"
	end
	-- Both renderers retain their part for duration + 0.05; hold the slot for that life.
	if not VfxBudget.claim(duration + 0.05) then
		return
	end
	if mode == "flash" then
		flash(position, color, size, duration)
	elseif mode == "steady" then
		steadyGlow(position, color, size * 0.5, duration)
	end
end

local function shockRing(position: Vector3, color: Color3, radius: number)
	if not VfxBudget.claim(0.4) then
		return
	end
	local disc = pooledPart(ringPool, Enum.PartType.Cylinder, Enum.Material.Neon)
	disc.Color = color
	disc.Size = Vector3.new(0.2, 1, 1)
	disc.CFrame = CFrame.new(position) * CFrame.Angles(0, 0, math.pi / 2)
	disc.Transparency = 0.3
	disc.Parent = folder()
	TweenService:Create(disc, TweenInfo.new(0.35, Enum.EasingStyle.Quad), {
		Size = Vector3.new(0.2, radius * 2, radius * 2),
		Transparency = 1,
	}):Play()
	parkLater(ringPool, disc, 0.4)
end

local WORDS = PopupPool.WORDS
local Priority = PopupPool.Priority
local COMBO_COLOR = Color3.fromRGB(Palette.gold[1], Palette.gold[2], Palette.gold[3])

-- codex/ui-polish: every popup goes through VfxBudget's pool (tier cap 4 / 6 / 8, reused billboards, no bounce or
-- rise under Reduced Motion, plain on Low). Popups about the local player outrank a crowd's.
local function popText(position: Vector3, text: string, color: Color3, big: boolean, priority: number?)
	if text == "" then
		return
	end
	VfxBudget.popup(position, text, color, big, priority)
end

-- R136: HitFx carries Attacker and Weight from the server, so nothing here guesses who landed a hit or how heavy
-- it is. The attacker's last MoveFx is kept only so per-hero impact cosmetics (MoveFeel) know which move landed.
type Started = MoveFeel.MoveRef & { at: number }
local moveStarts: { [Model]: Started? } = setmetatable({}, { __mode = "k" }) :: any
local IMPACT_GRACE = 0.2 -- s after a move ends that its hits can still arrive (replication jitter)

-- The move `attacker` is performing right now, if its last MoveFx is still running.
local function currentMove(attacker: Model?): Started?
	local ref = if attacker then moveStarts[attacker] else nil
	if ref and os.clock() - ref.at <= ref.move.duration + IMPACT_GRACE then
		return ref
	end
	return nil
end

-- Camera shake lives in Vfx/Feel (rotation-only, distance falloff, Reduced Shake setting); R134.

-- ───────── procedural poses ─────────

type Pose = { [string]: CFrame }

local POSES: { [string]: Pose } = {
	JabRight = {
		RightShoulder = CFrame.Angles(math.rad(90), 0, 0),
		LeftShoulder = CFrame.Angles(math.rad(20), 0, 0),
		Waist = CFrame.Angles(0, math.rad(-25), 0),
	},
	JabLeft = {
		LeftShoulder = CFrame.Angles(math.rad(90), 0, 0),
		RightShoulder = CFrame.Angles(math.rad(20), 0, 0),
		Waist = CFrame.Angles(0, math.rad(25), 0),
	},
	Heavy = {
		RightShoulder = CFrame.Angles(math.rad(120), 0, math.rad(-20)),
		LeftShoulder = CFrame.Angles(math.rad(120), 0, math.rad(20)),
		Waist = CFrame.Angles(math.rad(-15), 0, 0),
	},
	Cast = {
		RightShoulder = CFrame.Angles(math.rad(95), 0, math.rad(-10)),
		LeftShoulder = CFrame.Angles(math.rad(95), 0, math.rad(10)),
	},
	Rush = {
		RightShoulder = CFrame.Angles(math.rad(60), 0, 0),
		LeftShoulder = CFrame.Angles(math.rad(60), 0, 0),
		Waist = CFrame.Angles(math.rad(-25), 0, 0),
	},
	Power = {
		RightShoulder = CFrame.Angles(0, 0, math.rad(150)),
		LeftShoulder = CFrame.Angles(0, 0, math.rad(-150)),
	},
	Guard = {
		RightShoulder = CFrame.Angles(math.rad(80), 0, math.rad(-40)),
		LeftShoulder = CFrame.Angles(math.rad(80), 0, math.rad(40)),
	},
	-- Gap 4: a perfect block throws the attacker's arms back (Config.Feel.ParryFeel.RecoilDegrees) for the server's
	-- own Config.Parry.AttackerStun, and the blocker shoves out of Guard for ParryFeel.PushOut. Visual only.
	Recoil = {
		RightShoulder = CFrame.Angles(math.rad(-Config.Feel.ParryFeel.RecoilDegrees), 0, 0),
		LeftShoulder = CFrame.Angles(math.rad(-Config.Feel.ParryFeel.RecoilDegrees), 0, 0),
		Waist = CFrame.Angles(math.rad(10), 0, 0),
	},
	PushOut = {
		RightShoulder = CFrame.Angles(math.rad(100), 0, math.rad(-15)),
		LeftShoulder = CFrame.Angles(math.rad(100), 0, math.rad(15)),
		Waist = CFrame.Angles(math.rad(-8), 0, 0),
	},
	-- codex/movement-optin gap 2: directional dashes lean into the move (Config.Feel.Movement.Dash: SideLean,
	-- TrailingArm, BackTilt). Visual only.
	DashLeft = {
		Waist = CFrame.Angles(0, 0, math.rad(Config.Feel.Movement.Dash.SideLean)),
		RightShoulder = CFrame.Angles(math.rad(-Config.Feel.Movement.Dash.TrailingArm), 0, 0),
	},
	DashRight = {
		Waist = CFrame.Angles(0, 0, math.rad(-Config.Feel.Movement.Dash.SideLean)),
		LeftShoulder = CFrame.Angles(math.rad(-Config.Feel.Movement.Dash.TrailingArm), 0, 0),
	},
	DashBack = {
		Waist = CFrame.Angles(math.rad(Config.Feel.Movement.Dash.BackTilt), 0, 0),
		RightShoulder = CFrame.Angles(math.rad(30), 0, 0),
		LeftShoulder = CFrame.Angles(math.rad(30), 0, 0),
	},
}

-- Gap 2: the server's dash ids (Dash.1 back, Dash.2 left, Dash.3 right) -> their pose. Dash.0 keeps Rush.
local DASH_POSES: { [string]: string } = { ["Dash.1"] = "DashBack", ["Dash.2"] = "DashLeft", ["Dash.3"] = "DashRight" }

-- R213 pose curves: the data (degrees) lives in Shared/Logic/PoseCurveLogic.POSES, moved there unchanged for the
-- gap 5 composition test.
local CURVE_POSES = PoseCurveLogic.POSES

local curveConfig = Config.Feel.PoseCurves :: PoseCurveLogic.CurveConfig

type Active = {
	motors: { [Motor6D]: CFrame },
	startedAt: number,
	duration: number,
	curve: PoseCurveLogic.Curve?, -- R213: an attack pose on the curve
	flinch: PoseCurveLogic.FlinchShape?, -- R213: a victim flinch
	angles: { [Motor6D]: PoseCurveLogic.Deg }?,
	root: Motor6D?,
	predicted: number?, -- gap 1: the PredictLogic generation of a pose started on our own press (nil once adopted)
	fadeFrom: number?, -- gap 1: os.clock() the server refused that press; the pose blends out from here
	last: { [Motor6D]: CFrame }?, -- gap 5: what this pose last wrote per joint (where the return to stance starts)
	entry: { [Motor6D]: CFrame }?, -- R240: per joint, what it rendered the frame before this pose started
	entryWindow: number?, -- R240: how long the blend from there takes (PoseCurveLogic.entryWindow)
	wallClock: boolean?, -- R232: Recoil / PushOut keep their contract length through hit-stop
}
local posing: { [Model]: Active } = {}

-- Gap 5 (Stance Spec rule 3): a joint a finished / replaced attack pose drove blends back from that pose's last
-- value to this frame's stance (Stance.target) over Config.Feel.Stance.Return, smoothstepped. Never a pop.
local stanceConfig = Config.Feel.Stance :: StanceLogic.StanceConfig
local returning: { [Motor6D]: { from: CFrame, at: number } } = {}

local function handBack(active: Active, t: number)
	local last = active.last or {}
	for motor in active.motors do
		returning[motor] = { from = last[motor] or motor.Transform, at = t }
	end
end

-- Clears the joints a replaced pose was driving (they return to the stance), so a new pose on fewer joints never
-- leaves one bent.
local function clearPose(model: Model)
	local active = posing[model]
	if active then
		handBack(active, os.clock())
		posing[model] = nil
	end
end

local function findMotors(
	model: Model,
	pose: PoseCurveLogic.CurvePose
): ({ [Motor6D]: CFrame }, { [Motor6D]: PoseCurveLogic.Deg }, Motor6D?)
	local motors: { [Motor6D]: CFrame } = {}
	local angles: { [Motor6D]: PoseCurveLogic.Deg } = {}
	local root: Motor6D? = nil
	for name, value in pose do
		local motor = model:FindFirstChild(name, true)
		if motor and motor:IsA("Motor6D") then
			motors[motor] = CFrame.new()
			angles[motor] = value
			if name == "Root" then
				root = motor
			end
		end
	end
	return motors, angles, root
end

-- R240 (guard-feedback MUST FIX): every new pose starts from what each joint it drives is SHOWING (last frame's
-- rendered value: an interrupted entry, a hit-stop-frozen swing, a recover or hand-back in progress), not from
-- Stance.base. Captured before anything this frame writes; blended onto the new pose over the entry window.
local function entryFrom(motors: { [Motor6D]: CFrame }): { [Motor6D]: CFrame }
	local entry: { [Motor6D]: CFrame } = {}
	for motor in motors do
		entry[motor] = Stance.rendered(motor)
	end
	return entry
end

local function playCurvePose(model: Model, poseName: string, curve: PoseCurveLogic.Curve)
	clearPose(model)
	local motors, angles, root = findMotors(model, CURVE_POSES[poseName])
	posing[model] = {
		motors = motors,
		startedAt = os.clock(),
		duration = curve.duration,
		curve = curve,
		angles = angles,
		root = root,
		entry = entryFrom(motors),
		entryWindow = PoseCurveLogic.entryWindow(curve.contacts[1], stanceConfig.Return, curveConfig.Entry),
	}
end

-- R-review: a KO'd or ragdolled rig is limp; it gets no swing pose and no flinch.
local function isLimp(model: Model): boolean
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	return PoseCurveLogic.limp(model:GetAttribute("Ragdolled"), if humanoid then humanoid.Health else nil)
end

-- R451: reuse the existing victim pose owner, independently of attacker curve rollout.
local function reducedFlinch(): boolean
	return Config.Feel.VictimReaction.Enabled and VfxBudget.reducedMotion()
end

local function victimFlinchEnabled(heroId: string?): boolean
	if Config.Feel.VictimReaction.Enabled then
		return heroId ~= nil and not reducedFlinch()
	end
	return PoseCurveLogic.enabled(heroId, curveConfig)
end

local function playFlinch(model: Model, poseName: string, shape: PoseCurveLogic.FlinchShape)
	if isLimp(model) or reducedFlinch() then
		return
	end
	if Config.Feel.VictimReaction.Enabled and M1Anim.isPlaying(model) then
		return -- preserve the existing own-attack priority for authored M1 clips too
	end
	local active = posing[model]
	if active and active.flinch == nil and os.clock() - active.startedAt < active.duration then
		return -- the victim is mid-attack: its own swing wins over the flinch
	end
	clearPose(model)
	local motors, angles, root = findMotors(model, CURVE_POSES[poseName])
	local length = PoseCurveLogic.flinchLength(shape)
	posing[model] = {
		motors = motors,
		startedAt = os.clock(),
		duration = length,
		flinch = shape,
		angles = angles,
		root = root,
		entry = entryFrom(motors),
		entryWindow = PoseCurveLogic.entryWindow(length * 0.5, stanceConfig.Return, curveConfig.Entry),
	}
end

local function playPose(model: Model, poseName: string, duration: number, exact: boolean?)
	local pose = POSES[poseName]
	if not pose then
		return
	end
	clearPose(model)
	local motors: { [Motor6D]: CFrame } = {}
	for name, offset in pose do
		local motor = model:FindFirstChild(name, true)
		if motor and motor:IsA("Motor6D") then
			motors[motor] = offset
		end
	end
	-- gap 4: `exact` keeps a short pose (the 0.15 s push-out) its own length instead of the 0.2 s floor
	local length = if exact then math.max(duration, 0.05) else math.max(duration, 0.2)
	posing[model] = {
		motors = motors,
		startedAt = os.clock(),
		duration = length,
		wallClock = PoseCurveLogic.wallClock(poseName),
		entry = entryFrom(motors),
		entryWindow = PoseCurveLogic.entryWindow(length * 0.5, stanceConfig.Return, curveConfig.Entry),
	}
end

-- The attack pose for a move start: the R213 curve for the A/B heroes (when the move has a contact inside its
-- duration and the pose has a curve version), else today's blend.
local function startPose(model: Model, hero: Types.Hero?, move: Types.Move?, id: string)
	Probe.record("pose-attempt", { rig = Probe.rig(model), move = id })
	if isLimp(model) then
		M1Anim.stop(model)
		clearPose(model)
		return
	end
	-- v39b/v39c (Config.Feel.M1Anim): an authored M1 clip replaces the pose. The
	-- old pose is dropped without a hand-back, which would write over the clip's first Stance.Return seconds.
	if hero and move and M1Anim.play(model, hero, move) then
		posing[model] = nil
		for motor in returning do
			if motor:IsDescendantOf(model) then
				returning[motor] = nil
			end
		end
		return
	end
	M1Anim.stop(model)
	local dashPose = DASH_POSES[id]
	if dashPose and Config.Feel.Movement.Dash.Enabled then
		playPose(model, dashPose, Config.Dash.Duration + 0.1)
		return
	end
	local poseName = PoseCurveLogic.poseFor(move, id)
	local curvePose = CURVE_POSES[poseName]
	if hero and move and curvePose and PoseCurveLogic.enabled(hero.id, curveConfig) then
		local weight: PoseCurveLogic.Weight = PoseCurveLogic.moveWeight(move, FeelLogic.chainIndexOf(hero, move))
		local curve = PoseCurveLogic.curve(move, weight, PoseCurveLogic.maxAngle(curvePose), curveConfig)
		if curve then
			playCurvePose(model, poseName, curve)
			return
		end
	end
	playPose(model, poseName, if move then move.duration else 0.3)
end

-- Applied after the Animator each frame (Stepped). Legacy poses blend in fast and out slowly; curve poses and
-- flinches follow PoseCurveLogic. Hit-stop holds every kind where it is.
local predictConfig = Config.Feel.Predict :: PredictLogic.PredictConfig
local predictState = PredictLogic.new()
local ownerLedger = OwnerAck.new() -- R430 owner ack (flag OFF): request id -> prediction gen, bounded tombstones
-- R423 (v39d): the locally predicted recovery edge (press clock) Input's recovery buffer may hold one press to.
function CombatFx.attackReadyAt(): number
	return predictState.busyUntil
end

local predictedSwing: Started? = nil -- the swing ref a pending prediction started (whoosh / smear seam)

-- Gap 1: a press whose MoveFx never came was refused by the server: blend its pose out, drop its whoosh / smear.
-- R430: shared by the timeout and the owner-ack refusal / supersede paths; keeps the R423 clip stop.
local function fadePrediction(refused: PredictLogic.Prediction, t: number)
	Probe.record("fade", { gen = refused.gen, move = refused.moveId })
	local mine = player.Character
	local active = if mine then posing[mine] else nil
	if mine then
		M1Anim.stop(mine) -- R423: a refused press's clip has no posing entry to fade
	end
	if mine and active and active.predicted == refused.gen then
		active.fadeFrom = t
	end
	if mine and predictedSwing and moveStarts[mine] == predictedSwing then
		HitAudioLogic.swingCancel(moveStarts, mine)
	end
	predictedSwing = nil
end

-- R430: a timeout only expires visuals / speculation, never proves a server refusal (bounded tombstone).
local function expirePrediction(t: number)
	local expired = PredictLogic.expire(predictState, t)
	if expired then
		Probe.record("expire", { gen = expired.gen, deadline = expired.deadline })
		if Config.OwnerAck.Enabled then
			OwnerAck.expire(ownerLedger, expired.gen)
		end
		fadePrediction(expired, t)
	end
end

local function poseFade(active: Active, t: number): number
	local from = active.fadeFrom
	return if from then PredictLogic.fadeAlpha(t - from, predictConfig) else 1
end

local function applyReturns(t: number)
	for motor, back in returning do
		local model = motor:FindFirstAncestorOfClass("Model")
		if motor.Parent == nil or not model or isLimp(model) then
			returning[motor] = nil
			continue
		end
		local alpha = StanceLogic.returnAlpha(t - back.at, stanceConfig)
		motor.Transform = back.from:Lerp(Stance.target(motor), alpha)
		if alpha >= 1 then
			returning[motor] = nil
		end
	end
end

-- R240: a pose's value on a joint, blended from the rendered pose it started from (all of it on frame 0, none by
-- the entry window's end: the first contact for a curve, so contact timing and angles stay authored).
local function entered(active: Active, motor: Motor6D, pose: CFrame, age: number): CFrame
	local entry = active.entry
	local from = if entry then entry[motor] else nil
	if not from then
		return pose
	end
	return PoseCurveLogic.entryBlend(from, pose, age, active.entryWindow or curveConfig.Entry)
end

local function applyPoses(_time: number, dt: number)
	local t = os.clock()
	applyReturns(t) -- under this frame's poses: a joint a new pose drives is overwritten below
	for model, active in posing do
		-- hit-stop: hold the pose where it is (R232: not the wall-clock Recoil / PushOut)
		active.startedAt += PoseCurveLogic.freezeShift(Feel.frozen(model), active.wallClock, dt)
		local age = t - active.startedAt
		local fade = poseFade(active, t)
		if model.Parent == nil or isLimp(model) then
			for motor in active.motors do
				motor.Transform = CFrame.new() -- limp / gone: the ragdoll owns the joints, nothing to return to
				returning[motor] = nil
			end
			posing[model] = nil
			continue
		end
		if age > active.duration or fade <= 0 or (active.flinch ~= nil and reducedFlinch()) then
			handBack(active, t) -- gap 5: back to the stance over Return s (smoothstep), this frame included
			posing[model] = nil
			local last = active.last or {}
			for motor in active.motors do
				motor.Transform = last[motor] or motor.Transform
			end
			continue
		end
		local last = active.last or {}
		active.last = last
		local angles = active.angles
		local curve, flinch = active.curve, active.flinch
		if angles and (curve or flinch) then
			local strike, dip = 0, 0
			if curve then
				local sample = PoseCurveLogic.sample(curve, age)
				strike, dip = sample.strike, sample.dip
			elseif flinch then
				strike = PoseCurveLogic.flinch(age, flinch)
			end
			strike *= fade
			dip *= fade
			-- Gap 5 fix (RED): on the joints this curve drives, the stance fades out over the Entry (60 ms) and the
			-- curve pose then REPLACES it (Shieldwright's buckler twist no longer swings the jab sideways).
			-- R235: and comes back over the curve's own recover, so the last frame lands on the stance (not neutral).
			local recoverT = if curve then PoseCurveLogic.recoverT(curve, age) else 0
			local share = PoseCurveLogic.stanceShare(age, curveConfig.Entry, fade, recoverT)
			for motor, value in angles do
				local pose = entered(
					active,
					motor,
					PoseCurveLogic.compose(Stance.base(motor), value, strike, dip, motor == active.root, share),
					age
				)
				motor.Transform = pose
				last[motor] = pose
			end
			continue
		end
		local blendIn = math.clamp(age / 0.06, 0, 1)
		local blendOut = math.clamp((active.duration - age) / (active.duration * 0.5), 0, 1)
		local alpha = math.min(blendIn, blendOut) * fade
		for motor, offset in active.motors do
			-- Override (not multiply) so poses never compound on joints the Animator is not driving.
			-- Gap 5: from this frame's stance value (identity once the stance has faded), so the pose never pops.
			local pose = entered(active, motor, Stance.base(motor):Lerp(offset, alpha), age)
			motor.Transform = pose
			last[motor] = pose
		end
	end
end

-- Gap 5 (Stance Spec rule 4): the stance and run weights go to 0 while stunned (a flinch playing or the server's
-- Stunned attribute) or in the Surge activation cinematic. Attack poses do NOT suppress it: they blend from it and hand back to it.
local cinematicUntil: { [Model]: number } = {}
-- Gap 5 fix (YELLOW): also for the whole server stun (the replicated Stunned attribute), not just the flinch.
local function isSuppressed(model: Model): boolean
	local active = posing[model]
	local cinematic = false
	local untilAt = cinematicUntil[model]
	if untilAt then
		if os.clock() < untilAt then
			cinematic = true
		else
			cinematicUntil[model] = nil
		end
	end
	-- v39b/v39c: an authored M1 clip owns the body while it plays, like the cinematic.
	cinematic = cinematic or M1Anim.isPlaying(model)
	return StanceLogic.suppressed(active ~= nil and active.flinch ~= nil, model:GetAttribute("Stunned"), cinematic)
end

local function swingArc(model: Model, aim: Vector3, color: Color3, wide: boolean)
	local root = model:FindFirstChild("HumanoidRootPart")
	if not root or not root:IsA("BasePart") then
		return
	end
	if not VfxBudget.claim(0.2) then
		return
	end
	local origin = CFrame.lookAt(root.Position, root.Position + aim)
	local segments = if wide then 7 else 4
	for index = 1, segments do
		local angle = math.rad(-50 + 100 * (index - 1) / math.max(1, segments - 1))
		local piece = Instance.new("Part")
		piece.Material = Enum.Material.Neon
		piece.Color = color
		piece.Size = Vector3.new(1.6, 0.18, 0.18)
		piece.Anchored = true
		piece.CanCollide = false
		piece.CanQuery = false
		piece.CanTouch = false
		piece.CastShadow = false
		piece.CFrame = origin * CFrame.Angles(0, angle, 0) * CFrame.new(0, 0.4, -3.6)
		piece.Transparency = 0.2
		piece.Parent = folder()
		TweenService:Create(piece, TweenInfo.new(0.18), { Transparency = 1 }):Play()
		Debris:AddItem(piece, 0.2)
	end
end

-- ───────── projectiles ─────────

-- Drawn ONLY from ProjectileSpawn / ProjectileRedirect / ProjectileEnd: the server never streams positions.
-- Each shot is extrapolated from its server launch time (shared ProjectilePath.age).
type Shot = {
	part: BasePart,
	origin: Vector3,
	velocity: Vector3,
	launchedAt: number,
	-- R178: the shot's flight Trail + light lease from VfxBudget (globally capped per tier; nil = no lease). The
	-- core Part never depends on it. Released before the Part is destroyed.
	flight: VfxBudget.FlightHandle?,
}
local shots: { [number]: Shot } = {}

-- One template for every projectile trail; VfxBudget pools its clones and re-attaches them per shot.
local SHOT_TRAIL = Instance.new("Trail")
SHOT_TRAIL.Name = "LocalShotTrail"
SHOT_TRAIL.Lifetime = 0.25
SHOT_TRAIL.LightEmission = 1
SHOT_TRAIL.Transparency = NumberSequence.new(0.2, 1)

-- os.clock() at which a shot launched at server time `launchedAt` stops being drawn (the core timeout below).
local function flightExpiry(launchedAt: number): number
	local remaining = Config.Projectile.MaxLifetime * 2 - (workspace:GetServerTimeNow() - launchedAt)
	return os.clock() + math.max(0, remaining)
end

local function endShot(shot: Shot)
	local flight = shot.flight
	shot.flight = nil
	if flight then
		flight.release() -- before the Part (and the Trail's attachments) go
	end
	shot.part:Destroy()
end

local function updateShots()
	local now = workspace:GetServerTimeNow()
	for id, shot in shots do
		if now - shot.launchedAt > Config.Projectile.MaxLifetime * 2 or shot.part.Parent == nil then
			endShot(shot)
			shots[id] = nil
			continue
		end
		local age = ProjectilePath.age(shot.launchedAt, now, Config.Projectile.MaxLifetime * 2)
		local position = shot.origin + shot.velocity * age
		shot.part.CFrame = CFrame.lookAt(position, position + shot.velocity) * CFrame.Angles(0, 0, age * 12)
	end
end

local function spawnShot(
	id: number,
	origin: Vector3,
	velocity: Vector3,
	radius: number,
	color: Color3,
	launchedAt: number,
	ownerUserId: number
)
	local old = shots[id]
	if old then
		endShot(old) -- duplicate id: the old lease goes first
		shots[id] = nil
	end
	local part = Instance.new("Part")
	part.Shape = Enum.PartType.Ball
	part.Material = Enum.Material.Neon
	part.Color = color
	part.Size = Vector3.one * math.clamp(radius * 1.2, 0.8, 4)
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	local a0 = Instance.new("Attachment")
	a0.Position = Vector3.new(0, part.Size.Y * 0.35, 0)
	a0.Parent = part
	local a1 = Instance.new("Attachment")
	a1.Position = Vector3.new(0, -part.Size.Y * 0.35, 0)
	a1.Parent = part
	part.Position = origin
	part.Parent = folder()
	-- R178: the Trail and the light come from VfxBudget's flight ledger (caps across all shots; no PointLight is
	-- made here any more). An already-expired spawn gets no lease; the core timeout below still applies.
	local expiresAt = flightExpiry(launchedAt)
	local flight = if expiresAt > os.clock()
		then VfxBudget.requestFlight({
			parent = part,
			template = SHOT_TRAIL,
			a0 = a0,
			a1 = a1,
			color = color,
			ownerUserId = ownerUserId,
			expiresAt = expiresAt,
		})
		else nil
	shots[id] = {
		part = part,
		origin = origin,
		velocity = velocity,
		launchedAt = launchedAt,
		flight = flight,
	}
end

-- ───────── Surge auras / Fade ─────────

local auras: { [Model]: Auras.Handle } = {}

local function startAura(model: Model, hero: Types.Hero)
	local old = auras[model]
	if old then
		old.destroy()
	end
	local handle = Auras.surge(model, Auras.styled(hero, model:GetAttribute("AuraStyle")))
	if handle then
		auras[model] = handle
		local humanoid = model:FindFirstChildOfClass("Humanoid")
		if humanoid then
			humanoid.Died:Once(function()
				handle.destroy()
			end)
		end
		task.delay(Config.Surge.CinematicTime + Config.Surge.Duration, function()
			if auras[model] == handle then
				handle.destroy()
				auras[model] = nil
			end
		end)
	end
end

-- codex/ui-polish (UI Polish Spec, Low readability): on Low or Reduced Effects an enemy in Surge gets a steady
-- outline from VfxBudget's highlight slots (no pulse, no flash) so the threat still reads without the aura.
local surgeCues: { [Model]: number } = {}
local surgeCueSerial = 0

-- R-review finding 2: every enemy Surge that is still running, with its retained expiry, so a tier or Reduced
-- Effects change mid-Surge can add or remove the steady outline for just the time that is left.
local activeSurges: { [Model]: { hero: Types.Hero, expiresAt: number } } = {}

local function showSurgeCue(model: Model, hero: Types.Hero, remaining: number)
	surgeCueSerial += 1
	local serial = surgeCueSerial
	surgeCues[model] = serial
	VfxBudget.highlight(model, { priority = Config.Ui.SurgeCuePriority, outline = HeroLook.paletteColor(hero, "glow") })
	task.delay(remaining, function()
		if surgeCues[model] == serial then
			surgeCues[model] = nil
			VfxBudget.unhighlight(model)
		end
	end)
end

local function surgeCue(model: Model, hero: Types.Hero)
	local length = Config.Surge.CinematicTime + Config.Surge.Duration
	activeSurges[model] = { hero = hero, expiresAt = os.clock() + length }
	if MotionPolicy.surgeCue(model == player.Character, VfxBudget.tier(), VfxBudget.reducedEffects()) ~= "outline" then
		return
	end
	showSurgeCue(model, hero, length)
end

VfxBudget.onMotionChanged(function()
	local now = os.clock()
	for model, surge in activeSurges do
		local remaining = surge.expiresAt - now
		local want: "outline" | "none" =
			MotionPolicy.surgeCue(model == player.Character, VfxBudget.tier(), VfxBudget.reducedEffects())
		local step = MotionPolicy.surgeCueSettle(want, surgeCues[model] ~= nil, remaining)
		if step == "add" and model.Parent then
			showSurgeCue(model, surge.hero, remaining)
		elseif step == "remove" then
			surgeCues[model] = nil -- the pending expiry timer sees a stale serial and does nothing
			VfxBudget.unhighlight(model)
		end
		if not (remaining > 0) or not model.Parent then
			activeSurges[model] = nil
		end
	end
end)

local faded: { [Model]: number } = {}
local function setFade(model: Model, on: boolean)
	local amount = if on then (if model == player.Character then 0.6 else 0.88) else 0
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") and part.Name ~= "HumanoidRootPart" then
			part.LocalTransparencyModifier = amount
		end
	end
	if on then
		faded[model] = os.clock()
	else
		faded[model] = nil
	end
end

-- The swing cosmetics of one move start: the move ref (hit matching, whoosh / smear seam), wind-up cue, the
-- whoosh at SmearOn, the hand smear and the swing arc. Run once per move start: from the server's MoveFx, or for
-- our own press from the prediction (gap 1), which the MoveFx then adopts instead of running this again.
local function startSwing(
	model: Model,
	hero: Types.Hero?,
	move: Types.Move,
	glow: Color3,
	aim: Vector3,
	visible: boolean? -- codex/fx-cull: false = off-screen (whoosh + hit-matching ref only; no wind-up, smear or arc)
): Started?
	local show = visible ~= false
	local ref: Started? = if hero
		then { hero = hero, move = move, chainIndex = FeelLogic.chainIndexOf(hero, move), at = os.clock() }
		else nil
	if ref then
		HitAudioLogic.swingStart(moveStarts, model, ref)
	end
	-- One wind-up per move start, timed from the move data: the hero's own (FeelLogic.HeroFeel, one entry per hero id,
	-- R142) or the generic glow cue on slow startups (R138).
	if show then
		MoveFeel.windup(model, hero, move, if ref then ref.chainIndex else nil, glow)
	end
	-- R212 §2f whoosh at SmearOn: `lead` before this move's own first contact (already x the hero's pace). It
	-- plays only if this same move start is still the fighter's latest (a newer MoveFx or a swap cancels it).
	local whooshAt = HitAudioLogic.whooshDelay(move, Config.Feel.Audio :: HitAudioLogic.AudioConfig)
	if ref and whooshAt and (move.kind == "Melee" or move.kind == "Grab") then
		local weight: FeelLogic.Weight = HitAudioLogic.swingWeight(move, ref.chainIndex)
		task.delay(whooshAt, function()
			local root = model:FindFirstChild("HumanoidRootPart")
			local humanoid = model:FindFirstChildOfClass("Humanoid")
			local alive = humanoid == nil or humanoid.Health > 0 -- a KO'd rig that is still in place stays silent
			if
				HitAudioLogic.swingLive(moveStarts, model, ref)
				and alive
				and model.Parent
				and root
				and root:IsA("BasePart")
			then
				Probe.record("whoosh-attempt", { rig = Probe.rig(model), move = move.id })
				HitAudio.whoosh(root.Position, weight)
			end
		end)
	end
	-- codex/hit-vfx: the hand smear from SmearOn for this same move start (VfxBudget pooled Trail, gated there).
	if show and ref and (move.kind == "Melee" or move.kind == "Grab") then
		-- R-review: the same cancellation seam as the whoosh (any MoveFx, interrupting hits, KO cancel it)
		HitVfx.smear(model, glow, ref.chainIndex, whooshAt, model == player.Character, function()
			local humanoid = model:FindFirstChildOfClass("Humanoid")
			return HitAudioLogic.swingLive(moveStarts, model, ref) and (humanoid == nil or humanoid.Health > 0)
		end)
	end
	if show and (move.kind == "Melee" or move.kind == "Grab") then
		swingArc(model, aim, glow, (move.box and move.box.x or 5) > 7)
	end
	return ref
end

local function networkPing(): number
	local ok, ping = pcall(function()
		return player:GetNetworkPing()
	end)
	return if ok and type(ping) == "number" then ping else 0
end

-- Gap 1: our own attack press. If the local gates pass, start the pose / whoosh / smear now; the server's MoveFx
-- adopts it. Nothing here changes what is sent or what the server does.
local function predictPress(intent: State.AttackIntent)
	local model = player.Character
	if not predictConfig.Enabled or not model then
		return
	end
	local hero = heroOf(model)
	local fighter = State.fighter:get()
	local now = os.clock()
	local surge = fighter ~= nil and fighter.SurgeActive
	local function cooling(key: string): boolean
		local left = if fighter then fighter.Cooldowns[key] else nil
		return left ~= nil and left - (now - (fighter :: State.Fighter).ReceivedAt) > 0
	end
	local key = MoveLookup.cooldownKey(intent.slot, surge)
	local gate: PredictLogic.Gate = {
		hero = hero ~= nil and fighter ~= nil and fighter.Hero == hero.id,
		pickerOpen = State.selectOpen:get(),
		phase = if fighter then fighter.Phase else nil,
		cooling = cooling(key) or (intent.slot ~= 0 and surge and cooling("SurgeShared")),
		limp = isLimp(model),
	}
	if not hero or not fighter or not PredictLogic.allowed(predictState, gate, now) then
		return
	end
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	local airborne = (humanoid ~= nil and humanoid.FloorMaterial == Enum.Material.Air)
		or table.find(fighter.Statuses, "Hover") ~= nil
	local move = PredictLogic.resolve(
		predictState,
		hero,
		intent.slot,
		now,
		surge,
		intent.jump,
		airborne,
		Config.M1.ChainResetTime
	)
	if not move or not PredictLogic.predictable(move) then
		return
	end
	local prediction = PredictLogic.press(predictState, hero, move, now, networkPing(), predictConfig)
	Probe.record(
		"predicted",
		{ request = intent.requestId, gen = prediction.gen, move = move.id, deadline = prediction.deadline }
	)
	if Config.OwnerAck.Enabled and intent.requestId then
		OwnerAck.predicted(ownerLedger, intent.requestId, prediction.gen)
	end
	HitAudioLogic.swingCancel(moveStarts, model)
	startPose(model, hero, move, move.id)
	local active = posing[model]
	if active then
		active.predicted = prediction.gen
	end
	predictedSwing = startSwing(model, hero, move, HeroLook.paletteColor(hero, "glow"), intent.aim)
end

-- ───────── codex/movement-optin gaps 2 + 9a ─────────

local movementConfig = Config.Feel.Movement :: MovementFeel.MovementConfig
local pressedDash: { id: string, at: number }? = nil -- the dash Controllers/Motion started on our press

-- Dust at the feet when a directional dash starts (Feel.debris: tier budget, Reduced Effects, no collision).
local function dashDust(model: Model)
	local at = model:GetPivot().Position - Vector3.new(0, 2.8, 0)
	Feel.debris(at, Vector3.yAxis, movementConfig.Dash.DustCount)
end

-- Gap 2: our predicted dash plays everything on the press...
local function predictDash(direction: number)
	local model = player.Character
	if not model then
		return
	end
	local id = `Dash.{direction}`
	pressedDash = { id = id, at = os.clock() }
	MoveAudio.dash(model, id)
	HitAudioLogic.swingCancel(moveStarts, model)
	startPose(model, heroOf(model), nil, id)
	local punch: SurgeCameraLogic.PunchKind? = SurgeCameraLogic.punchForMove(id, true)
	if punch then
		SurgeCamera.punch(punch)
	end
	dashDust(model)
end

-- ...so the server's matching MoveFx (same id, within AdoptWindow) adds nothing.
local function adoptDash(id: string): boolean
	local pressed = pressedDash
	if not pressed or pressed.id ~= id then
		return false
	end
	pressedDash = nil
	return os.clock() - pressed.at <= movementConfig.Dash.AdoptWindow
end

-- Gap 9a: chips off the wall behind a pinned victim, only if that wall is tagged Destructible (the Model, or a
-- look-dev part) and the part is not DestructSkip. Nothing in today's map is tagged, so this is a no-op until
-- the map-fill branch (c522e01) is merged and a tagging pass adds the attributes (Claude Destructibles Spec).
local function wallChips(point: Vector3, normal: Vector3)
	local up = if normal.Magnitude > 1e-3 then normal.Unit else Vector3.yAxis
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local bodies: { Instance } = {}
	for _, other in Players:GetPlayers() do
		if other.Character then
			table.insert(bodies, other.Character)
		end
	end
	params.FilterDescendantsInstances = bodies
	local hit = workspace:Raycast(point + up * 0.5, -up * 1.5, params)
	local part = if hit then hit.Instance else nil
	if not part then
		return
	end
	local owner = part:FindFirstAncestorOfClass("Model")
	local tagged = part:GetAttribute("Destructible") ~= nil
		or (owner ~= nil and owner:GetAttribute("Destructible") ~= nil)
	local skip = part:GetAttribute("DestructSkip") == true
	local count = MovementFeel.chips(tagged, skip, 6, VfxBudget.reducedEffects(), movementConfig.Destructible)
	if count > 0 then
		Feel.debris(point, up, count, part.Color)
	end
end

-- ───────── wiring ─────────

local HIT_COLORS: { [number]: Color3 } = {
	[0] = Color3.fromRGB(255, 240, 150),
	[1] = Color3.fromRGB(130, 200, 255),
	[2] = Color3.fromRGB(255, 220, 90),
	[3] = Color3.fromRGB(255, 150, 60),
	[4] = Color3.fromRGB(210, 140, 255),
	[5] = Color3.fromRGB(200, 200, 210),
}
-- v39d: the victim's floor height for NeonImpact's ground rings (R15: root centre = HipHeight + half the root).
local function footY(victim: Model, contact: Vector3): number
	local root = victim:FindFirstChild("HumanoidRootPart")
	local humanoid = victim:FindFirstChildOfClass("Humanoid")
	if root and root:IsA("BasePart") and humanoid then
		return root.Position.Y - humanoid.HipHeight - root.Size.Y / 2
	end
	return contact.Y - 3
end

local HIT_WORDS: { [number]: string } =
	{ [1] = "BLOCK", [2] = "PERFECT!", [3] = "GUARD BREAK!", [4] = "COUNTER!", [5] = "SAFE" }

-- R430: called by Input for EVERY dispatched attack (flag on), even those not eligible for pose prediction.
function CombatFx.beginOwnerRequest(): number?
	local id = OwnerAck.issue(ownerLedger, player.Character, os.clock())
	Probe.record("issue", { request = id, rig = Probe.rig(player.Character) })
	return id
end

function CombatFx.start()
	Probe.bind(function()
		local count = 0
		for _ in ownerLedger.tickets do
			count += 1
		end
		local p = predictState.pending
		return {
			rig = Probe.rig(ownerLedger.rig),
			nextId = ownerLedger.nextId,
			latest = ownerLedger.latest,
			sequence = ownerLedger.sequence,
			tickets = count,
			order = #ownerLedger.order,
			gen = if p then p.gen else 0,
			deadline = if p then p.deadline else 0,
			chain = predictState.chainIndex,
			busy = predictState.busyUntil,
			m1End = predictState.lastM1End,
			prevChain = if p then p.prevChain else 0,
			prevBusy = if p then p.prevBusyUntil else 0,
		}
	end)
	M1Anim.start() -- v39d: preload the clips (no late first swing)
	ConfirmBeat.start() -- gap 8: cut hooks (death, respawn, swap, picker, Surge end)
	RunService.Stepped:Connect(function(time: number, dt: number)
		expirePrediction(os.clock()) -- gap 1: a refused press starts its blend-out before this frame's poses
		Stance.apply(os.clock(), dt, isSuppressed) -- gaps 3 + 5: guard pose and idle stance UNDER the attack poses
		applyPoses(time, dt)
		Stance.settle()
	end)
	RunService.RenderStepped:Connect(function()
		updateShots()
	end)
	Feel.start()
	SurgeCamera.start()

	State.attackIntent:connect(predictPress)
	State.dashIntent:connect(predictDash)
	Net.WallPin.On(function(data)
		local mine = player.Character
		local involved = mine ~= nil and data.Victim == mine
		if VfxBudget.relevance(data.Point, involved) ~= "full" then
			return -- codex/fx-cull: wall chips are parts only (no sound of their own)
		end
		wallChips(data.Point, data.Normal)
	end)
	player.CharacterRemoving:Connect(function(model)
		M1Anim.stop(model) -- R423: the old rig's clip never outlives it
		OwnerAck.bind(ownerLedger, nil) -- R430: the old rig's request ids never match the new one
		PredictLogic.cancel(predictState)
		predictedSwing = nil
	end)
	player.CharacterAdded:Connect(function()
		PredictLogic.cancel(predictState) -- a new rig (respawn, hero swap) never inherits a prediction
		predictedSwing = nil
		OwnerAck.bind(ownerLedger, player.Character)
	end)
	OwnerAck.bind(ownerLedger, player.Character)

	-- R430: the one presenter for a started move (MoveFx for everyone, or the owner's reliable MoveResult).
	local function presentMove(
		data: { Fighter: Instance?, Move: string, Aim: Vector3 },
		ownerVerdict: PredictLogic.Verdict?
	)
		Probe.record("presenter", { rig = Probe.rig(data.Fighter), move = data.Move, verdict = ownerVerdict })
		local model = data.Fighter
		if not model or not model:IsA("Model") then
			return
		end
		local hero = heroOf(model)
		local move = if hero then moveById(hero, data.Move) else nil
		-- codex/fx-cull: VfxBudget's relevance backstop. "skip": no pose, swing, audio or parts, but the pending
		-- whoosh is cancelled and a Fade move still fades the fighter (that one is information, not decoration).
		local relevance = VfxBudget.relevance(model:GetPivot().Position, model == player.Character)
		if relevance == "skip" then
			HitAudioLogic.swingCancel(moveStarts, model)
			if move and move.selfStatus and move.selfStatus.kind == "Fade" then
				setFade(model, true)
				local started = faded[model]
				task.delay(move.selfStatus.duration, function()
					if faded[model] == started then
						setFade(model, false)
					end
				end)
			elseif faded[model] then
				setFade(model, false)
			end
			return
		end
		local visible = relevance == "full"
		local glow = if hero then HeroLook.paletteColor(hero, "glow") else Color3.new(1, 1, 1)
		-- codex/movement-optin gap 2: our predicted dash already played its pose / whoosh / punch / dust.
		local dashAdopted = model == player.Character and adoptDash(data.Move)
		if not dashAdopted then
			MoveAudio.dash(model, data.Move) -- gap 10: "Dash.<direction>" zips; anything else is ignored
			if visible and DASH_POSES[data.Move] and movementConfig.Dash.Enabled then
				dashDust(model)
			end
		end
		-- Gap 1: our own MoveFx settles a predicted press. "adopt" keeps the running pose (same age) and its swing
		-- (no second whoosh / smear); the swing's hit-matching clock moves to now, the server's timeline.
		local verdict: PredictLogic.Verdict = "none"
		if model == player.Character then
			verdict = if Config.OwnerAck.Enabled
				then (ownerVerdict or "none")
				else PredictLogic.serverMove(
					predictState,
					hero,
					move,
					data.Move,
					os.clock(),
					networkPing(),
					predictConfig
				)
			if verdict == "adopt" then
				local active = posing[model]
				if active then
					active.predicted = nil
				end
				if predictedSwing and moveStarts[model] == predictedSwing then
					predictedSwing.at = os.clock()
				end
			end
			predictedSwing = nil
		end
		if verdict ~= "adopt" and not dashAdopted then
			-- R-review: ANY MoveFx (Dash, BreakFree, Blink, an unknown id, a new move) cancels the last swing's
			-- pending whoosh before the early returns below; a real move then starts a fresh one.
			HitAudioLogic.swingCancel(moveStarts, model)
			startPose(model, hero, move, data.Move)
		end
		-- codex/hit-vfx: your own dash kicks the FOV (SurgeCamera owns FOV; its gates decide if it moves at all).
		local dashPunch: SurgeCameraLogic.PunchKind? =
			SurgeCameraLogic.punchForMove(data.Move, model == player.Character)
		if dashPunch and not dashAdopted then
			SurgeCamera.punch(dashPunch)
		end
		if faded[model] and not (move and move.selfStatus and move.selfStatus.kind == "Fade") then
			setFade(model, false)
		end
		if data.Move == "BreakFree" then
			HitAudio.event(model:GetPivot().Position, "BreakFree") -- R345: pending slot, silent at 0
			if visible then
				shockRing(model:GetPivot().Position - Vector3.new(0, 2.5, 0), Color3.fromRGB(80, 235, 255), 9)
				flash(model:GetPivot().Position, Color3.fromRGB(80, 235, 255), 7, 0.3)
			end
			return
		end
		if not move then
			return
		end
		if move.effect == "Blink" and not visible then
			return
		elseif move.effect == "Blink" then
			-- Skipstep (id Hopscotch): confetti where the blink starts, then where the server put the fighter.
			local starBlue = Color3.fromRGB(107, 166, 255)
			Auras.confetti(model:GetPivot().Position, starBlue)
			task.delay(0.12, function()
				if model.Parent then
					Auras.confetti(model:GetPivot().Position, starBlue)
				end
			end)
			return
		elseif move.effect == "SurfPlate" and visible then
			Auras.plate(model, glow, move.duration + 0.15)
		end
		if verdict ~= "adopt" then
			startSwing(model, hero, move, glow, data.Aim, visible)
		end
		if visible and move.kind == "Self" then
			shockRing(model:GetPivot().Position - Vector3.new(0, 2.5, 0), glow, 6)
		end
		if move.selfStatus and move.selfStatus.kind == "Fade" then
			setFade(model, true)
			local started = faded[model]
			task.delay(move.selfStatus.duration, function()
				if faded[model] == started then
					setFade(model, false)
				end
			end)
		end
	end

	Net.MoveFx.On(Probe.wrap("MoveFx", function(data)
		if Config.OwnerAck.Enabled and data.Fighter == player.Character then
			return -- R430: the owner's presentation comes only from the reliable MoveResult, in either arrival order
		end
		presentMove(data, nil)
	end))
	Net.MoveResult.On(Probe.wrap("MoveResult", function(data)
		if not Config.OwnerAck.Enabled then
			return
		end
		OwnerAck.bind(ownerLedger, player.Character)
		local decision = OwnerAck.receive(ownerLedger, data)
		Probe.record("decision", {
			request = data.RequestId,
			sequence = data.Sequence,
			decision = decision.kind,
			rig = Probe.rig(data.Rig),
			ok = data.Ok,
		})
		if decision.kind == "ignore" then
			return
		end
		local model = player.Character
		if not model then
			return
		end
		local t, shared = os.clock(), workspace:GetServerTimeNow()
		local busy = t + data.BusyAt - shared
		local m1End = if data.M1EndAt == 0 then -math.huge else t + data.M1EndAt - shared
		local ticket = decision.ticket
		local pending = predictState.pending
		local matches = ticket ~= nil and pending ~= nil and ticket.gen == pending.gen
		local plan = OwnerAck.plan(decision.kind, matches, pending ~= nil)
		Probe.record("plan", {
			request = data.RequestId,
			matches = matches,
			present = plan.present,
			settle = plan.settle,
			fade = plan.fadePending,
		})
		if plan.fadePending and pending then
			OwnerAck.expire(ownerLedger, pending.gen)
			local superseded = PredictLogic.reject(predictState, pending.gen)
			if superseded then
				fadePrediction(superseded, t)
			end
		end
		local verdict: PredictLogic.Verdict = "none"
		if plan.settle then
			local hero = heroOf(model)
			local move = if hero then moveById(hero, data.Move) else nil
			verdict = PredictLogic.serverMove(predictState, hero, move, data.Move, t, networkPing(), predictConfig)
		end
		-- A's late decision updates B's rollback baseline, never consumes B or restarts A over it.
		local newerPending = predictState.pending
		if newerPending and not matches then
			newerPending.prevChain = data.Chain
			newerPending.prevBusyUntil = busy
			newerPending.prevLastM1End = m1End
		else
			predictState.chainIndex = data.Chain
			predictState.busyUntil = busy
			predictState.lastM1End = m1End
		end
		if plan.present then
			presentMove({ Fighter = model, Move = data.Move, Aim = data.Aim }, verdict)
		end
		Probe.record("baseline", { request = data.RequestId, chain = data.Chain, busy = busy, m1End = m1End })
	end))

	Net.HitFx.On(function(data)
		local color = HIT_COLORS[data.Kind] or Color3.new(1, 1, 1)
		local big = data.Damage >= 8 or data.Kind == 2 or data.Kind == 3
		-- Ownership straight from the server's payload: compare both roles with the local character.
		local mine = player.Character
		local victimInstance, attackerInstance = data.Victim, data.Attacker
		local victim = if victimInstance and victimInstance:IsA("Model") then victimInstance else nil
		local attacker = if attackerInstance and attackerInstance:IsA("Model") then attackerInstance else nil
		local involved = mine ~= nil and (victim == mine or attacker == mine)
		-- codex/fx-cull: VfxBudget's relevance backstop. "skip" (beyond the radius) keeps only the pending-whoosh
		-- bookkeeping; "audio" (off-screen) plays sounds but builds no parts, poses or popups.
		local relevance = VfxBudget.relevance(data.Position, involved)
		if relevance == "skip" then
			local victimCut, attackerCut = HitAudioLogic.interrupts(data.Kind)
			if victimCut and victim then
				HitAudioLogic.swingCancel(moveStarts, victim)
			end
			if attackerCut and attacker then
				HitAudioLogic.swingCancel(moveStarts, attacker)
			end
			return
		end
		local visible = relevance == "full"
		-- R345 perf: the per-hit Neon ball is the one per-HitFx Part that skipped the budget; it now claims a
		-- VfxBudget slot like shockRing (dropped under Reduced Effects or at the tier cap, e.g. 24 on Low phones).
		if visible then
			contactFlash(data.Position, color, big)
		end
		local priority = if involved then Priority.Mine else Priority.Other
		-- (not visible: no popups; involved is always "full", so my own combo count never skips)
		if visible and data.Kind == 0 then
			if data.Damage > 0 then
				local word = if big then WORDS[math.random(1, #WORDS)] .. " " else ""
				popText(data.Position, `{word}{PopupPool.damageText(data.Damage)}`, color, big, priority)
			end
			if big then
				shockRing(data.Position, color, 5)
			end
			-- Combo popup from the server's own combo count (TikTok triage); the client never counts hits.
			-- codex/ui-overhaul-r2: my own combos feed the HUD hit counter (UI/Hud) instead of a billboard.
			local myCombo = mine ~= nil and attacker == mine
			if myCombo and type(data.Combo) == "number" then
				State.comboHit:fire(data.Combo)
			end
			local combo = if myCombo then nil else PopupPool.comboText(data.Combo, Config.Ui)
			if combo then
				local comboPriority = if involved then Priority.Combo else Priority.Other
				popText(data.Position + Vector3.new(0, 1.5, 0), combo, COMBO_COLOR, false, comboPriority)
			end
		elseif visible then
			popText(data.Position, HIT_WORDS[data.Kind] or "", color, data.Kind == 2 or data.Kind == 3, priority)
		end
		local ref = if data.Kind ~= 4 then currentMove(attacker) else nil -- a counter is not the attacker's move
		-- R232: the landed contact is the one the server names (HitFx.Move + HitFx.Hit), never an arrival-time guess.
		local attackerHeroForHit = if data.Kind ~= 4 then heroOf(attacker) else nil
		local landedMove = if attackerHeroForHit and data.Move then moveById(attackerHeroForHit, data.Move) else nil
		local landed = HitAudioLogic.landedHit(landedMove, data.Move, data.Hit)
		-- R-review: the server interrupted someone's move with this hit; their pending whoosh must not play.
		local victimCut, attackerCut = HitAudioLogic.interrupts(data.Kind)
		if victimCut and victim then
			HitAudioLogic.swingCancel(moveStarts, victim)
		end
		if attackerCut and attacker then
			HitAudioLogic.swingCancel(moveStarts, attacker)
		end
		-- R353 Y2: a blocked Downslam (NoKnock) gets no slam crater.
		if visible and ref and ref.move.kind ~= "Projectile" and not big and data.NoKnock ~= true then
			MoveFeel.impact(ref, data.Position, data.Kind)
		end
		-- R137: three-layer hit audio for every hit in earshot (positional, voice-capped per quality tier), at the
		-- weight the server sent, presented the same way as hit-stop (blocked / parried / immune stay light).
		local hitWeight: FeelLogic.Weight =
			FeelLogic.hitWeight(data.Damage, data.Kind, big, data.Weight, Config.Feel :: FeelLogic.FeelConfig)
		HitAudio.play(data.Position, hitWeight, data.Kind, data.Combo)
		-- R213: the victim flinches on landed hits and guard breaks when the attacker is an A/B curve hero (two light
		-- sides away from the attacker, one heavy stagger). Ragdolling hits go limp instead.
		local attackerHero = heroOf(attacker)
		if
			visible
			and victim
			and attacker
			and PoseCurveLogic.shouldFlinch(
				data.Kind,
				victimFlinchEnabled(if attackerHero then attackerHero.id else nil),
				HitAudioLogic.knocksDown(landedMove, landed, data.NoKnock), -- the server-named contact (R232), not arrival time
				isLimp(victim)
			)
		then
			local side = victim:GetPivot().RightVector:Dot(attacker:GetPivot().Position - victim:GetPivot().Position)
			local shape = if hitWeight == "Light" then curveConfig.Flinch.Light else curveConfig.Flinch.Heavy
			playFlinch(victim, PoseCurveLogic.flinchPose(hitWeight, side), shape)
		end
		-- codex/hit-vfx: victim flash (Highlight slot) and sparks in the attacker's glow on landed contact; your own
		-- Heavy / Ender hit punches the FOV through SurgeCamera.
		local attackerGlow = if attackerHero then HeroLook.paletteColor(attackerHero, "glow") else color
		if visible then
			HitVfx.onHit(victim, attackerGlow, hitWeight, data.Kind, data.Position, attacker)
			-- v39d (R415 neon-impact drop, Config.Feel.NeonImpact, off by default): rings / core / pillar on landed contact.
			local style: NeonImpactLogic.Style? = if landed
					and victim
					and attacker
					and attackerHeroForHit
					and landedMove
				then NeonImpactLogic.styleForContact(
					data.Kind,
					hitWeight,
					landedMove.id == attackerHeroForHit.m1.launcher.id,
					landed.downslam == true
				)
				else nil
			if style and victim and attacker then
				NeonImpact.play(
					style,
					data.Position,
					(data.Position - attacker:GetPivot().Position) * Vector3.new(1, 0, 1),
					footY(victim, data.Position),
					attackerGlow
				)
			end
		end
		-- Gap 4: a perfect block's poses, seen by everyone (attacker recoil for the server's stun, blocker push-out).
		if visible and data.Kind == 2 then
			if attacker and not isLimp(attacker) then
				playPose(attacker, "Recoil", Config.Parry.AttackerStun)
			end
			if victim and not isLimp(victim) then
				playPose(victim, "PushOut", Config.Feel.ParryFeel.PushOut, true)
			end
		end
		-- Gap 8: the Surge confirm beat for the local attacker / victim of a server Finisher (spectators: none).
		ConfirmBeat.onHit(
			data.Finisher,
			data.Kind,
			mine ~= nil and attacker == mine,
			mine ~= nil and victim == mine,
			attackerGlow
		)
		-- R232: the confirm beat owns a Finisher's camera; the ordinary Ender punch is not stacked on top of it.
		local hitPunch: SurgeCameraLogic.PunchKind? = ConfirmLogic.ordinaryPunch(
			data.Finisher,
			data.Kind,
			mine ~= nil and attacker == mine,
			mine ~= nil and victim == mine,
			SurgeCameraLogic.punchForHit(
				hitWeight,
				data.Kind,
				mine ~= nil and attacker == mine,
				mine ~= nil and victim == mine -- gap 4: the blocker's own perfect block
			)
		)
		if hitPunch then
			SurgeCamera.punch(hitPunch)
		end
		-- R212 §2f: the attacker hero's tone and, for slams / ragdolling hits, a ground thud (voice-capped too).
		local thud = HitAudioLogic.knocksDown(landedMove, landed, data.NoKnock) -- per landed hit, by server identity (R232)
		-- gap 10 / R232: no land sound on top of a thud that really played (stamped when it plays, on its body)
		HitAudio.cues(
			data.Position,
			if attackerHero then attackerHero.id else nil,
			hitWeight,
			data.Kind,
			thud,
			if victim
				then function()
					MoveAudio.noteThud(victim)
				end
				else nil
		)
		-- R345: guard break / uppercut / ragdoll event cues (pending slots: silent, nothing created, at 0).
		local isLauncher = landedMove ~= nil
			and attackerHeroForHit ~= nil
			and landedMove == attackerHeroForHit.m1.launcher
		for _, name in HitAudioLogic.hitEvents(data.Kind, landed, isLauncher) do
			HitAudio.event(data.Position, name)
		end
		if not visible then
			return -- off-screen: the sounds above played; no hit-stop, shake or debris for a fight we cannot see
		end
		Feel.onHit({
			position = data.Position,
			damage = data.Damage,
			kind = data.Kind,
			combo = data.Combo,
			big = big,
			victim = victim,
			attacker = attacker,
			mine = mine ~= nil and victim == mine,
			mineAttacker = mine ~= nil and attacker == mine,
			weight = data.Weight,
		})
	end)

	Net.ProjectileSpawn.On(function(data)
		local color = Color3.fromRGB(data.Color.X, data.Color.Y, data.Color.Z)
		spawnShot(data.Id, data.Origin, data.Velocity, data.Radius, color, data.ServerTime, data.Owner)
	end)
	Net.ProjectileRedirect.On(function(data)
		local shot = shots[data.Id]
		if shot then
			shot.origin = data.Origin
			shot.velocity = data.Velocity
			shot.launchedAt = data.ServerTime
			local flight = shot.flight
			if flight then
				flight.redirect(data.Owner, flightExpiry(data.ServerTime)) -- a reflection hands ownership over
			end
		end
	end)
	Net.ProjectileEnd.On(function(data)
		local shot = shots[data.Id]
		if shot then
			-- R345 perf: budgeted like the hit flash; codex/fx-cull: and only near / on this camera (the shot itself
			-- stays FireAll, since a projectile can fly into range; only its end flash is culled here)
			if VfxBudget.relevance(data.Position, false) == "full" and VfxBudget.claim(0.2) then
				flash(data.Position, shot.part.Color, 3, 0.2)
			end
			endShot(shot)
			shots[data.Id] = nil
		end
	end)

	Net.Poof.On(function(data)
		local color = Color3.fromRGB(data.Color.X, data.Color.Y, data.Color.Z)
		Auras.koEffect(data.Effect, data.Position, color)
		popText(data.Position, "BONKED!", color, true, Priority.Ko)
	end)

	Net.SurgeCinematic.On(function(data)
		local model = data.Fighter
		local hero = HeroRegistry.get(data.Hero)
		if not hero or not model or not model:IsA("Model") then
			return
		end
		cinematicUntil[model] = os.clock() + Config.Surge.CinematicTime -- gap 5: no stance during the template
		startAura(model, hero)
		surgeCue(model, hero)
		HitAudio.event(model:GetPivot().Position, "Surge") -- R345: pending slot, silent at 0
		MoveAudio.surge(model, hero.id) -- gap 10: the shared Surge music cue after the cinematic (pending: silent)
		-- R178 review: the big world flash respects Reduced Effects (none) and Flashing Lights OFF (steady glow).
		local mode = VfxBudget.worldFlashMode()
		if mode == "flash" then
			flash(model:GetPivot().Position, HeroLook.paletteColor(hero, "glow"), 14, 0.6)
		elseif mode == "steady" then
			steadyGlow(model:GetPivot().Position, HeroLook.paletteColor(hero, "glow"), 7, 0.6)
		end
		shockRing(model:GetPivot().Position - Vector3.new(0, 2.5, 0), HeroLook.paletteColor(hero, "aura"), 16)
		if model == player.Character then
			State.banner:fire({
				title = string.upper(hero.surge.name),
				subtitle = `{hero.name} unleashes Surge!`,
				color = HeroLook.paletteColor(hero, "glow"),
			})
			-- R177: FOV and reveal shake belong to SurgeCamera (base FOV from Config, restored on every end path).
			SurgeCamera.play()
		end
	end)

	-- The owner's aura also ends when the server says Surge is over.
	State.fighter:observe(function(fighter)
		local mine = player.Character
		if fighter and mine and not fighter.SurgeActive and auras[mine] and fighter.Phase ~= 5 then
			auras[mine].destroy()
			auras[mine] = nil
		end
	end)
end

return CombatFx
