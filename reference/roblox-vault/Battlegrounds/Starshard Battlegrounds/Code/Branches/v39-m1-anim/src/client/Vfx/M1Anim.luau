--!strict
-- v39c (codex/v39-m1-anim): plays Claude's authored M1 clips (set v2) from their published Animation ids
-- (Config.Feel.M1Anim.Clips), loaded on the attacker's Animator and played over the move's own duration. Cosmetic,
-- client-only: the server's hit timing and validation never read it. With the flag off, a bad id, or any load /
-- play failure, play returns false and CombatFx keeps its pose path.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local M1AnimLogic = require(ReplicatedStorage.Shared.Logic.M1AnimLogic)
local Types = require(ReplicatedStorage.Shared.Data.Types)

local M1Anim = {}

local cfg = Config.Feel.M1Anim :: M1AnimLogic.AnimConfig

type Clip = { animation: Animation, length: number }
local clips: { [string]: Clip } = {}
local missing: { [string]: true } = {} -- tried and missing / failed, never retried
local tracks: { [Animator]: { [string]: AnimationTrack } } = setmetatable({} :: any, { __mode = "k" })
local playing: { [Model]: AnimationTrack } = setmetatable({} :: any, { __mode = "k" })

function M1Anim.active(): boolean
	return M1AnimLogic.active(cfg, workspace:GetAttribute(cfg.Attribute))
end

local function clip(name: string): Clip?
	if clips[name] or missing[name] then
		return clips[name]
	end
	missing[name] = true
	local ref = cfg.Clips[name]
	if not (ref and M1AnimLogic.validId(ref.id)) then
		warn(`[M1Anim] no valid published id for {name} in Config.Feel.M1Anim.Clips`)
		return nil
	end
	local animation = Instance.new("Animation")
	animation.Name = name
	animation.AnimationId = ref.id
	local entry = { animation = animation, length = ref.length }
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
