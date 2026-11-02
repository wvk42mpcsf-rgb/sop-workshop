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
	FlightCaps: { Phone: FlightCapTable, Desktop: FlightCapTable },
	FlightCandidateMax: number, -- bounded cosmetic bookkeeping (not a cap on core projectile Parts)
	FlightRebalanceSeconds: number, -- camera / distance re-sort period while any shot is in flight
	FlightDistance: { Phone: number, Desktop: number }, -- no flight extras beyond this many studs from the camera
	FlightLight: { Range: number, Brightness: number },
	Relevance: RelevanceConfig,
}

-- codex/fx-cull: see Config.Vfx.Relevance (studs).
export type RelevanceConfig = { ServerRadius: number, Desktop: number, Phone: number, OffscreenNear: number }

-- Flight extras one viewing client may show at once, across ALL players and ALL projectile moves.
export type FlightCap = { trails: number, lights: number }
export type FlightCapTable = { Low: FlightCap, Medium: FlightCap, High: FlightCap }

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

-- ───────── projectile flight extras (R178) ─────────
-- Lead Dev's Codex projectile-vfx-cap drop. Before this, every shot took a pooled Trail and (Medium/High) its own
-- PointLight with no global active cap; windups claim the shared maxActiveFx slots but flight extras did not. The
-- flight ledger below is a SEPARATE ledger inside the same VfxBudget owner: it never opens, closes or counts the
-- claim()/claimSlot() slots that windups and impact frames use, so neither can starve or reset the other.
-- Only cosmetics are capped: the core projectile Part, its path, hits and the server are never touched here.

-- The tier's caps on this device. Reduced Effects: 0 / 0. Lights also need the tier's `auras` gate AND Flashing
-- Lights on (the drop: Flashing Lights off disables flight lights; Trails stay, steady). Lights never exceed Trails.
function VfxBudgetLogic.flightCap(
	tier: string,
	isPhone: boolean,
	reducedEffects: boolean,
	auras: boolean,
	flashingLights: boolean,
	config: VfxConfig
): FlightCap
	if reducedEffects then
		return { trails = 0, lights = 0 }
	end
	local tableFor = (if isPhone then config.FlightCaps.Phone else config.FlightCaps.Desktop) :: { [string]: FlightCap }
	local cap = tableFor[tier] or tableFor.Low
	local trails = math.max(0, math.floor(cap.trails))
	local lights = if auras and flashingLights then math.clamp(math.floor(cap.lights), 0, trails) else 0
	return { trails = trails, lights = lights }
end

function VfxBudgetLogic.flightDistance(isPhone: boolean, config: VfxConfig): number
	return if isPhone then config.FlightDistance.Phone else config.FlightDistance.Desktop
end

-- One shot's request for flight extras. `key` is the manager's unique generation (never reused), `seq` the
-- admission order. onScreen / distance are the latest camera sample (behind the camera = off-screen).
export type FlightCandidate = {
	key: number,
	seq: number,
	ownerUserId: number?, -- server-set (ProjectileSpawn.Owner); nil / 0 = unknown, never treated as local
	expiresAt: number,
	onScreen: boolean,
	distance: number,
	broken: boolean?, -- its setup failed (parent or attachments gone): no extras, the next candidate takes the slot
}

export type FlightSample = {
	now: number,
	localUserId: number, -- 0 = no local player (never matches)
	hasCamera: boolean,
	maxDistance: number,
}

local function finite(x: number): boolean
	return x == x and x ~= math.huge and x ~= -math.huge
end

function VfxBudgetLogic.isLocalShot(c: FlightCandidate, localUserId: number): boolean
	local owner = c.ownerUserId
	return owner ~= nil and owner ~= 0 and localUserId ~= 0 and owner == localUserId
end

-- 1 visible own shot, 2 other on-screen shots, 3 own off-screen shot, 4 other off-screen shots.
function VfxBudgetLogic.flightGroup(c: FlightCandidate, localUserId: number): number
	local mine = VfxBudgetLogic.isLocalShot(c, localUserId)
	if c.onScreen then
		return if mine then 1 else 2
	end
	return if mine then 3 else 4
end

-- May hold extras right now: a camera exists, not expired, not broken, a finite distance inside the cutoff.
function VfxBudgetLogic.flightEligible(c: FlightCandidate, sample: FlightSample): boolean
	return sample.hasCamera
		and c.broken ~= true
		and c.expiresAt > sample.now
		and finite(c.distance)
		and c.distance >= 0
		and c.distance <= sample.maxDistance
end

-- Strict total order: group, then nearer, then older admission, then key. Ineligible candidates rank last.
function VfxBudgetLogic.flightBefore(a: FlightCandidate, b: FlightCandidate, sample: FlightSample): boolean
	local ea, eb = VfxBudgetLogic.flightEligible(a, sample), VfxBudgetLogic.flightEligible(b, sample)
	if ea ~= eb then
		return ea
	end
	local ga, gb = VfxBudgetLogic.flightGroup(a, sample.localUserId), VfxBudgetLogic.flightGroup(b, sample.localUserId)
	if ga ~= gb then
		return ga < gb
	end
	local da = if finite(a.distance) then a.distance else math.huge
	local db = if finite(b.distance) then b.distance else math.huge
	if da ~= db then
		return da < db
	end
	if a.seq ~= b.seq then
		return a.seq < b.seq
	end
	return a.key < b.key
end

export type FlightSelection = {
	order: { number }, -- eligible keys, best first
	trails: { [number]: boolean },
	lights: { [number]: boolean }, -- always a subset of trails
}

-- Who holds a Trail and who also holds a light. Never more than cap.trails / cap.lights.
function VfxBudgetLogic.selectFlight(
	candidates: { FlightCandidate },
	cap: FlightCap,
	sample: FlightSample
): FlightSelection
	local eligible: { FlightCandidate } = {}
	for _, c in candidates do
		if VfxBudgetLogic.flightEligible(c, sample) then
			table.insert(eligible, c)
		end
	end
	table.sort(eligible, function(a, b)
		return VfxBudgetLogic.flightBefore(a, b, sample)
	end)
	local selection: FlightSelection = { order = {}, trails = {}, lights = {} }
	local trails = math.max(0, math.floor(cap.trails))
	local lights = math.min(trails, math.max(0, math.floor(cap.lights)))
	for index, c in eligible do
		table.insert(selection.order, c.key)
		if index <= trails then
			selection.trails[c.key] = true
			if index <= lights then
				selection.lights[c.key] = true
			end
		end
	end
	return selection
end

-- What to change to go from `held` to `selection`: releases first, then acquisitions, so applying the plan in
-- order never holds more than the caps even mid-transition. Acquisitions follow selection.order.
export type FlightHeld = { [number]: { trail: boolean, light: boolean } }
export type FlightPlan = {
	releaseLights: { number },
	releaseTrails: { number },
	acquireTrails: { number },
	acquireLights: { number },
}

function VfxBudgetLogic.planFlight(held: FlightHeld, selection: FlightSelection): FlightPlan
	local plan: FlightPlan = { releaseLights = {}, releaseTrails = {}, acquireTrails = {}, acquireLights = {} }
	local keys: { number } = {}
	for key in held do
		table.insert(keys, key)
	end
	table.sort(keys)
	for _, key in keys do
		local h = held[key]
		if h.light and not (selection.lights[key] and selection.trails[key]) then
			table.insert(plan.releaseLights, key)
		end
		if h.trail and not selection.trails[key] then
			table.insert(plan.releaseTrails, key)
		end
	end
	for _, key in selection.order do
		local h = held[key]
		if selection.trails[key] and not (h and h.trail) then
			table.insert(plan.acquireTrails, key)
		end
		if selection.lights[key] and not (h and h.light) then
			table.insert(plan.acquireLights, key)
		end
	end
	return plan
end

-- The bounded candidate ledger. Admission never clones anything; it only decides bookkeeping.
export type FlightLedger = {
	max: number,
	count: number,
	entries: { [number]: FlightCandidate },
	nextKey: number,
}

function VfxBudgetLogic.newFlightLedger(max: number): FlightLedger
	return { max = math.max(0, math.floor(max)), count = 0, entries = {}, nextKey = 0 }
end

export type FlightAdmit = {
	ownerUserId: number?,
	expiresAt: number,
	onScreen: boolean,
	distance: number,
}

-- Admits a request: (key, evictedKey?). nil key = refused (expired, non-finite position, or the ledger is full
-- and the newcomer doesn't outrank its lowest entry). At overflow the lowest-ranked entry is evicted for a
-- higher-ranked newcomer; the caller releases the evicted entry's extras.
function VfxBudgetLogic.admitFlight(
	ledger: FlightLedger,
	request: FlightAdmit,
	sample: FlightSample
): (number?, number?)
	if not (request.expiresAt > sample.now) or not finite(request.distance) then
		return nil, nil
	end
	local candidate: FlightCandidate = {
		key = ledger.nextKey + 1,
		seq = ledger.nextKey + 1,
		ownerUserId = request.ownerUserId,
		expiresAt = request.expiresAt,
		onScreen = request.onScreen,
		distance = request.distance,
	}
	local evicted: number? = nil
	if ledger.count >= ledger.max then
		local lowest: FlightCandidate? = nil
		for _, c in ledger.entries do
			if lowest == nil or VfxBudgetLogic.flightBefore(lowest, c, sample) then
				lowest = c
			end
		end
		if lowest == nil or not VfxBudgetLogic.flightBefore(candidate, lowest, sample) then
			return nil, nil
		end
		ledger.entries[lowest.key] = nil
		ledger.count -= 1
		evicted = lowest.key
	end
	ledger.nextKey += 1
	ledger.entries[candidate.key] = candidate
	ledger.count += 1
	return candidate.key, evicted
end

-- True exactly once per admitted key (idempotent: stale timers and repeated ends do nothing).
function VfxBudgetLogic.removeFlight(ledger: FlightLedger, key: number): boolean
	if ledger.entries[key] == nil then
		return false
	end
	ledger.entries[key] = nil
	ledger.count -= 1
	return true
end

function VfxBudgetLogic.flightList(ledger: FlightLedger): { FlightCandidate }
	local list: { FlightCandidate } = {}
	for _, c in ledger.entries do
		table.insert(list, c)
	end
	return list
end

-- ───────── decorative world flashes (R178 review, Impact Surge Review should-fix) ─────────
-- The Surge cinematic's big world flash follows the same player settings as impact frames: Reduced Effects drops
-- the decorative flash entirely (the shock ring, aura, banner and camera keep their own gates); Flashing Lights
-- OFF swaps it for a steady glow (no size burst, low opacity, plain fade) so the cue is still readable.
export type FlashMode = "flash" | "steady" | "none"

function VfxBudgetLogic.worldFlashMode(reducedEffects: boolean, flashingLights: boolean): FlashMode
	if reducedEffects then
		return "none"
	end
	return if flashingLights then "flash" else "steady"
end

return VfxBudgetLogic
