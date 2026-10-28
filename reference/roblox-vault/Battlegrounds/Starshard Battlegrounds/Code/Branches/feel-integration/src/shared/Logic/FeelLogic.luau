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
	HitStopDamageScale: number,
	HitStopHeavyDamage: number,
	HitStopEnderDamage: number,
	ShakeLight: number,
	ShakeHeavy: number,
	ShakeEnder: number,
	ShakeFalloff: { near: number, far: number },
	ShakeDuration: number,
	ImpactFrameTime: number,
	ImpactFrameMinDamage: number,
	ImpactFrameMax: number,
	ImpactFrameContrastMax: number,
	ImpactFrameBrightnessMax: number,
	DebrisLife: number,
	DebrisCount: { Low: number, Medium: number, High: number },
}

export type Weight = "Light" | "Heavy" | "Ender"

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
-- motif, Hexcharge shares Cinderstreak's "Ember"). Presentation only: an entry picks which of the hero's moves get
-- a wind-up cue and/or a ground crack, and their colours (a palette key or an RGB triple). Wind-up timing always
-- comes from the move data (MoveLookup.firstImpact) and hit-stop always from the server's HitFx.Weight, so no
-- entry carries a startup time or a freeze of its own.
export type FeelColor = string | { number }
export type HeroFeel = {
	heavyM1: boolean?, -- the chain finisher, the launcher and the slam
	moves: { [string]: boolean }?, -- other move ids (skills) that get the wind-up only
	windup: FeelColor,
	crack: { debris: FeelColor, ring: FeelColor }?, -- heavy M1 clean hits / guard breaks crack the ground
}

FeelLogic.HeroFeel = table.freeze({
	-- Rubblefist (R135, Lead Dev's Codex MoveFx drop): jade wind-up on heavy M1s, mossy debris + jade ring on impact.
	Stone = table.freeze({
		heavyM1 = true,
		windup = "glow",
		crack = table.freeze({ debris = "trim", ring = "glow" }),
	}),
	-- Cinderstreak (R138, Lead Dev's Codex cinderstreak-feel drop): Comet Dive anticipation in the drop's warm ember
	-- orange. Comet Dive is slow enough (0.45 s) that the generic cue already fired for it, so this entry replaces
	-- that cue rather than adding a second one. Its hits stay on the shared server tier (Heavy, 90 ms).
	Ember = table.freeze({
		moves = table.freeze({ ["Ember.CometDive"] = true }),
		windup = table.freeze({ 255, 153, 54 }),
	}),
} :: { [string]: HeroFeel })

local function isHeavyM1(hero: Types.Hero, move: Types.Move, chainIndex: number?): boolean
	if chainIndex then
		return chainIndex >= #hero.m1.chain
	end
	return move.id == hero.m1.launcher.id or move.id == hero.m1.slam.id
end

-- RGB of a feel colour: a palette key of the hero, or a literal triple. Unknown keys are white.
function FeelLogic.feelRgb(hero: Types.Hero, color: FeelColor): { number }
	if type(color) == "table" then
		return color
	end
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

function FeelLogic.debrisBudget(tier: string, config: FeelConfig): number
	local counts = config.DebrisCount :: { [string]: number }
	return counts[tier] or config.DebrisCount.Low
end

return FeelLogic
