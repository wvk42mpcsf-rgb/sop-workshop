--!strict
-- Local-only, cosmetic three-layer impact audio. Replace placeholder asset IDs only after review.
local Debris = game:GetService("Debris")
local SoundService = game:GetService("SoundService")
local Logic = require(script.Parent.Parent.Parent.shared.HitAudioLogic)

local HitAudio = {}
local MAX_VOICES = 12 -- four simultaneous three-layer impacts on phones
local activeVoices = 0
local reducedEffects = false
local random = Random.new()
local group: SoundGroup? = nil

local LAYERS = {
	{ name = "Snap", id = 0, volume = 0.48, pitch = 1.12, volumeJitter = 0.06, pitchJitter = 0.08, life = 0.45 },
	{ name = "Body", id = 0, volume = 0.62, pitch = 0.92, volumeJitter = 0.07, pitchJitter = 0.06, life = 0.8 },
	{ name = "Tail", id = 0, volume = 0.38, pitch = 0.78, volumeJitter = 0.06, pitchJitter = 0.1, life = 1.1 },
}

local function soundGroup(): SoundGroup
	if group and group.Parent then
		return group
	end
	local made = Instance.new("SoundGroup")
	made.Name = "StarshardHitSfx"
	made.Volume = if reducedEffects then 0 else 1
	made.Parent = SoundService
	group = made
	return made
end

function HitAudio.setReducedEffects(enabled: boolean)
	reducedEffects = enabled
	if group and group.Parent then
		group.Volume = if enabled then 0 else 1
	end
end

function HitAudio.play(position: Vector3, weight: string)
	if reducedEffects then
		return
	end
	local scales = Logic.layerScales(weight)
	local tailDelay = Logic.hitStopSeconds(weight)
	local count = Logic.voiceCount(activeVoices, #LAYERS, MAX_VOICES)
	if count == 0 then
		return
	end
	local emitter = Instance.new("Part")
	emitter.Name = "LocalHitAudio"
	emitter.Anchored = true
	emitter.CanCollide = false
	emitter.CanTouch = false
	emitter.CanQuery = false
	emitter.Transparency = 1
	emitter.Size = Vector3.new(0.1, 0.1, 0.1)
	emitter.CFrame = CFrame.new(position)
	emitter.Parent = workspace
	Debris:AddItem(emitter, 1.2)
	local targetGroup = soundGroup()
	for index = 1, count do
		local layer = LAYERS[index]
		if layer.id ~= 0 then
			local volume, pitch = Logic.variation(
				layer.volume * scales[index],
				layer.pitch,
				layer.volumeJitter,
				layer.pitchJitter,
				random:NextNumber()
			)
			local sound = Instance.new("Sound")
			sound.Name = layer.name
			sound.SoundId = `rbxassetid://{layer.id}`
			sound.Volume = volume
			sound.PlaybackSpeed = pitch
			sound.RollOffMinDistance = 5
			sound.RollOffMaxDistance = 70
			sound.SoundGroup = targetGroup
			sound.Parent = emitter
			activeVoices += 1
			sound.Ended:Once(function()
				activeVoices = math.max(0, activeVoices - 1)
			end)
			Debris:AddItem(sound, layer.life)
			if index == 3 then
				task.delay(tailDelay, function()
					if sound.Parent and not reducedEffects then
						sound:Play()
					end
				end)
			else
				sound:Play()
			end
		end
	end
end

return HitAudio
