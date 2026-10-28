--!strict
-- R472 (Claude, 2026-10-24): plays AnimationLibrary clips on a character's Animator. Client-only and cosmetic (the
-- server's hit timing never depends on it). Tracks are loaded once per Animator and cached; the cache clears when
-- the model leaves the DataModel. Returns false when a clip isn't available (flag off or id 0) so the caller keeps
-- its procedural pose.
--
--   AnimPlayer.play(model, name, speed?) -> boolean
--   AnimPlayer.stop(model, name, fade?)
--   AnimPlayer.freeze(model, frozen)        hit-stop: AdjustSpeed(0) on every playing clip, then back
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Library = require(ReplicatedStorage.Shared.Data.AnimationLibrary)

local AnimPlayer = {}

type Entry = { tracks: { [string]: AnimationTrack }, speeds: { [AnimationTrack]: number } }
local cache: { [Animator]: Entry } = {}

local function animatorOf(model: Model): Animator?
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	local controller = humanoid or model:FindFirstChildOfClass("AnimationController")
	return if controller then controller:FindFirstChildOfClass("Animator") else nil
end

local function entryFor(animator: Animator): Entry
	local entry = cache[animator]
	if not entry then
		local made: Entry = { tracks = {}, speeds = {} }
		entry = made
		cache[animator] = made
		animator.AncestryChanged:Connect(function(_, parent)
			if parent == nil then
				cache[animator] = nil
			end
		end)
	end
	return entry :: Entry
end

local function track(animator: Animator, name: string): AnimationTrack?
	local entry = entryFor(animator)
	local existing = entry.tracks[name]
	if existing then
		return existing
	end
	local clip = Library.Clips[name]
	if not clip or clip.id <= 0 then
		return nil
	end
	local animation = Instance.new("Animation")
	animation.AnimationId = `rbxassetid://{clip.id}`
	local ok, loaded = pcall(function()
		return animator:LoadAnimation(animation)
	end)
	if not ok or not loaded then
		return nil
	end
	loaded.Priority = (Enum.AnimationPriority :: any)[clip.priority]
	loaded.Looped = clip.looped
	entry.tracks[name] = loaded
	return loaded
end

function AnimPlayer.play(model: Model, name: string, speed: number?): boolean
	if not Library.available(name) then
		return false
	end
	local animator = animatorOf(model)
	local t = if animator then track(animator, name) else nil
	if not t or not animator then
		return false
	end
	local s = speed or 1
	entryFor(animator).speeds[t] = s
	t:Play(0.05, 1, s)
	return true
end

function AnimPlayer.stop(model: Model, name: string, fade: number?)
	local animator = animatorOf(model)
	local entry = if animator then cache[animator] else nil
	local t = if entry then entry.tracks[name] else nil
	if t and t.IsPlaying then
		t:Stop(fade or 0.1)
	end
end

function AnimPlayer.freeze(model: Model, frozen: boolean)
	local animator = animatorOf(model)
	local entry = if animator then cache[animator] else nil
	if not entry then
		return
	end
	for _, t in entry.tracks do
		if t.IsPlaying then
			t:AdjustSpeed(if frozen then 0 else (entry.speeds[t] or 1))
		end
	end
end

return AnimPlayer
