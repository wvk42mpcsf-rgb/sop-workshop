--!strict
-- Gap 10 (codex/move-audio; Claude's Starshard Feel Gap Review + Movement Audio Spec 2026-10-23): movement audio,
-- map ambience and the shared Surge music cue, client-only and cosmetic (never touches combat state, physics,
-- WalkSpeed or remotes). The decisions live in Shared/Logic/MoveAudioLogic; this module only makes Sounds.
--
--   MoveAudio.start()                  AudioBus + Heartbeat (steps, ambience, music gain) + character hooks
--   MoveAudio.dash(model, move)        CombatFx's MoveFx "Dash.<direction>": side / back / forward zip
--   MoveAudio.noteThud(model)          HitAudio, when an admitted GroundThud starts playing (R232: not on hit
--                                      receipt): no land sound on that body for Land.ThudWindow s (never double)
--   MoveAudio.surge(model, heroId)     CombatFx's SurgeCinematic: the music starts after CinematicTime
--
-- Short sounds share HitAudio's MaxVoices pool with per-row headroom (footsteps drop first); ambience and music
-- are long streams on their own buses outside the pool. Every id is pending (0): a pending row with a builtin
-- plays the Roblox default sound (RbxCharacterSounds is turned off by an empty StarterPlayerScripts override so
-- steps never play twice); one without is silent. Reduced Effects mutes nothing here.
local DebrisService = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local MoveAudioLogic = require(ReplicatedStorage.Shared.Logic.MoveAudioLogic)
local State = require(script.Parent.Parent.State)
local AudioBus = require(script.Parent.AudioBus)
local HitAudio = require(script.Parent.HitAudio)
local VfxBudget = require(script.Parent.VfxBudget)

local MoveAudio = {}
local audio = (Config.Feel.Audio :: any) :: MoveAudioLogic.AudioConfig
local move = audio.Move
local music = audio.Music
local hitRollOff = Config.Feel.Audio
local random = Random.new()
local player = Players.LocalPlayer

type Body = {
	stepper: MoveAudioLogic.Stepper,
	airSince: number?,
	fallSpeed: number,
	lastThud: number?,
	connections: { RBXScriptConnection },
}
local bodies: { [Model]: Body } = {}

type Track = { sound: Sound, model: Model, startedAt: number, stoppedAt: number?, hard: boolean, endsAt: number }
local tracks: { [Model]: Track } = {}
local pendingStarts: { [Model]: thread } = {}

local function rootOf(model: Model): BasePart?
	local root = model:FindFirstChild("HumanoidRootPart")
	return if root and root:IsA("BasePart") then root else nil
end

local function heroIdOf(model: Model): string?
	local id = model:GetAttribute("HeroId")
	return if type(id) == "string" then id else nil
end

local function listener(): Vector3?
	local camera = workspace.CurrentCamera
	return if camera then camera.CFrame.Position else nil
end

-- One short movement sound on a body, if the shared voice pool has its headroom.
local function play(model: Model, voice: MoveAudioLogic.Voice?)
	if not voice then
		return
	end
	if not MoveAudioLogic.admit(voice.headroom, HitAudio.activeVoices(), VfxBudget.tier(), audio) then
		return -- footsteps (headroom 5) drop first, then jump / light land, dash, heavy land
	end
	local root = rootOf(model)
	if not root then
		return
	end
	local sound = Instance.new("Sound")
	sound.Name = `Move.{voice.name}`
	sound.SoundId = voice.sound
	sound.Volume = voice.volume
	sound.PlaybackSpeed = voice.pitch
	local own = model == player.Character
	sound.RollOffMinDistance = if own then move.OwnRollOffMin else hitRollOff.RollOffMin
	sound.RollOffMaxDistance = hitRollOff.RollOffMax
	sound.SoundGroup = AudioBus.move()
	sound.Parent = root
	HitAudio.holdVoice(voice.life)
	DebrisService:AddItem(sound, voice.life)
	sound:Play()
end

function MoveAudio.dash(model: Model, moveName: string?)
	local kind = MoveAudioLogic.dashKind(moveName)
	if kind then
		play(model, MoveAudioLogic.dashVoice(kind, random:NextNumber(), move))
	end
end

function MoveAudio.noteThud(model: Model)
	local body = bodies[model]
	if body then
		body.lastThud = os.clock()
	end
end

local function forget(model: Model)
	local body = bodies[model]
	if body then
		for _, connection in body.connections do
			connection:Disconnect()
		end
		bodies[model] = nil
	end
end

local function stopMusic(model: Model, hard: boolean)
	local pending = pendingStarts[model]
	if pending then
		pcall(task.cancel, pending)
		pendingStarts[model] = nil
	end
	local track = tracks[model]
	if track then
		-- R232: a hard stop during the soft Surge-end fade escalates it to the 0.1 s deadline (never extends it)
		track.stoppedAt, track.hard = MoveAudioLogic.escalateStop(os.clock(), track.stoppedAt, track.hard, hard, music)
	end
end

local function track(model: Model)
	if bodies[model] then
		return
	end
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	if not humanoid then
		return
	end
	local body: Body = { stepper = MoveAudioLogic.newStepper(), fallSpeed = 0, connections = {} }
	bodies[model] = body
	table.insert(
		body.connections,
		humanoid.StateChanged:Connect(function(_old, new)
			local weight = MoveAudioLogic.weightClass(heroIdOf(model), move)
			if new == Enum.HumanoidStateType.Jumping then
				play(model, MoveAudioLogic.jumpVoice(weight, random:NextNumber(), move))
			elseif new == Enum.HumanoidStateType.Freefall then
				body.airSince = body.airSince or os.clock()
			elseif new == Enum.HumanoidStateType.Landed then
				local now = os.clock()
				local airtime = if body.airSince then now - body.airSince else 0
				body.airSince = nil
				if MoveAudioLogic.skipLand(body.lastThud, now, move) then
					return -- the GroundThud already said it
				end
				local kind = MoveAudioLogic.landKind(body.fallSpeed, airtime, move)
				play(model, MoveAudioLogic.landVoice(kind, weight, random:NextNumber(), move))
			end
		end)
	)
	table.insert(
		body.connections,
		humanoid.Died:Connect(function()
			stopMusic(model, true)
		end)
	)
	table.insert(
		body.connections,
		model:GetAttributeChangedSignal("HeroId"):Connect(function()
			stopMusic(model, true) -- hero swap
		end)
	)
	table.insert(
		body.connections,
		model.AncestryChanged:Connect(function(_, parent)
			if parent == nil then
				stopMusic(model, true)
				forget(model)
			end
		end)
	)
end

function MoveAudio.surge(model: Model, heroId: string?)
	stopMusic(model, true)
	local sound = MoveAudioLogic.musicTrack(heroId, music)
	if not sound then
		return -- pending: silent
	end
	pendingStarts[model] = task.delay(Config.Surge.CinematicTime, function()
		pendingStarts[model] = nil
		local root = rootOf(model)
		if not root or model.Parent == nil then
			return
		end
		local old = tracks[model]
		if old then
			old.sound:Destroy()
		end
		local made = Instance.new("Sound")
		made.Name = "SurgeMusic"
		made.SoundId = sound
		made.Looped = music.Surge.looped
		made.Volume = 0
		made.RollOffMinDistance = hitRollOff.RollOffMin
		made.RollOffMaxDistance = music.Surge.othersRange
		made.SoundGroup = AudioBus.music()
		made.Parent = root
		made:Play()
		local now = os.clock()
		tracks[model] = {
			sound = made,
			model = model,
			startedAt = now,
			hard = false,
			endsAt = now + Config.Surge.Duration, -- others: no SurgeActive on their model, so the timer ends it
		}
	end)
end

local function updateMusic(now: number)
	local mine = player.Character
	local fighter = State.fighter:get()
	local selfInSurge = fighter ~= nil and fighter.SurgeActive == true
	local ear = listener()
	for model, t in tracks do
		if not t.stoppedAt and model ~= mine and now >= t.endsAt then
			t.stoppedAt, t.hard = now, false
		end
		local gain = MoveAudioLogic.musicGain(now, t.startedAt, t.stoppedAt, t.hard, music)
		if t.stoppedAt and gain <= 0 or t.sound.Parent == nil then
			t.sound:Destroy()
			tracks[model] = nil
			continue
		end
		local root = rootOf(model)
		local distance = if ear and root then (root.Position - ear).Magnitude else math.huge
		local volume = MoveAudioLogic.musicVolume(model == mine, distance, selfInSurge, music) or 0
		t.sound.Volume = volume * gain
	end
end

-- Ambience: wind bed while in the arena, thunder / debris one-shots on their timers; all stop in the picker.
local wind: Sound? = nil
local nextThunder, nextDebris = 0, 0
local shots: { [Instance]: true } = {} -- R232: live thunder / debris one-shots (their emitter or sound)

local function stopShots()
	for item in shots do
		item:Destroy()
	end
	shots = {}
end

local function oneShot(cue: MoveAudioLogic.RandomCue, position: Vector3?, pitch: number)
	if not MoveAudioLogic.isPlayable(cue.id) then
		return
	end
	local sound = Instance.new("Sound")
	sound.Name = "Ambience"
	sound.SoundId = `rbxassetid://{cue.id}`
	sound.Volume = cue.volume
	sound.PlaybackSpeed = pitch
	sound.SoundGroup = AudioBus.ambience()
	local item: Instance = sound
	if position then
		local emitter = Instance.new("Part")
		emitter.Name = "LocalAmbience"
		emitter.Anchored, emitter.CanCollide, emitter.CanTouch, emitter.CanQuery = true, false, false, false
		emitter.Transparency = 1
		emitter.Size = Vector3.new(0.1, 0.1, 0.1)
		emitter.CFrame = CFrame.new(position)
		emitter.Parent = workspace
		sound.Parent = emitter
		DebrisService:AddItem(emitter, cue.life)
		item = emitter
	else
		sound.Parent = AudioBus.ambience()
		DebrisService:AddItem(sound, cue.life)
	end
	shots[item] = true -- R232: tracked so leaving the arena stops it at once (not after its 3 / 10 s life)
	task.delay(cue.life, function()
		shots[item] = nil
	end)
	sound:Play()
end

local function updateAmbience(now: number)
	local inPicker = State.selectOpen:get() == true
	local bed = audio.Ambience.Wind
	-- R232: each part on its own id; leaving the arena (the picker) stops the bed AND every live one-shot
	local windOn, thunderOn, debrisOn = MoveAudioLogic.ambienceGates(inPicker, audio.Ambience)
	if not windOn and wind then
		wind:Destroy()
		wind = nil
	end
	if inPicker then
		stopShots()
		nextThunder, nextDebris = 0, 0
		return
	end
	if windOn and not wind then
		local made = Instance.new("Sound")
		made.Name = "AmbienceWind"
		made.SoundId = `rbxassetid://{bed.id}`
		made.Volume = bed.volume
		made.PlaybackSpeed = bed.pitch
		made.Looped = true
		made.SoundGroup = AudioBus.ambience()
		made.Parent = AudioBus.ambience()
		made:Play()
		wind = made
	end
	local tier = VfxBudget.tier()
	local thunder, debris = audio.Ambience.Thunder, audio.Ambience.Debris
	if nextThunder == 0 then
		nextThunder = MoveAudioLogic.nextAt(now, thunder, tier, random:NextNumber())
		nextDebris = MoveAudioLogic.nextAt(now, debris, tier, random:NextNumber())
	end
	if thunderOn and now >= nextThunder then
		nextThunder = MoveAudioLogic.nextAt(now, thunder, tier, random:NextNumber())
		local low, high = thunder.pitchMin or 1, thunder.pitchMax or 1
		oneShot(thunder, nil, low + (high - low) * random:NextNumber())
	end
	if debrisOn and now >= nextDebris then
		nextDebris = MoveAudioLogic.nextAt(now, debris, tier, random:NextNumber())
		local ear = listener()
		if ear then
			local dx, dz = MoveAudioLogic.debrisOffset(debris, random:NextNumber(), random:NextNumber())
			oneShot(debris, ear + Vector3.new(dx, 0, dz), debris.pitch or 1)
		end
	end
end

local function updateSteps(dt: number)
	local mine = player.Character
	local ear = listener()
	local others: { MoveAudioLogic.Source } = {}
	for _, other in Players:GetPlayers() do
		local model = other.Character
		if model then
			track(model)
			local root = rootOf(model)
			if model ~= mine and root and ear then
				table.insert(others, { id = model, distance = (root.Position - ear).Magnitude })
			end
		end
	end
	local audible: { [Model]: boolean } = {}
	for _, model in MoveAudioLogic.pickStepSources(others, VfxBudget.tier(), move) do
		audible[model :: Model] = true
	end
	if mine then
		audible[mine] = true
	end
	for model, body in bodies do
		local root = rootOf(model)
		local humanoid = model:FindFirstChildOfClass("Humanoid")
		if not root or not humanoid then
			continue
		end
		local v = root.AssemblyLinearVelocity
		if v.Y < 0 then
			body.fallSpeed = -v.Y -- the last downward speed before touchdown
		elseif humanoid.FloorMaterial ~= Enum.Material.Air then
			body.fallSpeed = 0
		end
		local surface = MoveAudioLogic.surface(humanoid.FloorMaterial.Name, move)
		local speed = if surface then Vector3.new(v.X, 0, v.Z).Magnitude else 0
		local due, left = MoveAudioLogic.stepDue(body.stepper, speed, dt, move)
		if due and audible[model] then
			local weight = MoveAudioLogic.weightClass(heroIdOf(model), move)
			play(model, MoveAudioLogic.stepVoice(surface, weight, left, random:NextNumber(), move))
		end
	end
end

function MoveAudio.start()
	AudioBus.start(HitAudio.group())
	State.selectOpen:observe(function(open)
		if open then
			for model in tracks do
				stopMusic(model, true) -- leaving the arena
			end
			for model in pendingStarts do
				stopMusic(model, true)
			end
		end
	end)
	State.fighter:observe(function(fighter)
		local mine = player.Character
		if mine and fighter and not fighter.SurgeActive and fighter.Phase ~= 5 and tracks[mine] then
			stopMusic(mine, false) -- Surge over: 0.8 s fade
		end
	end)
	RunService.Heartbeat:Connect(function(dt)
		local now = os.clock()
		updateSteps(dt)
		updateAmbience(now)
		updateMusic(now)
	end)
end

return MoveAudio
