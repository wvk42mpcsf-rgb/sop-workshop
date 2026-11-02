--!strict
-- Gap 10 (Claude's Starshard Feel Gap Review + Movement Audio Spec 2026-10-23, branch codex/move-audio): the pure
-- part of movement audio (dash by direction, jump, land, footsteps by surface and weight class), map ambience and
-- the shared Surge music cue. Vfx/MoveAudio turns these answers into Sounds; Vfx/AudioBus owns the SoundGroups.
-- Cosmetic only: reads hero data (walkSpeed / weight) and never writes it; never touches combat state or remotes.
-- Every asset id is PENDING (0, Config.Feel.Audio.MovePendingIds) until Lead Dev's Studio listen; a pending role with
-- a `builtin` plays that Roblox client sound, one without is silent (no Sound, no voice).
local HeroRegistry = require("../Data/HeroRegistry")
local Types = require("../Data/Types")

local MoveAudioLogic = {}

export type Weight = Types.Weight

export type Cue = {
	id: number,
	builtin: string?,
	volume: number,
	pitch: number,
	pitchJitter: number,
	life: number,
	headroom: number,
	candidates: { number }?,
}

export type MoveConfig = {
	Dash: { Side: Cue, Back: Cue, Forward: Cue, FadeOut: number },
	Jump: Cue,
	JumpVolume: { Light: number, Medium: number, Heavy: number },
	HeavyPitch: number,
	Land: { Light: Cue, Heavy: Cue, HeavyFallSpeed: number, HeavyAirtime: number, ThudWindow: number },
	Steps: {
		Hard: Cue,
		Rubble: Cue,
		Metal: Cue,
		Stride: number,
		MinSpeed: number,
		Alternate: number,
		OthersRange: number,
		OthersMax: number,
	},
	ByWeight: { [string]: { volume: number, pitch: number } },
	WeightOverride: { [string]: string },
	Surfaces: { [string]: { string } },
	OwnRollOffMin: number,
}

export type LoopCue = { id: number, volume: number, pitch: number, candidates: { number }? }
export type RandomCue = {
	id: number,
	volume: number,
	pitch: number?,
	pitchMin: number?,
	pitchMax: number?,
	every: { number },
	distance: { number }?,
	life: number,
	LowRate: number?,
	candidates: { number }?,
}
export type Duck = { Threshold: number, Ratio: number, Attack: number, Release: number }

export type AmbienceConfig = { Wind: LoopCue, Thunder: RandomCue, Debris: RandomCue, Duck: Duck }

export type MusicCue = {
	id: number,
	volume: number,
	othersVolume: number,
	othersRange: number,
	fadeIn: number,
	fadeOut: number,
	hardStop: number,
	looped: boolean,
	candidates: { number }?,
}
export type MusicConfig = { Surge: MusicCue, PerHero: { [string]: number }, Duck: Duck }

export type AudioConfig = {
	MaxVoices: { Low: number, Medium: number, High: number },
	Move: MoveConfig,
	Ambience: AmbienceConfig,
	Music: MusicConfig,
	Buses: { SfxDefault: number, MusicDefault: number },
	MovePendingIds: { string },
}

export type Voice = {
	name: string,
	sound: string, -- "rbxassetid://<id>" or a builtin rbxasset:// path
	volume: number,
	pitch: number,
	life: number,
	headroom: number,
}

local function isPlayable(id: any): boolean
	return type(id) == "number" and id > 0 and id == math.floor(id)
end
MoveAudioLogic.isPlayable = isPlayable

-- What a cue plays: its picked id, else its Roblox builtin, else nothing (silent-safe).
function MoveAudioLogic.sound(cue: { id: number, builtin: string? }?): string?
	if not cue then
		return nil
	end
	if isPlayable(cue.id) then
		return `rbxassetid://{cue.id}`
	end
	if type(cue.builtin) == "string" and string.sub(cue.builtin, 1, 11) == "rbxasset://" then
		return cue.builtin
	end
	return nil
end

-- The server's MoveFx "Dash.<direction>" (CombatService.dash: 0 forward, 1 back, 2 / 3 sides) -> the cue row.
function MoveAudioLogic.dashKind(move: string?): ("Forward" | "Back" | "Side")?
	if type(move) ~= "string" then
		return nil
	end
	local direction = string.match(move, "^Dash%.(%d)$")
	if direction == "0" then
		return "Forward"
	elseif direction == "1" then
		return "Back"
	elseif direction == "2" or direction == "3" then
		return "Side"
	end
	return nil
end

-- Cosmetic, audio-only weight class: Config override, else the Hero Stance Spec's class (identical to the hero
-- data's `weight`, which is read here and never written; combat's knockback table is not involved).
function MoveAudioLogic.weightClass(heroId: string?, move: MoveConfig): Weight
	if heroId then
		local override = move.WeightOverride[heroId]
		if override == "Light" or override == "Medium" or override == "Heavy" then
			return override
		end
		local hero = HeroRegistry.get(heroId)
		if hero then
			return hero.weight
		end
	end
	return "Medium"
end

-- Material name -> "Hard" | "Rubble" | "Metal" | nil (air / water / unlisted: no step).
function MoveAudioLogic.surface(material: string?, move: MoveConfig): string?
	if not material then
		return nil
	end
	for surface, names in move.Surfaces do
		if table.find(names, material) then
			return surface
		end
	end
	return nil
end

-- The step cue for a surface; Rubble / Metal fall back to Hard while their own id is pending.
function MoveAudioLogic.stepCue(surface: string?, move: MoveConfig): (Cue?, string?)
	if not surface then
		return nil, nil
	end
	local cue = (move.Steps :: any)[surface] :: Cue?
	if cue and MoveAudioLogic.sound(cue) then
		return cue, surface
	end
	return move.Steps.Hard, "Hard"
end

-- "Heavy" on a hard landing (fast fall or long airtime), "Light" otherwise.
function MoveAudioLogic.landKind(fallSpeed: number, airtime: number, move: MoveConfig): "Light" | "Heavy"
	if fallSpeed ~= fallSpeed or airtime ~= airtime then
		return "Light"
	end
	if fallSpeed >= move.Land.HeavyFallSpeed or airtime >= move.Land.HeavyAirtime then
		return "Heavy"
	end
	return "Light"
end

-- Never double: no land sound within ThudWindow s of a GroundThud on the same body (smoke h).
function MoveAudioLogic.skipLand(lastThud: number?, now: number, move: MoveConfig): boolean
	return lastThud ~= nil and now - lastThud >= 0 and now - lastThud <= move.Land.ThudWindow
end

-- Seconds between steps at `speed` (nil = no steps: standing, NaN).
function MoveAudioLogic.stepInterval(speed: number, move: MoveConfig): number?
	if speed ~= speed or speed < move.Steps.MinSpeed then
		return nil
	end
	return move.Steps.Stride / speed
end

export type Stepper = { left: boolean, distance: number }

function MoveAudioLogic.newStepper(): Stepper
	return { left = false, distance = 0 }
end

-- Advances by the ground distance covered this frame; true (and the foot) when a step falls due.
function MoveAudioLogic.stepDue(stepper: Stepper, speed: number, dt: number, move: MoveConfig): (boolean, boolean)
	if not MoveAudioLogic.stepInterval(speed, move) then
		stepper.distance = 0
		return false, stepper.left
	end
	stepper.distance += speed * dt
	if stepper.distance >= move.Steps.Stride then
		stepper.distance -= move.Steps.Stride
		stepper.left = not stepper.left
		return true, stepper.left
	end
	return false, stepper.left
end

-- The voice gate shared with the hit mix: plays only if `headroom` voices remain free after it.
function MoveAudioLogic.admit(headroom: number, activeVoices: number, tier: string, audio: AudioConfig): boolean
	local caps = audio.MaxVoices :: { [string]: number }
	local cap = caps[tier] or audio.MaxVoices.Low
	return cap - activeVoices - 1 >= headroom
end

local function jitter(base: number, amount: number, roll: number): number
	return math.clamp(base + (math.clamp(roll, 0, 1) * 2 - 1) * amount, 0.5, 2)
end

local function voice(name: string, cue: Cue, volume: number, pitch: number, roll: number): Voice?
	local sound = MoveAudioLogic.sound(cue)
	if not sound then
		return nil
	end
	return {
		name = name,
		sound = sound,
		volume = math.clamp(volume, 0, 1),
		pitch = jitter(pitch, cue.pitchJitter, roll),
		life = cue.life,
		headroom = cue.headroom,
	}
end

function MoveAudioLogic.dashVoice(kind: string?, roll: number, move: MoveConfig): Voice?
	local cue = if kind then (move.Dash :: any)[kind] :: Cue? else nil
	if not cue then
		return nil
	end
	return voice(`Dash.{kind}`, cue, cue.volume, cue.pitch, roll)
end

function MoveAudioLogic.jumpVoice(weight: string, roll: number, move: MoveConfig): Voice?
	local cue = move.Jump
	local volumes = move.JumpVolume :: { [string]: number }
	local pitch = if weight == "Heavy" then cue.pitch * move.HeavyPitch else cue.pitch
	return voice("Jump", cue, volumes[weight] or cue.volume, pitch, roll)
end

function MoveAudioLogic.landVoice(kind: string, weight: string, roll: number, move: MoveConfig): Voice?
	local cue = if kind == "Heavy" then move.Land.Heavy else move.Land.Light
	local pitch = if weight == "Heavy" then cue.pitch * move.HeavyPitch else cue.pitch
	return voice(if kind == "Heavy" then "Land.Heavy" else "Land.Light", cue, cue.volume, pitch, roll)
end

function MoveAudioLogic.stepVoice(
	surface: string?,
	weight: string, -- a Weight; string so callers need no cast
	left: boolean,
	roll: number,
	move: MoveConfig
): Voice?
	local cue, used = MoveAudioLogic.stepCue(surface, move)
	if not cue then
		return nil
	end
	local by = move.ByWeight[weight] or move.ByWeight.Medium
	local pitch = cue.pitch * by.pitch + (if left then -move.Steps.Alternate else move.Steps.Alternate)
	return voice(`Steps.{used}`, cue, cue.volume * by.volume, pitch, roll)
end

export type Source = { id: any, distance: number }

-- Other players' footsteps: the closest OthersMax within OthersRange; none on Low.
function MoveAudioLogic.pickStepSources(sources: { Source }, tier: string, move: MoveConfig): { any }
	if tier == "Low" then
		return {}
	end
	local near: { Source } = {}
	for _, source in sources do
		if source.distance == source.distance and source.distance <= move.Steps.OthersRange then
			table.insert(near, source)
		end
	end
	table.sort(near, function(a, b)
		return a.distance < b.distance
	end)
	local out = {}
	for i = 1, math.min(#near, move.Steps.OthersMax) do
		table.insert(out, near[i].id)
	end
	return out
end

-- Surge music: the owner hears their own at `volume`; others within othersRange at othersVolume (3D); nothing
-- for others' music while you are in Surge yourself.
function MoveAudioLogic.musicVolume(
	isOwner: boolean,
	distance: number,
	selfInSurge: boolean,
	music: MusicConfig
): number?
	local cue = music.Surge
	if isOwner then
		return cue.volume
	end
	if selfInSurge or distance ~= distance or distance > cue.othersRange then
		return nil
	end
	return cue.othersVolume
end

-- One shared cue; PerHero overrides it when filled. nil while pending (silent).
function MoveAudioLogic.musicTrack(heroId: string?, music: MusicConfig): string?
	local own = if heroId then music.PerHero[heroId] else nil
	if isPlayable(own) then
		return `rbxassetid://{own}`
	end
	if isPlayable(music.Surge.id) then
		return `rbxassetid://{music.Surge.id}`
	end
	return nil
end

-- Envelope 0..1: fade in from `startedAt` over fadeIn; after `stoppedAt` fade out over fadeOut (Surge end) or
-- hardStop (death / swap / leaving / removal).
function MoveAudioLogic.musicGain(
	now: number,
	startedAt: number,
	stoppedAt: number?,
	hard: boolean,
	music: MusicConfig
): number
	local cue = music.Surge
	local gain = if cue.fadeIn > 0 then math.clamp((now - startedAt) / cue.fadeIn, 0, 1) else 1
	if stoppedAt then
		local length = if hard then cue.hardStop else cue.fadeOut
		local out = if length > 0 then 1 - math.clamp((now - stoppedAt) / length, 0, 1) else 0
		gain = math.min(gain, out)
	end
	return gain
end

-- Next one-shot time for a random ambience cue (Low tier: Debris LowRate as often).
function MoveAudioLogic.nextAt(now: number, cue: RandomCue, tier: string, roll: number): number
	local low, high = cue.every[1], cue.every[2]
	local gap = low + (high - low) * math.clamp(roll, 0, 1)
	if tier == "Low" and cue.LowRate and cue.LowRate > 0 then
		gap /= cue.LowRate
	end
	return now + gap
end

-- Debris position offset from the listener: a random bearing at a distance inside `distance`.
function MoveAudioLogic.debrisOffset(cue: RandomCue, rollAngle: number, rollDistance: number): (number, number)
	local range = cue.distance or { 40, 90 }
	local d = range[1] + (range[2] - range[1]) * math.clamp(rollDistance, 0, 1)
	local angle = 2 * math.pi * math.clamp(rollAngle, 0, 1)
	return math.cos(angle) * d, math.sin(angle) * d
end

-- A Settings slider attribute -> bus volume (missing / NaN / out of range -> default, clamped 0..1).
function MoveAudioLogic.busVolume(value: any, default: number): number
	if type(value) ~= "number" or value ~= value then
		return default
	end
	return math.clamp(value, 0, 1)
end

-- Every movement / ambience / music role whose id is not playable, by the names MovePendingIds uses. Sorted.
function MoveAudioLogic.zeroRoles(audio: AudioConfig): { string }
	local zeros: { string } = {}
	local function check(name: string, id: any)
		if not isPlayable(id) then
			table.insert(zeros, name)
		end
	end
	local move = audio.Move
	for _, kind in { "Side", "Back", "Forward" } do
		check(`Move.Dash.{kind}`, ((move.Dash :: any)[kind] :: Cue).id)
	end
	check("Move.Jump", move.Jump.id)
	check("Move.Land.Light", move.Land.Light.id)
	check("Move.Land.Heavy", move.Land.Heavy.id)
	for _, surface in { "Hard", "Rubble", "Metal" } do
		check(`Move.Steps.{surface}`, ((move.Steps :: any)[surface] :: Cue).id)
	end
	check("Ambience.Wind", audio.Ambience.Wind.id)
	check("Ambience.Thunder", audio.Ambience.Thunder.id)
	check("Ambience.Debris", audio.Ambience.Debris.id)
	check("Music.Surge", audio.Music.Surge.id)
	for hero, id in audio.Music.PerHero do
		check(`Music.PerHero.{hero}`, id)
	end
	table.sort(zeros)
	return zeros
end

-- ───────── R232 fix round (Codex R-review 2026-10-23, move-audio MUST FIX) ─────────

-- A stop request on a Surge track. A hard stop (death, hero swap, leaving the arena, removal) during a running
-- soft fade ESCALATES it: the fade continues from the gain it has now and is silent within hardStop (0.1 s),
-- never later than the soft fade would have been. A soft request never lengthens a stop already running.
-- Returns the new (stoppedAt, hard) for musicGain.
function MoveAudioLogic.escalateStop(
	now: number,
	stoppedAt: number?,
	hard: boolean,
	hardRequested: boolean,
	music: MusicConfig
): (number, boolean)
	if stoppedAt == nil then
		return now, hardRequested
	end
	if hard or not hardRequested then
		return stoppedAt, hard
	end
	local cue = music.Surge
	local soft = cue.fadeOut
	local out = if soft > 0 then 1 - math.clamp((now - stoppedAt) / soft, 0, 1) else 0
	if out * soft <= cue.hardStop then
		return stoppedAt, hard -- the soft fade already ends inside the hard deadline
	end
	-- same out-gain now, then the hard slope: silent at now + out * hardStop (<= hardStop)
	return now - (1 - out) * cue.hardStop, true
end

-- Ambience gates: the wind bed and each one-shot timer are gated on their OWN id (a pending Wind no longer
-- silences picked Thunder / Debris); in the picker (leaving the arena) everything is off.
function MoveAudioLogic.ambienceGates(inPicker: boolean, ambience: AmbienceConfig): (boolean, boolean, boolean)
	if inPicker then
		return false, false, false
	end
	return isPlayable(ambience.Wind.id), isPlayable(ambience.Thunder.id), isPlayable(ambience.Debris.id)
end

return MoveAudioLogic
