--!strict
-- Author: Lead Dev's Codex, R430 port over the refreshed published-ID v39 delivery.
-- Cosmetic only. Loading never waits in attack dispatch and never queues a late Play.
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
type Cache = {
	model: Model, humanoid: Humanoid, animator: Animator, dead: boolean,
	ready: { [string]: AnimationTrack }, attempted: { [string]: boolean },
}
local clips: { [string]: Clip } = {}
local preloadState: { [string]: string } = {}
local tracks: { [Animator]: Cache } = setmetatable({} :: any, { __mode = "k" })
local owners: { [Model]: Animator } = setmetatable({} :: any, { __mode = "k" })
local playing: { [Model]: AnimationTrack } = setmetatable({} :: any, { __mode = "k" })
local started = false

function M1Anim.active(): boolean
	return M1AnimLogic.active(cfg, workspace:GetAttribute(cfg.Attribute))
end

local function valid(cache: Cache): boolean
	return not cache.dead and cache.model.Parent ~= nil
		and cache.humanoid.Parent == cache.model and cache.humanoid.Health > 0
		and cache.animator.Parent == cache.humanoid and tracks[cache.animator] == cache
end

function M1Anim.stop(model: Model)
	local current = playing[model]
	playing[model] = nil
	if current then pcall(function() current:Stop(cfg.FadeOut) end) end
end

local function retire(cache: Cache)
	cache.dead = true -- invalidate every asynchronous completion before stopping/destroying tracks
	M1Anim.stop(cache.model)
	for _, loaded in cache.ready do pcall(function() loaded:Destroy() end) end
	cache.ready = {}
	tracks[cache.animator] = nil
	if owners[cache.model] == cache.animator then owners[cache.model] = nil end
end

local function preload(name: string)
	if preloadState[name] then return end
	local ref = cfg.Clips[name]
	if not (ref and M1AnimLogic.validId(ref.id)) then
		preloadState[name] = "failed"
		warn(`[M1Anim] no valid published id for {name}`)
		return
	end
	local animation = Instance.new("Animation")
	animation.Name, animation.AnimationId = name, ref.id
	clips[name] = { animation = animation, length = ref.length }
	preloadState[name] = "pending"
	task.spawn(function()
		local fetched = false
		local ok = pcall(function()
			ContentProvider:PreloadAsync({ animation }, function(_, status)
				fetched = status == Enum.AssetFetchStatus.Success
			end)
		end)
		preloadState[name] = if ok and fetched then "ready" else "failed"
		if preloadState[name] == "failed" then warn(`[M1Anim] preload failed for {name}; pose fallback`) end
	end)
end

-- Idempotent per Animator. The only load/wait path is inside spawned warm-up tasks.
function M1Anim.prepare(model: Model)
	if not M1Anim.active() or model.Parent == nil then return end
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	local animator = if humanoid then humanoid:FindFirstChildOfClass("Animator") else nil
	if not humanoid or not animator or humanoid.Health <= 0 then return end
	local old = owners[model]
	if old and old ~= animator then
		local previous = tracks[old]
		if previous then retire(previous) end
	end
	local cache = tracks[animator]
	if not cache then
		cache = { model = model, humanoid = humanoid, animator = animator, dead = false,
			ready = {}, attempted = {} }
		tracks[animator] = cache
		owners[model] = animator
	end
	local current: Cache = cache
	for name in cfg.Clips do
		if current.attempted[name] then continue end
		current.attempted[name] = true
		preload(name)
		task.spawn(function()
			local deadline = os.clock() + 8
			while preloadState[name] == "pending" and valid(current) and os.clock() < deadline do
				task.wait(0.05)
			end
			local entry = clips[name]
			if not valid(current) or preloadState[name] ~= "ready" or not entry then return end
			local ok, loaded = pcall(function() return animator:LoadAnimation(entry.animation) end)
			if not ok then warn(`[M1Anim] LoadAnimation failed for {name}`); return end
			local readyBy = os.clock() + 2
			while loaded.Length <= 0 and valid(current) and os.clock() < readyBy do task.wait(0.05) end
			if not valid(current) or loaded.Length <= 0 then
				pcall(function() loaded:Destroy() end)
				return
			end
			current.ready[name] = loaded -- readiness only: never Play from a warm-up completion
		end)
	end
end

-- True only when an already-ready clip started now. Cold/denied/failed assets use existing pose fallback.
function M1Anim.play(model: Model, hero: Types.Hero, move: Types.Move): boolean
	if not M1Anim.active() or model:GetAttribute("Ragdolled") == true or model:GetAttribute("Stunned") == true then
		return false
	end
	M1Anim.prepare(model)
	local animator = owners[model]
	local cache = if animator then tracks[animator] else nil
	local name = M1AnimLogic.clipFor(hero, move)
	local entry = if name then clips[name] else nil
	local loaded = if name and cache then cache.ready[name] else nil
	if not (cache and valid(cache) and name and entry and loaded and loaded.Length > 0) then return false end
	local current = playing[model]
	if current and current ~= loaded then current:Stop(cfg.FadeIn) end
	local ok = pcall(function() loaded:Play(cfg.FadeIn, 1, M1AnimLogic.speed(entry.length, move.duration)) end)
	if not ok then
		cache.ready[name] = nil
		M1Anim.stop(model)
		pcall(function() loaded:Destroy() end)
		return false
	end
	playing[model] = loaded
	return true
end

function M1Anim.isPlaying(model: Model): boolean
	local current = playing[model]
	if current and not current.IsPlaying then playing[model] = nil; return false end
	return current ~= nil
end

function M1Anim.start()
	if started then return end
	started = true
	RunService.Stepped:Connect(function()
		for _, cache in tracks do
			if not valid(cache) then retire(cache) end
		end
		for model in playing do
			if not M1Anim.active() or model:GetAttribute("Ragdolled") == true or model:GetAttribute("Stunned") == true then
				M1Anim.stop(model)
			end
		end
	end)
	local function discovered(instance: Instance)
		if not instance:IsA("Animator") then return end
		local humanoid = instance.Parent
		local model = if humanoid then humanoid.Parent else nil
		if model and model:IsA("Model") then M1Anim.prepare(model) end
	end
	workspace.DescendantAdded:Connect(discovered)
	for _, instance in workspace:GetDescendants() do discovered(instance) end
	Players.LocalPlayer.CharacterRemoving:Connect(function(model)
		local animator = owners[model]
		local cache = if animator then tracks[animator] else nil
		if cache then retire(cache) else M1Anim.stop(model) end
	end)
end

return M1Anim
