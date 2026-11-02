--!strict
-- Gap 5 + gap 3 (Claude, Starshard Feel Gap Review 2026-10-23; branch codex/guard-feedback), client-only.
--
--   Stance.apply(t, dt, suppressed) each Stepped, BEFORE CombatFx's attack poses (CombatFx calls it, one writer):
--     * gap 5 (Claude's Starshard Hero Stance Spec 2026-10-23): the per-hero idle stance (K1 / K2 loop, K3 accent,
--       breathing) and the upper-body run style on every fighter rig in view. Weights follow speed / the hero's OWN
--       walkSpeed (read only); 0 airborne, limp, stunned, in the Surge cinematic or guarding. Attack poses do not
--       fade it: they blend from it (Stance.base) and hand back to it (Stance.target). LOD by camera distance.
--     * gap 3: the Guard pose on any rig whose server attribute Guarding is true (snap in / out), and a hero-tint
--       shimmer in front of it on Medium / High (one VfxBudget slot; off on Low and with Reduced Effects) that
--       gets a cracked look while GuardLow
--   Stance.base(motor)           this layer's own contribution on a joint this frame (identity if none): what
--                                CombatFx's attack poses blend FROM, so an attack never pops the stance to neutral
--   Stance.target(motor)         the joint's full value this frame (Animator + this layer): what a finished attack
--                                pose returns TO over Config.Feel.Stance.Return (smoothstep)
--
-- Never touches physics, input, remotes, the camera or any timing. No asset ids (built-in materials only).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local HeroLook = require(ReplicatedStorage.Shared.Visual.HeroLook)
local RigJoint = require(ReplicatedStorage.Shared.Logic.RigJoint)
local HeroRegistry = require(ReplicatedStorage.Shared.Data.HeroRegistry)
local PoseCurveLogic = require(ReplicatedStorage.Shared.Logic.PoseCurveLogic)
local StanceLogic = require(ReplicatedStorage.Shared.Logic.StanceLogic)
local VfxBudget = require(script.Parent.VfxBudget)

local Stance = {}

local stanceConfig = Config.Feel.Stance :: StanceLogic.StanceConfig
local guardConfig = Config.Feel.Guard :: StanceLogic.GuardConfig

type Rig = {
	heroId: string?,
	stance: StanceLogic.Stance,
	weights: StanceLogic.Weights,
	walkSpeed: number,
	born: number?, -- the stance clock's 0 (set on the rig's second frame: after the first Animator step)
	guard: number,
	motors: { [string]: RigJoint.Joint },
	root: RigJoint.Joint?,
	shimmer: BasePart?,
	crack: BasePart?,
	slot: number?,
}

local rigs: { [Model]: Rig } = {}
local written: { [RigJoint.Joint]: CFrame } = {} -- joints this layer is driving (value = what it wrote)
local settled: { [RigJoint.Joint]: CFrame } = {} -- every rig joint's FINAL value last frame (after CombatFx's poses)
local bases: { [RigJoint.Joint]: CFrame } = {} -- this frame's layer values, for CombatFx to compose over
local targets: { [RigJoint.Joint]: CFrame } = {} -- this frame's full values, for CombatFx's return to stance

local JOINTS = {
	"LeftShoulder",
	"RightShoulder",
	"LeftElbow",
	"RightElbow",
	"LeftWrist",
	"RightWrist",
	"LeftHip",
	"RightHip",
	"LeftKnee",
	"RightKnee",
	"LeftAnkle",
	"RightAnkle",
	"Waist",
	"Neck",
}

local function angles(v: StanceLogic.Angles): CFrame
	return CFrame.new(0, v.lift or 0, 0) * CFrame.Angles(math.rad(v.x), math.rad(v.y), math.rad(v.z))
end

local function hipX(motor: RigJoint.Joint?, value: CFrame?): number
	if not motor or not value then
		return 0
	end
	local x = value:ToEulerAnglesXYZ()
	return math.deg(x)
end

local function fighterModels(): { Model }
	local list: { Model } = {}
	for _, other in Players:GetPlayers() do
		local character = other.Character
		if character then
			table.insert(list, character)
		end
	end
	local dummies = workspace:FindFirstChild("Dummies")
	if dummies then
		for _, child in dummies:GetChildren() do
			if child:IsA("Model") then
				table.insert(list, child)
			end
		end
	end
	return list
end

local function dropShimmer(rig: Rig)
	if rig.shimmer then
		rig.shimmer:Destroy()
		rig.shimmer = nil
		rig.crack = nil
	end
	if rig.slot then
		VfxBudget.releaseSlot(rig.slot)
		rig.slot = nil
	end
end

local function forget(model: Model, rig: Rig)
	dropShimmer(rig)
	for _, motor in rig.motors do
		written[motor] = nil
		bases[motor] = nil
		targets[motor] = nil
		settled[motor] = nil
	end
	local root = rig.root
	if root then
		written[root] = nil
		bases[root] = nil
		targets[root] = nil
		settled[root] = nil
	end
	rigs[model] = nil
end

local function rigFor(model: Model): Rig
	local heroId = model:GetAttribute("HeroId")
	local id = if type(heroId) == "string" then heroId else nil
	local rig = rigs[model]
	if rig and rig.heroId == id then
		return rig
	end
	if rig then
		forget(model, rig) -- hero swap on the same model: start from identity again
	end
	local motors: { [string]: RigJoint.Joint } = {}
	for _, name in JOINTS do
		local motor = RigJoint.find(model, name) -- v40: Motor6D, or AnimationConstraint on an upgraded rig
		if motor then
			motors[name] = motor
		end
	end
	local root = RigJoint.find(model, "Root")
	local hero = if id then HeroRegistry.get(id) else nil
	local fresh: Rig = {
		heroId = id,
		stance = StanceLogic.forHero(id),
		weights = StanceLogic.newWeights(),
		walkSpeed = if hero then hero.walkSpeed else 16, -- read only (rule 4); never written
		guard = 0,
		motors = motors,
		root = root,
	}
	-- Rule 8: respawn / hero swap starts every joint from identity; the stance starts after the Animator's step.
	for _, motor in motors do
		motor.Transform = CFrame.new()
	end
	if fresh.root then
		(fresh.root :: RigJoint.Joint).Transform = CFrame.new()
	end
	rigs[model] = fresh
	return fresh
end

-- The Animator's value this frame, or identity on a joint the Animator does not drive (it still holds last
-- frame's final value, ours or CombatFx's: building on that would compound).
local function animated(motor: RigJoint.Joint): CFrame
	local current = motor.Transform
	local last = settled[motor]
	if last and current == last then
		return CFrame.new()
	end
	return current
end

-- `layer` is this layer's own contribution (no Animator value in it): what CombatFx composes its poses over, so
-- with the stance faded out a pose is exactly what it was before this branch.
local function write(motor: RigJoint.Joint, value: CFrame, layer: CFrame)
	motor.Transform = value
	written[motor] = value
	bases[motor] = layer
end

local function updateShimmer(model: Model, rig: Rig, guarding: boolean)
	local show = guarding
		and rig.guard > 0.5
		and VfxBudget.tier() ~= "Low"
		and not VfxBudget.reducedEffects()
		and not PoseCurveLogic.limp(model:GetAttribute("Ragdolled"), nil)
	local rootPart = model:FindFirstChild("HumanoidRootPart")
	if not show or not rootPart or not rootPart:IsA("BasePart") then
		dropShimmer(rig)
		return
	end
	if not rig.shimmer then
		local slot = VfxBudget.claimSlot()
		if not slot then
			return -- over budget: the Guard pose alone still reads
		end
		local hero = if rig.heroId then HeroRegistry.get(rig.heroId) else nil
		local shimmer = Instance.new("Part")
		shimmer.Name = "GuardShimmer"
		shimmer.Anchored = true
		shimmer.CanCollide = false
		shimmer.CanQuery = false
		shimmer.CanTouch = false
		shimmer.CastShadow = false
		shimmer.Material = Enum.Material.ForceField
		shimmer.Color = if hero then HeroLook.paletteColor(hero, "glow") else Color3.new(1, 1, 1)
		shimmer.Transparency = guardConfig.ShimmerTransparency
		shimmer.Size = Vector3.new(3.2, 3.6, 0.1)
		local crack = Instance.new("Part")
		crack.Name = "GuardCrack"
		crack.Anchored = true
		crack.CanCollide = false
		crack.CanQuery = false
		crack.CanTouch = false
		crack.CastShadow = false
		crack.Material = Enum.Material.CrackedLava
		crack.Color = shimmer.Color
		crack.Transparency = 1
		crack.Size = Vector3.new(3.0, 3.4, 0.05)
		crack.Parent = shimmer
		shimmer.Parent = workspace
		rig.shimmer, rig.crack, rig.slot = shimmer, crack, slot
	end
	local shimmer = rig.shimmer :: BasePart
	local front = rootPart.CFrame * CFrame.new(0, 0.4, -guardConfig.ShimmerForward)
	shimmer.CFrame = front
	local crack = rig.crack
	if crack then
		crack.CFrame = front * CFrame.new(0, 0, -0.06)
		crack.Transparency = if model:GetAttribute("GuardLow") == true then 0.55 else 1
	end
end

local function speedOf(model: Model): number
	local rootPart = model:FindFirstChild("HumanoidRootPart")
	if not rootPart or not rootPart:IsA("BasePart") then
		return 0
	end
	local v = rootPart.AssemblyLinearVelocity
	return Vector3.new(v.X, 0, v.Z).Magnitude
end

local function airborne(humanoid: Humanoid?): boolean
	if not humanoid then
		return false
	end
	local state = humanoid:GetState()
	return state == Enum.HumanoidStateType.Jumping or state == Enum.HumanoidStateType.Freefall
end

local function cameraDistance(model: Model): number
	local camera = workspace.CurrentCamera
	local rootPart = model:FindFirstChild("HumanoidRootPart")
	if not camera or not rootPart or not rootPart:IsA("BasePart") then
		return 0
	end
	return (camera.CFrame.Position - rootPart.Position).Magnitude
end

-- Called after CombatFx's poses each Stepped: records each rig joint's final value for animated() next frame.
function Stance.settle()
	for _, rig in rigs do
		for _, motor in rig.motors do
			settled[motor] = motor.Transform
		end
		local root = rig.root
		if root then
			settled[root] = root.Transform
		end
	end
end

-- R240: what this joint actually rendered last frame (Animator, stance, guard and CombatFx's pose, after
-- Stance.settle): where a new attack pose blends FROM. Before the first settle, the joint's current value.
function Stance.rendered(motor: RigJoint.Joint): CFrame
	return settled[motor] or motor.Transform
end

function Stance.base(motor: RigJoint.Joint): CFrame
	return bases[motor] or CFrame.new()
end

function Stance.target(motor: RigJoint.Joint): CFrame
	return targets[motor] or CFrame.new()
end

-- One joint: Animator -> stance (x stance weight) -> run (x run weight, upper body) -> Guard.
local function drawJoint(
	motor: RigJoint.Joint,
	isRoot: boolean,
	pose: StanceLogic.Angles?,
	run: StanceLogic.Angles?,
	guardAngles: StanceLogic.Angles?,
	ws: number,
	wr: number,
	guard: number
)
	local anim = animated(motor)
	local useStance = pose ~= nil and ws > 0
	local useRun = run ~= nil and wr > 0
	local useGuard = guardAngles ~= nil and guard > 0
	if not useStance and not useRun and not useGuard then
		if written[motor] then
			write(motor, anim, CFrame.new()) -- hand the joint back once, then leave it alone
			written[motor] = nil
		end
		targets[motor] = anim
		return
	end
	local layer = CFrame.new()
	if isRoot then
		if useStance then
			layer = layer:Lerp(angles(pose :: StanceLogic.Angles), ws)
		end
		if useRun then
			layer = layer * CFrame.new():Lerp(angles(run :: StanceLogic.Angles), wr)
		end
		local value = anim * layer
		write(motor, value, layer)
		targets[motor] = value
		return
	end
	local value = anim
	if useStance then
		value = value:Lerp(angles(pose :: StanceLogic.Angles), ws)
		layer = layer:Lerp(angles(pose :: StanceLogic.Angles), ws)
	end
	if useRun then
		value = value:Lerp(angles(run :: StanceLogic.Angles), wr)
		layer = layer:Lerp(angles(run :: StanceLogic.Angles), wr)
	end
	if useGuard then
		value = value:Lerp(angles(guardAngles :: StanceLogic.Angles), guard)
		layer = layer:Lerp(angles(guardAngles :: StanceLogic.Angles), guard)
	end
	write(motor, value, layer)
	targets[motor] = value
end

-- `suppressed(model)`: CombatFx's stun (a flinch playing) or Surge-cinematic window for that rig.
function Stance.apply(t: number, dt: number, suppressed: (Model) -> boolean)
	table.clear(bases)
	table.clear(targets)
	local seen: { [Model]: boolean } = {}
	local mine = Players.LocalPlayer and Players.LocalPlayer.Character
	for _, model in fighterModels() do
		local humanoid = model:FindFirstChildOfClass("Humanoid")
		if PoseCurveLogic.limp(model:GetAttribute("Ragdolled"), if humanoid then humanoid.Health else nil) then
			continue -- limp: the ragdoll owns the joints; the sweep below forgets it, a stand-up blends in from 0
		end
		seen[model] = true
		local rig = rigFor(model)
		if not rig.born then
			rig.born = t -- rule 8: identity this frame, the stance from the next
			continue
		end
		local guarding = model:GetAttribute("Guarding") == true
		local lod = StanceLogic.lod(cameraDistance(model), model == mine, stanceConfig)
		local held = guarding or airborne(humanoid) or suppressed(model) or lod == "off"
		local weights = StanceLogic.step(rig.weights, speedOf(model), rig.walkSpeed, held, dt, stanceConfig)
		rig.guard = StanceLogic.guardStep(rig.guard, guarding, dt, guardConfig)
		local stance = rig.stance
		local pose = StanceLogic.sample(stance, t - (rig.born :: number), stanceConfig)
		local hipsRight, hipsLeft = rig.motors.RightHip, rig.motors.LeftHip
		local run = StanceLogic.runPose(
			stance,
			hipX(hipsRight, if hipsRight then animated(hipsRight) else nil),
			hipX(hipsLeft, if hipsLeft then animated(hipsLeft) else nil)
		)
		for name, motor in rig.motors do
			local core = lod == "full" or StanceLogic.CORE[name] == true
			drawJoint(
				motor,
				false,
				if core then pose[name] else nil,
				if core and StanceLogic.UPPER[name] then run[name] else nil,
				(StanceLogic.GUARD :: { [string]: StanceLogic.Angles })[name],
				weights.stance,
				weights.run,
				rig.guard
			)
		end
		local root = rig.root
		if root then
			drawJoint(root, true, pose.Root, run.Root, nil, weights.stance, weights.run, 0)
		end
		updateShimmer(model, rig, guarding)
	end
	for model, rig in rigs do
		if not seen[model] or model.Parent == nil then
			forget(model, rig)
		end
	end
end

return Stance
