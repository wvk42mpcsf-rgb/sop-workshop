---
tags: [starshard, code, bundle]
---
# Batch 2 server files bundle (mirror ced58e3)
> **Out of date as of 03:29 local:** Code/Mirror now syncs to Lead Dev's PC (all ced58e3 files). Read from Code/Mirror, not from this note.
Cozmo, 2026-10-22 03:26 local. Regenerated from `Code/Mirror/` at ced58e3, after the lead's runtime checks found and fixed 4 bugs: the combo cap overshoot, cooldown refunds that did nothing (Talonix, Ferrovane), Skipstep chain hits going through walls, and refused blinks wasting the cooldown. These are exact copies for Codex's exploit review while the .luau files aren't reaching Lead Dev's PC. `Code/Mirror/` stays the source of truth; each block's sha256 is checked against MANIFEST.txt. Don't edit this note.

## `src/shared/Logic/Traverse.luau`
sha256 `7725a29fe27487cb8070f577ff2189e4dc79a395ba15c47fd4c0bfea6690dda2` (manifest: match)

```lua
--!strict
-- Server-checked movement geometry for traversal heroes (R050), pure so Lune can test it. The server passes
-- `cast`, a map raycast (walls, floors; never fighters), and gets back a safe destination or nil.
-- Clients never choose where anyone ends up: they send only an aim, which Validate.aim already checked.
--   wallRun      Talonix: is there a real wall beside me, and where along it may I run?
--   chainRoute   Talonix: which drone-tagged targets may the chain dash visit, in what order?
--   platePath    Ferrovane: how far may the plate surf before a wall, a drop or the range cap?
--   wallSpot     Ferrovane: where may the plate wall stand?
--   blink        Skipstep (id Hopscotch): a teleport destination (no passing through walls, range cap, ground snap).
local Traverse = {}

export type V3 = { x: number, y: number, z: number }
-- Returns the first map hit along origin → origin + direction: (position, surface normal), or nil.
export type Cast = (origin: V3, direction: V3) -> (V3?, V3?)

export type Limits = {
	wallReach: number, -- side distance at which a wall counts as "beside" you
	wallRunMax: number,
	hopRange: number,
	maxHops: number,
	plateMax: number,
	plateStep: number,
	plateHover: number, -- the plate may float at most this high above ground
	blinkRange: number,
	groundProbe: number, -- how far down a destination may look for a floor
	clearance: number, -- stop this far short of a wall
	rootHeight: number, -- root part height above the floor
}

Traverse.LIMITS = table.freeze({
	wallReach = 4.5,
	wallRunMax = 26,
	hopRange = 26,
	maxHops = 3,
	plateMax = 30,
	plateStep = 3,
	plateHover = 8,
	blinkRange = 24,
	groundProbe = 14,
	clearance = 1.5,
	rootHeight = 3,
}) :: Limits

-- ───────── vector helpers (plain tables so this runs without Roblox) ─────────

function Traverse.v(x: number, y: number, z: number): V3
	return { x = x, y = y, z = z }
end
local v = Traverse.v
local function add(a: V3, b: V3): V3
	return v(a.x + b.x, a.y + b.y, a.z + b.z)
end
local function sub(a: V3, b: V3): V3
	return v(a.x - b.x, a.y - b.y, a.z - b.z)
end
local function mul(a: V3, k: number): V3
	return v(a.x * k, a.y * k, a.z * k)
end
local function dot(a: V3, b: V3): number
	return a.x * b.x + a.y * b.y + a.z * b.z
end
function Traverse.length(a: V3): number
	return math.sqrt(dot(a, a))
end
local length = Traverse.length
local function finite(a: V3): boolean
	for _, n in { a.x, a.y, a.z } do
		if n ~= n or n == math.huge or n == -math.huge then
			return false
		end
	end
	return true
end
local function flatUnit(a: V3): V3?
	local f = v(a.x, 0, a.z)
	local l = length(f)
	if l < 1e-3 or not finite(f) then
		return nil
	end
	return mul(f, 1 / l)
end

-- Clear straight distance from `origin` along unit `dir`, at most `max`, stopping `clearance` short of a wall.
local function clearDistance(cast: Cast, origin: V3, dir: V3, max: number, clearance: number): number
	local hit = cast(origin, mul(dir, max + clearance))
	if not hit then
		return max
	end
	return math.clamp(length(sub(hit, origin)) - clearance, 0, max)
end

-- Floor under `point` (searching from a little above it), or nil when there is none within the probe.
local function ground(cast: Cast, point: V3, probe: number): V3?
	local from = add(point, v(0, 2, 0))
	local hit, normal = cast(from, v(0, -(probe + 2), 0))
	if not hit or (normal and normal.y < 0.6) then
		return nil
	end
	return hit
end

-- ───────── Talonix: wall-run ─────────

export type WallRun = { direction: V3, distance: number, wallNormal: V3 }

-- A wall must be within `wallReach` to the left or right and close to vertical. The run follows the wall
-- (the aim projected onto the wall plane) and stops before anything ahead. nil = no wall: no wall-run.
function Traverse.wallRun(cast: Cast, origin: V3, aim: V3, limits: Limits?): WallRun?
	local l = limits or Traverse.LIMITS
	local forward = flatUnit(aim)
	if not forward or not finite(origin) then
		return nil
	end
	local right = v(-forward.z, 0, forward.x)
	for _, side in { right, mul(right, -1) } do
		local hit, normal = cast(origin, mul(side, l.wallReach))
		if hit and normal and math.abs(normal.y) < 0.3 then
			-- Run along the wall: remove the into-wall part of the aim.
			local along = sub(forward, mul(normal, dot(forward, normal)))
			local direction = flatUnit(along)
			if direction then
				local distance = clearDistance(cast, origin, direction, l.wallRunMax, l.clearance)
				if distance >= 4 then
					return { direction = direction, distance = distance, wallNormal = normal }
				end
			end
		end
	end
	return nil
end

-- ───────── Talonix: chain dash routing ─────────

export type Candidate = { id: string, position: V3, tagged: boolean }

-- Greedy route through tagged targets: from the current point, hop to the nearest unvisited tagged target
-- within `hopRange` that has a clear line (no walls), up to `maxHops`. Untagged fighters are never routed.
function Traverse.chainRoute(cast: Cast, origin: V3, candidates: { Candidate }, limits: Limits?): { Candidate }
	local l = limits or Traverse.LIMITS
	local route: { Candidate } = {}
	local visited: { [string]: boolean } = {}
	local at = origin
	for _ = 1, l.maxHops do
		local best: Candidate? = nil
		local bestDistance = math.huge
		for _, candidate in candidates do
			if candidate.tagged and not visited[candidate.id] and finite(candidate.position) then
				local delta = sub(candidate.position, at)
				local distance = length(delta)
				if distance <= l.hopRange and distance < bestDistance and (distance < 1e-3 or not cast(at, delta)) then
					best, bestDistance = candidate, distance
				end
			end
		end
		if not best then
			break
		end
		visited[best.id] = true
		table.insert(route, best)
		at = best.position
	end
	return route
end

-- ───────── Ferrovane: plate surf and plate wall ─────────

-- Walks the aim in `plateStep` steps: each step must be clear of walls and have ground within `plateHover`.
-- Returns the validated end point (same height as the start) and the distance surfed.
function Traverse.platePath(cast: Cast, origin: V3, aim: V3, wanted: number, limits: Limits?): (V3, number)
	local l = limits or Traverse.LIMITS
	local dir = flatUnit(aim)
	if not dir or not finite(origin) then
		return origin, 0
	end
	local total = math.clamp(wanted, 0, l.plateMax)
	local at = origin
	local travelled = 0
	while travelled < total - 1e-6 do
		local step = math.min(l.plateStep, total - travelled)
		local clear = clearDistance(cast, at, dir, step, l.clearance)
		if clear < step then
			travelled += clear
			at = add(at, mul(dir, clear))
			break
		end
		local nextPoint = add(at, mul(dir, step))
		if not ground(cast, nextPoint, l.plateHover + l.rootHeight) then
			break -- the plate never carries anyone off a ledge
		end
		at = nextPoint
		travelled += step
	end
	return at, travelled
end

-- Where a plate wall `distance` studs ahead may stand: stops short of walls and must be on the ground.
function Traverse.wallSpot(cast: Cast, origin: V3, aim: V3, distance: number, limits: Limits?): V3?
	local l = limits or Traverse.LIMITS
	local dir = flatUnit(aim)
	if not dir or not finite(origin) then
		return nil
	end
	local clear = clearDistance(cast, origin, dir, distance, l.clearance)
	if clear < 2 then
		return nil
	end
	return ground(cast, add(origin, mul(dir, clear)), l.groundProbe)
end

-- ───────── Skipstep (id Hopscotch): blink ─────────

-- A teleport from `origin` toward `desired`: capped at `blinkRange`, stopped short of the first wall on the
-- straight line (never through walls), then snapped to the floor below. Returns the root position to place,
-- or nil when there is no floor (never blink into the void).
function Traverse.blink(cast: Cast, origin: V3, desired: V3, limits: Limits?): V3?
	local l = limits or Traverse.LIMITS
	if not finite(origin) or not finite(desired) then
		return nil
	end
	local delta = sub(desired, origin)
	local distance = length(delta)
	if distance < 1e-3 then
		return nil
	end
	local dir = mul(delta, 1 / distance)
	local allowed = clearDistance(cast, origin, dir, math.min(distance, l.blinkRange), l.clearance)
	if allowed < 1 then
		return nil
	end
	local spot = add(origin, mul(dir, allowed))
	local floor = ground(cast, spot, l.groundProbe)
	if not floor then
		return nil
	end
	-- The snapped spot must still be reachable in a straight line (no blinking under a floor).
	local standing = add(floor, v(0, l.rootHeight, 0))
	if cast(origin, sub(standing, origin)) then
		return nil
	end
	return standing
end

-- The point just behind a target (opposite its facing), where Skipstep wants to land.
function Traverse.behind(target: V3, targetLook: V3, gap: number): V3
	local look = flatUnit(targetLook) or v(0, 0, -1)
	return sub(target, mul(look, gap))
end

return table.freeze(Traverse)

```

## `src/shared/Logic/Charges.luau`
sha256 `bf3543015e99c12ef6017f2edbc6c1fe3d040b3d22a1442d3822bf1588082bde` (manifest: match)

```lua
--!strict
-- Hexcharge's chips, as server-only state (R050). A chip either sticks to a fighter or is planted where it
-- landed. Pressing the chip skill again while any are live detonates them all at once. Pure for Lune.
local Charges = {}

export type Charge = { victim: string?, x: number, y: number, z: number, at: number }
export type Owner = { list: { Charge } }

Charges.MAX = 5 -- live chips per owner; the oldest is dropped
Charges.LIFETIME = 6 -- seconds before a chip fizzles
Charges.ARM_DELAY = 0.25 -- a chip can't be detonated the instant it lands (no 0-frame burst)

function Charges.new(): Owner
	return { list = {} }
end

local function prune(owner: Owner, now: number)
	for index = #owner.list, 1, -1 do
		if now - owner.list[index].at > Charges.LIFETIME then
			table.remove(owner.list, index)
		end
	end
end

-- `victim` is a stable key for a stuck chip (nil = planted at x, y, z).
function Charges.add(owner: Owner, victim: string?, x: number, y: number, z: number, now: number)
	if x ~= x or y ~= y or z ~= z then
		return
	end
	prune(owner, now)
	table.insert(owner.list, { victim = victim, x = x, y = y, z = z, at = now })
	while #owner.list > Charges.MAX do
		table.remove(owner.list, 1)
	end
end

function Charges.live(owner: Owner, now: number): number
	prune(owner, now)
	return #owner.list
end

-- Removes and returns every armed chip (chips younger than ARM_DELAY stay for next time).
function Charges.detonate(owner: Owner, now: number): { Charge }
	prune(owner, now)
	local fired: { Charge } = {}
	local kept: { Charge } = {}
	for _, charge in owner.list do
		if now - charge.at >= Charges.ARM_DELAY then
			table.insert(fired, charge)
		else
			table.insert(kept, charge)
		end
	end
	owner.list = kept
	return fired
end

-- Each fighter takes one detonation hit per press, however many chips were on or near them.
function Charges.victimsOnce(hitsPerCharge: { { string } }): { string }
	local seen: { [string]: boolean } = {}
	local out: { string } = {}
	for _, list in hitsPerCharge do
		for _, id in list do
			if not seen[id] then
				seen[id] = true
				table.insert(out, id)
			end
		end
	end
	return out
end

return table.freeze(Charges)

```

## `src/shared/Logic/Cooldowns.luau`
sha256 `20e14d6f41701aa989d4133fc6a44cbebe37cd2e2d36258ffb8941760ec148ab` (manifest: match)

```lua
--!strict
-- Ready-times keyed by cooldown name ("M1", "S1".."S4", "U1".."U4", "DashSide", "DashFrontBack", ...).
export type Cooldowns = { [string]: number }

local Cooldowns = {}

function Cooldowns.new(): Cooldowns
	return {}
end

function Cooldowns.ready(cooldowns: Cooldowns, key: string, now: number): boolean
	return now >= (cooldowns[key] or -math.huge)
end

function Cooldowns.start(cooldowns: Cooldowns, key: string, now: number, duration: number)
	cooldowns[key] = math.max(cooldowns[key] or -math.huge, now + math.max(0, duration))
end

-- Makes `key` ready now (a refund). `start` can only extend a cooldown, so a refund must use this.
function Cooldowns.clear(cooldowns: Cooldowns, key: string)
	cooldowns[key] = nil
end

function Cooldowns.remaining(cooldowns: Cooldowns, key: string, now: number): number
	return math.max(0, (cooldowns[key] or -math.huge) - now)
end

return table.freeze(Cooldowns)

```

## `src/shared/Logic/CombatRules.luau`
sha256 `89f9a6b239732e2e83cb7f0ebf215685778f13653c5ca7931a1b51cdd287e061` (manifest: match)

```lua
--!strict
-- Applies one landed hit between two FighterStates: Resolve (immune/counter/parry/block/guard break/hit),
-- shields, armor, Crowd Guard, stun decay and the combo cap, meters, combo enders and KO. Pure so every
-- rule is unit-tested; Server/Services/CombatService turns the Report into physics, VFX and network events.
local Config = require("../Config")
local FighterState = require("./FighterState")
local Meters = require("./Meters")
local Resolve = require("./Resolve")
local StunTracker = require("./StunTracker")
local Types = require("../Data/Types")

export type Context = {
	now: number,
	crowd: boolean,
	projectile: boolean,
	unblockable: boolean,
	guardBreak: boolean,
	facingDot: number, -- victim's look vs direction to attacker
	victimPing: number,
	victimMoveArmor: number, -- armor from the victim's own current move (super armor), 0 if none
	damageScale: number, -- e.g. the Surge M1 multiplier
	m1: boolean, -- the hit comes from an M1 (default guard damage, R029)
}

export type Report = {
	result: Resolve.Result,
	damage: number,
	stun: number,
	ragdoll: number,
	ko: boolean,
	counterDamage: number,
	attackerKo: boolean,
	forcedBreak: boolean,
	ender: boolean,
	armored: boolean,
}

local CombatRules = {}

local function stunVictim(
	victim: FighterState.State,
	now: number,
	stun: number,
	ragdoll: number,
	damage: number,
	cap: number
)
	local applied = StunTracker.apply(victim.stun, now, math.max(stun, ragdoll), damage, cap)
	if applied.stun > 0 then
		victim.stunUntil = math.max(victim.stunUntil, applied.stunUntil)
		if ragdoll > 0 then
			victim.ragdollUntil = math.max(victim.ragdollUntil, now + math.min(ragdoll, applied.stun))
		end
		victim.busyUntil = math.min(victim.busyUntil, now)
		victim.currentMove = nil
		victim.blocking = false
	end
	return applied
end

function CombatRules.applyHit(
	attacker: FighterState.State,
	victim: FighterState.State,
	hit: Types.Hit,
	context: Context
): Report
	local now = context.now
	local armor = math.max(FighterState.statusValue(victim, "Armor", now) or 0, context.victimMoveArmor)
	local outcome = Resolve.hit({
		now = now,
		invulnerable = FighterState.invulnerable(victim, now),
		counterDamage = FighterState.statusValue(victim, "Counter", now),
		blocking = victim.blocking,
		blockStartedAt = victim.blockStartedAt,
		parryEligible = victim.parryEligible,
		pingSeconds = context.victimPing,
		facingDot = context.facingDot,
		guard = victim.guard,
		armor = armor,
		shield = FighterState.statusValue(victim, "Shield", now) or 0,
		mark = FighterState.statusValue(victim, "Mark", now) or 0,
		wakeImmune = now < victim.wakeUntil,
	}, {
		damage = hit.damage * context.damageScale,
		stun = hit.stun,
		ragdoll = hit.ragdoll or 0,
		guardDamage = hit.guardDamage,
		unblockable = context.unblockable,
		guardBreak = context.guardBreak,
		projectile = context.projectile,
		crowd = context.crowd,
		weaken = FighterState.statusValue(attacker, "Weaken", now) or 0,
		m1 = context.m1,
	})

	local report: Report = {
		result = outcome.result,
		damage = 0,
		stun = 0,
		ragdoll = 0,
		ko = false,
		counterDamage = 0,
		attackerKo = false,
		forcedBreak = false,
		ender = false,
		armored = armor > 0,
	}

	if outcome.result == "Immune" then
		return report
	elseif outcome.result == "Countered" then
		FighterState.clearStatus(victim, "Counter")
		report.counterDamage = outcome.counterDamage
		if not FighterState.invulnerable(attacker, now) then
			attacker.hp = math.max(0, attacker.hp - outcome.counterDamage)
			stunVictim(
				attacker,
				now,
				Config.Parry.AttackerStun,
				0,
				outcome.counterDamage,
				FighterState.combatCap(victim)
			)
			if attacker.hp <= 0 then
				FighterState.knockOut(attacker)
				report.attackerKo = true
			end
		end
		return report
	elseif outcome.result == "Parried" then
		-- R029: a perfect block ends the combo and opens a short counter window for the blocker.
		victim.guard = outcome.guard
		FighterState.onParrySuccess(victim, now)
		StunTracker.reset(victim.stun, now)
		stunVictim(attacker, now, Config.Parry.AttackerStun, 0, 0, Config.ComboCap.Normal)
		return report
	elseif outcome.result == "Blocked" then
		-- R029: a normal block ends the combo; chip damage never counts toward the cap and can't KO.
		victim.guard = outcome.guard
		victim.guardHitAt = now
		StunTracker.reset(victim.stun, now)
		local chip = math.min(outcome.damage, math.max(0, victim.hp - 1))
		victim.hp -= chip
		report.damage = chip
		return report
	elseif outcome.result == "GuardBroken" then
		victim.guard = outcome.guard
		victim.guardHitAt = now
		victim.blocking = false
		victim.lastBlockEnd = now
		victim.blockLockedUntil = now + Config.Block.GuardBreakBlockLockout
		local applied = stunVictim(victim, now, outcome.stun, 0, 0, FighterState.combatCap(attacker))
		report.stun = applied.stun
		return report
	end

	-- Clean hit.
	if outcome.shieldUsed > 0 then
		local shield = victim.statuses.Shield
		if shield then
			shield.value -= outcome.shieldUsed
			if shield.value <= 0.001 then
				FighterState.clearStatus(victim, "Shield")
			end
		end
	end
	-- The combo cap is a hard ceiling: the hit that reaches it only deals what is left of the budget, so no
	-- combo ever totals more than 35% (45% in Surge). Found by the runtime harness (a 4% hit took 32% to 36%).
	local cap = FighterState.combatCap(attacker)
	local spent = if StunTracker.inCombo(victim.stun, now) then victim.stun.damage else 0
	local damage = math.min(outcome.damage, victim.hp, math.max(0, cap - spent))
	victim.hp -= damage
	report.damage = damage

	if not attacker.surgeActive then
		attacker.surge =
			Meters.add(attacker.surge, Meters.surgeFromDealt(damage + outcome.shieldUsed), Config.Surge.Max)
	end
	if not victim.surgeActive then
		victim.surge = Meters.add(victim.surge, Meters.surgeFromTaken(damage), Config.Surge.Max)
	end
	victim.evasive =
		Meters.add(victim.evasive, Meters.evasiveFromTaken(damage, victim.hp, context.crowd), Config.Evasive.Max)

	if victim.hp <= 0 then
		FighterState.knockOut(victim)
		report.ko = true
		return report
	end

	-- Super armor (Armor status or an armored move) shrugs off stun and ragdoll.
	local stun = if armor > 0 then 0 else outcome.stun
	local ragdoll = if armor > 0 then 0 else math.min(outcome.ragdoll, Config.Stun.MaxRagdoll)
	if hit.ender and ragdoll > 0 then
		-- Big finisher: knocked down, combo over, protected until standing again.
		victim.ragdollUntil = math.max(victim.ragdollUntil, now + ragdoll)
		victim.stunUntil = math.max(victim.stunUntil, now + ragdoll)
		victim.busyUntil = math.min(victim.busyUntil, now)
		victim.blocking = false
		victim.protectedUntil = now + ragdoll + Config.Stun.WakeImmunity
		StunTracker.reset(victim.stun, now)
		report.ragdoll = ragdoll
		report.stun = ragdoll
		report.ender = true
		return report
	end
	local applied = stunVictim(victim, now, stun, ragdoll, damage, cap)
	report.stun = applied.stun
	report.ragdoll = math.min(ragdoll, applied.stun)
	if applied.forcedBreak then
		report.forcedBreak = true
		-- The 2.4 s rule / damage cap: the victim gets a short wake-up immunity once the stun runs out.
		victim.wakeUntil = applied.stunUntil + Config.Stun.WakeImmunity
	end
	if applied.capped then
		-- R029: hitting the cap grants a short full hit immunity (shared by Crowd Guard: the cap is per victim).
		victim.protectedUntil = math.max(victim.protectedUntil, now + Config.ComboCap.ImmunityAfterCap)
	end
	return report
end

return table.freeze(CombatRules)

```

## `src/server/Heroes/Talonix.luau`
sha256 `bd0c1a38e992b7feacde8e08d7deeb756012ec9ac92b4b0d8b865d79e41a9a8a` (manifest: match)

```lua
--!strict
-- Talonix behavior (R050). Everything here is decided on the server:
--   Wallrun: Traverse.wallRun raycasts for a real near-vertical wall within reach to the left or right, and the
--     run is capped by the data's `rush`. No wall: the move fizzles with its cooldown refunded.
--   M1 (R054): every landed M1 drone-tags the target (a Mark status, value 0), like Tag Drone.
--   Tag Drone / Hunter Drones: the data puts a Mark on the hit fighter; we hang a drone over them meanwhile.
--   Chain Dash / Circuit Chain: Traverse.chainRoute picks up to 3 Mark-tagged fighters, nearest first, each
--     within hop range with a clear line. The attacker hops to each in turn and the hop's hit lands on that
--     target only. No tagged fighters in range: the normal straight dash runs.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Api = require(script.Parent.Api)
local FighterState = require(ReplicatedStorage.Shared.Logic.FighterState)
local ServerFx = require(script.Parent.Parent.Combat.ServerFx)
local Traverse = require(ReplicatedStorage.Shared.Logic.Traverse)
local Types = require(ReplicatedStorage.Shared.Data.Types)

type Fighter = Api.Fighter

local HOP_TIME = 0.16

local M1_TAG: Types.Status = { kind = "Mark", duration = 4, value = 0 }

local function wallRun(ctx: Api.Ctx, fighter: Fighter, move: Types.Move): boolean
	local limits = table.clone(Traverse.LIMITS)
	limits.wallRunMax = math.min(limits.wallRunMax, move.rush or limits.wallRunMax)
	local run = Traverse.wallRun(ctx.cast, ctx.toV3(fighter.root.Position), ctx.toV3(fighter.aim), limits)
	if not run then
		ctx.refund(fighter, move)
		ctx.notice(fighter, "Get next to a wall to wall-run!")
		return true
	end
	local direction = ctx.fromV3(run.direction)
	local runTime = math.max(0.2, move.duration - 0.05)
	-- Run along the wall (slightly up so it reads as a wall-run), then vault forward off it.
	ctx.lunge(fighter, direction * (run.distance / runTime) + Vector3.new(0, 6, 0), runTime)
	local token = fighter.moveToken
	task.delay(runTime, function()
		if fighter.moveToken == token and not fighter.state.ko and fighter.model.Parent then
			local away = ctx.fromV3(run.wallNormal)
			ctx.lunge(fighter, direction * 30 + away * 8 + Vector3.new(0, 28, 0), 0.2)
		end
	end)
	-- A striking variant hits along the validated run path at its hit time.
	if move.hits then
		ctx.rushTo(fighter, move, fighter.root.Position + direction * run.distance)
	end
	return true
end

local function chainDash(ctx: Api.Ctx, fighter: Fighter, move: Types.Move): boolean
	local now = ctx.now()
	local byId: { [string]: Fighter } = {}
	local candidates: { Traverse.Candidate } = {}
	for index, other in ctx.fighters() do
		if other ~= fighter then
			local id = tostring(index)
			byId[id] = other
			table.insert(candidates, {
				id = id,
				position = ctx.toV3(other.root.Position),
				tagged = FighterState.statusValue(other.state, "Mark", now) ~= nil,
			})
		end
	end
	local route = Traverse.chainRoute(ctx.cast, ctx.toV3(fighter.root.Position), candidates)
	if #route == 0 then
		return false -- nobody tagged in range: the generic straight dash
	end
	local hit = (move.hits or {})[1]
	local token = fighter.moveToken
	local at = fighter.root.Position
	for index, stop in route do
		task.delay((index - 1) * HOP_TIME, function()
			if fighter.moveToken ~= token or fighter.state.ko or fighter.model.Parent == nil then
				return
			end
			local target = byId[stop.id]
			if not target or target.state.ko or target.model.Parent == nil then
				return
			end
			-- Re-check the hop against where everyone really is now (no hopping through new walls).
			local from = fighter.root.Position
			local to = target.root.Position
			local delta = to - from
			if delta.Magnitude > Traverse.LIMITS.hopRange + 6 then
				return
			end
			if ctx.cast(ctx.toV3(from), ctx.toV3(delta)) then
				return
			end
			local side = Vector3.new(-delta.Z, 0, delta.X)
			local zig = if side.Magnitude > 0.01 then side.Unit * (if index % 2 == 0 then 2 else -2) else Vector3.zero
			ctx.lunge(fighter, (delta + zig) / HOP_TIME, HOP_TIME)
			if hit then
				task.delay(HOP_TIME, function()
					if fighter.moveToken == token and not fighter.state.ko and not target.state.ko then
						if (target.root.Position - fighter.root.Position).Magnitude <= 9 then
							ctx.hit(fighter, target, hit, move, fighter.root.Position)
						end
					end
				end)
			end
		end)
		at = ctx.fromV3(stop.position)
	end
	local _ = at
	return true
end

local function tagOnHit(ctx: Api.Ctx, attacker: Fighter, victim: Fighter)
	ctx.addStatus(victim, M1_TAG)
	ServerFx.drone(victim.root, ctx.glow(attacker), M1_TAG.duration)
end

local behavior: Api.Behavior = {
	moves = {
		["Talonix.M1.1"] = { onHit = tagOnHit },
		["Talonix.M1.2"] = { onHit = tagOnHit },
		["Talonix.M1.3"] = { onHit = tagOnHit },
		["Talonix.M1.4"] = { onHit = tagOnHit },
		["Talonix.Wallrun"] = {
			onStart = wallRun,
		},
		["Talonix.TagDrone"] = {
			onHit = function(ctx, attacker, victim)
				ServerFx.drone(victim.root, ctx.glow(attacker), 4)
			end,
		},
		["Talonix.SurgeTag"] = {
			onHit = function(ctx, attacker, victim)
				ServerFx.drone(victim.root, ctx.glow(attacker), 4)
			end,
		},
		["Talonix.ChainDash"] = {
			onStart = chainDash,
		},
		["Talonix.SurgeChain"] = {
			onStart = chainDash,
		},
	},
}

return behavior

```

## `src/server/Heroes/Ferrovane.luau`
sha256 `d996c399b3109f41259f39b8fc1f397b18d8d50f5ba6b54ebb00b28d347ef315` (manifest: match)

```lua
--!strict
-- Ferrovane behavior (R050), all positions checked on the server:
--   Surf Plate / Railbreaker: Traverse.platePath walks the aim in small steps. Each step must be clear of walls
--     and have ground within hover height, so the plate stops at walls and never carries anyone off a ledge.
--     The rush and its hit sweep follow only that validated path.
--   Magnetic Yank: the data's `pull` (CombatService stops the target in front of you).
--   Plate Guard: the data's Shield (orbiting plates) plus a wall: Traverse.wallSpot places one solid wall ahead (ground-snapped, never inside a wall). There is
--     one per Ferrovane, for 3 s, plus the data's Shield.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Api = require(script.Parent.Api)
local ServerFx = require(script.Parent.Parent.Combat.ServerFx)
local Traverse = require(ReplicatedStorage.Shared.Logic.Traverse)
local Types = require(ReplicatedStorage.Shared.Data.Types)

type Fighter = Api.Fighter

local function surf(ctx: Api.Ctx, fighter: Fighter, move: Types.Move): boolean
	local origin = fighter.root.Position
	local finish, distance = Traverse.platePath(ctx.cast, ctx.toV3(origin), ctx.toV3(fighter.aim), move.rush or 0)
	if distance < 1 then
		ctx.refund(fighter, move)
		ctx.notice(fighter, "No room to surf that way!")
		return true
	end
	ctx.rushTo(fighter, move, ctx.fromV3(finish))
	return true
end

local behavior: Api.Behavior = {
	moves = {
		["Ferrovane.SurfPlate"] = { onStart = surf },
		["Ferrovane.SurgeSurf"] = { onStart = surf },
		["Ferrovane.PlateGuard"] = {
			onStart = function(ctx, fighter, move)
				local spot = Traverse.wallSpot(ctx.cast, ctx.toV3(fighter.root.Position), ctx.toV3(fighter.aim), 6)
				if spot then
					ServerFx.plateWall(tostring(fighter.model), ctx.fromV3(spot), fighter.aim, ctx.glow(fighter), 3)
				else
					ctx.notice(fighter, "No room for a wall there. Shield only!")
				end
				local _ = move
				return false -- the data's Shield status still applies
			end,
		},
	},
}

return behavior

```

## `src/server/Heroes/Hexcharge.luau`
sha256 `55a0d8a59ddfea1309d2c1c7a2c54822465f556740e8f9cb58e00202b15c629d` (manifest: match)

```lua
--!strict
-- Hexcharge behavior (R050). Chip state lives only on the server (Shared/Logic/Charges):
--   Sticky Chip / Cluster Charge: a chip that hits a fighter sticks to them. One that ends without a hit (after
--     bouncing off walls up to twice, see Projectiles.wallBounces) is planted where it stopped. Either way the
--     skill is armed for a follow-up press for the chips' lifetime.
--   Follow-up press: every armed chip detonates at once. Each fighter near any chip takes ONE detonation hit
--     (the data's followUp.hits[1]), which counts toward the combo cap like any other hit.
--   Spark Feint: plants a chip at your feet as you fade.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Api = require(script.Parent.Api)
local Charges = require(ReplicatedStorage.Shared.Logic.Charges)
local ServerFx = require(script.Parent.Parent.Combat.ServerFx)
local Types = require(ReplicatedStorage.Shared.Data.Types)

type Fighter = Api.Fighter

local BLAST_RADIUS = 7

local owners: { [Fighter]: Charges.Owner } = setmetatable({}, { __mode = "k" }) :: any
local keys: { [Fighter]: string } = setmetatable({}, { __mode = "k" }) :: any
local byKey: { [string]: Fighter } = setmetatable({}, { __mode = "v" }) :: any
local visuals: { [Fighter]: { BasePart } } = setmetatable({}, { __mode = "k" }) :: any
local nextKey = 0

local function ownerOf(fighter: Fighter): Charges.Owner
	local owner = owners[fighter]
	if not owner then
		owner = Charges.new()
		owners[fighter] = owner
	end
	return owner
end

local function keyOf(fighter: Fighter): string
	local existing = keys[fighter]
	if existing then
		return existing
	end
	nextKey += 1
	local key: string = tostring(nextKey)
	keys[fighter] = key
	byKey[key] = fighter
	return key
end

local function remember(fighter: Fighter, part: BasePart)
	local list = visuals[fighter] or {}
	table.insert(list, part)
	visuals[fighter] = list
end

local function plant(ctx: Api.Ctx, owner: Fighter, move: Types.Move, position: Vector3, victim: Fighter?)
	local now = ctx.now()
	if victim then
		Charges.add(ownerOf(owner), keyOf(victim), position.X, position.Y, position.Z, now)
		remember(owner, ServerFx.stuckChip(victim.root, ctx.glow(owner), Charges.LIFETIME, keyOf(owner)))
	else
		Charges.add(ownerOf(owner), nil, position.X, position.Y, position.Z, now)
		remember(owner, ServerFx.plantedChip(position, ctx.glow(owner), Charges.LIFETIME))
	end
	if move.followUp then
		ctx.armFollowUp(owner, move, 1, Charges.LIFETIME)
	end
end

local function detonate(ctx: Api.Ctx, fighter: Fighter, move: Types.Move)
	local followUp = move.followUp
	local hit = followUp and followUp.hits and followUp.hits[1]
	if not hit then
		return
	end
	local fired = Charges.detonate(ownerOf(fighter), ctx.now())
	local parts = visuals[fighter]
	if parts then
		for _, part in parts do
			part:Destroy()
		end
	end
	visuals[fighter] = nil
	local struck: { [Fighter]: Vector3 } = {}
	local seen: { [Fighter]: boolean } = {}
	for _, charge in fired do
		local center = Vector3.new(charge.x, charge.y, charge.z)
		local stuckTo = if charge.victim then byKey[charge.victim] else nil
		if stuckTo then
			if stuckTo.state.ko or stuckTo.model.Parent == nil then
				continue
			end
			center = stuckTo.root.Position
		end
		for _, other in ctx.fighters() do
			if other ~= fighter and not seen[other] then
				if (other.root.Position - center).Magnitude <= BLAST_RADIUS then
					seen[other] = true
					struck[other] = center
				end
			end
		end
	end
	for victim, center in struck do
		ctx.hit(fighter, victim, hit, move, center) -- once per fighter per press
	end
	-- Chips that landed too recently to arm (Charges.ARM_DELAY) stay live: keep the next press available.
	if Charges.live(ownerOf(fighter), ctx.now()) > 0 then
		ctx.armFollowUp(fighter, move, 1, Charges.LIFETIME)
	end
end

local chipHooks: Api.MoveHooks = {
	onHit = function(ctx, attacker, victim, move)
		plant(ctx, attacker, move, victim.root.Position, victim)
	end,
	onProjectileEnd = function(ctx, owner, move, position, hitAny)
		if not hitAny then
			plant(ctx, owner, move, position, nil)
		end
	end,
	onFollowUp = function(ctx, fighter, move)
		detonate(ctx, fighter, move)
	end,
}

local behavior: Api.Behavior = {
	moves = {
		["Hexcharge.StickyChip"] = chipHooks,
		["Hexcharge.SurgeSticky"] = chipHooks,
		["Hexcharge.FuseFeint"] = {
			onStart = function(ctx, fighter)
				-- The dropped chip arms Sticky Chip's detonation too.
				local feet = fighter.root.Position - Vector3.new(0, 2.6, 0)
				local hero = fighter.hero
				plant(ctx, fighter, hero.skills[1], feet, nil)
				return false
			end,
		},
	},
}

return behavior

```

## `src/server/Heroes/Hopscotch.luau`
sha256 `fb716711c2e252c0e40ac8168c678fe6887918f8e7927c9951229541e2fc108c` (manifest: match)

```lua
--!strict
-- Skipstep behavior (id Hopscotch; R050/R054). Blinks are teleports the server places:
--   Each blink aims behind the nearest fighter in front (within reach, facing cone), otherwise straight ahead.
--   Traverse.blink then caps the range, stops short of the first wall on the straight line (no passing through
--   walls), snaps to the floor and refuses spots with no floor. The fighter is moved with ctx.teleport, which
--   also resets the movement guard.
--   Blink Chain: the first press and up to 2 follow-up presses (FighterState follow-ups) each blink once. The
--   step's hit lands only on the fighter it blinked behind, and only if they're still within reach.
--   R054: when a chain hit lands, a short movement pulse (the server sends a brief lunge, only as far as the
--     map is clear) carries Skipstep through, ready for the next blink.
--   Sky Skip: the same blinks, forward only, with no hits (an escape).
--   A refused first blink (wall right ahead, no floor) refunds the cooldown; a chain hit needs line of sight.
-- Blue star confetti is drawn on clients from MoveFx (Controllers/CombatFx → Auras.confetti).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Api = require(script.Parent.Api)
local Traverse = require(ReplicatedStorage.Shared.Logic.Traverse)
local Types = require(ReplicatedStorage.Shared.Data.Types)

type Fighter = Api.Fighter

local SEEK_RANGE = 22
local FORWARD_BLINK = 14
local BEHIND_GAP = 2.5

local function targetAhead(ctx: Api.Ctx, fighter: Fighter): Fighter?
	local best: Fighter? = nil
	local bestDistance = SEEK_RANGE
	for _, other in ctx.fighters() do
		if other ~= fighter then
			local delta = other.root.Position - fighter.root.Position
			local flatDelta = Vector3.new(delta.X, 0, delta.Z)
			local distance = flatDelta.Magnitude
			if distance > 0.5 and distance <= bestDistance and flatDelta.Unit:Dot(fighter.aim) > 0.35 then
				best, bestDistance = other, distance
			end
		end
	end
	return best
end

-- Returns false when the server refused the blink (wall in the way, no floor): nothing happened.
local function blink(ctx: Api.Ctx, fighter: Fighter, move: Types.Move, hit: Types.Hit?, seek: boolean): boolean
	local origin = fighter.root.Position
	local target = if seek then targetAhead(ctx, fighter) else nil
	local desired: Traverse.V3
	if target then
		desired = Traverse.behind(ctx.toV3(target.root.Position), ctx.toV3(target.root.CFrame.LookVector), BEHIND_GAP)
	else
		desired = ctx.toV3(origin + fighter.aim * FORWARD_BLINK)
	end
	local spot = Traverse.blink(ctx.cast, ctx.toV3(origin), desired)
	if not spot then
		ctx.notice(fighter, "Can't blink there!")
		return false
	end
	local destination = ctx.fromV3(spot)
	local facing = if target then target.root.Position - destination else fighter.aim
	ctx.teleport(fighter, destination, facing)
	if hit and target then
		local token = fighter.moveToken
		task.delay(hit.at, function()
			if fighter.moveToken ~= token or fighter.state.ko or target.state.ko then
				return
			end
			local from = fighter.root.Position
			local toTarget = target.root.Position - from
			-- In reach AND in sight: a blink stopped short by a wall must not hit through it (runtime harness).
			if toTarget.Magnitude <= 7 and not ctx.cast(ctx.toV3(from), ctx.toV3(toTarget)) then
				ctx.hit(fighter, target, hit, move, fighter.root.Position)
				-- Movement pulse on a landed chain hit (R054), clipped so it never pushes into a wall.
				local forward = fighter.aim
				local clear = 3
				local wall = ctx.cast(ctx.toV3(fighter.root.Position), ctx.toV3(forward * 4.5))
				if wall then
					clear = math.max(0, (ctx.fromV3(wall) - fighter.root.Position).Magnitude - 1.5)
				end
				if clear > 0.5 then
					ctx.lunge(fighter, forward * (clear / 0.1), 0.1)
				end
			end
		end)
	end
	return true
end

-- A first press the server refused did nothing, so it costs nothing (like Talonix's wall-run with no wall).
local function firstBlink(ctx: Api.Ctx, fighter: Fighter, move: Types.Move, hit: Types.Hit?, seek: boolean)
	if not blink(ctx, fighter, move, hit, seek) then
		ctx.refund(fighter, move)
	end
end

local behavior: Api.Behavior = {
	moves = {
		["Hopscotch.BlinkChain"] = {
			onStart = function(ctx, fighter, move)
				firstBlink(ctx, fighter, move, (move.hits or {})[1], true)
				return true
			end,
			onFollowUp = function(ctx, fighter, move, step)
				local followUp = move.followUp
				local hit = if followUp and followUp.hits then followUp.hits[step] else nil
				blink(ctx, fighter, move, hit, true)
			end,
		},
		["Hopscotch.SkySkip"] = {
			onStart = function(ctx, fighter, move)
				firstBlink(ctx, fighter, move, nil, false)
				return true
			end,
			onFollowUp = function(ctx, fighter, move)
				blink(ctx, fighter, move, nil, false)
			end,
		},
	},
}

return behavior

```

## `src/server/Heroes/Behaviors.luau`
sha256 `4ea059c7cc88b687ddac74785f53cebe2880d97976934b64268ae2837e6fbeea` (manifest: match)

```lua
--!strict
-- Hero id -> behavior module. Adding a hero: one data module (Shared/Data/Heroes), one behavior module here.
local Api = require(script.Parent.Api)

local behaviors: { [string]: Api.Behavior } = {
	Shield = require(script.Parent.Shield),
	Ember = require(script.Parent.Ember),
	Stone = require(script.Parent.Stone),
	Prism = require(script.Parent.Prism),
	Tenfold = require(script.Parent.Tenfold),
	Talonix = require(script.Parent.Talonix),
	Ferrovane = require(script.Parent.Ferrovane),
	Hexcharge = require(script.Parent.Hexcharge),
	Hopscotch = require(script.Parent.Hopscotch),
}

local Behaviors = {}

function Behaviors.hooks(heroId: string, moveId: string): Api.MoveHooks?
	local behavior = behaviors[heroId]
	return if behavior then behavior.moves[moveId] else nil
end

return Behaviors

```

## `src/server/Services/CombatService.luau`
sha256 `4ad9be55927d982dfdd82a4544a35da42b286d0e9d32456124eecf0fc1b9236e` (manifest: match)

```lua
--!strict
-- The server-authoritative combat loop. Clients send intents (Net: UseMove, SetBlock, Dash, BreakFree,
-- ActivateSurge); this service checks them against the FighterState machine, runs moves from hero data
-- (melee boxes, rushes, grabs, projectiles, self statuses) plus behavior hooks, resolves hits with
-- CombatRules, and handles knockback, ragdolls, KOs, rewards, the movement guard and HUD state sync.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerScriptService = game:GetService("ServerScriptService")

local Api = require(script.Parent.Parent.Heroes.Api)
local Behaviors = require(script.Parent.Parent.Heroes.Behaviors)
local Cooldowns = require(ReplicatedStorage.Shared.Logic.Cooldowns)
local CombatRules = require(ReplicatedStorage.Shared.Logic.CombatRules)
local Config = require(ReplicatedStorage.Shared.Config)
local CrowdGuard = require(ReplicatedStorage.Shared.Logic.CrowdGuard)
local DataService = require(script.Parent.DataService)
local Fighter = require(script.Parent.Parent.Combat.Fighter)
local FighterState = require(ReplicatedStorage.Shared.Logic.FighterState)
local HeroLook = require(ReplicatedStorage.Shared.Visual.HeroLook)
local HeroRegistry = require(ReplicatedStorage.Shared.Data.HeroRegistry)
local Hitboxes = require(script.Parent.Parent.Combat.Hitboxes)
local History = require(ReplicatedStorage.Shared.Logic.History)
local Map = require(ReplicatedStorage.Shared.Data.Map)
local MoveLookup = require(ReplicatedStorage.Shared.Logic.MoveLookup)
local MoveGuard = require(ReplicatedStorage.Shared.Logic.MoveGuard)
local Net = require(ServerScriptService.Server.Net)
local Projectiles = require(script.Parent.Parent.Combat.Projectiles)
local Ragdoll = require(script.Parent.Parent.Combat.Ragdoll)
local RateLimiter = require(ReplicatedStorage.Shared.Logic.RateLimiter)
local Registry = require(script.Parent.Parent.Combat.Registry)
local Rewards = require(ReplicatedStorage.Shared.Logic.Rewards)
local Signal = require(ReplicatedStorage.Packages.Signal)
local Traverse = require(ReplicatedStorage.Shared.Logic.Traverse)
local Types = require(ReplicatedStorage.Shared.Data.Types)
local Validate = require(ReplicatedStorage.Shared.Logic.Validate)

type Fighter = Fighter.Fighter

local NO_HITS: { Types.Hit } = {}
local NO_PROJECTILES: { Types.Projectile } = {}

local CombatService = {}

-- (fighter, killer?) after the KO ragdoll + poof; HeroService/DummyService respawn from here.
CombatService.knockedOut = Signal.new()

local PHASE_CODE: { [string]: number } = {
	Free = 0,
	Blocking = 1,
	Attacking = 2,
	Stunned = 3,
	Ragdolled = 4,
	SurgeCinematic = 5,
	KO = 6,
}
local HIT_KIND: { [string]: number } = {
	Hit = 0,
	Blocked = 1,
	Parried = 2,
	GuardBroken = 3,
	Countered = 4,
	Immune = 5,
}

local moveArmor: { [Fighter]: { value: number, untilTime: number } } = {}
local lastPaid: { [Player]: { [number]: number } } = {}
local lastPacketKey: { [Fighter]: string } = {}

local function now(): number
	return os.clock()
end

local function flat(direction: Vector3): Vector3
	local f = Vector3.new(direction.X, 0, direction.Z)
	return if f.Magnitude > 1e-3 then f.Unit else Vector3.new(0, 0, -1)
end

local function rgbVector(rgb: { number }): Vector3
	return Vector3.new(rgb[1] or 255, rgb[2] or 255, rgb[3] or 255)
end

-- ───────── movement helpers ─────────

-- Owner-side motion (players own their character physics), server-side for dummies.
local function push(fighter: Fighter, velocity: Vector3, duration: number)
	local t = now()
	Fighter.allowSpeed(fighter, velocity.Magnitude, duration, t)
	local player = fighter.player
	if player then
		Net.Lunge.Fire(player, { Velocity = velocity, Duration = duration })
	else
		fighter.root.AssemblyLinearVelocity = velocity
	end
end

local function knock(fighter: Fighter, velocity: Vector3, ragdoll: number, stun: number)
	local t = now()
	Fighter.allowSpeed(fighter, velocity.Magnitude, math.max(0.4, ragdoll), t)
	local player = fighter.player
	if player then
		Net.Knockback.Fire(player, { Velocity = velocity, Ragdoll = ragdoll, Stun = stun })
	elseif velocity.Magnitude > 0 then
		fighter.root.AssemblyLinearVelocity = velocity
	end
end

local function setRagdoll(fighter: Fighter, on: boolean)
	if fighter.ragdolled == on then
		return
	end
	fighter.ragdolled = on
	Ragdoll.set(fighter.model, on, fighter.player == nil)
end

local function interrupt(fighter: Fighter)
	fighter.moveToken += 1
	moveArmor[fighter] = nil
end

-- ───────── behavior context ─────────

-- Filled in after the move functions below (it needs applyHit and the rush helpers).
local ctx: Api.Ctx

-- ───────── KO ─────────

local function displayName(fighter: Fighter): string
	local player = fighter.player
	return if player then player.DisplayName else fighter.name
end

local function payRewards(victim: Fighter, killer: Fighter?)
	local victimPlayer = victim.player
	if not victimPlayer then
		return -- dummies give nothing (Config.Rewards.DummyShards = 0)
	end
	local position = victim.root.Position
	if Map.isTrainingZone(position.X, position.Z) then
		return
	end
	local t = now()
	local shares: { [Player]: number } = {}
	for attacker, entry in victim.contributions do
		if t - entry.at <= Config.Rewards.AssistWindow and attacker ~= victimPlayer and attacker.Parent == Players then
			shares[attacker] = entry.damage
		end
	end
	for player, shards in Rewards.split(shares, Config.Rewards.ShardsPerKo) do
		local paid = lastPaid[player]
		if not paid then
			paid = {}
			lastPaid[player] = paid
		end
		if Rewards.pairAllowed(paid[victimPlayer.UserId], t) then
			paid[victimPlayer.UserId] = t
			DataService.addShards(player, shards)
			Net.Notice.Fire(player, { Text = `+{shards} Shards`, Kind = 2 })
		end
	end
	local killerPlayer = if killer then killer.player else nil
	if killerPlayer and killerPlayer ~= victimPlayer then
		DataService.bumpStat(killerPlayer, "Kos", 1)
	end
	DataService.bumpStat(victimPlayer, "Bonked", 1)
end

local function lastAttacker(victim: Fighter): Fighter?
	local best: Player? = nil
	local bestAt = -math.huge
	for player, entry in victim.contributions do
		if entry.at > bestAt and now() - entry.at <= Config.Rewards.AssistWindow then
			best, bestAt = player, entry.at
		end
	end
	return if best then Registry.fromPlayer(best) else nil
end

local function handleKo(victim: Fighter, killer: Fighter?)
	if victim.koHandled then
		return
	end
	victim.koHandled = true
	FighterState.knockOut(victim.state)
	interrupt(victim)
	victim.dirty = true
	Projectiles.clearOwner(victim)
	victim.humanoid.Health = 0
	setRagdoll(victim, true)
	knock(victim, Vector3.zero, Config.Fighter.KoRagdollTime + 1, 0)
	Net.KoFeed.FireAll({
		Attacker = if killer and killer ~= victim then displayName(killer) else "",
		Victim = displayName(victim),
	})
	payRewards(victim, killer)
	task.delay(Config.Fighter.KoRagdollTime, function()
		if victim.model.Parent then
			-- The KO-ing player's cosmetic KO effect (a character attribute; visual only, never read for combat).
			local effect = if killer then killer.model:GetAttribute("KoEffect") else nil
			Net.Poof.FireAll({
				Position = victim.root.Position,
				Color = rgbVector(victim.hero.palette.glow),
				Effect = if type(effect) == "string" then string.sub(effect, 1, 16) else "Poof",
			})
		end
		CombatService.unregister(victim)
		CombatService.knockedOut:Fire(victim, killer)
	end)
end

-- ───────── hits ─────────

local function isM1(move: Types.Move): boolean
	return string.find(move.id, ".M1.", 1, true) ~= nil
end

function CombatService.applyHit(
	attacker: Fighter,
	victim: Fighter,
	hit: Types.Hit,
	move: Types.Move,
	source: Vector3,
	projectile: boolean
)
	if victim.state.ko or attacker == victim then
		return
	end
	local t = now()
	local crowd = CrowdGuard.record(victim.crowd, attacker, t)
	local toSource = flat(source - victim.root.Position)
	local armor = moveArmor[victim]
	local report = CombatRules.applyHit(attacker.state, victim.state, hit, {
		now = t,
		crowd = crowd,
		projectile = projectile,
		unblockable = move.unblockable == true,
		guardBreak = move.guardBreak == true,
		facingDot = Fighter.flatLook(victim):Dot(toSource),
		victimPing = Fighter.ping(victim),
		victimMoveArmor = if armor and t < armor.untilTime then armor.value else 0,
		damageScale = if attacker.state.surgeActive and isM1(move) then attacker.hero.surge.m1Multiplier else 1,
		m1 = isM1(move),
	})
	attacker.dirty = true
	victim.dirty = true

	local position = victim.root.Position + Vector3.new(0, 1.5, 0)
	local reported = report.damage
	if report.result == "Countered" then
		position = attacker.root.Position + Vector3.new(0, 1.5, 0)
		reported = report.counterDamage
	end
	Net.HitFx.FireAll({
		Victim = if report.result == "Countered" then attacker.model else victim.model,
		Position = position,
		Kind = HIT_KIND[report.result] or 0,
		Damage = reported,
		Combo = math.clamp(victim.state.stun.hits, 0, 255),
	})

	if report.result == "Countered" or report.result == "Parried" then
		interrupt(attacker)
		knock(attacker, flat(attacker.root.Position - victim.root.Position) * 12, 0, attacker.state.stunUntil - t)
		if report.attackerKo then
			handleKo(attacker, victim)
		end
		return
	elseif report.result == "GuardBroken" then
		interrupt(victim)
		knock(victim, Vector3.zero, 0, report.stun)
		return
	elseif report.result ~= "Hit" then
		return
	end

	local attackerPlayer = attacker.player
	if attackerPlayer and report.damage > 0 then
		local entry = victim.contributions[attackerPlayer]
		if entry then
			entry.damage += report.damage
			entry.at = t
		else
			victim.contributions[attackerPlayer] = { damage = report.damage, at = t }
		end
		DataService.bumpStat(attackerPlayer, "DamageDealt", report.damage)
	end

	if report.ko then
		handleKo(victim, attacker)
		return
	end

	if report.stun > 0 then
		interrupt(victim)
	end
	local away = flat(victim.root.Position - source)
	local weight = HeroRegistry.knockbackTaken[victim.hero.weight] or 1
	local velocity = Vector3.zero
	if not report.armored then
		velocity = away * (hit.knockback or 0) * weight + Vector3.new(0, hit.lift or 0, 0) * weight
		if hit.pull then
			-- Pull toward the attacker, but never past them: stop ~3 studs in front (0.3 s of travel).
			local distance = (victim.root.Position - source).Magnitude
			velocity = -away * math.min(hit.pull, math.max(0, distance - 3) / 0.3)
		end
	end
	if report.ragdoll > 0 then
		setRagdoll(victim, true)
	end
	if velocity.Magnitude > 0 or report.stun > 0 then
		knock(victim, velocity, report.ragdoll, report.stun)
	end

	if hit.onHit then
		FighterState.addStatus(victim.state, hit.onHit, t)
	end
	local hooks = Behaviors.hooks(attacker.hero.id, move.id)
	if hooks and hooks.onHit then
		hooks.onHit(ctx, attacker, victim, move, report)
	end
end

-- ───────── moves ─────────

local function originFor(fighter: Fighter, aim: Vector3): CFrame
	local position = fighter.root.Position
	return CFrame.lookAt(position, position + aim)
end

local function scheduleHit(fighter: Fighter, move: Types.Move, hit: Types.Hit, token: number, rushFrom: Vector3?)
	task.delay(hit.at, function()
		if fighter.moveToken ~= token or fighter.state.ko or fighter.model.Parent == nil then
			return
		end
		local t = now()
		local victims
		if rushFrom then
			local to = fighter.root.Position
			-- Path is computed by the server from the start point along the approved aim, never from the client.
			local planned = rushFrom + fighter.aim * (move.rush or 0)
			local wall = Hitboxes.castMap(rushFrom, planned - rushFrom)
			local endPoint = if wall then wall.Position else planned
			if (to - rushFrom).Magnitude < (endPoint - rushFrom).Magnitude then
				endPoint = rushFrom + (endPoint - rushFrom).Unit * math.max((to - rushFrom).Magnitude, 4)
			end
			local box = hit.box or move.box
			local width = if box then math.max(box.x, box.z) / 2 else 3
			victims = Hitboxes.sweep(fighter, rushFrom, endPoint, width, t)
		else
			local box = hit.box or move.box
			if not box then
				return
			end
			victims = Hitboxes.box(fighter, box, originFor(fighter, fighter.aim), t)
		end
		for _, victim in victims do
			CombatService.applyHit(fighter, victim, hit, move, fighter.root.Position, false)
		end
	end)
end

local function spreadDirection(aim: Vector3, spreadDegrees: number, index: number, count: number): Vector3
	if count <= 1 or spreadDegrees <= 0 then
		return aim
	end
	local fraction = (index - 1) / (count - 1)
	local angle = math.rad(-spreadDegrees / 2 + spreadDegrees * fraction)
	return CFrame.Angles(0, angle, 0):VectorToWorldSpace(aim)
end

local function startMove(fighter: Fighter, move: Types.Move, aim: Vector3)
	local valid, reason = Validate.move(move)
	if not valid then
		warn(`[Combat] refusing move {move.id}: {reason}`)
		return
	end
	local t = now()
	fighter.moveToken += 1
	local token = fighter.moveToken
	local flatAim = flat(aim)
	fighter.aim = flatAim
	fighter.dirty = true

	if move.armor and move.armor > 0 then
		moveArmor[fighter] = { value = move.armor, untilTime = t + move.duration }
	else
		moveArmor[fighter] = nil
	end
	if move.selfStatus then
		FighterState.addStatus(fighter.state, move.selfStatus, t)
	end
	Net.MoveFx.FireAll({ Fighter = fighter.model, Move = move.id, Aim = flatAim })

	local hooks = Behaviors.hooks(fighter.hero.id, move.id)
	if hooks and hooks.onStart then
		if hooks.onStart(ctx, fighter, move) == true then
			return -- the behavior module ran this move itself (traversal heroes, R050)
		end
	end

	local rushFrom: Vector3? = nil
	if move.rush and move.rush > 0 then
		rushFrom = fighter.root.Position
		local firstHit = math.huge
		for _, hit in move.hits or NO_HITS do
			firstHit = math.min(firstHit, hit.at)
		end
		local travel = math.clamp(if firstHit < math.huge then firstHit else 0.25, 0.12, 0.6)
		push(fighter, flatAim * (move.rush / travel), travel)
	end
	for _, hit in move.hits or NO_HITS do
		scheduleHit(fighter, move, hit, token, rushFrom)
	end
	for _, spec in move.projectiles or NO_PROJECTILES do
		task.delay(spec.at, function()
			if fighter.moveToken ~= token or fighter.state.ko or fighter.model.Parent == nil then
				return
			end
			local count = spec.count or 1
			local origin = fighter.root.Position + flatAim * 2.5 + Vector3.new(0, 0.6, 0)
			for index = 1, count do
				Projectiles.spawn(
					fighter,
					move,
					spec,
					origin,
					spreadDirection(flatAim, spec.spread or 0, index, count),
					now()
				)
			end
		end)
	end
end

-- ───────── behavior context ─────────

local function toV3(position: Vector3): Traverse.V3
	return Traverse.v(position.X, position.Y, position.Z)
end
local function fromV3(position: Traverse.V3): Vector3
	return Vector3.new(position.x, position.y, position.z)
end

ctx = {
	now = now,
	addStatus = function(fighter: Fighter, status: Types.Status)
		FighterState.addStatus(fighter.state, status, now())
		fighter.dirty = true
	end,
	lunge = push,
	glow = function(fighter: Fighter): Color3
		return HeroLook.paletteColor(fighter.hero, "glow")
	end,
	cast = function(origin: Traverse.V3, direction: Traverse.V3): (Traverse.V3?, Traverse.V3?)
		local result = Hitboxes.castMap(fromV3(origin), fromV3(direction))
		if not result then
			return nil, nil
		end
		return toV3(result.Position), toV3(result.Normal)
	end,
	toV3 = toV3,
	fromV3 = fromV3,
	fighters = function(): { Fighter }
		local list = {}
		for _, other in Registry.all() do
			if not other.state.ko and other.model.Parent ~= nil then
				table.insert(list, other)
			end
		end
		return list
	end,
	refund = function(fighter: Fighter, move: Types.Move)
		local slot, surge = MoveLookup.slotOf(fighter.hero, move.id)
		if slot then
			-- Clear, not start(..., 0): start only ever extends a cooldown, so that refund was a no-op.
			Cooldowns.clear(fighter.state.cooldowns, MoveLookup.cooldownKey(slot, surge))
		end
		fighter.state.busyUntil = now()
		fighter.state.currentMove = nil
		fighter.dirty = true
	end,
	notice = function(fighter: Fighter, text: string)
		local player = fighter.player
		if player then
			Net.Notice.Fire(player, { Text = text, Kind = 1 })
		end
	end,
	rushTo = function(fighter: Fighter, move: Types.Move, target: Vector3)
		local from = fighter.root.Position
		local delta = Vector3.new(target.X - from.X, 0, target.Z - from.Z)
		local firstHit = math.huge
		for _, hit in move.hits or NO_HITS do
			firstHit = math.min(firstHit, hit.at)
		end
		local travel = math.clamp(if firstHit < math.huge then firstHit else 0.3, 0.12, 0.6)
		if delta.Magnitude > 0.5 then
			push(fighter, delta / travel, travel)
		end
		local token = fighter.moveToken
		for _, hit in move.hits or NO_HITS do
			task.delay(hit.at, function()
				if fighter.moveToken ~= token or fighter.state.ko or fighter.model.Parent == nil then
					return
				end
				local box = hit.box or move.box
				local width = if box then math.max(box.x, box.z) / 2 else 3
				-- Sweep only the validated path (start → validated end), never where the client says it is.
				for _, victim in Hitboxes.sweep(fighter, from, from + delta, width, now()) do
					CombatService.applyHit(fighter, victim, hit, move, fighter.root.Position, false)
				end
			end)
		end
	end,
	teleport = function(fighter: Fighter, position: Vector3, facing: Vector3)
		local look = flat(facing)
		Fighter.allowSpeed(fighter, 200, 0.3, now())
		fighter.root.AssemblyLinearVelocity = Vector3.zero
		fighter.model:PivotTo(CFrame.lookAt(position, position + look))
		CombatService.resetMovementGuard(fighter)
	end,
	hit = function(attacker: Fighter, victim: Fighter, hit: Types.Hit, move: Types.Move, source: Vector3)
		CombatService.applyHit(attacker, victim, hit, move, source, false)
	end,
	armFollowUp = function(fighter: Fighter, move: Types.Move, presses: number, window: number)
		local slot, surge = MoveLookup.slotOf(fighter.hero, move.id)
		if slot then
			FighterState.armFollowUp(
				fighter.state,
				MoveLookup.cooldownKey(slot, surge),
				move.id,
				math.clamp(presses, 1, 3),
				now() + math.clamp(window, 0, 10)
			)
		end
	end,
	moveFx = function(fighter: Fighter, move: Types.Move)
		Net.MoveFx.FireAll({ Fighter = fighter.model, Move = move.id, Aim = fighter.aim })
	end,
}

-- ───────── intents ─────────

local function intentFighter(player: Player): Fighter?
	local fighter = Registry.fromPlayer(player)
	if not fighter or fighter.state.ko then
		return nil
	end
	if not RateLimiter.take(fighter.actionBucket, now()) then
		return nil
	end
	return fighter
end

local function validAim(aim: Vector3): boolean
	return Validate.aim(aim.X, aim.Y, aim.Z)
end

function CombatService.requestMove(fighter: Fighter, slot: number, aim: Vector3, jumpHeld: boolean): boolean
	local t = now()
	local airborne = fighter.humanoid.FloorMaterial == Enum.Material.Air
		or FighterState.statusValue(fighter.state, "Hover", t) ~= nil
	local move, _, step = FighterState.tryMove(fighter.state, fighter.hero, slot, t, jumpHeld, airborne)
	if not move then
		return false
	end
	if step > 0 then
		-- An extra press of a follow-up move (chained blink, chip detonation). Aim is re-validated by the caller.
		fighter.aim = flat(aim)
		fighter.moveToken += 1
		fighter.dirty = true
		Net.MoveFx.FireAll({ Fighter = fighter.model, Move = move.id, Aim = fighter.aim })
		local hooks = Behaviors.hooks(fighter.hero.id, move.id)
		if hooks and hooks.onFollowUp then
			hooks.onFollowUp(ctx, fighter, move, step)
		end
		return true
	end
	if move.selfStatus == nil or move.selfStatus.kind ~= "Fade" then
		FighterState.clearStatus(fighter.state, "Fade") -- attacking ends Fade
	end
	startMove(fighter, move, aim)
	return true
end

function CombatService.setBlock(fighter: Fighter, down: boolean)
	if down then
		FighterState.startBlock(fighter.state, now())
	else
		FighterState.endBlock(fighter.state, now())
	end
	fighter.dirty = true
end

local DASH_STRIKE: Types.Move = {
	id = "Dash.Forward",
	name = "Dash Strike",
	kind = "Melee",
	hint = "",
	duration = Config.Dash.Duration,
	cooldown = 0,
	box = { x = 5, y = 6, z = 5, forward = 2.5 },
	hits = { { at = 0, damage = Config.Dash.FrontStrikeDamage, stun = Config.Dash.FrontStrikeStun } },
	glyph = "",
}

function CombatService.dash(fighter: Fighter, direction: number, aim: Vector3)
	local distance = FighterState.tryDash(fighter.state, direction, now())
	if not distance then
		return
	end
	interrupt(fighter)
	local forward = flat(aim)
	local right = forward:Cross(Vector3.yAxis)
	local world = if direction == 0
		then forward
		elseif direction == 1 then -forward
		elseif direction == 2 then -right
		else right
	push(fighter, world * (distance / Config.Dash.Duration), Config.Dash.Duration)
	fighter.dirty = true
	Net.MoveFx.FireAll({ Fighter = fighter.model, Move = `Dash.{direction}`, Aim = world })
	if direction == 0 then
		fighter.aim = forward
		local token = fighter.moveToken
		task.delay(Config.Dash.Duration, function()
			if fighter.moveToken ~= token or fighter.state.ko or fighter.model.Parent == nil then
				return
			end
			local hit = (DASH_STRIKE.hits :: { Types.Hit })[1]
			for _, victim in Hitboxes.box(fighter, DASH_STRIKE.box :: Types.Box, originFor(fighter, forward), now()) do
				CombatService.applyHit(fighter, victim, hit, DASH_STRIKE, fighter.root.Position, false)
			end
		end)
	end
end

function CombatService.breakFree(fighter: Fighter)
	local t = now()
	if not FighterState.tryBreakFree(fighter.state, t) then
		return
	end
	setRagdoll(fighter, false)
	knock(fighter, Vector3.zero, 0, 0)
	fighter.dirty = true
	Net.MoveFx.FireAll({ Fighter = fighter.model, Move = "BreakFree", Aim = Fighter.flatLook(fighter) })
	for _, other in Registry.all() do
		if other ~= fighter and not other.state.ko then
			local offset = other.root.Position - fighter.root.Position
			if offset.Magnitude <= Config.Evasive.PushRadius then
				knock(other, flat(offset) * Config.Evasive.PushSpeed + Vector3.new(0, 12, 0), 0, 0)
			end
		end
	end
end

function CombatService.activateSurge(fighter: Fighter)
	if not FighterState.tryActivateSurge(fighter.state, now()) then
		return
	end
	interrupt(fighter)
	fighter.dirty = true
	Net.SurgeCinematic.FireAll({ Fighter = fighter.model, Hero = fighter.hero.id })
	local player = fighter.player
	if player then
		DataService.bumpStat(player, "SurgesUsed", 1)
	end
end

-- ───────── registry ─────────

function CombatService.register(fighter: Fighter)
	Ragdoll.prepare(fighter.model)
	fighter.humanoid.MaxHealth = Config.Fighter.MaxHealth
	fighter.humanoid.Health = Config.Fighter.MaxHealth
	Registry.add(fighter)
end

function CombatService.unregister(fighter: Fighter)
	Registry.remove(fighter)
	Projectiles.clearOwner(fighter)
	moveArmor[fighter] = nil
	lastPacketKey[fighter] = nil
end

function CombatService.resetMovementGuard(fighter: Fighter)
	fighter.lastLegal = fighter.root.Position
	fighter.lastSampleAt = now()
	fighter.strikes = 0
end

-- ───────── per-frame ─────────

local function walkSpeed(fighter: Fighter, t: number): number
	local phase = FighterState.phase(fighter.state, t)
	if phase == "KO" or phase == "Ragdolled" or phase == "SurgeCinematic" or phase == "Stunned" then
		return 0
	end
	local speed = fighter.hero.walkSpeed
	if phase == "Blocking" then
		speed *= Config.Block.WalkSpeedFactor
	elseif phase == "Attacking" then
		speed *= 0.55
	end
	if FighterState.statusValue(fighter.state, "Slow", t) then
		speed *= 0.6
	end
	return speed
end

local function guardMovement(fighter: Fighter, t: number)
	if not fighter.player or t - fighter.lastSampleAt < Config.Movement.SampleInterval then
		return
	end
	local position = fighter.root.Position
	local offset = position - fighter.lastLegal
	local horizontal = Vector3.new(offset.X, 0, offset.Z).Magnitude
	local maxSpeed = fighter.hero.walkSpeed
	if t < fighter.allowanceUntil then
		maxSpeed = math.max(maxSpeed, fighter.allowanceSpeed)
	end
	if MoveGuard.isLegal(Config.Movement, horizontal, t - fighter.lastSampleAt, maxSpeed) then
		fighter.lastLegal = position
		fighter.lastSampleAt = t
		fighter.strikes = 0
	else
		fighter.strikes += 1
		if fighter.strikes >= Config.Movement.MaxStrikes then
			-- Kid-friendly: no kick, just put them back where they legally were.
			fighter.root.CFrame = CFrame.new(fighter.lastLegal) * fighter.root.CFrame.Rotation
			fighter.root.AssemblyLinearVelocity = Vector3.zero
			fighter.lastSampleAt = t
			fighter.strikes = 0
		end
	end
end

local function syncState(fighter: Fighter, t: number)
	local player = fighter.player
	if not player or t - fighter.lastSyncAt < 1 / Config.Net.StateRate then
		return
	end
	local s = fighter.state
	local cooldowns: { [string]: number } = {}
	local cooldownKey = ""
	for key, readyAt in s.cooldowns do
		local left = readyAt - t
		if left > 0 then
			cooldowns[key] = left
			cooldownKey ..= key
		end
	end
	local statuses = {}
	for kind, status in s.statuses do
		if t < status.untilTime then
			table.insert(statuses, kind)
		end
	end
	table.sort(statuses)
	local phase = FighterState.phase(s, t)
	local key = string.format(
		"%s|%d|%d|%d|%d|%s|%s|%s|%s|%d",
		fighter.hero.id,
		math.ceil(s.hp),
		math.floor(s.guard),
		math.floor(s.evasive),
		math.floor(s.surge),
		tostring(s.surgeActive),
		phase,
		cooldownKey,
		table.concat(statuses, ","),
		s.stun.hits
	)
	if key == lastPacketKey[fighter] and not fighter.dirty and t - fighter.lastSyncAt < 1 then
		return
	end
	lastPacketKey[fighter] = key
	fighter.dirty = false
	fighter.lastSyncAt = t
	Net.FighterState.Fire(player, {
		Hero = fighter.hero.id,
		Hp = s.hp,
		Guard = s.guard,
		Evasive = s.evasive,
		Surge = s.surge,
		SurgeActive = s.surgeActive,
		SurgeLeft = if s.surgeActive then math.max(0, s.surgeEndsAt - t) else 0,
		Phase = PHASE_CODE[phase] or 0,
		Combo = math.clamp(s.stun.hits, 0, 255),
		Cooldowns = cooldowns,
		Statuses = statuses,
	})
end

local function step(dt: number)
	local t = now()
	for _, fighter in Registry.all() do
		if fighter.model.Parent == nil or fighter.humanoid.Parent == nil then
			CombatService.unregister(fighter)
			continue
		end
		History.push(fighter.history, t, fighter.root.Position)
		if fighter.state.ko then
			continue
		end
		local wasHeld = math.max(fighter.state.stunUntil, fighter.state.ragdollUntil) > t
		FighterState.tick(fighter.state, t, dt)
		if fighter.ragdolled and t >= fighter.state.ragdollUntil then
			setRagdoll(fighter, false)
			if wasHeld then
				knock(fighter, Vector3.zero, 0, 0) -- forced Break Free / early recovery: stand up now
			end
		end
		fighter.humanoid.WalkSpeed = walkSpeed(fighter, t)
		fighter.humanoid.JumpPower = if fighter.humanoid.WalkSpeed > 0 then 50 else 0
		fighter.humanoid.Health = math.max(fighter.state.hp, 0.5)
		if fighter.root.Position.Y < Config.Map.KillHeight then
			handleKo(fighter, lastAttacker(fighter))
			continue
		end
		guardMovement(fighter, t)
		syncState(fighter, t)
	end
	Projectiles.step(dt, t)
end

-- ───────── wiring ─────────

function CombatService.start()
	Projectiles.setHooks({
		onHit = function(projectile, victim)
			local spec = projectile.spec
			local hit: Types.Hit = {
				at = 0,
				damage = spec.damage,
				stun = spec.stun,
				knockback = spec.knockback,
				lift = spec.lift,
				ragdoll = spec.ragdoll,
				guardDamage = spec.guardDamage,
				onHit = spec.onHit,
			}
			CombatService.applyHit(projectile.owner, victim, hit, projectile.move, projectile.position, true)
		end,
		spawned = function(projectile)
			Net.ProjectileSpawn.FireAll({
				Id = projectile.id,
				Move = projectile.move.id,
				Origin = projectile.position,
				Velocity = projectile.velocity,
				Radius = projectile.spec.radius,
				Color = rgbVector(projectile.owner.hero.palette.glow),
				ServerTime = workspace:GetServerTimeNow(),
			})
		end,
		redirected = function(projectile)
			Net.ProjectileRedirect.FireAll({
				Id = projectile.id,
				Origin = projectile.position,
				Velocity = projectile.velocity,
				ServerTime = workspace:GetServerTimeNow(),
			})
		end,
		ended = function(projectile)
			Net.ProjectileEnd.FireAll({ Id = projectile.id, Position = projectile.position })
			local owner = projectile.owner
			local hooks = Behaviors.hooks(owner.hero.id, projectile.move.id)
			if hooks and hooks.onProjectileEnd and not owner.state.ko then
				hooks.onProjectileEnd(ctx, owner, projectile.move, projectile.position, projectile.hits > 0)
			end
		end,
	})

	Net.UseMove.On(function(player, data)
		local fighter = intentFighter(player)
		if fighter and validAim(data.Aim) then
			CombatService.requestMove(fighter, data.Slot, data.Aim.Unit, data.Jump == true)
		end
	end)
	Net.SetBlock.On(function(player, data)
		local fighter = intentFighter(player)
		if fighter then
			CombatService.setBlock(fighter, data.Down == true)
		elseif not data.Down then
			-- Releasing block must never be rate limited away.
			local owned = Registry.fromPlayer(player)
			if owned then
				FighterState.endBlock(owned.state, now())
			end
		end
	end)
	Net.Dash.On(function(player, data)
		local fighter = intentFighter(player)
		if fighter and validAim(data.Aim) then
			CombatService.dash(fighter, data.Direction, data.Aim.Unit)
		end
	end)
	Net.BreakFree.On(function(player)
		local fighter = intentFighter(player)
		if fighter then
			CombatService.breakFree(fighter)
		end
	end)
	Net.ActivateSurge.On(function(player)
		local fighter = intentFighter(player)
		if fighter then
			CombatService.activateSurge(fighter)
		end
	end)
	Players.PlayerRemoving:Connect(function(player)
		lastPaid[player] = nil
		local fighter = Registry.fromPlayer(player)
		if fighter then
			CombatService.unregister(fighter)
		end
		for _, other in Registry.all() do
			other.contributions[player] = nil
		end
	end)
	RunService.Heartbeat:Connect(step)
end

return CombatService

```

## `src/shared/Data/Heroes/Talonix.luau`
sha256 `01ca120ae477c5e2eeb4a8e29b94dcf8e59f3b728e9fd1b6a1f2c421a1f1bf3b` (manifest: match)

```lua
--!strict
-- TALONIX: a sleek tech striker. Runs along walls, tags fighters with hover drones (its M1 tags too), then
-- chain-dashes between the tagged targets. Stats from Lead Dev's Codex R054 (matched to the roster). Look: matte graphite plating, silver trim and cyan light lines. Panther-neutral: no
-- cat ears, claws or mask, and no owl or assassin styling. Original hero. (Lead Dev's Codex R050 drop,
-- integrated by the lead.) Behavior: src/server/Heroes/Talonix.luau (server-checked wall-run and routing).
local Common = require("./Common")
local HeroNames = require("../HeroNames")
local Types = require("../Types")

-- A drone tag is a pure marker (value 0: no damage bonus, so the combo-cap search stays exact).
local DRONE_TAG: Types.Status = { kind = "Mark", duration = 4, value = 0 }
local CAGE_SLOW: Types.Status = { kind = "Slow", duration = 1.4, value = 0.55 }

local hero: Types.Hero = {
	id = "Talonix",
	name = HeroNames.Talonix,
	role = "Striker",
	tagline = "Tag the skyline. Own the chase.",
	difficulty = 2,
	walkSpeed = 19,
	weight = "Light",
	tier = 2,
	motif = "Prism",
	palette = {
		primary = { 39, 48, 65 }, -- graphite plating
		secondary = { 22, 31, 47 },
		trim = { 153, 179, 205 }, -- silver
		glow = { 81, 224, 235 }, -- cyan light lines
		skin = { 190, 150, 124 },
		aura = { 114, 238, 232 },
	},
	gear = {
		-- Visor band and a back-mounted drone dock.
		{
			attach = "Head",
			shape = "Block",
			size = { 1.25, 0.28, 1.25 },
			offset = { 0, 0.15, 0 },
			color = "glow",
			neon = true,
		},
		{ attach = "UpperTorso", shape = "Block", size = { 1.2, 0.9, 0.4 }, offset = { 0, 0.1, 0.65 }, color = "trim" },
		{
			attach = "UpperTorso",
			shape = "Ball",
			size = { 0.45, 0.45, 0.45 },
			offset = { 0, 0.15, 0.9 },
			color = "glow",
			neon = true,
		},
		{
			attach = "LeftLowerArm",
			shape = "Block",
			size = { 0.25, 0.9, 0.25 },
			offset = { -0.4, 0, 0 },
			color = "glow",
			neon = true,
		},
		{
			attach = "RightLowerArm",
			shape = "Block",
			size = { 0.25, 0.9, 0.25 },
			offset = { 0.4, 0, 0 },
			color = "glow",
			neon = true,
		},
	},
	m1 = Common.m1({
		prefix = "Talonix",
		names = { "Edge Strike", "Edge Strike", "Drone Sweep", "Divebreaker" }, -- each landed hit drone-tags (behavior)
		damage = { 3, 3, 3, 4 },
		speed = 0.94,
	}),
	skills = {
		{
			id = "Talonix.Wallrun",
			name = "Wallrun",
			kind = "Self",
			hint = "Next to a wall: skim along it (up to 17 studs), then vault forward. No wall, no run (cooldown refunded).",
			duration = 0.45,
			cooldown = 10,
			rush = 17, -- the most the server lets the run cover
			effect = "Wallrun",
			glyph = "W",
		},
		{
			id = "Talonix.TagDrone",
			name = "Tag Drone",
			kind = "Projectile",
			hint = "Send a hover drone to tag a fighter for 4 s. Chain Dash hunts tagged fighters.",
			duration = 0.35,
			cooldown = 8,
			projectiles = {
				{ at = 0.16, speed = 105, range = 42, radius = 1, damage = 3, stun = 0.25, onHit = DRONE_TAG },
			},
			glyph = "⌖",
		},
		{
			id = "Talonix.ChainDash",
			name = "Chain Dash",
			kind = "Rush",
			hint = "Zig-zag through up to 3 tagged fighters. With no tags, a straight dash.",
			duration = 0.6,
			cooldown = 12,
			rush = 22,
			box = { x = 6, y = 7, z = 8, forward = 4 },
			hits = { { at = 0.22, damage = 7, stun = 0.45, knockback = 18 } },
			effect = "ChainDash",
			glyph = "≫",
		},
		{
			id = "Talonix.DroneDive",
			name = "Drone Dive",
			kind = "Melee",
			hint = "Dive from above with a wide finishing strike.",
			duration = 0.75,
			cooldown = 15,
			box = { x = 10, y = 7, z = 10, forward = 3 },
			hits = { { at = 0.48, damage = 15, stun = 0.65, knockback = 38, lift = 20, ragdoll = 0.8, ender = true } },
			glyph = "⬇",
		},
	},
	surge = {
		name = "Overclock",
		m1Multiplier = 1.25,
		skills = {
			{
				id = "Talonix.DroneSwarmCage",
				name = "Drone Swarm Cage",
				kind = "Melee",
				hint = "The drone swarm boxes in everyone close, slows them, then strikes together.",
				duration = 0.7,
				cooldown = 11,
				box = { x = 18, y = 11, z = 18, forward = 1 },
				hits = { { at = 0.42, damage = 12, stun = 0.55, onHit = CAGE_SLOW } },
				effect = "DroneSwarmCage",
				glyph = "▣",
			},
			{
				id = "Talonix.SurgeTag",
				name = "Hunter Drones",
				kind = "Projectile",
				hint = "Three tag drones at once.",
				duration = 0.45,
				cooldown = 11,
				projectiles = {
					{
						at = 0.2,
						speed = 110,
						range = 48,
						radius = 1.2,
						damage = 4,
						stun = 0.3,
						count = 3,
						spread = 12,
						onHit = DRONE_TAG,
					},
				},
				glyph = "⌖",
			},
			{
				id = "Talonix.SurgeChain",
				name = "Circuit Chain",
				kind = "Rush",
				hint = "A faster chain dash through every tagged fighter in range (server checks each hop).",
				duration = 0.7,
				cooldown = 13,
				rush = 28,
				box = { x = 7, y = 8, z = 9, forward = 4 },
				hits = { { at = 0.2, damage = 8, stun = 0.5, knockback = 20 } },
				effect = "ChainDash",
				glyph = "≫",
			},
			{
				id = "Talonix.SurgeFinisher",
				name = "Skyline Drop",
				kind = "Melee",
				hint = "A cinematic dive ends the chase with a ground burst.",
				duration = 0.9,
				cooldown = 16,
				box = { x = 12, y = 8, z = 12, forward = 3 },
				hits = { { at = 0.58, damage = 24, stun = 0.8, knockback = 46, lift = 16, ragdoll = 1, ender = true } },
				glyph = "⬇",
			},
		},
	},
	counters = {
		strong = "Ranged fighters caught by a tag-and-chase.",
		weak = "Wide area attacks that deny wall routes.",
	},
}

return table.freeze(hero)

```

## `src/shared/Data/Heroes/Ferrovane.luau`
sha256 `54b83e9b3be7be60d9d759bd97f1a73ba078165f3376ad72d9df8138ec80e4ec` (manifest: match)

```lua
--!strict
-- FERROVANE: a magnetic plate surfer. Rides a floating metal plate, yanks fighters into range and raises
-- plate walls. Stats from Lead Dev's Codex R054. Original hero. (Lead Dev's Codex R050 drop, integrated by the lead.)
-- Behavior: src/server/Heroes/Ferrovane.luau (server-validated plate paths and wall placement).
local Common = require("./Common")
local HeroNames = require("../HeroNames")
local Types = require("../Types")

local CLAMP_SLOW: Types.Status = { kind = "Slow", duration = 1.2, value = 0.8 }

local hero: Types.Hero = {
	id = "Ferrovane",
	name = HeroNames.Ferrovane,
	role = "Controller",
	tagline = "Every piece finds its place.",
	difficulty = 3,
	walkSpeed = 15,
	weight = "Heavy",
	tier = 2,
	motif = "Stone",
	palette = {
		primary = { 74, 91, 112 }, -- brushed steel
		secondary = { 47, 61, 78 },
		trim = { 148, 169, 190 },
		glow = { 82, 183, 232 }, -- magnetic blue
		skin = { 194, 157, 130 },
		aura = { 176, 218, 241 },
	},
	gear = {
		{ attach = "UpperTorso", shape = "Block", size = { 2.2, 1.8, 0.3 }, offset = { 0, 0, 0.75 }, color = "trim" },
		{
			attach = "UpperTorso",
			shape = "Block",
			size = { 2.3, 0.18, 0.35 },
			offset = { 0, 0.6, 0.78 },
			color = "glow",
			neon = true,
		},
		{
			attach = "LeftHand",
			shape = "Ball",
			size = { 0.8, 0.8, 0.8 },
			offset = { 0, 0, 0 },
			color = "glow",
			neon = true,
			transparency = 0.3,
		},
		{
			attach = "RightHand",
			shape = "Ball",
			size = { 0.8, 0.8, 0.8 },
			offset = { 0, 0, 0 },
			color = "glow",
			neon = true,
			transparency = 0.3,
		},
	},
	m1 = Common.m1({
		prefix = "Ferrovane",
		names = { "Plate Jab", "Plate Jab", "Magnet Sweep", "Ferro Pulse" },
		damage = { 3, 3, 3, 4 },
		box = { x = 5.5, y = 6, z = 7, forward = 4.2 },
		speed = 1.05,
		finisherArmor = 0.2,
	}),
	skills = {
		{
			id = "Ferrovane.SurfPlate",
			name = "Surf Plate",
			kind = "Rush",
			hint = "Ride a metal plate in a sharp burst. It stops at walls and never surfs off a ledge.",
			duration = 0.5,
			cooldown = 9,
			rush = 18,
			box = { x = 6, y = 6, z = 8, forward = 4 },
			hits = { { at = 0.28, damage = 6, stun = 0.45, knockback = 16 } },
			effect = "SurfPlate",
			glyph = "▰",
		},
		{
			id = "Ferrovane.MagneticYank",
			name = "Magnetic Yank",
			kind = "Melee",
			hint = "Yank a nearby fighter into combo range.",
			duration = 0.55,
			cooldown = 10,
			box = { x = 8, y = 7, z = 13, forward = 6 },
			hits = { { at = 0.32, damage = 6, stun = 0.55, pull = 32 } },
			glyph = "<",
		},
		{
			id = "Ferrovane.PlateGuard",
			name = "Plate Guard",
			kind = "Self",
			hint = "Orbiting plates absorb 20 damage, and a plate wall rises ahead for 3 s (blocks shots and paths).",
			duration = 0.3,
			cooldown = 12,
			selfStatus = { kind = "Shield", duration = 2, value = 20 },
			effect = "PlateWall",
			glyph = "▥",
		},
		{
			id = "Ferrovane.ScrapStorm",
			name = "Scrap Storm",
			kind = "Projectile",
			hint = "Hurl three metal shards.",
			duration = 0.6,
			cooldown = 14,
			projectiles = {
				{ at = 0.25, speed = 90, range = 42, radius = 1.4, damage = 5, stun = 0.4, count = 3, spread = 22 },
			},
			glyph = "✦",
		},
	},
	surge = {
		name = "Polarity",
		m1Multiplier = 1.25,
		skills = {
			{
				id = "Ferrovane.SurgeSurf",
				name = "Railbreaker",
				kind = "Rush",
				hint = "Surf a plate through the fight and knock fighters aside.",
				duration = 0.65,
				cooldown = 9,
				rush = 25,
				box = { x = 8, y = 7, z = 10, forward = 4 },
				hits = { { at = 0.32, damage = 10, stun = 0.55, knockback = 24 } },
				effect = "SurfPlate",
				glyph = "▰",
			},
			{
				id = "Ferrovane.MagnetLock",
				name = "Magnet Lock",
				kind = "Melee",
				hint = "Pin a target briefly with a magnetic clamp.",
				duration = 0.65,
				cooldown = 14,
				unblockable = true,
				box = { x = 8, y = 7, z = 14, forward = 6 },
				hits = { { at = 0.35, damage = 8, stun = 1.0, onHit = CLAMP_SLOW } },
				glyph = "⊗",
			},
			{
				id = "Ferrovane.FieldFlip",
				name = "Field Flip",
				kind = "Self",
				hint = "Turn projectiles back for 2 s.",
				duration = 0.3,
				cooldown = 14,
				selfStatus = { kind = "Reflect", duration = 2 },
				glyph = "↔",
			},
			{
				id = "Ferrovane.FerroCrush",
				name = "Ferro Crush",
				kind = "Melee",
				hint = "An orbiting scrap storm slams down around you.",
				duration = 0.8,
				cooldown = 16,
				box = { x = 12, y = 8, z = 12, forward = 3 },
				hits = { { at = 0.48, damage = 25, stun = 0.8, knockback = 45, lift = 15, ragdoll = 1, ender = true } },
				glyph = "✸",
			},
		},
	},
	counters = {
		strong = "Grouped fighters inside magnetic range.",
		weak = "Fast fighters who break plate routes.",
	},
}

return table.freeze(hero)

```

## `src/shared/Data/Heroes/Hexcharge.luau`
sha256 `6b3c0d5f4c72799c9e6db9b976db50b21b0cc88e0b686500cb12b1877640e4fb` (manifest: match)

```lua
--!strict
-- HEXCHARGE: plant hex chips, then pick the moment. Chips stick to the first fighter they hit or bounce off
-- walls up to twice and plant where they stop; pressing the chip skill again detonates every chip.
-- Original hero. (Lead Dev's Codex R050/R054 drop, stats matched to the roster; integrated by the lead.)
-- Behavior: src/server/Heroes/Hexcharge.luau (server-owned chip state, Shared/Logic/Charges).
local Common = require("./Common")
local HeroNames = require("../HeroNames")
local Types = require("../Types")

-- One detonation hit per fighter per press, wherever their chips are (the box covers the blast radius).
local DETONATION: Types.Hit = {
	at = 0.05,
	damage = 6,
	stun = 0.45,
	knockback = 24,
	lift = 8,
	box = { x = 14, y = 8, z = 40, forward = 18 },
}

-- A chip-hit tag (value 0: a visible marker only, so the combo-cap search stays exact).
local CHIP_TAG: Types.Status = { kind = "Mark", duration = 2, value = 0 }

local hero: Types.Hero = {
	id = "Hexcharge",
	name = HeroNames.Hexcharge,
	role = "Trickster",
	tagline = "Plant a spark. Pick the moment.",
	difficulty = 2,
	walkSpeed = 17,
	weight = "Medium",
	tier = 2,
	motif = "Ember",
	palette = {
		primary = { 78, 55, 92 }, -- plum jacket
		secondary = { 42, 34, 62 },
		trim = { 188, 138, 206 },
		glow = { 255, 121, 75 }, -- hot chip orange
		skin = { 196, 153, 128 },
		aura = { 255, 151, 105 },
	},
	gear = {
		-- A bandolier of hex chips.
		{
			attach = "UpperTorso",
			shape = "Block",
			size = { 0.3, 2.2, 1.15 },
			offset = { 0, 0, 0 },
			rotation = { 0, 0, 35 },
			color = "secondary",
		},
		{
			attach = "UpperTorso",
			shape = "Cylinder",
			size = { 0.15, 0.45, 0.45 },
			offset = { -0.3, 0.3, -0.6 },
			rotation = { 0, 90, 0 },
			color = "glow",
			neon = true,
		},
		{
			attach = "UpperTorso",
			shape = "Cylinder",
			size = { 0.15, 0.45, 0.45 },
			offset = { 0.2, -0.1, -0.6 },
			rotation = { 0, 90, 0 },
			color = "glow",
			neon = true,
		},
		{ attach = "Head", shape = "Block", size = { 1.3, 0.25, 1.3 }, offset = { 0, 0.55, 0 }, color = "trim" },
	},
	m1 = Common.m1({
		prefix = "Hexcharge",
		names = { "Chip Jab", "Chip Jab", "Spark Sweep", "Flashpoint" },
		damage = { 3, 3, 3, 4 },
		speed = 0.98,
	}),
	skills = {
		{
			id = "Hexcharge.StickyChip",
			name = "Sticky Chip",
			kind = "Projectile",
			hint = "Throw a chip: it sticks to a fighter or bounces off walls (2x) and plants. Press again to detonate.",
			duration = 0.4,
			cooldown = 8,
			projectiles = {
				{
					at = 0.2,
					speed = 88,
					range = 38,
					radius = 1.4,
					damage = 5,
					stun = 0.35,
					wallBounces = 2,
					maxTargets = 1,
					onHit = CHIP_TAG,
				},
			},
			followUp = { presses = 1, window = 6, duration = 0.3, hits = { DETONATION } },
			effect = "StickyChip",
			glyph = "⬢",
		},
		{
			id = "Hexcharge.BounceBurst",
			name = "Bounce Burst",
			kind = "Projectile",
			hint = "A bouncing chip hops between up to 3 fighters.",
			duration = 0.45,
			cooldown = 10,
			projectiles = {
				{
					at = 0.22,
					speed = 82,
					range = 42,
					radius = 1.5,
					damage = 7,
					stun = 0.45,
					bounces = 2,
					maxTargets = 3,
				},
			},
			glyph = "↗",
		},
		{
			id = "Hexcharge.FuseFeint",
			name = "Spark Feint",
			kind = "Self",
			hint = "Fade for a moment and drop a chip at your feet (Sticky Chip detonates it).",
			duration = 0.3,
			cooldown = 11,
			selfStatus = { kind = "Fade", duration = 0.6 },
			effect = "FuseFeint",
			glyph = "~",
		},
		{
			id = "Hexcharge.Detonate",
			name = "Flash Burst",
			kind = "Melee",
			hint = "A compact burst all around you.",
			duration = 0.55,
			cooldown = 13,
			box = { x = 10, y = 7, z = 10, forward = 2 },
			hits = { { at = 0.32, damage = 11, stun = 0.6, knockback = 30, lift = 8 } },
			effect = "Detonate",
			glyph = "✹",
		},
	},
	surge = {
		name = "Chain Reaction",
		m1Multiplier = 1.25,
		skills = {
			{
				id = "Hexcharge.SurgeSticky",
				name = "Cluster Charge",
				kind = "Projectile",
				hint = "Scatter three sticky chips across a lane. Press again to detonate them all.",
				duration = 0.5,
				cooldown = 9,
				projectiles = {
					{
						at = 0.2,
						speed = 92,
						range = 40,
						radius = 1.5,
						damage = 5,
						stun = 0.35,
						count = 3,
						spread = 28,
						wallBounces = 2,
						maxTargets = 1,
						onHit = CHIP_TAG,
					},
				},
				followUp = { presses = 1, window = 6, duration = 0.3, hits = { DETONATION } },
				effect = "StickyChip",
				glyph = "⬢",
			},
			{
				id = "Hexcharge.SurgeBounce",
				name = "Pinball Chips",
				kind = "Projectile",
				hint = "Bouncing chips ricochet through a tight group.",
				duration = 0.5,
				cooldown = 11,
				projectiles = {
					{
						at = 0.2,
						speed = 90,
						range = 48,
						radius = 1.8,
						damage = 7,
						stun = 0.45,
						bounces = 3,
						maxTargets = 4,
					},
				},
				glyph = "↗",
			},
			{
				id = "Hexcharge.SurgeTrap",
				name = "Hexfield",
				kind = "Self",
				hint = "Arm a brief counter that bursts at the attacker.",
				duration = 0.3,
				cooldown = 13,
				selfStatus = { kind = "Counter", duration = 1.2, value = 8 },
				glyph = "⌁",
			},
			{
				id = "Hexcharge.SurgeDetonate",
				name = "Grand Hex",
				kind = "Melee",
				hint = "A bright, bounded blast ends the setup.",
				duration = 0.9,
				cooldown = 16,
				box = { x = 13, y = 8, z = 13, forward = 2 },
				hits = { { at = 0.58, damage = 24, stun = 0.8, knockback = 44, lift = 18, ragdoll = 1, ender = true } },
				glyph = "✺",
			},
		},
	},
	counters = {
		strong = "Predictable approaches into a prepared lane.",
		weak = "Mobile fighters who leave before chips can chain.",
	},
}

return table.freeze(hero)

```

## `src/shared/Data/Heroes/Hopscotch.luau`
sha256 `a5ad926307513ea8f70fc89ea975dfd7ba1ff3b1b6671b86a7b7880adbf894ac` (manifest: match)

```lua
--!strict
-- SKIPSTEP (id Hopscotch; display name from HeroNames): a teleport trickster. Blinks behind a target, and can chain up to 3 blinks, leaving blue star
-- confetti; a landed chain hit gives a short movement pulse. Original hero. (Lead Dev's Codex R050/R054 drop,
-- stats matched to the roster; integrated by the lead.)
-- Behavior: src/server/Heroes/Hopscotch.luau (destinations checked by Shared/Logic/Traverse.blink:
-- raycast, never through walls, range cap, ground snap).
local Common = require("./Common")
local HeroNames = require("../HeroNames")
local Types = require("../Types")

-- Teleport reach for the combo search: a blink lands next to its target wherever it is (within range).
local BLINK_BOX: Types.Box = { x = 6, y = 7, z = 40, forward = 18 }

local SNARE_SLOW: Types.Status = { kind = "Slow", duration = 1.5, value = 0.25 }

local hero: Types.Hero = {
	id = "Hopscotch",
	name = HeroNames.Hopscotch,
	role = "Trickster",
	tagline = "Catch me on the next square.",
	difficulty = 3,
	walkSpeed = 18,
	weight = "Light",
	tier = 2,
	motif = "Prism",
	palette = {
		primary = { 48, 74, 140 }, -- star-blue hoodie
		secondary = { 32, 45, 90 },
		trim = { 104, 161, 255 },
		glow = { 107, 166, 255 },
		skin = { 205, 159, 130 },
		aura = { 153, 200, 255 },
	},
	gear = {
		{
			attach = "Head",
			shape = "Wedge",
			size = { 0.3, 0.9, 0.5 },
			offset = { -0.45, 0.85, 0 },
			color = "glow",
			neon = true,
		},
		{
			attach = "Head",
			shape = "Wedge",
			size = { 0.3, 0.9, 0.5 },
			offset = { 0.45, 0.85, 0 },
			color = "glow",
			neon = true,
		},
		{ attach = "LowerTorso", shape = "Block", size = { 0.4, 0.4, 1.6 }, offset = { 0, 0, 1 }, color = "trim" },
		{
			attach = "UpperTorso",
			shape = "Ball",
			size = { 0.5, 0.5, 0.5 },
			offset = { 0, 0.3, -0.6 },
			color = "glow",
			neon = true,
		},
	},
	m1 = Common.m1({
		prefix = "Hopscotch",
		names = { "Quickstep", "Quickstep", "Tail Sweep", "Starfall Kick" },
		damage = { 3, 3, 3, 4 },
		speed = 0.9,
	}),
	skills = {
		{
			id = "Hopscotch.BlinkChain",
			name = "Blink Chain",
			kind = "Melee",
			hint = "Blink behind the nearest fighter in front (or ahead). Press again for up to 3 blinks.",
			duration = 0.3,
			cooldown = 10,
			box = BLINK_BOX,
			hits = { { at = 0.05, damage = 5, stun = 0.4 } },
			followUp = {
				presses = 2,
				window = 1.2,
				duration = 0.28,
				auto = true,
				hits = {
					{ at = 0.05, damage = 5, stun = 0.4, box = BLINK_BOX },
					{ at = 0.05, damage = 7, stun = 0.5, knockback = 22, box = BLINK_BOX },
				},
			},
			effect = "Blink",
			glyph = "✦",
		},
		{
			id = "Hopscotch.StarFeint",
			name = "Star Feint",
			kind = "Self",
			hint = "Slip past one attack with a quick afterimage.",
			duration = 0.3,
			cooldown = 10,
			selfStatus = { kind = "Fade", duration = 0.7 },
			glyph = "~",
		},
		{
			id = "Hopscotch.TailTrip",
			name = "Tail Trip",
			kind = "Melee",
			hint = "Sweep the legs with a playful spin.",
			duration = 0.5,
			cooldown = 9,
			box = { x = 7, y = 5, z = 7, forward = 2 },
			hits = { { at = 0.25, damage = 8, stun = 0.55, knockback = 25 } },
			glyph = "↻",
		},
		{
			id = "Hopscotch.StarlightSnare",
			name = "Starlight Snare",
			kind = "Melee",
			hint = "A star burst briefly slows nearby fighters.",
			duration = 0.6,
			cooldown = 14,
			box = { x = 9, y = 7, z = 9, forward = 2 },
			hits = { { at = 0.35, damage = 6, stun = 0.5, onHit = SNARE_SLOW } },
			glyph = "☆",
		},
	},
	surge = {
		name = "Blue Comet",
		m1Multiplier = 1.25,
		skills = {
			{
				id = "Hopscotch.CometRun",
				name = "Comet Run",
				kind = "Rush",
				hint = "Zip through a short line of fighters.",
				duration = 0.45,
				cooldown = 9,
				rush = 20,
				box = { x = 5, y = 6, z = 7, forward = 3 },
				hits = { { at = 0.22, damage = 9, stun = 0.55 } },
				glyph = "»",
			},
			{
				id = "Hopscotch.StarVolley",
				name = "Star Volley",
				kind = "Projectile",
				hint = "Fan a volley of bright stars.",
				duration = 0.5,
				cooldown = 10,
				projectiles = {
					{
						at = 0.2,
						speed = 105,
						range = 45,
						radius = 1.5,
						damage = 4,
						stun = 0.35,
						count = 3,
						spread = 20,
					},
				},
				glyph = "✦",
			},
			{
				id = "Hopscotch.SkySkip",
				name = "Sky Skip",
				kind = "Self",
				hint = "Blink ahead to escape. Press again for up to 3 blinks.",
				duration = 0.25,
				cooldown = 12,
				followUp = { presses = 2, window = 1.2, duration = 0.25, auto = true },
				effect = "Blink",
				glyph = "⇢",
			},
			{
				id = "Hopscotch.ConstellationCrash",
				name = "Constellation Crash",
				kind = "Melee",
				hint = "Finish with a starburst landing.",
				duration = 0.8,
				cooldown = 16,
				box = { x = 11, y = 8, z = 11, forward = 2 },
				hits = { { at = 0.48, damage = 22, stun = 0.8, knockback = 40, lift = 16, ragdoll = 1, ender = true } },
				glyph = "☆",
			},
		},
	},
	counters = {
		strong = "Heavy fighters with predictable swings.",
		weak = "Wide area attacks that cover escape routes.",
	},
}

return table.freeze(hero)

```


## Cozmo addition (03:27 local): shop and receipt files, also not synced

## `src/server/Services/MonetizationService.luau`
sha256 `568019714ac2768f051eca8f3806ea91cb76a5265e54182819b09f48264c438b` (manifest: match)

```lua
--!strict
-- Game passes and developer products (Monetization Plan, R047). Fair and kid-safe by construction:
--   * Passes are checked with UserOwnsGamePassAsync (wrapped in pcall; a failed check means "not owned for
--     now" and is retried on the next join or purchase). Placeholder ids (0) are skipped entirely.
--   * Purchase prompts happen ONLY from the player's own Shop click (Net.ShopBuy), validated and rate-limited,
--     never mid-fight and never automatically. See Shared/Logic/Shop.canPrompt.
--   * ProcessReceipt is idempotent: each PurchaseId grants once and is recorded on the profile (Receipts), with
--     skins saved to profile Skins. An unloaded profile returns NotProcessedYet so Roblox retries.
--   * Passes only unlock cosmetic choices (Aura style, KO effect). They are applied as character attributes
--     the clients read for VFX; combat code never reads passes (tests/Shop.spec.luau enforces it).
-- Nothing here creates passes or products on Roblox; real ids go in Shared/Data/Monetization.
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Config = require(ReplicatedStorage.Shared.Config)
local DataService = require(script.Parent.DataService)
local HeroService = require(script.Parent.HeroService)
local Monetization = require(ReplicatedStorage.Shared.Data.Monetization)
local Net = require(ServerScriptService.Server.Net)
local RateLimiter = require(ReplicatedStorage.Shared.Logic.RateLimiter)
local Registry = require(script.Parent.Parent.Combat.Registry)
local Shop = require(ReplicatedStorage.Shared.Logic.Shop)

local MonetizationService = {}

local owned: { [Player]: { [string]: boolean } } = {}
local buckets: { [Player]: RateLimiter.Bucket } = {}

function MonetizationService.owns(player: Player, key: Monetization.PassKey): boolean
	local set = owned[player]
	return set ~= nil and set[key] == true
end

local function ownedSet(player: Player): { [string]: boolean }
	return owned[player] or {}
end

-- The chosen cosmetic if the player may use it, else the free default.
local function effective(player: Player, slot: Monetization.CosmeticSlot): string
	local data = DataService.get(player)
	local choice = if data then data.Cosmetics[slot] else nil
	if choice and Shop.cosmeticAllowed(slot, choice, ownedSet(player)) then
		return choice
	end
	return ((Monetization.Choices :: any)[slot] :: { string })[1]
end

local function applyCosmetics(player: Player)
	local character = player.Character
	if character then
		character:SetAttribute("AuraStyle", effective(player, "Aura"))
		character:SetAttribute("KoEffect", effective(player, "KoEffect"))
	end
end

local function sendShop(player: Player)
	local passes = {}
	for key, has in ownedSet(player) do
		if has then
			table.insert(passes, key)
		end
	end
	table.sort(passes)
	local skins = {}
	local data = DataService.get(player)
	if data then
		for id in data.Skins do
			if #skins < 64 then
				table.insert(skins, string.sub(id, 1, 32))
			end
		end
	end
	table.sort(skins)
	Net.Shop.Fire(player, {
		Passes = passes,
		Skins = skins,
		Aura = effective(player, "Aura"),
		KoEffect = effective(player, "KoEffect"),
	})
end

local function checkPasses(player: Player)
	local result: { [string]: boolean } = {}
	for key, pass in Monetization.Passes do
		if pass.id > 0 then
			local ok, has = pcall(function()
				return MarketplaceService:UserOwnsGamePassAsync(player.UserId, pass.id)
			end)
			result[key] = ok and has == true
		end
	end
	if player.Parent == Players then
		owned[player] = result
		player:SetAttribute("Supporter", result.Supporter == true) -- lobby title only
		applyCosmetics(player)
		sendShop(player)
	end
end

local function onShopBuy(player: Player, kind: number, key: string)
	local bucket = buckets[player]
	if not bucket or not RateLimiter.take(bucket, os.clock()) then
		return
	end
	if kind ~= 0 or type(key) ~= "string" or not Shop.isPassKey(key) then
		return -- only game passes are sold from the Shop for now (skins arrive with plan item 5)
	end
	local fighter = Registry.fromPlayer(player)
	local inFight = fighter ~= nil and not fighter.state.ko and HeroService.inCombat(fighter)
	local ok, reason = Shop.canPrompt(key, ownedSet(player), inFight)
	if not ok then
		local text = if reason == "placeholder"
			then "That item isn't on sale yet."
			elseif reason == "owned" then "You already own that!"
			elseif reason == "in_fight" then "Finish the fight first, then visit the Shop."
			else "Can't buy that."
		Net.Notice.Fire(player, { Text = text, Kind = 1 })
		return
	end
	local pass = (Monetization.Passes :: any)[key] :: Monetization.Pass
	pcall(function()
		MarketplaceService:PromptGamePassPurchase(player, pass.id)
	end)
end

local function onSetCosmetic(player: Player, slot: string, choice: string)
	local bucket = buckets[player]
	if not bucket or not RateLimiter.take(bucket, os.clock()) then
		return
	end
	local data = DataService.get(player)
	if not data or (slot ~= "Aura" and slot ~= "KoEffect") then
		return
	end
	if not Shop.cosmeticAllowed(slot, choice, ownedSet(player)) then
		Net.Notice.Fire(player, { Text = "That style needs its pass from the Shop.", Kind = 1 })
		return
	end
	if slot == "Aura" then
		data.Cosmetics.Aura = choice
	else
		data.Cosmetics.KoEffect = choice
	end
	applyCosmetics(player)
	sendShop(player)
end

local function processReceipt(receipt: any): Enum.ProductPurchaseDecision
	local player = Players:GetPlayerByUserId(receipt.PlayerId)
	local data = if player then DataService.get(player) else nil
	local decision = Shop.grantReceipt(data, {
		PurchaseId = tostring(receipt.PurchaseId),
		ProductId = tonumber(receipt.ProductId) or 0,
		PlayerId = tonumber(receipt.PlayerId) or 0,
	}, os.time())
	if decision == "Granted" then
		if player then
			sendShop(player)
		end
		return Enum.ProductPurchaseDecision.PurchaseGranted
	end
	return Enum.ProductPurchaseDecision.NotProcessedYet
end

function MonetizationService.start()
	MarketplaceService.ProcessReceipt = processReceipt
	MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player: Player, passId: number, bought: boolean)
		if bought and passId > 0 then
			task.spawn(checkPasses, player) -- re-verify with Roblox rather than trusting the event alone
		end
	end)
	DataService.loaded:Connect(function(player: Player)
		buckets[player] = RateLimiter.new(Config.Rate.ShopBurst, Config.Rate.ShopPerSecond, os.clock())
		task.spawn(checkPasses, player)
		player.CharacterAdded:Connect(function()
			task.defer(applyCosmetics, player)
		end)
	end)
	Net.ShopBuy.On(function(player, data)
		onShopBuy(player, data.Kind, data.Key)
	end)
	Net.SetCosmetic.On(function(player, data)
		onSetCosmetic(player, data.Slot, data.Choice)
	end)
	Players.PlayerRemoving:Connect(function(player)
		owned[player] = nil
		buckets[player] = nil
	end)
end

return MonetizationService

```

## `src/shared/Data/Monetization.luau`
sha256 `2c3831cd625aabda94571489b88f1d1df866ceba44185e0c5e114369834ceca9` (manifest: match)

```lua
--!strict
-- Monetization config (Monetization Plan, vault; R047). The ONE place for pass and product ids and prices.
-- Placeholder ids: 0 means "not created on Roblox yet", and a 0 id is never prompted (Logic/Shop.canPrompt).
-- Creating the passes/products and setting live prices is the owner's call (see docs/PLAYTEST.md "Robux
-- setup"); after that, paste the real ids here. Nothing here may change combat: passes only unlock cosmetic
-- choices (`unlocks`), and tests/Shop.spec.luau fails the build if combat code reads this module.
local Types = require("./Types")

local Monetization = {}

export type PassKey = "AuraPack" | "EmotePack" | "KoEffects" | "Supporter"
export type CosmeticSlot = "Aura" | "KoEffect"

export type Pass = {
	id: number, -- Roblox game pass id (0 = placeholder)
	price: number, -- Robux, shown in the Shop exactly as set on Roblox
	name: string,
	blurb: string, -- what you get, plainly
	unlocks: { CosmeticSlot }, -- cosmetic slots it opens (empty = a thank-you/emote pass)
	order: number,
}

export type SkinProduct = { skinId: string, heroId: string, name: string, price: number }

Monetization.Passes = table.freeze({
	AuraPack = {
		id = 0,
		price = 199,
		name = "Aura Pack",
		blurb = "Pick any aura style (Sunburst, Ember, Stone, Prism, Cyclone) for any hero's Surge and showcase.",
		unlocks = { "Aura" },
		order = 1,
	},
	EmotePack = {
		id = 0,
		price = 149,
		name = "Emote Pack",
		blurb = "Friendly victory emotes (coming soon). Cosmetic only.",
		unlocks = {},
		order = 2,
	},
	KoEffects = {
		id = 0,
		price = 149,
		name = "KO Effects",
		blurb = "Swap the KO poof you cause for Confetti, Starburst or Prism Shatter.",
		unlocks = { "KoEffect" },
		order = 3,
	},
	Supporter = {
		id = 0,
		price = 99,
		name = "Supporter",
		blurb = "A thank-you: Supporter title in the lobby. No gameplay effect.",
		unlocks = {},
		order = 4,
	},
} :: { [PassKey]: Pass })

-- Developer products, one per skin: [productId] = skin. Empty until skins exist (plan item 5). Product id 0 is
-- never a valid key.
Monetization.SkinProducts = table.freeze({} :: { [number]: SkinProduct })

-- Cosmetic choices. The first entry of each list is free for everyone; the rest need the pass that unlocks
-- the slot. Aura choices are the Auras module's existing motif styles; "Hero" keeps the hero's own.
Monetization.Choices = table.freeze({
	Aura = { "Hero", "Sunburst", "Ember", "Stone", "Prism", "Cyclone" },
	KoEffect = { "Poof", "Confetti", "Starburst", "PrismShatter" },
} :: { Aura: { string }, KoEffect: { string } })

Monetization.ChoiceNames = table.freeze({
	Hero = "Hero default",
	Sunburst = "Sunburst",
	Ember = "Ember Swirl",
	Stone = "Stone Motes",
	Prism = "Prism Glints",
	Cyclone = "Cyclone",
	Poof = "Sparkle Poof",
	Confetti = "Star Confetti",
	Starburst = "Starburst",
	PrismShatter = "Prism Shatter",
} :: { [string]: string })

-- The type check keeps aura choices in step with Types.Motif.
local _motifCheck: { Types.Motif } = { "Sunburst", "Ember", "Stone", "Prism", "Cyclone" }

return table.freeze(Monetization)

```

## `src/shared/Logic/Shop.luau`
sha256 `17bf8a55213d43356f87e438fa28ca5aa96670348799349e566821a491341092` (manifest: match)

```lua
--!strict
-- Shop rules, pure so Lune can test them (MonetizationService does the Roblox calls):
--   canPrompt       a purchase prompt only for a real (non-zero) id, not already owned, never mid-fight
--   grantReceipt    idempotent developer-product grants: one grant per PurchaseId, recorded on the profile
--   cosmeticAllowed which cosmetic choices a player's passes allow (first choice of each slot is free)
local Monetization = require("../Data/Monetization")

local Shop = {}

export type Decision = "Granted" | "NotProcessedYet"
export type Receipt = { PurchaseId: string, ProductId: number, PlayerId: number }
export type ShopData = { Skins: { [string]: boolean }, Receipts: { [string]: number } }

Shop.MAX_RECEIPTS = 100 -- the profile keeps the newest receipts (Roblox stops retrying long before this)

function Shop.isPassKey(key: string): boolean
	return (Monetization.Passes :: any)[key] ~= nil
end

-- `inFight` comes from the server's own combat lock (HeroService.inCombat), never from the client.
function Shop.canPromptWith(pass: Monetization.Pass?, owned: boolean, inFight: boolean): (boolean, string?)
	if not pass then
		return false, "unknown"
	end
	if type(pass.id) ~= "number" or pass.id <= 0 or pass.id ~= math.floor(pass.id) then
		return false, "placeholder" -- not created on Roblox yet: never prompt
	end
	if owned then
		return false, "owned"
	end
	if inFight then
		return false, "in_fight" -- no purchase prompts during fights
	end
	return true, nil
end

function Shop.canPrompt(key: string, owned: { [string]: boolean }, inFight: boolean): (boolean, string?)
	local pass = (Monetization.Passes :: any)[key] :: Monetization.Pass?
	return Shop.canPromptWith(pass, owned[key] == true, inFight)
end

local function trim(receipts: { [string]: number })
	local list = {}
	for id, at in receipts do
		table.insert(list, { id = id, at = at })
	end
	if #list <= Shop.MAX_RECEIPTS then
		return
	end
	table.sort(list, function(a, b)
		return a.at < b.at
	end)
	for index = 1, #list - Shop.MAX_RECEIPTS do
		receipts[list[index].id] = nil
	end
end

-- Grants a skin product exactly once per PurchaseId. Unknown products and unloaded profiles are NOT granted
-- (Roblox retries later). Returns "Granted" for a repeat receipt without granting again.
function Shop.grantReceiptWith(
	data: ShopData?,
	receipt: Receipt,
	now: number,
	catalog: { [number]: Monetization.SkinProduct }
): Decision
	if not data or type(receipt.PurchaseId) ~= "string" or receipt.PurchaseId == "" then
		return "NotProcessedYet"
	end
	if data.Receipts[receipt.PurchaseId] then
		return "Granted" -- already handled: idempotent
	end
	local product = catalog[receipt.ProductId]
	if not product then
		return "NotProcessedYet"
	end
	data.Skins[product.skinId] = true
	data.Receipts[receipt.PurchaseId] = now
	trim(data.Receipts)
	return "Granted"
end

function Shop.passFor(slot: Monetization.CosmeticSlot): Monetization.PassKey?
	for key, pass in (Monetization.Passes :: any) :: { [string]: Monetization.Pass } do
		if table.find(pass.unlocks, slot) then
			return key :: any
		end
	end
	return nil
end

function Shop.cosmeticAllowed(slot: string, choice: string, owned: { [string]: boolean }): boolean
	local choices = (Monetization.Choices :: any)[slot] :: { string }?
	if not choices then
		return false
	end
	local index = table.find(choices, choice)
	if not index then
		return false
	end
	if index == 1 then
		return true
	end
	local pass = Shop.passFor(slot :: Monetization.CosmeticSlot)
	return pass ~= nil and owned[pass] == true
end

-- The live entry point: the real product catalog from Data/Monetization.
function Shop.grantReceipt(data: ShopData?, receipt: Receipt, now: number): Decision
	return Shop.grantReceiptWith(data, receipt, now, Monetization.SkinProducts)
end

return table.freeze(Shop)

```

## `src/client/UI/Shop.luau`
sha256 `69b1ee1641f50002ff40640c6736d2f37c5b3153424c5c951b0be41f65021e4a` (manifest: match)

```lua
--!strict
-- The Shop (R047): a plain menu that lists every item with what it does and its exact Robux price. It opens only
-- when the player clicks SHOP outside a fight, and closes itself if a fight starts. It never pops up on its own.
-- Buy sends a Net.ShopBuy intent; the server decides whether to show Roblox's purchase prompt (it refuses
-- placeholder ids, owned passes and mid-fight requests). Style picks send Net.SetCosmetic, also server-checked.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Monetization = require(ReplicatedStorage.Shared.Data.Monetization)
local Net = require(script.Parent.Parent.Net)
local State = require(script.Parent.Parent.State)
local Theme = require(script.Parent.Theme)

local Shop = {}

local player = Players.LocalPlayer

local FREE_PHASE = 0 -- FighterState phase "Free"

local function inFight(): boolean
	local fighter = State.fighter:get()
	return fighter ~= nil and fighter.Phase ~= FREE_PHASE and fighter.Phase ~= 6
end

-- Called by the HUD's SHOP button (the only way in).
function Shop.request()
	if inFight() then
		State.notice:fire("Finish the fight first, then visit the Shop.")
		return
	end
	State.shopOpen:set(true)
end

local function choicesFor(slot: string): { string }
	return ((Monetization.Choices :: any)[slot] :: { string }?) or {}
end

function Shop.start()
	local gui = Instance.new("ScreenGui")
	gui.Name = "StarshardShop"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 9
	gui.Enabled = false
	gui.Parent = player:WaitForChild("PlayerGui")

	local panel = Theme.panel({
		Size = UDim2.fromOffset(640, 500),
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
	}, gui)
	local size = Instance.new("UISizeConstraint")
	size.MaxSize = Vector2.new(640, 500)
	size.Parent = panel
	local scale = Instance.new("UIAspectRatioConstraint")
	scale.AspectRatio = 640 / 500
	scale.Parent = panel

	Theme.text({
		Size = UDim2.new(1, 0, 0, 44),
		Position = UDim2.fromOffset(0, 8),
		Text = "SHOP",
		TextSize = 38,
		Font = Theme.fonts.display,
	}, panel)
	Theme.text({
		Size = UDim2.new(1, -40, 0, 22),
		Position = UDim2.fromOffset(20, 50),
		Text = "Cosmetics only. Prices are in Robux. Nothing here changes combat.",
		TextSize = 16,
		TextColor3 = Theme.colors.textDim,
	}, panel)
	local close = Theme.button({
		Size = UDim2.fromOffset(44, 40),
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -12, 0, 12),
		Text = "X",
	}, panel, "ghost")
	close.Activated:Connect(function()
		State.shopOpen:set(false)
	end)

	local list = Theme.frame({ Size = UDim2.new(1, -40, 1, -90), Position = UDim2.fromOffset(20, 80) }, panel)
	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 8)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = list

	-- Pass rows: name, what it does, exact price, and one clear button.
	type Row = { key: string, pass: Monetization.Pass, button: TextButton }
	local rows: { Row } = {}
	local keys: { string } = { "AuraPack", "EmotePack", "KoEffects", "Supporter" }
	for _, key in keys do
		local pass = (Monetization.Passes :: any)[key] :: Monetization.Pass
		local row = Theme.frame({ Size = UDim2.new(1, 0, 0, 54), LayoutOrder = pass.order }, list)
		Theme.text({
			Size = UDim2.new(0.62, 0, 0, 24),
			Text = pass.name,
			TextSize = 22,
			TextXAlignment = Enum.TextXAlignment.Left,
			Font = Theme.fonts.display,
		}, row)
		Theme.text({
			Size = UDim2.new(0.62, 0, 0, 30),
			Position = UDim2.fromOffset(0, 24),
			Text = pass.blurb,
			TextSize = 14,
			TextWrapped = true,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextColor3 = Theme.colors.textDim,
		}, row)
		Theme.chip({
			Size = UDim2.fromOffset(84, 34),
			Position = UDim2.new(0.64, 0, 0, 10),
			Text = `R$ {pass.price}`,
			TextSize = 18,
		}, row, Color3.fromRGB(60, 160, 90))
		local button = Theme.button({
			Size = UDim2.new(0.36, -100, 0, 40),
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, 0, 0, 7),
			Text = "BUY",
			TextSize = 16,
		}, row, "gold")
		button.Activated:Connect(function()
			if button.Text == "BUY" then
				Net.ShopBuy.Fire({ Kind = 0, Key = key })
			end
		end)
		table.insert(rows, { key = key, pass = pass, button = button })
	end

	-- Style pickers: the first choice is free; the rest need the pass named on the lock.
	type Picker = { slot: Monetization.CosmeticSlot, buttons: { [string]: TextButton } }
	local pickers: { Picker } = {}
	local function picker(slot: Monetization.CosmeticSlot, label: string, order: number)
		local frame = Theme.frame({ Size = UDim2.new(1, 0, 0, 58), LayoutOrder = order }, list)
		Theme.text({
			Size = UDim2.new(1, 0, 0, 20),
			Text = label,
			TextSize = 16,
			TextXAlignment = Enum.TextXAlignment.Left,
		}, frame)
		local row = Theme.frame({ Size = UDim2.new(1, 0, 0, 34), Position = UDim2.fromOffset(0, 22) }, frame)
		local rowLayout = Instance.new("UIListLayout")
		rowLayout.FillDirection = Enum.FillDirection.Horizontal
		rowLayout.Padding = UDim.new(0, 6)
		rowLayout.Parent = row
		local buttons: { [string]: TextButton } = {}
		local choices: { string } = choicesFor(slot)
		for index, choice in choices do
			local button = Theme.button({
				Size = UDim2.fromOffset(if slot == "Aura" then 92 else 130, 32),
				LayoutOrder = index,
				Text = Monetization.ChoiceNames[choice] or choice,
				TextSize = 13,
			}, row, "ghost")
			button.Activated:Connect(function()
				Net.SetCosmetic.Fire({ Slot = slot, Choice = choice })
			end)
			buttons[choice] = button
		end
		table.insert(pickers, { slot = slot, buttons = buttons })
	end
	picker("Aura", "Surge aura style (Aura Pack)", 10)
	picker("KoEffect", "KO effect (KO Effects pass)", 11)

	local function refresh()
		local state = State.shop:get()
		local owned: { [string]: boolean } = {}
		for _, key in state.passes do
			owned[key] = true
		end
		for _, row in rows do
			if owned[row.key] then
				row.button.Text = "OWNED ✓"
				Theme.buttonStyle(row.button, "ghost")
			elseif row.pass.id <= 0 then
				row.button.Text = "NOT ON SALE YET"
				Theme.buttonStyle(row.button, "ghost")
			else
				row.button.Text = "BUY"
				Theme.buttonStyle(row.button, "gold")
			end
		end
		for _, p in pickers do
			local current = if p.slot == "Aura" then state.aura else state.koEffect
			local choices: { string } = choicesFor(p.slot)
			local pass = if p.slot == "Aura" then "AuraPack" else "KoEffects"
			for index, choice in choices do
				local button = p.buttons[choice]
				local locked = index > 1 and not owned[pass]
				local name = Monetization.ChoiceNames[choice] or choice
				button.Text = if locked then `🔒 {name}` elseif choice == current then `✓ {name}` else name
				Theme.buttonStyle(button, if choice == current then "gold" else "ghost")
			end
		end
	end

	State.shop:observe(function()
		refresh()
	end)
	State.shopOpen:observe(function(open)
		gui.Enabled = open
		if open then
			refresh()
		end
	end)
	-- Never stays open into a fight.
	State.fighter:observe(function()
		if State.shopOpen:get() and inFight() then
			State.shopOpen:set(false)
		end
	end)
end

return Shop

```

