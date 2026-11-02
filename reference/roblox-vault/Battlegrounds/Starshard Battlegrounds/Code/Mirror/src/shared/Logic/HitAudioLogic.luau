--!strict
-- Hit-audio math (Lead Dev's Codex hit-audio drop, R137, integrated on branch feel-integration, not main).
-- Pure so the Lune specs run it without Roblox services; Vfx/HitAudio.luau only turns a plan into Sounds.
-- Port changes from the drop: tunables live in Config.Feel.Audio, the tail delay reuses the Feel hit-stop tiers
-- (FeelLogic.hitStopForWeight, so blocked/parried/immune hits get the short tick), the voice cap follows the
-- quality tier, and a layer whose SoundId is 0 (placeholder) is skipped before it can cost a voice or a Sound.
local FeelLogic = require("./FeelLogic")
local Types = require("../Data/Types")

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

export type WhooshCue = {
	id: number,
	volume: number,
	pitch: { Light: number, Heavy: number, Ender: number },
	pitchJitter: number,
	lead: number, -- s before the move's first contact (SmearOn)
	life: number,
	Headroom: number, -- free voices that must remain after the whoosh, so a full hit stack still fits
}

export type HeroToneCue = {
	volume: number,
	pitch: number,
	pitchJitter: number,
	life: number,
	ids: { [string]: number }, -- hero id -> asset id (0 = pending a Studio pick)
}

export type SimpleCue = { id: number, volume: number, pitch: number, pitchJitter: number, life: number }

export type Cues = {
	Whoosh: WhooshCue,
	HeroTone: HeroToneCue,
	GroundThud: SimpleCue,
	Parry: SimpleCue?, -- gap 4: perfect-block "ting" (replaces the layers for Kind 2 once its id is filled)
	BlockThud: SimpleCue?, -- gap 4: plain-block thud (replaces the layers for Kind 1 once its id is filled)
	Events: { [string]: SimpleCue }?, -- R345: Uppercut / GuardBreak / Ragdoll / BreakFree / Surge one-shots (0 = silent)
}

export type AudioConfig = {
	Layers: { Layer }, -- snap, body, tail (the last layer waits for the hit-stop)
	Scales: { Light: { number }, Heavy: { number }, Ender: { number } },
	MaxVoices: { Low: number, Medium: number, High: number },
	RollOffMin: number,
	RollOffMax: number,
	Cues: Cues,
	PendingIds: { string }, -- role names deliberately left 0 for a human Studio pick
}

-- The cue helpers read only a move's id, kind and hits (at / ragdoll).
export type MoveShape = Types.Move

local SOFT_KINDS = { [1] = true, [2] = true, [4] = true, [5] = true } -- blocked, parried, counter, immune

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

local function isPlayable(id: any): boolean
	return type(id) == "number" and id > 0 and id == math.floor(id)
end
HitAudioLogic.isPlayable = isPlayable

-- Every audio role whose id is 0 (or otherwise not playable), by the names PendingIds uses:
-- "Layer.Snap", "Whoosh", "GroundThud", "HeroTone.<hero id>". Sorted, so specs compare stable lists.
function HitAudioLogic.zeroRoles(audio: AudioConfig): { string }
	local zeros: { string } = {}
	for _, layer in audio.Layers do
		if not isPlayable(layer.id) then
			table.insert(zeros, `Layer.{layer.name}`)
		end
	end
	if not isPlayable(audio.Cues.Whoosh.id) then
		table.insert(zeros, "Whoosh")
	end
	if not isPlayable(audio.Cues.GroundThud.id) then
		table.insert(zeros, "GroundThud")
	end
	for _, name in { "Parry", "BlockThud" } do
		local cue = (audio.Cues :: any)[name]
		if cue and not isPlayable(cue.id) then
			table.insert(zeros, name)
		end
	end
	local events: { [string]: SimpleCue } = audio.Cues.Events or {}
	for name, cue in events do
		if not isPlayable(cue.id) then
			table.insert(zeros, `Event.{name}`)
		end
	end
	for hero, id in audio.Cues.HeroTone.ids do
		if not isPlayable(id) then
			table.insert(zeros, `HeroTone.{hero}`)
		end
	end
	table.sort(zeros)
	return zeros
end

local function anyRagdoll(move: MoveShape): boolean
	local hits = move.hits
	if hits then
		for _, hit in hits do
			if (hit.ragdoll or 0) > 0 then
				return true
			end
		end
	end
	return false
end

-- The swing weight for the whoosh pitch, from move data only (the server's HitFx.Weight arrives later, at contact):
-- the 4th M1, launcher, downslam, grabs and any move with a ragdolling hit swing heavy; everything else light.
function HitAudioLogic.swingWeight(move: MoveShape, chainIndex: number?): FeelLogic.Weight
	if chainIndex == 4 or move.kind == "Grab" then
		return "Heavy"
	end
	if string.find(move.id, ".M1.Launcher", 1, true) or string.find(move.id, ".M1.Slam", 1, true) then
		return "Heavy"
	end
	if anyRagdoll(move) then
		return "Heavy"
	end
	return "Light"
end

-- s after the move starts that its whoosh plays: `lead` before the move's own first contact (hits[1].at is
-- already multiplied by the hero's pace in Common.m1), never negative. nil for moves with no contact.
function HitAudioLogic.whooshDelay(move: MoveShape, audio: AudioConfig): number?
	local hits = move.hits
	local first = if hits then hits[1] else nil
	if not first then
		return nil
	end
	return math.max(0, first.at - audio.Cues.Whoosh.lead)
end

local function jitter(base: number, amount: number, roll: number): number
	return math.clamp(base + (math.clamp(roll, 0, 1) * 2 - 1) * amount, 0.5, 2)
end

-- The swing whoosh, or nil when its id is pending or fewer than Headroom voices would remain afterwards (the
-- whoosh is always the first sound dropped, so a full hit stack keeps its voices).
function HitAudioLogic.whoosh(
	weight: FeelLogic.Weight,
	activeVoices: number,
	tier: string,
	roll: () -> number,
	audio: AudioConfig
): Voice?
	local cue = audio.Cues.Whoosh
	if not isPlayable(cue.id) then
		return nil
	end
	if HitAudioLogic.voiceCap(tier, audio) - activeVoices - 1 < cue.Headroom then
		return nil
	end
	local pitches = cue.pitch :: { [string]: number }
	return {
		name = "Whoosh",
		id = cue.id,
		volume = math.clamp(cue.volume, 0, 1),
		pitch = jitter(pitches[weight] or cue.pitch.Light, cue.pitchJitter, roll()),
		delay = 0,
		life = cue.life,
	}
end

-- The extra cues for one landed hit, after the three-layer stack has taken its voices: the attacker hero's tone
-- (landed hits only) and a ground thud on slams / ragdolling hits (after the hit-stop tail). Pending (0) ids and
-- soft outcomes (blocked, parried, counter, immune) add nothing; the voice cap still applies.
function HitAudioLogic.hitCues(
	heroId: string?,
	weight: FeelLogic.Weight,
	kind: number,
	thud: boolean,
	activeVoices: number,
	tier: string,
	roll: () -> number,
	audio: AudioConfig,
	feel: FeelLogic.FeelConfig
): { Voice }
	local voices: { Voice } = {}
	if SOFT_KINDS[kind] then
		return voices
	end
	local free = HitAudioLogic.voiceCap(tier, audio) - activeVoices
	local tone = audio.Cues.HeroTone
	local toneId = if heroId then tone.ids[heroId] else nil
	if free > 0 and isPlayable(toneId) then
		free -= 1
		table.insert(voices, {
			name = "HeroTone",
			id = toneId :: number,
			volume = math.clamp(tone.volume, 0, 1),
			pitch = jitter(tone.pitch, tone.pitchJitter, roll()),
			delay = 0,
			life = tone.life,
		})
	end
	local ground = audio.Cues.GroundThud
	if thud and free > 0 and isPlayable(ground.id) then
		local delay = HitAudioLogic.tailDelay(weight, kind, feel)
		table.insert(voices, {
			name = "GroundThud",
			id = ground.id,
			volume = math.clamp(ground.volume, 0, 1),
			pitch = jitter(ground.pitch, ground.pitchJitter, roll()),
			delay = delay,
			life = ground.life + delay,
		})
	end
	return voices
end

-- True when a landed hit from `move` should thud: the downslam, or any hit of the move that ragdolls.
function HitAudioLogic.thuds(move: MoveShape?): boolean
	if not move then
		return false
	end
	if string.find(move.id, ".M1.Slam", 1, true) then
		return true
	end
	return anyRagdoll(move)
end

-- R-review 2026-10-23 (audio): the thud is decided per landed hit, not per move. A move like Shield's Surge has
-- four plain hits and one ragdolling hit; only that one (or a downslam hit) thuds.
-- R232 MUST FIX: the landed hit is no longer guessed from the client's arrival time (a delayed or batched ordinary
-- hit could read as the ragdoll contact). The server names it: HitFx.Move + HitFx.Hit (contactIndex below).

-- Server side: the 1-based index of `hit` in `move.hits` by identity, 0 when it is not one of them.
function HitAudioLogic.contactIndex(move: MoveShape?, hit: Types.Hit?): number
	local hits = if move then move.hits else nil
	if not hits or not hit then
		return 0
	end
	local index = table.find(hits, hit)
	return if index and index <= 255 then index else 0
end

-- Client side: the contact the server's HitFx names, only when it names THIS move (an old projectile landing after
-- a newer MoveFx, or a counter, never borrows the wrong move's hit). Unknown/0 = nil (no thud, flinch as normal).
function HitAudioLogic.landedHit(move: MoveShape?, moveId: string?, index: number?): Types.Hit?
	if not move or moveId == nil or move.id ~= moveId or type(index) ~= "number" or index < 1 then
		return nil
	end
	local hits = move.hits
	return if hits then hits[index] else nil
end

function HitAudioLogic.thudsHit(move: MoveShape?, hit: Types.Hit?): boolean
	if not move or not hit then
		return false
	end
	if string.find(move.id, ".M1.Slam", 1, true) then
		return true
	end
	return (hit.ragdoll or 0) > 0
end

-- R-review 2026-10-23 (audio): the swing cancellation seam. A swing's delayed cues (whoosh, smear) hold the
-- start they were scheduled for and play only while that start is still live. Any newer MoveFx (a move, Dash,
-- BreakFree, Blink, an unknown id), being hit, guard-broken, KO'd, or parried / countered cancels it.
function HitAudioLogic.swingStart<K, R>(starts: { [K]: R }, key: K, ref: R)
	starts[key] = ref
end

function HitAudioLogic.swingCancel<K, R>(starts: { [K]: R }, key: K)
	starts[key] = nil
end

function HitAudioLogic.swingLive<K, R>(starts: { [K]: R }, key: K, ref: R?): boolean
	return ref ~= nil and starts[key] == ref
end

-- Which side of a HitFx the server interrupted (CombatService.interrupt), from the payload's Kind only:
-- 0 Hit (stun or KO) and 3 Guard Break interrupt the victim; 2 Parried and 4 Countered interrupt the attacker.
-- (A 0-stun Hit is treated as an interrupt too: a missed whoosh is better than a phantom one.)
function HitAudioLogic.interrupts(kind: number): (boolean, boolean)
	return kind == 0 or kind == 3, kind == 2 or kind == 4
end

-- Gap 4: the playable cue that replaces the hit layers for a block (Kind 2 Parry, Kind 1 BlockThud), or nil while
-- its id is pending (0): then the old light stack plays, so a block is never silent before Lead Dev's pick.
function HitAudioLogic.blockCue(kind: number, audio: AudioConfig): SimpleCue?
	local cue = if kind == 2 then audio.Cues.Parry elseif kind == 1 then audio.Cues.BlockThud else nil
	if cue and isPlayable(cue.id) then
		return cue
	end
	return nil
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
	-- Gap 4: a block's own cue (Kind 2 ting, Kind 1 thud) instead of the light hit stack, once its id is filled.
	local own = HitAudioLogic.blockCue(kind, audio)
	if own then
		if HitAudioLogic.voiceCap(tier, audio) - activeVoices <= 0 then
			return {}
		end
		return {
			{
				name = if kind == 2 then "Parry" else "BlockThud",
				id = own.id,
				volume = math.clamp(own.volume, 0, 1),
				pitch = jitter(own.pitch, own.pitchJitter, roll()),
				delay = 0,
				life = own.life,
			},
		}
	end
	local scales = HitAudioLogic.layerScales(weight, audio)
	local playable: { number } = {}
	for index, layer in audio.Layers do
		if isPlayable(layer.id) then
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

-- R345 (codex/perf-pass): the event cues one HitFx should add, by the server's own outcome: a guard break
-- (Kind 3); on a landed hit (Kind 0) the M1 launcher ("Uppercut") and any contact that ragdolls ("Ragdoll").
function HitAudioLogic.hitEvents(kind: number, landed: Types.Hit?, isLauncher: boolean): { string }
	local out: { string } = {}
	if kind == 3 then
		table.insert(out, "GuardBreak")
	elseif kind == 0 then
		if isLauncher then
			table.insert(out, "Uppercut")
		end
		if landed and (landed.ragdoll or 0) > 0 then
			table.insert(out, "Ragdoll")
		end
	end
	return out
end

-- R345: one event cue as a Voice, or nil while its id is pending (0), the name is unknown or no voice is free.
-- Nil means the client creates nothing at all (the safe no-op every empty slot relies on).
function HitAudioLogic.eventCue(
	name: string,
	activeVoices: number,
	tier: string,
	roll: () -> number,
	audio: AudioConfig
): Voice?
	local events = audio.Cues.Events
	local cue = if events then events[name] else nil
	if not cue or not isPlayable(cue.id) then
		return nil
	end
	if HitAudioLogic.voiceCap(tier, audio) - activeVoices <= 0 then
		return nil
	end
	return {
		name = name,
		id = cue.id,
		volume = math.clamp(cue.volume, 0, 1),
		pitch = jitter(cue.pitch, cue.pitchJitter, roll()),
		delay = 0,
		life = cue.life,
	}
end

-- R232 (move-audio MUST FIX): the GroundThud a hitCues plan actually admitted (nil: no thud asked, a soft kind, a
-- pending id or no voice left). Its `delay` is when it plays; only then is it a thud the land fallback may yield to.
function HitAudioLogic.admittedThud(voices: { Voice }): Voice?
	for _, voice in voices do
		if voice.name == "GroundThud" then
			return voice
		end
	end
	return nil
end

-- R353 Y2: the knockdown presentation (ground thud, slam crater, limp instead of flinch) for a landed contact. A
-- HitFx flagged NoKnock (a blocked Downslam: damage only) gets none of it, whatever the move data says.
function HitAudioLogic.knocksDown(move: MoveShape?, hit: Types.Hit?, noKnock: boolean?): boolean
	return noKnock ~= true and HitAudioLogic.thudsHit(move, hit)
end

return HitAudioLogic
