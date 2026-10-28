--!strict
-- One signature "wow" per starter (Combat Feel Spec v40 §3; Lead Dev's playtest 2026-10-25 asked for powers that feel
-- less stiff). Client-only and cosmetic, driven by the HitFx the server already sends (Move id + Hit index), drawn
-- with NeonImpact styles (R415) so it shares that module's budget, Reduced Effects / Motion and tier rules.
--   Shieldwright  Ricochet ring   every Ricochet Buckler hit / bounce: a gold Heavy ring + a metal ting
--   Cinderstreak  Comet impact    Comet Dive / Meteor Drop landing: Slam style in ember + a 0.08 s warm grade
--   Rubblefist    Quake line      Ground Pound / Meteor Stomp: 3 Slam pieces marching forward, 3 studs apart
--   Prismshade    Cage shatter    Glass Cage / Glass Shatter: when the trap ends, 8 glow glass shards burst out
--   HeroWow.onHit(data)   CombatFx's Net.HitFx handler, after NeonImpact (landed hits only: data.Kind == 0)
local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local HeroLook = require(ReplicatedStorage.Shared.Visual.HeroLook)
local HeroRegistry = require(ReplicatedStorage.Shared.Data.HeroRegistry)
local NeonImpact = require(script.Parent.NeonImpact)
local VfxBudget = require(script.Parent.VfxBudget)

local HeroWow = {}

local TING = 9119072660 -- Shield HeroTone (metal), Pro Sound Effects library
local GLASS = 9119913393 -- GuardBreak glass, Pro Sound Effects library
local CAGE_TIME = 1.5 -- Prism Glass Cage's stun (Prism.luau); Glass Shatter uses its own 0.8
local SHATTER_TIME = 0.8

export type HitData = {
	Victim: Instance?,
	Attacker: Instance?,
	Position: Vector3,
	Kind: number,
	Move: string?,
	Hit: number,
}

local function sound(id: number, at: Vector3, volume: number, pitch: number)
	local attachment = Instance.new("Attachment")
	attachment.WorldPosition = at
	attachment.Parent = workspace.Terrain
	local s = Instance.new("Sound")
	s.SoundId = `rbxassetid://{id}`
	s.Volume = volume
	s.PlaybackSpeed = pitch
	s.RollOffMaxDistance = 120
	s.Parent = attachment
	s:Play()
	Debris:AddItem(attachment, 3)
end

local function rootOf(model: Instance?): BasePart?
	if not model or not model:IsA("Model") then
		return nil
	end
	local root = model:FindFirstChild("HumanoidRootPart")
	return if root and root:IsA("BasePart") then root else nil
end

-- The victim's floor height (root Y minus hip height and half the root), like CombatFx does for NeonImpact.
local function footY(model: Instance?, fallback: number): number
	local root = rootOf(model)
	local humanoid = model and model:FindFirstChildOfClass("Humanoid")
	if not (root and humanoid) then
		return fallback
	end
	return root.Position.Y - humanoid.HipHeight - root.Size.Y / 2
end

local function glowOf(attacker: Instance?): Color3
	local id = attacker and attacker:GetAttribute("HeroId")
	local hero = if typeof(id) == "string" then HeroRegistry.get(id) else nil
	return if hero then HeroLook.paletteColor(hero, "glow") else Color3.new(1, 1, 1)
end

local function facing(data: HitData): Vector3
	local from = rootOf(data.Attacker)
	local d = if from then data.Position - from.Position else Vector3.new(0, 0, -1)
	local flat = Vector3.new(d.X, 0, d.Z)
	return if flat.Magnitude > 1e-3 then flat.Unit else Vector3.new(0, 0, -1)
end

-- Shieldwright: every buckler hit (throw and both bounces) rings gold, and the metal ting climbs in pitch.
local function ricochet(data: HitData, glow: Color3)
	NeonImpact.play("Heavy", data.Position, facing(data), footY(data.Victim, data.Position.Y - 3), glow)
	sound(TING, data.Position, 0.45, 1 + 0.08 * math.max(0, data.Hit - 1))
end

-- Cinderstreak: the dive lands as a Slam in ember, with a short warm grade on screen.
local function comet(data: HitData, glow: Color3)
	NeonImpact.play("Slam", data.Position, facing(data), footY(data.Victim, data.Position.Y - 3), glow)
	if VfxBudget.reducedEffects() or VfxBudget.reducedMotion() then
		return
	end
	local grade = VfxBudget.gradeEffect(true)
	-- The grade is shared with ImpactFrames: only borrow it when it is idle (white, no brightness), never mid-frame.
	if grade and grade.TintColor == Color3.new(1, 1, 1) and grade.Brightness == 0 then
		grade.TintColor = Color3.fromRGB(255, 226, 196)
		grade.Brightness = 0.05
		local back = TweenService:Create(grade, TweenInfo.new(0.08), { TintColor = Color3.new(1, 1, 1), Brightness = 0 })
		task.delay(0.04, function()
			back:Play()
		end)
	end
end

-- Rubblefist: a quake line of three Slam pieces marching away from him, 3 studs apart, 0.05 s apart.
local function quake(data: HitData, glow: Color3)
	local attacker = rootOf(data.Attacker)
	if not attacker then
		return
	end
	local dir = facing(data)
	local floor = footY(data.Attacker, attacker.Position.Y - 3)
	for step = 1, 3 do
		task.delay((step - 1) * 0.05, function()
			local at = Vector3.new(attacker.Position.X, floor + 0.5, attacker.Position.Z) + dir * (3 * step)
			NeonImpact.play("Slam", at, dir, floor, glow)
		end)
	end
end

-- Prismshade: when the trap ends, the glass bursts: 8 glow shards fly out and fade, with the glass crash.
local function shatter(data: HitData, glow: Color3, after: number)
	task.delay(after, function()
		local root = rootOf(data.Victim)
		local center = if root then root.Position else data.Position
		sound(GLASS, center, 0.5, 1.15)
		if VfxBudget.reducedEffects() or not VfxBudget.claim(0.4) then
			return
		end
		for index = 1, 8 do
			local angle = index * math.pi * 2 / 8
			local out = Vector3.new(math.cos(angle), 0.35, math.sin(angle)).Unit
			local shard = Instance.new("Part")
			shard.Name = "PrismShard"
			shard.Anchored = true
			shard.CanCollide = false
			shard.CanQuery = false
			shard.CanTouch = false
			shard.CastShadow = false
			shard.Material = Enum.Material.Glass
			shard.Color = glow
			shard.Transparency = 0.35
			shard.Size = Vector3.new(0.3, 1.4, 0.8)
			shard.CFrame = CFrame.lookAt(center + out * 1.5, center + out * 3) * CFrame.Angles(0, 0, angle)
			shard.Parent = workspace.Terrain
			TweenService:Create(shard, TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
				CFrame = shard.CFrame + out * 5,
				Transparency = 1,
			}):Play()
			Debris:AddItem(shard, 0.35)
		end
	end)
end

local HANDLERS: { [string]: (HitData, Color3) -> () } = {
	["Shield.RicochetBuckler"] = ricochet,
	["Ember.CometDive"] = comet,
	["Ember.MeteorDrop"] = comet, -- playtest-fixes §5 air variant
	["Stone.GroundPound"] = quake,
	["Stone.MeteorStomp"] = quake, -- §5 air variant
	["Prism.GlassCage"] = function(data, glow)
		shatter(data, glow, CAGE_TIME)
	end,
	["Prism.GlassShatter"] = function(data, glow) -- §5 close variant
		shatter(data, glow, SHATTER_TIME)
	end,
}

function HeroWow.onHit(data: HitData)
	if data.Kind ~= 0 or not data.Move then
		return -- landed hits only (blocked / parried / countered keep their own look)
	end
	local handler = HANDLERS[data.Move :: string]
	if handler then
		handler(data, glowOf(data.Attacker))
	end
end

return HeroWow
