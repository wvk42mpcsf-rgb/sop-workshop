--!strict
-- v39c/v39d/v39h (codex/v39-m1-anim, codex/v39d-m1v3-neon, codex/v39h-v3-live): plays Claude's authored M1 clips
-- from their published Animation ids (Config.Feel.M1Anim.Clips; set v3 since v39h, the v39d Studio-only review
-- route is gone). Loaded on the attacker's Animator and played over the move's own duration. Cosmetic, client-only:
-- the server's hit timing and validation never read it. With the flag off, a bad id, or any load / play failure,
-- play returns false and CombatFx keeps its pose path. v39d: start() preloads the published clips and primes every
-- character's tracks at spawn, so the first swing of a session is not still loading.
local ContentProvider = game:GetService("ContentProvider")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local M1AnimLogic = require(ReplicatedStorage.Shared.Logic.M1AnimLogic)
local Types = require(ReplicatedStorage.Shared.Data.Types)

local M1Anim = {}

local cfg = Config.Feel.M1Anim :: M1AnimLogic.AnimConfig

type Clip = { animation: Animation, length: number }
local clips: { [string]: Clip } = {} -- "<set>/<name>" -> clip
local missing: { [string]: true } = {} -- tried and missing / failed, never retried
local tracks: { [Animator]: { [string]: AnimationTrack } } = setmetatable({} :: any, { __mode = "k" })
local playing: { [Model]: AnimationTrack } = setmetatable({} :: any, { __mode = "k" })
-- R434 (Lead Dev's Codex): ownership is the Animator used by Play, not the track's Parent.
local playingAnimator: { [Model]: Animator } = setmetatable({} :: any, { __mode = "k" })

function M1Anim.active(): boolean
	return M1AnimLogic.active(cfg, workspace:GetAttribute(cfg.Attribute))
end

local function published(name: string): Clip?
	local ref = cfg.Clips[name]
	if not (ref and M1AnimLogic.validId(ref.id)) then
		warn(`[M1Anim] no valid published id for {name} in Config.Feel.M1Anim.Clips`)
		return nil
	end
	local animation = Instance.new("Animation")
	animation.Name = name
	animation.AnimationId = ref.id
	return { animation = animation, length = ref.length }
end

local function clip(set: string, name: string): Clip?
	local key = `{set}/{name}`
	if clips[key] or missing[key] then
		return clips[key]
	end
	missing[key] = true
	local entry = published(name)
	if entry then
		missing[key] = nil
		clips[key] = entry
	end
	return entry
end

-- R430: a clip never starts (and a playing one stops) on a dead, stunned, ragdolled or removed rig.
local function usable(model: Model): boolean
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	return model.Parent ~= nil
		and humanoid ~= nil
		and humanoid.Health > 0
		and model:GetAttribute("Ragdolled") ~= true
		and model:GetAttribute("Stunned") ~= true
end

local function animatorOf(model: Model): Animator?
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	return if humanoid then humanoid:FindFirstChildOfClass("Animator") else nil
end

local function ownsPlaying(model: Model): boolean
	local owner: Animator? = playingAnimator[model]
	local selected = animatorOf(model)
	return owner ~= nil and selected ~= nil and owner:IsDescendantOf(model) and rawequal(selected, owner)
end

local function track(animator: Animator, key: string, entry: Clip): AnimationTrack?
	local byKey = tracks[animator]
	if not byKey then
		byKey = {}
		tracks[animator] = byKey
	end
	local loaded = byKey[key]
	if not loaded then
		local ok, result = pcall(function()
			return animator:LoadAnimation(entry.animation)
		end)
		if not ok then
			warn(`[M1Anim] LoadAnimation failed for {key}: {result}`)
			return nil
		end
		loaded = result
		byKey[key] = result
	end
	return loaded
end

local function allNames(): { string }
	local names = table.clone(M1AnimLogic.CHAIN)
	table.insert(names, M1AnimLogic.LAUNCHER)
	table.insert(names, M1AnimLogic.SLAM)
	return names
end

-- Load the published set's six tracks on a character's Animator now (spawn), not on its first swing.
local function prime(character: Model)
	local humanoid = character:WaitForChild("Humanoid", 10)
	local animator = if humanoid then humanoid:WaitForChild("Animator", 10) else nil
	if not (animator and animator:IsA("Animator")) then
		return
	end
	local set = cfg.Set
	for _, name in allNames() do
		local entry = clip(set, name)
		if entry then
			track(animator, `{set}/{name}`, entry)
		end
	end
end

local function watch(player: Player)
	player.CharacterAdded:Connect(function(character)
		task.spawn(prime, character)
	end)
	if player.Character then
		task.spawn(prime, player.Character)
	end
end

-- v39d: fetch the published clips once at boot (ContentProvider:PreloadAsync yields, so on its own thread) and
-- prime each character's tracks at spawn.
function M1Anim.start()
	local animations: { Instance } = {}
	for _, name in allNames() do
		local entry = clip(cfg.Set, name)
		if entry then
			table.insert(animations, entry.animation)
		end
	end
	task.spawn(function()
		local ok, err = pcall(function()
			ContentProvider:PreloadAsync(animations)
		end)
		if not ok then
			warn(`[M1Anim] PreloadAsync failed: {err}`)
		end
	end)
	-- R423 (Lead Dev's Codex): a clip has no procedural pose entry, so death, stun, ragdoll or a removed rig stops it
	-- here, before simulation (the server-set Stunned / Ragdolled attributes).
	RunService.Stepped:Connect(function()
		for model in playing do
			-- R430: also an Animator replaced under a live rig (the old track is no longer this model's)
			if not usable(model) or not ownsPlaying(model) then
				M1Anim.stop(model)
			end
		end
	end)
	Players.PlayerAdded:Connect(watch)
	for _, player in Players:GetPlayers() do
		watch(player)
	end
	-- R430: warm every other rig too (the Standing Dummy, observed NPCs) as its Animator appears.
	local function discovered(instance: Instance)
		local model = if instance:IsA("Animator") and instance.Parent then instance.Parent.Parent else nil
		if model and model:IsA("Model") and not Players:GetPlayerFromCharacter(model) then
			task.spawn(prime, model)
		end
	end
	workspace.DescendantAdded:Connect(discovered)
	for _, instance in workspace:GetDescendants() do
		discovered(instance)
	end
end

-- Stop this model's clip (a non-M1 pose, a limp or a dash took over).
function M1Anim.stop(model: Model)
	local current = playing[model]
	playing[model] = nil
	playingAnimator[model] = nil
	if current then
		pcall(function()
			current:Stop(cfg.FadeOut) -- a destroyed rig's track may already be gone
		end)
	end
end

-- Start the clip for this M1 move on this model; true when a clip is now playing (the caller skips its pose).
function M1Anim.play(model: Model, hero: Types.Hero, move: Types.Move): boolean
	if not M1Anim.active() or not usable(model) then
		return false
	end
	local name = M1AnimLogic.clipFor(hero, move)
	local set = cfg.Set
	local entry = if name then clip(set, name) else nil
	local animator = animatorOf(model)
	local loaded = if name and entry and animator then track(animator, `{set}/{name}`, entry) else nil
	-- R430 (Lead Dev's Codex loader port): play only a READY track. AnimationTrack.Length stays 0 until the asset has
	-- loaded, so a cold clip returns false now and CombatFx keeps its pose path; the prime / warm-up below fills the
	-- cache and nothing is ever played late from a completion.
	if not (name and entry and animator and loaded and loaded.Length > 0) then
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
	playingAnimator[model] = animator
	return true
end

-- True while this model's clip plays (CombatFx then keeps the stance layer off it).
function M1Anim.isPlaying(model: Model): boolean
	local current = playing[model]
	if current and (not usable(model) or not ownsPlaying(model)) then
		M1Anim.stop(model)
		return false
	end
	if not current or not current.IsPlaying then
		playing[model] = nil
		playingAnimator[model] = nil
		return false
	end
	return true
end

return M1Anim
