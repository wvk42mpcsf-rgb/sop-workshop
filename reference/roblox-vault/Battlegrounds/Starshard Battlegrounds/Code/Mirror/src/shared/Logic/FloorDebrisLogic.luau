--!strict
-- graphics-r1 (10:25 steer, Owner's TSB fight reference): destructible-looking floor debris, the pure half.
-- Vfx/FloorDebris applies it with a fixed pool of plain Parts (no Instance.new per hit, no asset ids):
--   * Only a server Heavy / Ender hit (HitFx.Weight) or a guard break that lands near the floor.
--   * Chunks per burst by tier: Low 0, Medium 6, High 12 (Config.Feel.DebrisCount, the same table Feel uses).
--   * Off under Reduced Motion (flying chunks are motion) and Reduced Effects; the pool never grows past PoolMax.
--   * At most one burst per MinGap seconds; a burst only takes chunks that are idle (the oldest busy chunk is
--     never stolen, so nothing pops mid-flight).
local FloorDebrisLogic = {}

export type Config = {
	PoolMax: number, -- chunks ever built
	MinGap: number, -- seconds between bursts
	Life: number, -- seconds a chunk is out
	FloorReach: number, -- studs below the hit point to look for floor
	Counts: { [string]: number }, -- per tier
}

export type Pool = {
	busyUntil: { number }, -- per chunk index, 0 = idle
	built: number,
	lastBurst: number,
}

export type Gate = {
	weight: string?,
	kind: number,
	tier: string,
	reducedMotion: boolean,
	reducedEffects: boolean,
	now: number,
}

function FloorDebrisLogic.newPool(): Pool
	return { busyUntil = {}, built = 0, lastBurst = -math.huge }
end

-- HitFx.Kind 0 hit / 4 countered with a Heavy or Ender weight, or 3 guard broken.
function FloorDebrisLogic.eligible(weight: string?, kind: number): boolean
	if kind == 3 then
		return true
	end
	return (kind == 0 or kind == 4) and (weight == "Heavy" or weight == "Ender")
end

-- How many chunks this hit gets (0 = no burst). Does not reserve anything.
function FloorDebrisLogic.count(g: Gate, config: Config): number
	if not FloorDebrisLogic.eligible(g.weight, g.kind) then
		return 0
	end
	if g.reducedMotion or g.reducedEffects then
		return 0
	end
	local n = config.Counts[g.tier] or 0
	if g.weight ~= "Ender" and g.kind ~= 3 then
		n = math.floor(n / 2) -- a Heavy chips the floor; an Ender / guard break breaks it
	end
	return math.clamp(n, 0, config.PoolMax)
end

-- Reserves up to `want` idle chunks (building new ones while under PoolMax). Returns the chunk indices; an
-- index > the old `built` is a chunk the caller must build now. Empty when inside MinGap.
function FloorDebrisLogic.take(pool: Pool, want: number, now: number, config: Config): { number }
	local out = {}
	if want <= 0 or now - pool.lastBurst < config.MinGap then
		return out
	end
	for i = 1, pool.built do
		if #out >= want then
			break
		end
		if pool.busyUntil[i] <= now then
			table.insert(out, i)
		end
	end
	while #out < want and pool.built < config.PoolMax do
		pool.built += 1
		pool.busyUntil[pool.built] = 0
		table.insert(out, pool.built)
	end
	if #out > 0 then
		pool.lastBurst = now
		for _, i in out do
			pool.busyUntil[i] = now + config.Life
		end
	end
	return out
end

-- Chunks currently out (for the budget readout / tests).
function FloorDebrisLogic.busy(pool: Pool, now: number): number
	local n = 0
	for i = 1, pool.built do
		if pool.busyUntil[i] > now then
			n += 1
		end
	end
	return n
end

-- Cancel everything (Reduced Motion / Reduced Effects turned on): every chunk is idle again.
function FloorDebrisLogic.clear(pool: Pool)
	for i = 1, pool.built do
		pool.busyUntil[i] = 0
	end
end

return FloorDebrisLogic
