--!strict
-- Client VFX budget math (Lead Dev's Codex vfx-budget drop, R139, ported on branch feel-integration, not main).
-- Pure: no services or Instances, so tests/VfxBudget.spec.luau runs it in Lune; Vfx/VfxBudget.luau applies it.
-- Port changes from the drop:
--   * Quality is the existing Controllers/Quality tier ("Low" / "Medium" / "High", from GraphicsTier.pick), not a
--     second 1-10 reading, so Automatic phones get a budget too and the two can never disagree.
--   * Particle scaling is GraphicsTier's particleScale (0.3 / 0.6 / 1) applied ONCE; the drop's own 0.35 / 0.65
--     scale would have stacked on it. The 100/s ceiling and the Reduced Effects 10% come from Config.Vfx.
--   * The shadow gate is GraphicsTier's `shadows` (High only) AND not Reduced Effects; the drop's quality >= 4 rule
--     was a second, looser shadow policy.
--   * Highlight ordering normalises missing fields first (nil vs false / nil vs 0 made the drop's sort comparator
--     inconsistent, which can make table.sort throw "invalid order function").
--   * Reduced Effects keeps ONE highlight (the local player's target) as the drop's cap said; the drop's client
--     turned every highlight off instead, so its cap of 1 was dead code.
--   * The Beam/Trail pool is keyed by template (the drop keyed by ClassName, so a pooled Beam cloned from one
--     template came back for another with the wrong width, texture and colour) and every checkout carries a token,
--     so a lifetime timer from an earlier checkout can't release the same instance after it was reused.
local VfxBudgetLogic = {}

export type Tier = "Low" | "Medium" | "High"

export type VfxConfig = {
	EmitterRateMax: number, -- particles per second per emitter (mobile guidance)
	ReducedRateScale: number, -- Reduced Effects multiplier on emitter rates and bursts
	HighlightCap: { Low: number, Medium: number, High: number },
	ReducedHighlightCap: number,
	PoolMax: number, -- idle Beams/Trails kept per template
}

export type HighlightRequest = {
	target: any,
	isLocalTarget: boolean?,
	priority: number?,
	distance: number?,
	requestedAt: number?,
}

-- ───────── caps and scales ─────────

function VfxBudgetLogic.highlightCap(tier: string, reducedEffects: boolean, config: VfxConfig): number
	if reducedEffects then
		return config.ReducedHighlightCap
	end
	local caps = config.HighlightCap :: { [string]: number }
	return caps[tier] or config.HighlightCap.Low
end

-- Particles per second for an authored rate: the 100/s ceiling first, then the tier's particleScale once, then
-- Reduced Effects. Rounded to whole particles; NaN and negatives are 0.
function VfxBudgetLogic.emitterRate(
	authored: number,
	particleScale: number,
	reducedEffects: boolean,
	config: VfxConfig
): number
	if authored ~= authored or authored <= 0 then
		return 0
	end
	local scale = particleScale * (if reducedEffects then config.ReducedRateScale else 1)
	return math.floor(math.min(authored, config.EmitterRateMax) * scale + 0.5)
end

-- Particles for a one-shot :Emit(count), scaled the same way, never below `floor` (0 under Reduced Effects).
function VfxBudgetLogic.burstCount(
	count: number,
	floor: number,
	particleScale: number,
	reducedEffects: boolean,
	config: VfxConfig
): number
	if count ~= count or count <= 0 then
		return 0
	end
	local scale = particleScale * (if reducedEffects then config.ReducedRateScale else 1)
	local scaled = math.floor(count * scale)
	return if reducedEffects then scaled else math.max(floor, scaled)
end

function VfxBudgetLogic.shadowsEnabled(tierShadows: boolean, reducedEffects: boolean): boolean
	return tierShadows and not reducedEffects
end

-- Concurrent one-shot effects (debris bursts, rings, wind-up cues) against the tier's maxActiveFx.
function VfxBudgetLogic.canClaim(active: number, maxActive: number, reducedEffects: boolean): boolean
	return not reducedEffects and active < maxActive
end

-- ───────── releasable slots (R177) ─────────
-- A slot the caller hands back itself (impact frames), instead of the timer that VfxBudget.claim uses. Each slot
-- has a token; closing an unknown or already-closed token does nothing, so a late timer can't free a slot twice.

export type Slots = { open: { [number]: boolean }, nextToken: number }

function VfxBudgetLogic.newSlots(): Slots
	return { open = {}, nextToken = 0 }
end

-- A token for a new slot, or nil when Reduced Effects is on or `active` already fills the tier's `maxActive`.
-- The caller adds the slot to its active count when this returns a token.
function VfxBudgetLogic.openSlot(slots: Slots, active: number, maxActive: number, reducedEffects: boolean): number?
	if not VfxBudgetLogic.canClaim(active, maxActive, reducedEffects) then
		return nil
	end
	slots.nextToken += 1
	slots.open[slots.nextToken] = true
	return slots.nextToken
end

-- True exactly once per opened token (the caller then takes the slot off its active count).
function VfxBudgetLogic.closeSlot(slots: Slots, token: number): boolean
	if not slots.open[token] then
		return false
	end
	slots.open[token] = nil
	return true
end

function VfxBudgetLogic.openSlotCount(slots: Slots): number
	local n = 0
	for _ in slots.open do
		n += 1
	end
	return n
end

-- ───────── highlights ─────────

local function normalised(request: HighlightRequest): HighlightRequest
	local distance = request.distance
	return {
		target = request.target,
		isLocalTarget = request.isLocalTarget == true,
		priority = request.priority or 0,
		distance = if distance and distance == distance then distance else math.huge,
		requestedAt = request.requestedAt or 0,
	}
end

-- Order: the local player's target, then higher priority, then nearer, then newest. Returns at most `cap`.
function VfxBudgetLogic.selectHighlights(requests: { HighlightRequest }, cap: number): { HighlightRequest }
	local sorted: { HighlightRequest } = {}
	for _, request in requests do
		table.insert(sorted, normalised(request))
	end
	table.sort(sorted, function(a, b)
		if a.isLocalTarget ~= b.isLocalTarget then
			return a.isLocalTarget == true
		end
		local pa, pb = a.priority :: number, b.priority :: number
		if pa ~= pb then
			return pa > pb
		end
		local da, db = a.distance :: number, b.distance :: number
		if da ~= db then
			return da < db
		end
		return (a.requestedAt :: number) > (b.requestedAt :: number)
	end)
	local selected: { HighlightRequest } = {}
	for index = 1, math.min(#sorted, math.max(0, math.floor(cap))) do
		selected[index] = sorted[index]
	end
	return selected
end

-- ───────── Beam / Trail pool bookkeeping ─────────
-- The client keeps the Instances; this ledger decides what may be reused. Keys are opaque (a template and an
-- item), so the specs drive it with plain tables.

export type Pool = {
	max: number,
	idle: { [any]: { any } }, -- template -> idle items
	out: { [any]: { token: number, template: any } }, -- item -> its current checkout
	nextToken: number,
}

function VfxBudgetLogic.newPool(max: number): Pool
	return { max = math.max(0, math.floor(max)), idle = {}, out = {}, nextToken = 0 }
end

-- An idle item made from `template`, removed from the pool, or nil (the caller clones a new one).
function VfxBudgetLogic.take(pool: Pool, template: any): any?
	local idle = pool.idle[template]
	return if idle then table.remove(idle) else nil
end

-- Marks `item` as checked out from `template` and returns the token its release must present.
function VfxBudgetLogic.checkout(pool: Pool, template: any, item: any): number
	pool.nextToken += 1
	pool.out[item] = { token = pool.nextToken, template = template }
	return pool.nextToken
end

function VfxBudgetLogic.isOut(pool: Pool, item: any, token: number?): boolean
	local entry = pool.out[item]
	return entry ~= nil and (token == nil or entry.token == token)
end

-- Ends a checkout. "stale" when the item isn't out or `token` belongs to an older checkout (nothing changes),
-- "pooled" when it went back to its template's idle list, "destroy" when the caller must destroy it (it is dead,
-- or the idle list is full).
function VfxBudgetLogic.checkin(pool: Pool, item: any, token: number?, alive: boolean): "stale" | "pooled" | "destroy"
	local entry = pool.out[item]
	if not entry or (token ~= nil and entry.token ~= token) then
		return "stale"
	end
	pool.out[item] = nil
	local idle = pool.idle[entry.template]
	if not idle then
		idle = {}
		pool.idle[entry.template] = idle
	end
	if alive and #idle < pool.max then
		table.insert(idle, item)
		return "pooled"
	end
	return "destroy"
end

function VfxBudgetLogic.outCount(pool: Pool): number
	local n = 0
	for _ in pool.out do
		n += 1
	end
	return n
end

function VfxBudgetLogic.idleCount(pool: Pool, template: any): number
	local idle = pool.idle[template]
	return if idle then #idle else 0
end

return VfxBudgetLogic
