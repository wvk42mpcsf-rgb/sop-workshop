--!strict
-- Combat Feel Plan step 4 (codex/hit-vfx), the pure half of Vfx/HitVfx: the hit flash mode, flash life, spark
-- counts and the smear gate / hand / window. Values are Config.Feel.HitVfx (PROPOSALS); the FOV punch is
-- Shared/Logic/SurgeCameraLogic's punch channel (SurgeCamera stays the only FOV writer). Client-only cosmetics.
local HitVfxLogic = {}

export type Weight = "Light" | "Heavy" | "Ender"
export type HitVfxConfig = {
	FlashLife: { Light: number, Heavy: number, Ender: number },
	FlashPriority: number,
	Sparks: { Light: number, Heavy: number, Ender: number },
	CoreShare: number,
	ReducedMotionSparkScale: number,
	SparkLife: number,
	SparkSpeed: { number },
	SmearLife: number,
	SmearWidth: number,
	BlockSparks: number?, -- gap 4
	GuardSideOffset: number?, -- gap 4
}
export type FlashMode = "white" | "outline"
export type SmearPrefs = {
	tier: string,
	reducedEffects: boolean,
	reducedMotion: boolean,
	phone: boolean,
	isLocal: boolean,
}

-- Landed contact only: a hit, a guard break or a counter (never blocked, parried or immune).
function HitVfxLogic.lands(kind: number): boolean
	return kind == 0 or kind == 3 or kind == 4
end

-- Gap 4: a plain block (Kind 1) shows sparks on the guard side only; nothing else does (a perfect block has its
-- own flash / ting / poses, an immune hit stays quiet).
function HitVfxLogic.guardSparks(kind: number): boolean
	return kind == 1
end

-- Gap 4: where the guard sparks go, as a flat offset from the blocker toward the attacker (dx, dz unit * offset).
-- No attacker or the same spot: straight out of the blocker's look (lx, lz).
function HitVfxLogic.guardSide(dx: number, dz: number, lx: number, lz: number, config: HitVfxConfig): (number, number)
	local offset = config.GuardSideOffset or 1.4
	local length = math.sqrt(dx * dx + dz * dz)
	if length ~= length or length < 1e-3 then
		dx, dz, length = lx, lz, math.sqrt(lx * lx + lz * lz)
	end
	if length ~= length or length < 1e-3 then
		return 0, 0
	end
	return dx / length * offset, dz / length * offset
end

-- Authored guard-spark counts (before VfxBudget.burst), halved under Reduced Motion like hit sparks.
function HitVfxLogic.guardSparkCount(reducedMotion: boolean, config: HitVfxConfig): number
	local count = config.BlockSparks or 0
	if reducedMotion and count > 0 then
		count = math.max(1, math.floor(count * config.ReducedMotionSparkScale + 0.5))
	end
	return count
end

-- White fill only when Flashing Lights is on, Reduced Effects AND Reduced Motion are off and the shared flash rate
-- counter has room; otherwise the hero-tint outline (R214: Reduced Motion wins over Flashing Lights, like the FOV punch).
function HitVfxLogic.flashMode(
	flashingLights: boolean,
	reducedEffects: boolean,
	underRate: boolean,
	reducedMotion: boolean?
): FlashMode
	if flashingLights and not reducedEffects and not reducedMotion and underRate then
		return "white"
	end
	return "outline"
end

function HitVfxLogic.flashLife(weight: Weight, config: HitVfxConfig): number
	return config.FlashLife[weight]
end

-- Authored spark counts (colour, white core) BEFORE VfxBudget.burst scales them for tier / Reduced Effects.
function HitVfxLogic.sparkCounts(weight: Weight, reducedMotion: boolean, config: HitVfxConfig): (number, number)
	local count = config.Sparks[weight]
	if reducedMotion then
		count = math.max(1, math.floor(count * config.ReducedMotionSparkScale + 0.5))
	end
	local core = math.floor(count * config.CoreShare + 0.5)
	return count, core
end

-- The smear Trail: never under Reduced Effects / Reduced Motion or on Low; a phone draws only your own swings.
function HitVfxLogic.smearAllowed(prefs: SmearPrefs): boolean
	if prefs.reducedEffects or prefs.reducedMotion or prefs.tier == "Low" then
		return false
	end
	if prefs.phone and not prefs.isLocal then
		return false
	end
	return true
end

-- The striking hand: odd chain steps (1, 3) jab right, even (2, 4) jab left; anything else swings right.
function HitVfxLogic.smearHand(chainIndex: number?): "RightHand" | "LeftHand"
	if chainIndex and chainIndex % 2 == 0 then
		return "LeftHand"
	end
	return "RightHand"
end

-- Seconds from the move start until the smear turns on (the whoosh lead before first contact) and its life.
function HitVfxLogic.smearWindow(smearOn: number?, config: HitVfxConfig): (number?, number)
	if smearOn == nil then
		return nil, 0
	end
	return math.max(0, smearOn), config.SmearLife
end

return HitVfxLogic
