--!strict
-- v39b (codex/v39-m1-anim), LOCAL REVIEW ONLY: plays Claude's authored M1 clips in Studio. Each KeyframeSequence in
-- ReplicatedStorage.StudioAnims.<Config.Feel.M1Anim.Set> gets a temporary id from
-- KeyframeSequenceProvider:RegisterKeyframeSequence (Studio-only content, local to this client), loaded on the
-- attacker's Animator and played over the move's own duration. Outside Studio, with the flag off, or on any
-- failure, play returns false and CombatFx keeps its pose path. Nothing here is uploaded or published.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local M1AnimLogic = require(ReplicatedStorage.Shared.Logic.M1AnimLogic)
local Types = require(ReplicatedStorage.Shared.Data.Types)

local M1Anim = {}

local cfg = Config.Feel.M1Anim :: M1AnimLogic.AnimConfig
local isStudio = RunService:IsStudio()

type Clip = { animation: Animation, length: number }
local clips: { [string]: Clip } = {}
local missing: { [string]: true } = {} -- tried and missing / failed, never retried
local tracks: { [Animator]: { [string]: AnimationTrack } } = setmetatable({} :: any, { __mode = "k" })
local playing: { [Model]: AnimationTrack } = setmetatable({} :: any, { __mode = "k" })

-- A clip has no procedural pose entry. Check interruption separately, before simulation.
RunService.Stepped:Connect(function()
	for model in playing do
		local humanoid = model:FindFirstChildOfClass("Humanoid")
		if not model.Parent or not humanoid or humanoid.Health <= 0
			or model:GetAttribute("Ragdolled") == true or model:GetAttribute("Stunned") == true then
			M1Anim.stop(model)
		end
	end
end)

function M1Anim.active(): boolean
	return M1AnimLogic.active(cfg, isStudio, if isStudio then workspace:GetAttribute(cfg.Attribute) else nil)
end

local function clip(name: string): Clip?
	if clips[name] or missing[name] then
		return clips[name]
	end
	missing[name] = true
	local root = ReplicatedStorage:FindFirstChild("StudioAnims")
	local set = if root then root:FindFirstChild(cfg.Set) else nil
	local sequence = if set then set:FindFirstChild(name) else nil
	if not (sequence and sequence:IsA("KeyframeSequence")) then
		warn(`[M1Anim] clip {name} not found in ReplicatedStorage.StudioAnims.{cfg.Set}`)
		return nil
	end
	local ok, id = pcall(function()
		return game:GetService("KeyframeSequenceProvider"):RegisterKeyframeSequence(sequence)
	end)
	if not ok or type(id) ~= "string" then
		warn(`[M1Anim] RegisterKeyframeSequence failed for {name}: {id}`)
		return nil
	end
	local length = 0
	for _, keyframe in sequence:GetKeyframes() do
		length = math.max(length, (keyframe :: Keyframe).Time)
	end
	local animation = Instance.new("Animation")
	animation.Name = name
	animation.AnimationId = id
	local entry = { animation = animation, length = length }
	missing[name] = nil
	clips[name] = entry
	return entry
end

local function track(model: Model, name: string, entry: Clip): AnimationTrack?
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	local animator = if humanoid then humanoid:FindFirstChildOfClass("Animator") else nil
	if not animator then
		return nil
	end
	local byName = tracks[animator]
	if not byName then
		byName = {}
		tracks[animator] = byName
	end
	local loaded = byName[name]
	if not loaded then
		local ok, result = pcall(function()
			return animator:LoadAnimation(entry.animation)
		end)
		if not ok then
			warn(`[M1Anim] LoadAnimation failed for {name}: {result}`)
			return nil
		end
		loaded = result
		byName[name] = result
	end
	return loaded
end

-- Stop this model's clip (a non-M1 pose, a limp or a dash took over).
function M1Anim.stop(model: Model)
	local current = playing[model]
	if current then
		playing[model] = nil
		current:Stop(cfg.FadeOut)
	end
end

-- Start the clip for this M1 move on this model; true when a clip is now playing (the caller skips its pose).
function M1Anim.play(model: Model, hero: Types.Hero, move: Types.Move): boolean
	if not M1Anim.active() then
		return false
	end
	local name = M1AnimLogic.clipFor(hero, move)
	local entry = if name then clip(name) else nil
	local loaded = if name and entry then track(model, name, entry) else nil
	if not (name and entry and loaded) then
		return false
	end
	local current = playing[model]
	if current and current ~= loaded then
		current:Stop(cfg.FadeIn)
	end
	local speed = M1AnimLogic.speed(entry.length, move.duration)
	local ok = pcall(function()
		loaded:Play(cfg.FadeIn, 1, speed)
	end)
	if not ok then
		return false
	end
	playing[model] = loaded
	return true
end

-- True while this model's clip plays (CombatFx then keeps the stance layer off it).
function M1Anim.isPlaying(model: Model): boolean
	local current = playing[model]
	if current and not current.IsPlaying then
		playing[model] = nil
		return false
	end
	return current ~= nil
end

return M1Anim
