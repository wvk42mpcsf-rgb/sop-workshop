--!strict
-- Hit-audio math (Lead Dev's Codex hit-audio drop, R137, integrated on branch feel-integration, not main).
-- Pure so the Lune specs run it without Roblox services; Vfx/HitAudio.luau only turns a plan into Sounds.
-- Port changes from the drop: tunables live in Config.Feel.Audio, the tail delay reuses the Feel hit-stop tiers
-- (FeelLogic.hitStopForWeight, so blocked/parried/immune hits get the short tick), the voice cap follows the
-- quality tier, and a layer whose SoundId is 0 (placeholder) is skipped before it can cost a voice or a Sound.
local FeelLogic = require("./FeelLogic")

local HitAudioLogic = {}

export type Layer = {
	name: string,
	id: number, -- Roblox audio asset id; 0 = placeholder, never played
	volume: number,
	pitch: number,
	volumeJitter: number,
	pitchJitter: number,
	life: number, -- s the Sound lives (and holds its voice) after it is created
}

export type AudioConfig = {
	Layers: { Layer }, -- snap, body, tail (the last layer waits for the hit-stop)
	Scales: { Light: { number }, Heavy: { number }, Ender: { number } },
	MaxVoices: { Low: number, Medium: number, High: number },
	RollOffMin: number,
	RollOffMax: number,
}

export type Voice = {
	name: string,
	id: number,
	volume: number,
	pitch: number,
	delay: number,
	life: number,
}

-- The drop's tier helper, now read from Config.Feel (40 / 90 / 140 ms) instead of hard-coded numbers.
function HitAudioLogic.tailDelay(weight: FeelLogic.Weight, kind: number, feel: FeelLogic.FeelConfig): number
	return FeelLogic.hitStopForWeight(weight, kind, feel)
end

function HitAudioLogic.layerScales(weight: FeelLogic.Weight, audio: AudioConfig): { number }
	return audio.Scales[weight] or audio.Scales.Light
end

function HitAudioLogic.voiceCount(activeVoices: number, requested: number, cap: number): number
	return math.max(0, math.min(requested, cap - activeVoices))
end

function HitAudioLogic.voiceCap(tier: string, audio: AudioConfig): number
	local caps = audio.MaxVoices :: { [string]: number }
	return caps[tier] or audio.MaxVoices.Low
end

function HitAudioLogic.variation(
	baseVolume: number,
	basePitch: number,
	volumeJitter: number,
	pitchJitter: number,
	roll: number
): (number, number)
	local centered = math.clamp(roll, 0, 1) * 2 - 1
	return math.clamp(baseVolume + centered * volumeJitter, 0, 1),
		math.clamp(basePitch + centered * pitchJitter, 0.5, 2)
end

-- Everything one hit should play, given the voices already sounding. Placeholder layers (id 0 or not a positive
-- number) are dropped first, so an all-placeholder config returns {} and the client creates nothing at all.
-- `roll` supplies 0..1 randoms (injected so specs are deterministic).
function HitAudioLogic.plan(
	weight: FeelLogic.Weight,
	kind: number,
	activeVoices: number,
	tier: string,
	roll: () -> number,
	audio: AudioConfig,
	feel: FeelLogic.FeelConfig
): { Voice }
	local scales = HitAudioLogic.layerScales(weight, audio)
	local playable: { number } = {}
	for index, layer in audio.Layers do
		if type(layer.id) == "number" and layer.id > 0 and layer.id == math.floor(layer.id) then
			table.insert(playable, index)
		end
	end
	local count = HitAudioLogic.voiceCount(activeVoices, #playable, HitAudioLogic.voiceCap(tier, audio))
	local tail = HitAudioLogic.tailDelay(weight, kind, feel)
	local voices: { Voice } = {}
	for i = 1, count do
		local index = playable[i]
		local layer = audio.Layers[index]
		local volume, pitch = HitAudioLogic.variation(
			layer.volume * (scales[index] or 1),
			layer.pitch,
			layer.volumeJitter,
			layer.pitchJitter,
			roll()
		)
		local delay = if index == #audio.Layers then tail else 0
		table.insert(voices, {
			name = layer.name,
			id = layer.id,
			volume = volume,
			pitch = pitch,
			delay = delay,
			life = layer.life + delay,
		})
	end
	return voices
end

return HitAudioLogic
