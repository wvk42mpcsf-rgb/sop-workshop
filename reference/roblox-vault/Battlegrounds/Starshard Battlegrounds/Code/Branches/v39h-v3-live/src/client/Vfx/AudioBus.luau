--!strict
-- Gap 10 (codex/move-audio; Claude's Starshard Movement Audio Spec 2026-10-23, "Mix and bus layout"): the client's
-- SoundGroups under SoundService. AudioBus is their only owner.
--
--   StarshardSfx (Settings "SFX Volume": LocalPlayer attribute Set_SfxVolume)
--     StarshardHitSfx    created by Vfx/HitAudio, stays Volume 1 (R142)
--     StarshardMoveSfx   dash, jump, land, footsteps (not ducked)
--     StarshardAmbience  wind bed, thunder, debris (ducked ~3 dB by hits)
--   StarshardMusic (Settings "Music Volume": Set_MusicVolume): Surge music (ducked ~6 dB by hits)
--
-- Ducking is a CompressorSoundEffect on the ducked bus with SideChain = StarshardHitSfx. Reduced Effects never
-- touches any bus (audio is not an effect); only the two sliders do.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")

local Config = require(ReplicatedStorage.Shared.Config)
local MoveAudioLogic = require(ReplicatedStorage.Shared.Logic.MoveAudioLogic)

local AudioBus = {}
local audio = (Config.Feel.Audio :: any) :: MoveAudioLogic.AudioConfig

local groups: { [string]: SoundGroup } = {}

local function group(name: string, parent: Instance): SoundGroup
	local existing = groups[name]
	if existing and existing.Parent then
		return existing
	end
	local found = parent:FindFirstChild(name)
	if found and found:IsA("SoundGroup") then
		groups[name] = found
		return found
	end
	local made = Instance.new("SoundGroup")
	made.Name = name
	made.Volume = 1
	made.Parent = parent
	groups[name] = made
	return made
end

function AudioBus.sfx(): SoundGroup
	return group("StarshardSfx", SoundService)
end

function AudioBus.move(): SoundGroup
	return group("StarshardMoveSfx", AudioBus.sfx())
end

function AudioBus.ambience(): SoundGroup
	return group("StarshardAmbience", AudioBus.sfx())
end

function AudioBus.music(): SoundGroup
	return group("StarshardMusic", SoundService)
end

local function duck(bus: SoundGroup, hit: SoundGroup, settings: MoveAudioLogic.Duck)
	local compressor = bus:FindFirstChild("HitDuck")
	if not compressor or not compressor:IsA("CompressorSoundEffect") then
		local made = Instance.new("CompressorSoundEffect")
		made.Name = "HitDuck"
		made.Parent = bus
		compressor = made
	end
	local c = compressor :: CompressorSoundEffect
	c.Threshold = settings.Threshold
	c.Ratio = settings.Ratio
	c.Attack = settings.Attack
	c.Release = settings.Release
	c.SideChain = hit
end

-- `hit` is HitAudio's StarshardHitSfx (already parented under AudioBus.sfx()).
function AudioBus.start(hit: SoundGroup)
	duck(AudioBus.music(), hit, audio.Music.Duck)
	duck(AudioBus.ambience(), hit, audio.Ambience.Duck)
	local player = Players.LocalPlayer
	local function apply()
		AudioBus.sfx().Volume = MoveAudioLogic.busVolume(player:GetAttribute("Set_SfxVolume"), audio.Buses.SfxDefault)
		AudioBus.music().Volume =
			MoveAudioLogic.busVolume(player:GetAttribute("Set_MusicVolume"), audio.Buses.MusicDefault)
	end
	player:GetAttributeChangedSignal("Set_SfxVolume"):Connect(apply)
	player:GetAttributeChangedSignal("Set_MusicVolume"):Connect(apply)
	apply()
end

return AudioBus
