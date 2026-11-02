--!strict
-- The Surge camera (R177, Lead Dev's Codex surge-camera drop + Claude's R171 §2d), the pure half. One owner
-- (Controllers/SurgeCamera) writes FieldOfView = BaseFov + offset(t) while a Surge cinematic plays; tests run here.
--   * The base is Config.Camera.BaseFov, never the camera's current FOV (the old CombatFx tween captured a
--     mid-tween FOV, so overlapping Surges drifted). Every end path writes the base back exactly.
--   * A generation token per play: a duplicate start while one plays is ignored (no queue, no restart), a cancel
--     (death, respawn, hero change, camera replaced, picker opened, Reduced Effects on) bumps the generation so
--     stale callbacks do nothing, and a frame that arrives after the last beat returns the base.
--   * Reduced Effects: no FOV change and no shake. Low tier and Reduced Shake: half amplitude, no shake.
local SurgeCameraLogic = {}

export type Beat = { number }
export type SurgeConfig = {
	Beats: { Beat },
	RevealAt: number,
	RevealShake: number,
	LowScale: number,
	ReducedShakeScale: number,
}

export type Channel = { gen: number, startedAt: number? }

-- R-review: reducedMotion / cameraMotion are the global camera motion policy (MotionPolicy.still: Reduced Motion
-- or Camera Motion 0 = no FOV motion at all); optional so a caller without them keeps the R177 behaviour.
export type Settings = {
	tier: string,
	reducedEffects: boolean,
	reducedShake: boolean,
	reducedMotion: boolean?,
	cameraMotion: number?,
}

local function smoothstep(x: number): number
	local t = math.clamp(x, 0, 1)
	return t * t * (3 - 2 * t)
end

function SurgeCameraLogic.total(beats: { Beat }): number
	local last = beats[#beats]
	return if last then last[2] else 0
end

-- FOV offset in degrees `elapsed` seconds into the cinematic; exactly 0 before it starts and from the end on.
function SurgeCameraLogic.offsetAt(beats: { Beat }, elapsed: number): number
	if elapsed <= 0 or elapsed >= SurgeCameraLogic.total(beats) then
		return 0
	end
	for _, beat in beats do
		local from, to = beat[1], beat[2]
		if elapsed < to then
			local alpha = if to > from then (elapsed - from) / (to - from) else 1
			return beat[3] + (beat[4] - beat[3]) * smoothstep(alpha)
		end
	end
	return 0
end

-- 0 = the camera never moves (Reduced Effects); 0.5 on Low or Reduced Shake; 1 otherwise.
function SurgeCameraLogic.amplitude(settings: Settings, config: SurgeConfig): number
	local motion = math.clamp(settings.cameraMotion or 1, 0, 1)
	if settings.reducedEffects or settings.reducedMotion == true or motion <= 0 then
		return 0 -- R-review: the whole FOV owner follows the global motion policy, not only the punches
	end
	local amp = motion
	if settings.tier == "Low" then
		amp *= config.LowScale
	end
	if settings.reducedShake then
		amp *= config.ReducedShakeScale
	end
	return amp
end

-- Degrees of reveal rotation (capped at the drop's 0.6°); 0 on Low, Reduced Shake or Reduced Effects.
function SurgeCameraLogic.revealShake(settings: Settings, config: SurgeConfig): number
	if settings.reducedEffects or settings.reducedShake or settings.tier == "Low" then
		return 0
	end
	if settings.reducedMotion == true or (settings.cameraMotion or 1) <= 0 then
		return 0 -- R-review: the delayed reveal shake checks the same global policy when it fires
	end
	return math.clamp(config.RevealShake, 0, 0.6)
end

function SurgeCameraLogic.newChannel(): Channel
	return { gen = 0, startedAt = nil }
end

function SurgeCameraLogic.active(channel: Channel): boolean
	return channel.startedAt ~= nil
end

-- The new generation, or nil when a cinematic is already playing (duplicate notification: ignored).
function SurgeCameraLogic.start(channel: Channel, now: number): number?
	if channel.startedAt ~= nil then
		return nil
	end
	channel.gen += 1
	channel.startedAt = now
	return channel.gen
end

function SurgeCameraLogic.isCurrent(channel: Channel, gen: number): boolean
	return channel.startedAt ~= nil and channel.gen == gen
end

-- The FOV to write this frame and whether the cinematic is over (then the channel is idle and fov == base).
function SurgeCameraLogic.sample(
	channel: Channel,
	now: number,
	base: number,
	amplitude: number,
	config: SurgeConfig
): (number, boolean)
	local startedAt = channel.startedAt
	if startedAt == nil then
		return base, true
	end
	local elapsed = now - startedAt
	if elapsed >= SurgeCameraLogic.total(config.Beats) then
		channel.startedAt = nil
		return base, true
	end
	return base + SurgeCameraLogic.offsetAt(config.Beats, elapsed) * amplitude, false
end

-- R-review: who owns the view this frame. While another CameraFollow holder (the picker or any other) owns it,
-- SurgeCamera drops its Surge and punches ONCE ("yield") and then writes nothing ("wait"); when ownership comes
-- back it writes the exact base once ("restore") and goes idle. Otherwise it writes as usual ("write").
function SurgeCameraLogic.ownership(held: boolean, yielded: boolean): "write" | "yield" | "wait" | "restore"
	if held then
		return if yielded then "wait" else "yield"
	end
	return if yielded then "restore" else "write"
end

-- Stops the cinematic; true when one was playing (the owner then writes the base back).
function SurgeCameraLogic.cancel(channel: Channel): boolean
	if channel.startedAt == nil then
		return false
	end
	channel.startedAt = nil
	channel.gen += 1
	return true
end

-- ───────── FOV punch (Combat Feel Plan step 4, codex/hit-vfx) ─────────
-- Short FOV kicks for the LOCAL player's own server-confirmed hits and dashes, through the same owner, so
-- SurgeCamera stays the only FOV writer. Each punch rises over `rise` s to `peak` degrees then eases back over
-- `fall` s to exactly 0. Overlapping punches sum; the punch sum and the punch + Surge total are both clamped to
-- Min..Max (+6 / -12). Amplitude 0 (no punch at all) while the picker / CameraFollow holds the camera, under Reduced
-- Motion, at Camera Motion 0 or under Reduced Effects; Low tier x LowScale; otherwise x Camera Motion (0-1).
export type PunchShape = { peak: number, rise: number, fall: number }
export type BeatShape = { peak: number, rise: number, fall: number, beats: { Beat } } -- gap 8: a multi-beat curve
export type PunchConfig = {
	Heavy: PunchShape,
	Ender: PunchShape,
	Dash: PunchShape,
	Parry: PunchShape, -- gap 4: the blocker's own perfect block
	Confirm: BeatShape, -- gap 8: the Surge confirm beat (a `beats` curve)
	Max: number,
	Min: number,
	LowScale: number,
	MaxActive: number,
}
export type PunchKind = "Heavy" | "Ender" | "Dash" | "Parry" | "Confirm"
-- R-review: `peak` is the UNSCALED shape peak; `amp` is the amplitude when the punch was admitted. The live
-- amplitude is applied per frame (liveScale), so nothing is ever multiplied into stored state (no drift).
export type Punch = {
	at: number,
	peak: number,
	rise: number,
	fall: number,
	amp: number,
	kind: PunchKind?,
	beats: { Beat }?,
}
export type PunchState = { punches: { Punch } }
export type PunchPrefs = {
	tier: string,
	reducedEffects: boolean,
	reducedMotion: boolean,
	cameraMotion: number,
	held: boolean,
}

function SurgeCameraLogic.newPunches(): PunchState
	return { punches = {} }
end

function SurgeCameraLogic.punchAmplitude(prefs: PunchPrefs, config: PunchConfig): number
	if prefs.held or prefs.reducedMotion or prefs.reducedEffects then
		return 0
	end
	local motion = math.clamp(prefs.cameraMotion, 0, 1)
	if motion <= 0 then
		return 0
	end
	return motion * (if prefs.tier == "Low" then config.LowScale else 1)
end

-- Which punch a landed HitFx earns: only the local attacker's Heavy or Ender on a hit, guard break or counter.
-- Gap 4: a perfect block (Kind 2) punches +2 deg for the BLOCKER only (`mineVictim`: the HitFx Victim is you).
function SurgeCameraLogic.punchForHit(
	weight: string?,
	kind: number,
	mineAttacker: boolean,
	mineVictim: boolean?
): PunchKind?
	if kind == 2 then
		return if mineVictim == true then "Parry" else nil
	end
	if not mineAttacker or not (kind == 0 or kind == 3 or kind == 4) then
		return nil
	end
	if weight == "Ender" then
		return "Ender"
	elseif weight == "Heavy" then
		return "Heavy"
	end
	return nil
end

-- The server's dash MoveFx ids are "Dash.<direction>" (CombatService); a dash punches only for your own fighter.
function SurgeCameraLogic.punchForMove(moveId: string, isLocal: boolean): PunchKind?
	if isLocal and string.sub(moveId, 1, 5) == "Dash." then
		return "Dash"
	end
	return nil
end

local function punchLength(punch: Punch): number
	local beats = punch.beats
	return if beats then SurgeCameraLogic.total(beats) else punch.rise + punch.fall
end
SurgeCameraLogic.punchLength = punchLength

function SurgeCameraLogic.punchEnvelope(punch: Punch, elapsed: number): number
	local beats = punch.beats
	if beats then
		return SurgeCameraLogic.offsetAt(beats, elapsed) -- gap 8: a multi-beat curve, exactly 0 at its end
	end
	if elapsed <= 0 or elapsed >= punch.rise + punch.fall then
		return 0
	end
	if elapsed < punch.rise then
		return punch.peak * smoothstep(elapsed / punch.rise)
	end
	return punch.peak * (1 - smoothstep((elapsed - punch.rise) / punch.fall))
end

local function prunePunches(state: PunchState, now: number)
	local kept = {}
	for _, punch in state.punches do
		if now - punch.at < punchLength(punch) then
			table.insert(kept, punch)
		end
	end
	state.punches = kept
end

-- Adds one punch scaled by `amplitude`; false (nothing added) at amplitude 0. Oldest dropped past MaxActive.
function SurgeCameraLogic.addPunch(
	state: PunchState,
	now: number,
	kind: PunchKind,
	amplitude: number,
	config: PunchConfig
): boolean
	if amplitude <= 0 then
		return false
	end
	prunePunches(state, now)
	local shape = (config :: any)[kind] :: BeatShape?
	if not shape then
		return false
	end
	table.insert(state.punches, {
		at = now,
		peak = shape.peak,
		rise = shape.rise,
		fall = shape.fall,
		amp = amplitude,
		kind = kind,
		beats = shape.beats,
	})
	while #state.punches > config.MaxActive do
		table.remove(state.punches, 1)
	end
	return true
end

-- The clamped punch offset this frame and whether every punch is over (then the offset is exactly 0).
-- R-review no-jump policy for a live setting change: a drop (High -> Low, Camera Motion 1 -> 0.25) applies at
-- once; a rise (Low -> High) never lifts an effect that is already playing above the scale it started at, so
-- the view never jumps out. The next punch / Surge starts at the new scale.
function SurgeCameraLogic.liveScale(admitted: number, current: number): number
	local a, c = admitted, current
	if a ~= a or c ~= c then
		return 0
	end
	return math.clamp(math.min(a, c), 0, 1)
end

-- `amplitude` = the CURRENT punch amplitude (punchAmplitude now); omitted = each punch's admitted amplitude.
function SurgeCameraLogic.punchOffset(
	state: PunchState,
	now: number,
	config: PunchConfig,
	amplitude: number?
): (number, boolean)
	prunePunches(state, now)
	if #state.punches == 0 then
		return 0, true
	end
	local sum = 0
	for _, punch in state.punches do
		local scale = SurgeCameraLogic.liveScale(punch.amp, amplitude or punch.amp)
		sum += SurgeCameraLogic.punchEnvelope(punch, now - punch.at) * scale
	end
	return math.clamp(sum, config.Min, config.Max), false
end

-- Drops every punch; true when any was live (the owner then writes the base back).
function SurgeCameraLogic.clearPunches(state: PunchState): boolean
	local had = #state.punches > 0
	state.punches = {}
	return had
end

-- Gap 8: drops only the punches of one kind (the confirm beat cut on Surge end); true when any was dropped.
function SurgeCameraLogic.clearKind(state: PunchState, kind: PunchKind): boolean
	local kept = {}
	for _, punch in state.punches do
		if punch.kind ~= kind then
			table.insert(kept, punch)
		end
	end
	local dropped = #kept < #state.punches
	state.punches = kept
	return dropped
end

-- One frame's FOV from the Surge sample (already base + offset) and the punch offset, clamped to Min..Max.
function SurgeCameraLogic.combine(surgeFov: number, punch: number, base: number, config: PunchConfig): number
	local offset = (surgeFov - base) + punch
	if offset == 0 then
		return base
	end
	return base + math.clamp(offset, config.Min, config.Max)
end

-- ───────── R232 lifecycle (Codex R-review 2026-10-23, hit-vfx MUST FIX) ─────────
-- Who owns what is tracked here, apart from the camera instance and from whether an envelope is still live: the
-- old controller cleaned up only `if surge or punch`, so after a yield (both channels already empty) a replaced
-- CurrentCamera was never released, `yielded` stayed true and every later punch()/play() was refused.
--   owned    the camera the render step writes (nil = idle)
--   bound    the render step is bound (the binding, not the envelopes, decides cleanup)
--   yielded  another holder owns the view: write nothing until it lets go, then the exact base once
-- Every action returns (unbind, write): unbind the render step, and the ONE camera to write BaseFov to (nil = no
-- write). A write only ever targets the camera that is current right now and never while another holder holds it.
export type Life = { owned: any?, bound: boolean, yielded: boolean }

function SurgeCameraLogic.newLife(): Life
	return { owned = nil, bound = false, yielded = false }
end

-- May a new Surge / punch start on `current`? Never while yielded, never on a camera other than the owned one.
function SurgeCameraLogic.lifeAdmit(life: Life, current: any?): boolean
	return current ~= nil and not life.yielded and (life.owned == nil or life.owned == current)
end

-- An admitted effect binds to `current`; true when the render step must be bound now.
function SurgeCameraLogic.lifeBind(life: Life, current: any): boolean
	life.owned = current
	if life.bound then
		return false
	end
	life.bound = true
	return true
end

-- Envelopes are over (or were cancelled while we drive the view): go idle, base back on the owned camera only if
-- it is still the current one and nobody else holds the view.
function SurgeCameraLogic.lifeRelease(life: Life, current: any?, held: boolean): (boolean, any?)
	local camera = life.owned
	local write = if not life.yielded and not held and camera ~= nil and camera == current then camera else nil
	life.owned = nil
	life.yielded = false
	local unbind = life.bound
	life.bound = false
	return unbind, write
end

-- Another holder took the view (the picker opening): drop to "yielded" if we are bound; no write.
function SurgeCameraLogic.lifeYield(life: Life)
	if life.bound then
		life.yielded = true
	end
end

-- cancel() (death, respawn, Reduced Effects): the caller has cleared the Surge and punches. Unconditional on the
-- binding: while driving, release (base on the current camera); while yielded, keep waiting for the holder to let
-- go so the exact base is restored once then (no write into its view now).
function SurgeCameraLogic.lifeCancel(life: Life, current: any?, held: boolean): (boolean, any?)
	if not life.bound then
		life.owned = nil
		life.yielded = false
		return false, nil
	end
	if life.yielded and current ~= nil then
		life.owned = current
		return false, nil
	end
	return SurgeCameraLogic.lifeRelease(life, current, held)
end

-- CurrentCamera was replaced (the signal, or the step finding a mismatch). The caller has cleared the Surge and
-- punches. The obsolete camera is never written. Under someone else's hold: follow the new camera, still yielded,
-- and restore the base on IT once the hold ends. Otherwise: go idle and put the exact base on the new camera once.
function SurgeCameraLogic.lifeCameraChanged(life: Life, current: any?, held: boolean): (boolean, any?)
	if not life.bound then
		life.owned = nil
		life.yielded = false
		return false, nil
	end
	if current ~= nil and (life.yielded or held) then
		life.owned = current
		life.yielded = true
		return false, nil
	end
	life.owned = nil
	life.yielded = false
	life.bound = false
	return true, current
end

-- One frame's decision: "changed" (CurrentCamera is not the owned camera: lifeCameraChanged), else ownership().
-- On "restore" the hold is over, so the yield ends here and the caller's lifeRelease writes the exact base once.
function SurgeCameraLogic.lifeStep(
	life: Life,
	current: any?,
	held: boolean
): "changed" | "write" | "yield" | "wait" | "restore"
	if life.owned == nil or life.owned ~= current then
		return "changed"
	end
	local own: "changed" | "write" | "yield" | "wait" | "restore" = SurgeCameraLogic.ownership(held, life.yielded)
	if own == "restore" then
		life.yielded = false
	end
	return own
end

return SurgeCameraLogic
