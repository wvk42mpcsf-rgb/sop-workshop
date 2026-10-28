--!strict
-- Combat-feel math (Lead Dev's Codex combat-feel drop, R134, integrated on branch feel-integration).
-- Pure functions so the Lune specs can run them without Roblox services; Feel.luau does the presentation.
-- R136: the server stamps every HitFx with `Weight` from its own move data (FeelLogic.serverWeight), so the
-- client no longer guesses the attacker or the move; the damage-based helpers below stay for the drop's specs.
local Types = require("../Data/Types")

local FeelLogic = {}

export type FeelConfig = {
	HitStopLight: number,
	HitStopHeavy: number,
	HitStopEnder: number,
	HitStopMax: number,
	HitStopParry: number?, -- gap 4: Kind 2 (perfect block); nil = the old light tick
	HitStopBlock: number?, -- gap 4: Kind 1 (plain block); nil = the old light tick
	HitStopDamageScale: number,
	HitStopHeavyDamage: number,
	HitStopEnderDamage: number,
	ShakeLight: number,
	ShakeHeavy: number,
	ShakeEnder: number,
	ShakeFalloff: { near: number, far: number },
	ShakeDuration: number,
	ShakeProfile: { [string]: ShakeShape }?,
	ComboStop: { step: number, LightFloor: number, HeavyFloor: number }?,
	AttackerShare: { [string]: number }?,
	FinisherDim: { Ender: number, SurgeEnder: number, hold: number, back: number }?,
	Landing: { minFall: number, floorReach: number, dust: number, shake: number, cooldown: number }?,
	ComboPitch: { step: number, cap: number }?,
	ImpactFrameContrastMax: number,
	ImpactFrameBrightnessMax: number,
	DebrisLife: number,
	DebrisCount: { Low: number, Medium: number, High: number },
}

export type Weight = "Light" | "Heavy" | "Ender"
export type ShakeShape = { duration: number, freq: number, bias: number }
export type Shake = { peak: number, duration: number, freq: number, bias: number }
export type Grade = { brightness: number, contrast: number, saturation: number, hold: number, back: number }
export type Landing = { dust: number, shake: number }

-- HitFx kinds: 0 hit, 1 blocked, 2 parried, 3 guard broken, 4 countered, 5 immune.
local SOFT_KINDS = { [1] = true, [2] = true, [5] = true }

function FeelLogic.shakeFalloff(distance: number, near: number, far: number): number
	if distance ~= distance or distance <= near then
		return 1
	end
	if distance >= far then
		return 0
	end
	return 1 - (distance - near) / math.max(0.001, far - near)
end

-- Weight class inferred from damage, kind and `big` alone (the drop's original rule, kept for its specs).
-- Live hits use the server's HitFx.Weight instead (see FeelLogic.hitWeight).
function FeelLogic.weight(damage: number, kind: number, big: boolean, config: FeelConfig): Weight
	if SOFT_KINDS[kind] then
		return "Light"
	end
	if kind == 3 or damage >= config.HitStopEnderDamage then
		return "Ender"
	end
	if big or damage >= config.HitStopHeavyDamage then
		return "Heavy"
	end
	return "Light"
end

function FeelLogic.hitStopForDamage(damage: number, kind: number, big: boolean, config: FeelConfig): number
	if SOFT_KINDS[kind] then
		return config.HitStopLight -- blocked, parried and immune hits: a short tick, no damage scaling
	end
	local weight = FeelLogic.weight(damage, kind, big, config)
	local value = if weight == "Ender"
		then config.HitStopEnder
		elseif weight == "Heavy" then config.HitStopHeavy
		else config.HitStopLight + math.max(0, damage) * config.HitStopDamageScale
	if weight == "Light" then
		value = math.min(value, config.HitStopHeavy)
	end
	return math.clamp(value, 0, config.HitStopMax)
end

function FeelLogic.shakeForDamage(damage: number, kind: number, big: boolean, config: FeelConfig): number
	if SOFT_KINDS[kind] then
		return config.ShakeLight * 0.5
	end
	local weight = FeelLogic.weight(damage, kind, big, config)
	return if weight == "Ender"
		then config.ShakeEnder
		elseif weight == "Heavy" then config.ShakeHeavy
		else config.ShakeLight
end

-- R135 (the drop's later chain-tier pass, adapted to §7): the weight of a known move's hit. Per Claude's spec,
-- M1 1..n-1 are light (40 ms), the chain's last M1, the launcher, the slam and skills are heavy (90 ms), and
-- `ender` hits are enders (140 ms). `chainIndex` is nil for anything that is not a plain chain M1.
function FeelLogic.moveWeight(chainIndex: number?, chainLength: number?, ender: boolean?): Weight
	if ender then
		return "Ender"
	end
	if chainIndex and chainLength and chainIndex < chainLength then
		return "Light"
	end
	return "Heavy"
end

-- 1-based position of `move` in the hero's M1 chain, or nil for the launcher, slam, skills and anything else.
function FeelLogic.chainIndexOf(hero: Types.Hero, move: Types.Move): number?
	for index, m1 in hero.m1.chain do
		if m1.id == move.id then
			return index
		end
	end
	return nil
end

-- R138: per-hero move feel, one entry per stable hero id (not per motif: Ferrovane shares Rubblefist's "Stone"
-- motif, Hexcharge shares Cinderstreak's "Ember", and Talonix and Skipstep (Hopscotch) share Prismshade's "Prism").
-- Presentation only: an entry picks which of the hero's moves get a wind-up cue and/or a ground crack, and their
-- colours, always a key of that hero's own palette (R142). Wind-up timing always comes from the move data
-- (MoveLookup.firstImpact) and hit-stop always from the server's HitFx.Weight, so no entry carries a startup time
-- or a freeze of its own. An entry replaces the generic cue for its moves (windupSource picks one cue per start).
export type PaletteKey = "primary" | "secondary" | "trim" | "glow" | "skin" | "aura"
export type FeelColor = PaletteKey
export type HeroFeel = {
	heavyM1: boolean?, -- the chain finisher, the launcher and the slam
	moves: { [string]: boolean }?, -- other move ids (skills) that get the wind-up only
	windup: FeelColor,
	crack: { debris: FeelColor, ring: FeelColor }?, -- heavy M1 clean hits / guard breaks crack the ground
}

-- Generic anticipation threshold (s): moves without a hero entry get the generic cue from this startup on, and a
-- hero entry only binds skills at least this slow (Lead Dev's Codex HeroFeel roster rule), so every cue can be read.
FeelLogic.SLOW_STARTUP = 0.25

-- Freezes an entry; the parameter type checks its palette keys at the call site.
local function feelEntry(feel: HeroFeel): HeroFeel
	if feel.crack then
		table.freeze(feel.crack)
	end
	return table.freeze(feel)
end

local function moveSet(ids: { string }): { [string]: boolean }
	local set: { [string]: boolean } = {}
	for _, id in ids do
		set[id] = true
	end
	return table.freeze(set)
end

FeelLogic.HeroFeel = table.freeze({
	-- Rubblefist (R135, Lead Dev's Codex MoveFx drop): jade wind-up on heavy M1s, mossy debris + jade ring on impact.
	Stone = feelEntry({
		heavyM1 = true,
		windup = "glow",
		crack = { debris = "trim", ring = "glow" },
	}),
	-- Cinderstreak (R138, Lead Dev's Codex cinderstreak-feel drop): Comet Dive anticipation in ember orange. Comet Dive
	-- is slow enough (0.45 s) that the generic cue already fired for it, so this entry replaces that cue rather than
	-- adding a second one. Its hits stay on the shared server tier (Heavy, 90 ms). R142: the drop's literal
	-- (255, 153, 54) is not in Cinderstreak's palette, so the cue now uses its palette glow (ember orange).
	Ember = feelEntry({
		moves = moveSet({ "Ember.CometDive" }),
		windup = "glow",
	}),
	-- R142, Lead Dev's Codex HeroFeel roster drop (design only), bound to the real registry. Colour = the hero's palette
	-- key nearest the design's cue hex; moves = the design's named wind-up moves that exist and start >= 0.25 s.
	-- Shieldwright: sunrise buckler glint, design #FFD45C = palette glow exactly. Shield Charge and the Surge
	-- finisher Daybreak Drop (Rally Stance, the "shield raise", has no hit, so it has no first impact).
	Shield = feelEntry({
		moves = moveSet({ "Shield.ShieldCharge", "Shield.DaybreakDrop" }),
		windup = "glow",
	}),
	-- Prismshade: refraction facets, design pale aqua #8FF5F0 -> glow. Prism Burst (Bubble / Dome have no hit).
	Prism = feelEntry({
		moves = moveSet({ "Prism.PrismBurst" }),
		windup = "glow",
	}),
	-- Jadewind (id Tenfold): cyclone spear ribbons, design teal #4FE3D0 -> glow (teal wind). Rising Cyclone and the
	-- Surge ender Spiral Gale; the Spear Thrust M1s are too fast to read (0.114 s).
	Tenfold = feelEntry({
		moves = moveSet({ "Tenfold.RisingCyclone", "Tenfold.SpiralGale" }),
		windup = "glow",
	}),
	-- Talonix: hex-tech drone marks, design indigo-violet #7A6BFF is not in the palette; nearest key is trim
	-- (silver). Drone Swarm Cage (the design's "drone cage"); Tag Drone and Chain Dash start too fast to read.
	Talonix = feelEntry({
		moves = moveSet({ "Talonix.DroneSwarmCage" }),
		windup = "trim",
	}),
	-- Ferrovane: magnetic filings + floating plate, design iron-blue #5F8FFF -> glow (magnetic blue). Surf Plate (plate
	-- draw) and Scrap Storm (metal throw). Never Rubblefist's heavy-M1 cue or crack, though both share the Stone motif.
	Ferrovane = feelEntry({
		moves = moveSet({ "Ferrovane.SurfPlate", "Ferrovane.ScrapStorm" }),
		windup = "glow",
	}),
	-- Hexcharge: hex tokens + kinetic spark, design hot pink #FF4FB8 is not in the palette; nearest key is trim
	-- (lilac), which also keeps it apart from Cinderstreak's orange (shared Ember motif). The Surge finisher Grand
	-- Hex (Hexcharge.SurgeDetonate); the token throws start too fast and there is no staff move.
	Hexcharge = feelEntry({
		moves = moveSet({ "Hexcharge.SurgeDetonate" }),
		windup = "trim",
	}),
	-- Skipstep (id Hopscotch): blue star confetti, design #4F8BFF -> trim (star blue). The acrobatic drop
	-- Constellation Crash; the teleport (Blink Chain) is too fast and CombatFx gives it confetti instead.
	Hopscotch = feelEntry({
		moves = moveSet({ "Hopscotch.ConstellationCrash" }),
		windup = "trim",
	}),
	-- Roster homage pass (2026-10-23): the six new heroes, each a wind-up in its own palette glow on its slow
	-- skills (first impact >= 0.25 s). Presentation only.
	Storm = feelEntry({
		moves = moveSet({ "Storm.Skybolt", "Storm.SkySplitter" }),
		windup = "glow",
	}),
	Steel = feelEntry({
		moves = moveSet({ "Steel.FocusBeam", "Steel.SkyfallStrike" }),
		windup = "glow",
	}),
	Rift = feelEntry({
		moves = moveSet({ "Rift.RiftPull", "Rift.RiftCollapse" }),
		windup = "glow",
	}),
	Rune = feelEntry({
		moves = moveSet({ "Rune.EdictWave", "Rune.FinalEdict" }),
		windup = "glow",
	}),
	Claw = feelEntry({
		moves = moveSet({ "Claw.FangDive" }),
		windup = "glow",
	}),
	Swing = feelEntry({
		moves = moveSet({ "Swing.SkylineDrop" }),
		windup = "glow",
	}),
} :: { [string]: HeroFeel })

local function isHeavyM1(hero: Types.Hero, move: Types.Move, chainIndex: number?): boolean
	if chainIndex then
		return chainIndex >= #hero.m1.chain
	end
	return move.id == hero.m1.launcher.id or move.id == hero.m1.slam.id
end

-- RGB of a feel colour: a key of the hero's own palette. Unknown keys are white.
function FeelLogic.feelRgb(hero: Types.Hero, color: FeelColor): { number }
	local rgb = (hero.palette :: any)[color]
	return if rgb then rgb else { 255, 255, 255 }
end

-- RGB of the hero-specific wind-up for this move, or nil when the hero has none (the generic cue applies).
function FeelLogic.heroWindup(hero: Types.Hero, move: Types.Move, chainIndex: number?): { number }?
	local entry = FeelLogic.HeroFeel[hero.id]
	if not entry then
		return nil
	end
	if (entry.heavyM1 and isHeavyM1(hero, move, chainIndex)) or (entry.moves and entry.moves[move.id]) then
		return FeelLogic.feelRgb(hero, entry.windup)
	end
	return nil
end

-- Debris and ring RGB for a landed hit of this move, or nil. Only clean hits (0) and guard breaks (3) crack.
function FeelLogic.heroCrack(
	hero: Types.Hero,
	move: Types.Move,
	chainIndex: number?,
	kind: number
): ({ number }?, { number }?)
	local entry = FeelLogic.HeroFeel[hero.id]
	if not (entry and entry.crack and entry.heavyM1) or (kind ~= 0 and kind ~= 3) then
		return nil, nil
	end
	if not isHeavyM1(hero, move, chainIndex) then
		return nil, nil
	end
	return FeelLogic.feelRgb(hero, entry.crack.debris), FeelLogic.feelRgb(hero, entry.crack.ring)
end

-- Which wind-up a move start gets: the hero's own (one per start), else the generic cue on slow non-projectile
-- startups (>= `slowStartup` s), else none. Returns "hero", "generic" or nil.
function FeelLogic.windupSource(
	hero: Types.Hero?,
	move: Types.Move,
	chainIndex: number?,
	firstImpact: number?,
	slowStartup: number
): ("hero" | "generic")?
	if not firstImpact or firstImpact <= 0 then
		return nil
	end
	if hero and FeelLogic.heroWindup(hero, move, chainIndex) then
		return "hero"
	end
	if firstImpact >= slowStartup and move.kind ~= "Projectile" then
		return "generic"
	end
	return nil
end

-- SERVER: the §7 weight CombatService puts on a HitFx, from its own move data only (never from a client).
-- M1 1..n-1 Light, the chain's last M1, the launcher, the slam and skills Heavy, `ender` hits Ender.
function FeelLogic.serverWeight(hero: Types.Hero, move: Types.Move, hit: Types.Hit): Weight
	return FeelLogic.moveWeight(FeelLogic.chainIndexOf(hero, move), #hero.m1.chain, hit.ender)
end

-- CLIENT: the weight a HitFx is presented at. The server's `Weight` is used as sent, except that soft kinds
-- (blocked, parried, immune) stay light and a guard break is always an ender. A nil weight (never sent by
-- this schema) falls back to the damage rule.
function FeelLogic.hitWeight(
	damage: number,
	kind: number,
	big: boolean,
	serverWeight: Weight?,
	config: FeelConfig
): Weight
	if SOFT_KINDS[kind] then
		return "Light"
	end
	if kind == 3 then
		return "Ender"
	end
	return serverWeight or FeelLogic.weight(damage, kind, big, config)
end

function FeelLogic.hitStopForWeight(weight: Weight, kind: number, config: FeelConfig): number
	-- Gap 4 (codex/block-vfx-fix): a perfect block earns the Heavy pause for both bodies; a plain block a shorter
	-- tick than a light hit. Client presentation only: no server timer reads either value.
	if kind == 2 and config.HitStopParry then
		return math.clamp(config.HitStopParry, 0, config.HitStopMax)
	end
	if kind == 1 and config.HitStopBlock then
		return math.clamp(config.HitStopBlock, 0, config.HitStopLight)
	end
	if SOFT_KINDS[kind] then
		return config.HitStopLight
	end
	local value = if weight == "Ender"
		then config.HitStopEnder
		elseif weight == "Heavy" then config.HitStopHeavy
		else config.HitStopLight
	return math.clamp(value, 0, config.HitStopMax)
end

function FeelLogic.shakeForWeight(weight: Weight, kind: number, config: FeelConfig): number
	if SOFT_KINDS[kind] then
		return config.ShakeLight * 0.5
	end
	return if weight == "Ender"
		then config.ShakeEnder
		elseif weight == "Heavy" then config.ShakeHeavy
		else config.ShakeLight
end

-- graphics-r1 feel pass (Roblox Dev tips 2026-10-23). The full shake for a weight: peak from ShakeLight / Heavy /
-- Ender (soft kinds half a Light), shape from ShakeProfile (fallback: ShakeDuration, 18 Hz, no bias).
function FeelLogic.shakeProfile(weight: Weight, kind: number, config: FeelConfig): Shake
	local shape = config.ShakeProfile and config.ShakeProfile[if SOFT_KINDS[kind] then "Light" else weight]
	return {
		peak = FeelLogic.shakeForWeight(weight, kind, config),
		duration = if shape then shape.duration else config.ShakeDuration,
		freq = if shape then shape.freq else 18,
		bias = if shape then shape.bias else 0,
	}
end

-- Rotation offsets in degrees at time t of a T-long shake: quadratic decay (k = 1 - t/T, amp = peak * k * k),
-- fixed-frequency detuned sines (no per-frame random, so it never buzzes with frame rate), `bias` of the amplitude
-- pushed along the hit direction (dirX, dirY screen-space unit). Camera Motion scales it; 0 = none.
function FeelLogic.shakeAt(
	t: number,
	s: Shake,
	dirX: number,
	dirY: number,
	cameraMotion: number
): (number, number, number)
	if t < 0 or t >= s.duration or s.duration <= 0 or cameraMotion <= 0 then
		return 0, 0, 0
	end
	local k = 1 - t / s.duration
	local amp = s.peak * k * k * math.clamp(cameraMotion, 0, 1)
	local w = 2 * math.pi * s.freq
	local free = 1 - s.bias
	local kick = s.bias * k -- the directional part leans away from the hit and settles back
	local pitch = amp * (free * math.sin(w * t) + kick * -dirY)
	local yaw = amp * (free * math.sin(w * 1.13 * t + 1.7) + kick * dirX)
	local roll = amp * 0.35 * free * math.sin(w * 0.79 * t + 0.6)
	return pitch, yaw, roll
end

-- Combo-scaled hit-stop: combo is the server's hit count (1 = first). Light x0.9^(n-1) floor 0.6, Heavy floor 0.7,
-- Ender never scaled (the finisher always lands full).
function FeelLogic.comboStopScale(weight: Weight, combo: number?, config: FeelConfig): number
	local rule = config.ComboStop
	if not rule or weight == "Ender" then
		return 1
	end
	local n = math.max(1, math.floor(combo or 1))
	local floor = if weight == "Heavy" then rule.HeavyFloor else rule.LightFloor
	return math.max(floor, rule.step ^ (n - 1))
end

function FeelLogic.attackerShare(weight: Weight, config: FeelConfig): number
	local share = config.AttackerShare and config.AttackerShare[weight]
	return if share then math.clamp(share, 0, 1) else 1
end

-- The finisher dim (grade values) for a confirmed Ender, or nil: Reduced Motion / Reduced Effects skip it, soft
-- kinds never dim. No white anywhere (brightness goes DOWN), so it does not take a Flashing Lights flash slot.
function FeelLogic.finisherDim(
	weight: Weight,
	kind: number,
	surge: boolean,
	reducedMotion: boolean,
	reducedEffects: boolean,
	config: FeelConfig
): Grade?
	local rule = config.FinisherDim
	if not rule or weight ~= "Ender" or SOFT_KINDS[kind] or reducedMotion or reducedEffects then
		return nil
	end
	local dim = if surge then rule.SurgeEnder else rule.Ender
	return { brightness = -dim, contrast = dim * 1.2, saturation = dim * 0.6, hold = rule.hold, back = rule.back }
end

-- Landing beat for the local character: nil unless falling faster than minFall with a floor within reach.
-- Low tier halves the dust; Reduced Effects drops it; Reduced Motion / Camera Motion 0 drops the shake.
function FeelLogic.landingBeat(
	vy: number,
	floorDistance: number?,
	tier: string,
	reducedMotion: boolean,
	reducedEffects: boolean,
	cameraMotion: number,
	config: FeelConfig
): Landing?
	local rule = config.Landing
	if not rule or vy > -rule.minFall or floorDistance == nil or floorDistance > rule.floorReach then
		return nil
	end
	local dust = if reducedEffects then 0 elseif tier == "Low" then math.floor(rule.dust / 2) else rule.dust
	local shake = if reducedMotion or cameraMotion <= 0 then 0 else rule.shake * math.clamp(cameraMotion, 0, 1)
	return { dust = dust, shake = shake }
end

-- Hit audio pitch multiplier from the combo count: +2% per hit after the first, capped at +10%.
function FeelLogic.comboPitch(combo: number?, config: FeelConfig): number
	local rule = config.ComboPitch
	if not rule then
		return 1
	end
	local n = math.max(1, math.floor(combo or 1))
	return 1 + math.min(rule.cap, rule.step * (n - 1))
end

function FeelLogic.debrisBudget(tier: string, config: FeelConfig): number
	local counts = config.DebrisCount :: { [string]: number }
	return counts[tier] or config.DebrisCount.Low
end

return FeelLogic
