--!strict
-- Combat Feel Plan step 4 (codex/hit-vfx): the hit flash, hit sparks and the swing smear, client-only and cosmetic.
-- Rules in Shared/Logic/HitVfxLogic, values in Config.Feel.HitVfx (PROPOSALS). Every piece goes through
-- Vfx/VfxBudget: the flash takes a Highlight slot (VfxBudget.flash never replaces a target / Surge highlight),
-- sparks take a claim() slot and VfxBudget.burst sizes (Low half, Reduced Effects 10%), the smear is a pooled Trail
-- from VfxBudget.acquire (nil under Reduced Effects) and is skipped under Reduced Motion, on Low and, on a phone,
-- for anyone but you. White flash only with Flashing Lights on, inside the ImpactFrames rate counter; otherwise
-- an outline-only tint in the attacker hero's glow. No FOV here (SurgeCamera.punch owns that), no asset ids.
--
--   HitVfx.onHit(victim, attackerGlow, weight, kind, position, attacker?)   CombatFx's HitFx handler (gap 4: Kind 1
--                                                                  guard-side sparks)
--   HitVfx.smear(model, glow, chainIndex, smearOn, isLocal)       CombatFx's MoveFx handler (Melee / Grab)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local DebrisService = game:GetService("Debris")

local Config = require(ReplicatedStorage.Shared.Config)
local ImpactFrames = require(script.Parent.ImpactFrames)
local Logic = require(ReplicatedStorage.Shared.Logic.HitVfxLogic)
local VfxBudget = require(script.Parent.VfxBudget)

local HitVfx = {}

local config = Config.Feel.HitVfx :: Logic.HitVfxConfig
local SPARKLE = "rbxasset://textures/particles/sparkles_main.dds"
local WHITE = Color3.new(1, 1, 1)
local HANDS = {
	RightHand = { "RightHand", "Right Arm" },
	LeftHand = { "LeftHand", "Left Arm" },
}

local function flash(victim: Model, glow: Color3, weight: Logic.Weight)
	local reducedMotion = VfxBudget.reducedMotion()
	local wantsWhite = VfxBudget.flashingLights() and not VfxBudget.reducedEffects() and not reducedMotion
	-- Only a white flash spends a place in the shared flash counter (so impact frames keep theirs otherwise).
	local mode =
		Logic.flashMode(wantsWhite, VfxBudget.reducedEffects(), wantsWhite and ImpactFrames.claimFlash(), reducedMotion)
	local options: VfxBudget.HighlightOptions = if mode == "white"
		then { priority = config.FlashPriority, outline = WHITE, fill = WHITE }
		else { priority = config.FlashPriority, outline = glow }
	VfxBudget.flash(victim, options, Logic.flashLife(weight, config))
end

local function emitter(color: Color3, attachment: Attachment, count: number)
	if count <= 0 then
		return
	end
	local speed = config.SparkSpeed
	local sparks = Instance.new("ParticleEmitter")
	sparks.Texture = SPARKLE
	sparks.Color = ColorSequence.new(color)
	sparks.LightEmission = 1
	sparks.LightInfluence = 0
	sparks.Lifetime = NumberRange.new(config.SparkLife * 0.6, config.SparkLife)
	sparks.Speed = NumberRange.new(speed[1], speed[2])
	sparks.Drag = 6
	sparks.SpreadAngle = Vector2.new(180, 180)
	sparks.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(1, 0) })
	sparks.Rate = 0
	sparks.Parent = attachment
	sparks:Emit(count)
end

local function sparks(position: Vector3, glow: Color3, weight: Logic.Weight)
	local life = config.SparkLife + 0.1
	if not VfxBudget.claim(life) then
		return -- the tier's concurrent-effect cap (or Reduced Effects at 0 slots) said no
	end
	local count, core = Logic.sparkCounts(weight, VfxBudget.reducedMotion(), config)
	local attachment = Instance.new("Attachment")
	attachment.Name = "LocalHitSparks"
	attachment.WorldPosition = position
	attachment.Parent = workspace.Terrain
	emitter(glow, attachment, VfxBudget.burst(count, 1))
	emitter(WHITE, attachment, VfxBudget.burst(core, 0))
	DebrisService:AddItem(attachment, life)
end

-- Gap 4: a plain block's few sparks, on the blocker's guard side (between them and the attacker), never behind.
local function guardSparks(victim: Model, attacker: Model?, glow: Color3)
	local root = victim.PrimaryPart or victim:FindFirstChild("HumanoidRootPart")
	if not root or not root:IsA("BasePart") then
		return
	end
	local from = root.Position
	local toward = if attacker then attacker:GetPivot().Position - from else Vector3.zero
	local look = root.CFrame.LookVector
	local ox, oz = Logic.guardSide(toward.X, toward.Z, look.X, look.Z, config)
	local life = config.SparkLife + 0.1
	if not VfxBudget.claim(life) then
		return
	end
	local attachment = Instance.new("Attachment")
	attachment.Name = "LocalGuardSparks"
	attachment.WorldPosition = from + Vector3.new(ox, 1, oz)
	attachment.Parent = workspace.Terrain
	emitter(
		glow:Lerp(WHITE, 0.5),
		attachment,
		VfxBudget.burst(Logic.guardSparkCount(VfxBudget.reducedMotion(), config), 1)
	)
	DebrisService:AddItem(attachment, life)
end

function HitVfx.onHit(
	victim: Model?,
	glow: Color3,
	weight: Logic.Weight,
	kind: number,
	position: Vector3,
	attacker: Model?
)
	if Logic.guardSparks(kind) then
		if victim then
			guardSparks(victim, attacker, glow)
		end
		return
	end
	if not Logic.lands(kind) then
		return
	end
	if victim then
		flash(victim, glow, weight)
	end
	sparks(position, glow, weight)
end

-- ───────── smear ─────────

local template = Instance.new("Trail")
template.Name = "LocalSmear"
template.FaceCamera = true
template.LightEmission = 0.6
template.LightInfluence = 0
template.MinLength = 0.05
template.Lifetime = config.SmearLife
template.WidthScale = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(1, 0) })
template.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(1, 1) })
template.Enabled = false

local function hand(model: Model, which: "RightHand" | "LeftHand"): BasePart?
	for _, name in HANDS[which] do
		local part = model:FindFirstChild(name)
		if part and part:IsA("BasePart") then
			return part
		end
	end
	return nil
end

local function anchors(part: BasePart): (Attachment, Attachment)
	local function get(name: string, y: number): Attachment
		local existing = part:FindFirstChild(name)
		if existing and existing:IsA("Attachment") then
			return existing
		end
		local made = Instance.new("Attachment")
		made.Name = name
		made.Position = Vector3.new(0, y, 0)
		made.Parent = part
		return made
	end
	local half = config.SmearWidth / 2
	return get("LocalSmear0", half), get("LocalSmear1", -half)
end

-- `stillCurrent` lets CombatFx drop the smear when a newer MoveFx replaced this swing before SmearOn.
function HitVfx.smear(
	model: Model,
	glow: Color3,
	chainIndex: number?,
	smearOn: number?,
	isLocal: boolean,
	stillCurrent: () -> boolean
)
	local delay, life = Logic.smearWindow(smearOn, config)
	if delay == nil then
		return
	end
	task.delay(delay, function()
		local prefs: Logic.SmearPrefs = {
			tier = VfxBudget.tier(),
			reducedEffects = VfxBudget.reducedEffects(),
			reducedMotion = VfxBudget.reducedMotion(),
			phone = VfxBudget.phone(),
			isLocal = isLocal,
		}
		if not stillCurrent() or not model.Parent or not Logic.smearAllowed(prefs) then
			return
		end
		local part = hand(model, Logic.smearHand(chainIndex))
		if not part or not VfxBudget.claim(life) then
			return
		end
		local a0, a1 = anchors(part)
		local effect = VfxBudget.acquire(template, part, life, a0, a1)
		if effect and effect:IsA("Trail") then
			effect.Color = ColorSequence.new(glow, WHITE)
		end
	end)
end

return HitVfx
