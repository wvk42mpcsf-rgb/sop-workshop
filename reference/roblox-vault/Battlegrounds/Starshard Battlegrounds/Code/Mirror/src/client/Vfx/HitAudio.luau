--!strict
-- Hit audio, client-only (Lead Dev's Codex hit-audio drop, R137; integrated on branch feel-integration, not main).
-- A snap, body thump and tail/debris layer at the impact, scaled by the server's HitFx.Weight (Light / Heavy /
-- Ender, R136); the tail waits for the hit-stop tier (40 / 90 / 140 ms). Cosmetic only: never touches combat
-- state, physics or remotes. R212 (hit-audio branch): the three layers and the §2f cues carry verified free
-- Roblox licensed-catalog ids; any slot still 0 (Config.Feel.Audio.PendingIds) is skipped silently (no Part, no
-- Sound, no voice).
--
--   HitAudio.play(position, weight, kind)  CombatFx calls it from Net.HitFx with data.Weight / data.Kind
--   HitAudio.cues(position, heroId, weight, kind, thud)  the attacker's hero tone + ground thud, after play()
--   HitAudio.event(position, name)         R345: Uppercut / GuardBreak / Ragdoll / BreakFree / Surge (0 = silent)
--   HitAudio.whoosh(position, weight)      the swing whoosh at SmearOn (CombatFx times it from the move data)
--   HitAudio.holdVoice(life) / activeVoices()  gap 10: Vfx/MoveAudio's short sounds share this MaxVoices pool
--   Reduced Effects                        R142 (R171 follow-up): visual only, so it never mutes hit audio. The
--                                          voice cap still follows the quality tier (VfxBudget.tier()).
local DebrisService = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local FeelLogic = require(ReplicatedStorage.Shared.Logic.FeelLogic)
local HitAudioLogic = require(ReplicatedStorage.Shared.Logic.HitAudioLogic)
local AudioBus = require(script.Parent.AudioBus)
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
	made.Volume = 1
	made.Parent = AudioBus.sfx() -- gap 10: under the SFX slider's parent bus (this group stays 1)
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
HitAudio.holdVoice = holdVoice -- gap 10: movement sounds share this one MaxVoices pool
HitAudio.group = soundGroup -- gap 10: the ducking side-chain source

function HitAudio.activeVoices(): number
	return activeVoices
end

local function playVoices(position: Vector3, voices: { HitAudioLogic.Voice }, onThud: (() -> ())?, pitchScale: number?)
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
		sound.PlaybackSpeed = voice.pitch * (pitchScale or 1) -- graphics-r1: combo pitch rise (FeelLogic.comboPitch)
		sound.RollOffMinDistance = audio.RollOffMin
		sound.RollOffMaxDistance = audio.RollOffMax
		sound.SoundGroup = targetGroup
		sound.Parent = emitter
		holdVoice(voice.life)
		DebrisService:AddItem(sound, voice.life)
		-- R232: the land fallback hears about a GroundThud only when it really starts (admitted, at its tail delay)
		local thudCallback = if onThud and voice == HitAudioLogic.admittedThud(voices) then onThud else nil
		if voice.delay > 0 then
			task.delay(voice.delay, function()
				if sound.Parent then
					sound:Play()
					if thudCallback then
						thudCallback()
					end
				end
			end)
		else
			sound:Play()
			if thudCallback then
				thudCallback()
			end
		end
	end
end

function HitAudio.play(position: Vector3, weight: FeelLogic.Weight, kind: number, combo: number?)
	playVoices(
		position,
		HitAudioLogic.plan(weight, kind, activeVoices, VfxBudget.tier(), roll, audio, feel),
		nil,
		FeelLogic.comboPitch(combo, Config.Feel :: FeelLogic.FeelConfig)
	)
end

function HitAudio.cues(
	position: Vector3,
	heroId: string?,
	weight: FeelLogic.Weight,
	kind: number,
	thud: boolean,
	onThud: (() -> ())? -- R232: called when the admitted GroundThud actually plays (never for a denied one)
)
	playVoices(
		position,
		HitAudioLogic.hitCues(heroId, weight, kind, thud, activeVoices, VfxBudget.tier(), roll, audio, feel),
		onThud
	)
end

-- R345: a one-shot event cue (Uppercut / GuardBreak / Ragdoll / BreakFree / Surge). A pending (0) slot makes
-- nothing: eventCue returns nil before any Part, Sound or voice exists.
function HitAudio.event(position: Vector3, name: string)
	local voice = HitAudioLogic.eventCue(name, activeVoices, VfxBudget.tier(), roll, audio)
	if voice then
		playVoices(position, { voice })
	end
end

function HitAudio.whoosh(position: Vector3, weight: FeelLogic.Weight)
	local voice = HitAudioLogic.whoosh(weight, activeVoices, VfxBudget.tier(), roll, audio)
	if voice then
		playVoices(position, { voice })
	end
end

return HitAudio
