--!strict
-- Hit audio, client-only (Lead Dev's Codex hit-audio drop, R137; integrated on branch feel-integration, not main).
-- A snap, body thump and tail/debris layer at the impact, scaled by the server's HitFx.Weight (Light / Heavy /
-- Ender, R136); the tail waits for the hit-stop tier (40 / 90 / 140 ms). Cosmetic only: never touches combat
-- state, physics or remotes. Every SoundId in Config.Feel.Audio is a 0 placeholder, and a 0 layer is skipped
-- silently (no Part, no Sound, no voice), so this is a no-op until real ids are chosen.
--
--   HitAudio.play(position, weight, kind)  CombatFx calls it from Net.HitFx with data.Weight / data.Kind
--   Reduced Effects                        R139: owned by VfxBudget (Feel.setReducedEffects); HitAudio listens,
--                                          mutes the group and stops new sounds. Voice caps follow VfxBudget.tier().
local DebrisService = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")

local Config = require(ReplicatedStorage.Shared.Config)
local FeelLogic = require(ReplicatedStorage.Shared.Logic.FeelLogic)
local HitAudioLogic = require(ReplicatedStorage.Shared.Logic.HitAudioLogic)
local VfxBudget = require(script.Parent.VfxBudget)

local HitAudio = {}
local feel = Config.Feel :: FeelLogic.FeelConfig
local audio = Config.Feel.Audio :: HitAudioLogic.AudioConfig

local activeVoices = 0
local random = Random.new()
local group: SoundGroup? = nil

local function roll(): number
	return random:NextNumber()
end

local function soundGroup(): SoundGroup
	local existing = group
	if existing and existing.Parent then
		return existing
	end
	local made = Instance.new("SoundGroup")
	made.Name = "StarshardHitSfx"
	made.Volume = if VfxBudget.reducedEffects() then 0 else 1
	made.Parent = SoundService
	group = made
	return made
end

-- A voice is held for its planned life and then released exactly once, whether the Sound ended, was destroyed
-- early or never played (the drop released on Ended only, which never fires for a Sound Debris removes first).
local function holdVoice(life: number)
	activeVoices += 1
	task.delay(life, function()
		activeVoices = math.max(0, activeVoices - 1)
	end)
end

VfxBudget.onChanged(function(enabled: boolean)
	local existing = group
	if existing and existing.Parent then
		existing.Volume = if enabled then 0 else 1
	end
end)

function HitAudio.activeVoices(): number
	return activeVoices
end

function HitAudio.play(position: Vector3, weight: FeelLogic.Weight, kind: number)
	if VfxBudget.reducedEffects() then
		return
	end
	local voices = HitAudioLogic.plan(weight, kind, activeVoices, VfxBudget.tier(), roll, audio, feel)
	if #voices == 0 then
		return -- placeholders (id 0) or the voice cap: silently nothing
	end
	local longest = 0
	for _, voice in voices do
		longest = math.max(longest, voice.life)
	end
	local emitter = Instance.new("Part")
	emitter.Name = "LocalHitAudio"
	emitter.Anchored = true
	emitter.CanCollide = false
	emitter.CanTouch = false
	emitter.CanQuery = false
	emitter.CastShadow = false
	emitter.Transparency = 1
	emitter.Size = Vector3.new(0.1, 0.1, 0.1)
	emitter.CFrame = CFrame.new(position)
	emitter.Parent = workspace
	DebrisService:AddItem(emitter, longest + 0.1)
	local targetGroup = soundGroup()
	for _, voice in voices do
		local sound = Instance.new("Sound")
		sound.Name = voice.name
		sound.SoundId = `rbxassetid://{voice.id}`
		sound.Volume = voice.volume
		sound.PlaybackSpeed = voice.pitch
		sound.RollOffMinDistance = audio.RollOffMin
		sound.RollOffMaxDistance = audio.RollOffMax
		sound.SoundGroup = targetGroup
		sound.Parent = emitter
		holdVoice(voice.life)
		DebrisService:AddItem(sound, voice.life)
		if voice.delay > 0 then
			task.delay(voice.delay, function()
				if sound.Parent and not VfxBudget.reducedEffects() then
					sound:Play()
				end
			end)
		else
			sound:Play()
		end
	end
end

return HitAudio
