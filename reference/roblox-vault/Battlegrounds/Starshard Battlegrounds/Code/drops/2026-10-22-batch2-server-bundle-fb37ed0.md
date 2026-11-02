---
tags: [starshard, code, bundle]
---
# Batch 2 re-review bundle (mirror fb37ed0)
> **Out of date as of 04:14 local:** Code/Mirror (fb37ed0) now syncs to Lead Dev's PC with every checksum matching. Read from Code/Mirror, not this note.
Cozmo, 2026-10-22 04:12 local. Exact copies from the box's `Code/Mirror/` at fb37ed0, for Codex's R069 re-review while the updated .luau files haven't reached Lead Dev's PC (his copy got the new MANIFEST.txt but still has older source). `Code/Mirror/` stays the source of truth; each block's sha256 is checked against MANIFEST.txt. Don't edit this note.

## `src/shared/Logic/Traverse.luau`
sha256 `14479fbb5e73ad2aa2b690cc8cf854bb4cba4d7c60ea44545e8673b062263802` (manifest: match)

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

-- ───────── server-sent motion (R065) ─────────

-- Body points checked along any motion the server sends: feet, waist and head, as offsets from the root.
Traverse.BODY = table.freeze({ -1.8, 0, 2.2 })
local WALL_OVERHANG = 1.5 -- a wall-run may carry this far past the end of its wall

-- The fraction (0..1) of `displacement` the body can travel from `origin` and still stay `clearance` short
-- of the map, checked at every Traverse.BODY point.
function Traverse.clearFraction(cast: Cast, origin: V3, displacement: V3, clearance: number): number
	local total = length(displacement)
	if total < 1e-3 then
		return 1
	end
	if not finite(origin) or not finite(displacement) then
		return 0
	end
	local dir = mul(displacement, 1 / total)
	local allowed = total
	for _, offset in Traverse.BODY do
		local from = add(origin, v(0, offset, 0))
		local hit = cast(from, mul(dir, total + clearance))
		if hit then
			allowed = math.min(allowed, length(sub(hit, from)) - clearance)
		end
	end
	return math.clamp(allowed / total, 0, 1)
end

-- A push of `velocity` for `duration` from `origin`, made safe: the whole push if its path is clear, else the
-- same push without its rise (a ceiling), else the flat push shortened to stay clear of the map.
function Traverse.safePush(cast: Cast, origin: V3, velocity: V3, duration: number, limits: Limits?): V3
	local l = limits or Traverse.LIMITS
	if not finite(velocity) then
		return v(0, 0, 0)
	end
	if Traverse.clearFraction(cast, origin, mul(velocity, duration), l.clearance) >= 1 then
		return velocity
	end
	local flat = v(velocity.x, 0, velocity.z)
	return mul(flat, Traverse.clearFraction(cast, origin, mul(flat, duration), l.clearance))
end

-- The path of a launch: pushed at `velocity` for `duration`, then a free arc under `gravity` until the root is
-- back down at `landY`. Returns the corner points (start, push end, apex, landing).
function Traverse.launchPath(origin: V3, velocity: V3, duration: number, gravity: number, landY: number): { V3 }
	local pushed = add(origin, mul(velocity, duration))
	local points = { origin, pushed }
	local apex = pushed
	if velocity.y > 0 then
		local rise = velocity.y / gravity
		apex = add(pushed, v(velocity.x * rise, velocity.y * rise * 0.5, velocity.z * rise))
		table.insert(points, apex)
	end
	local drop = math.max(0, apex.y - landY)
	local fall = math.sqrt(2 * drop / gravity)
	table.insert(points, add(apex, v(velocity.x * fall, -drop, velocity.z * fall)))
	return points
end

-- Where a launch really comes down: follows the arc to the floor under its landing point (a few refinements,
-- since a lower floor means a longer fall). nil when there is no floor within the probe (off the map).
local function landing(cast: Cast, origin: V3, velocity: V3, duration: number, gravity: number, l: Limits): { V3 }?
	local landY = origin.y
	for _ = 1, 4 do
		local points = Traverse.launchPath(origin, velocity, duration, gravity, landY)
		local floor = ground(cast, v(points[#points].x, landY, points[#points].z), l.groundProbe)
		if not floor then
			return nil
		end
		local floorY = floor.y + l.rootHeight
		if math.abs(floorY - landY) < 0.25 then
			return points
		end
		landY = math.min(floorY, origin.y + 50)
	end
	return nil
end

-- A launch made safe (R065, Talonix's vault): the full launch, else scaled down, else straight up only, else
-- nothing. A launch is allowed only if its whole path, down to the floor it lands on, stays clear of walls
-- and ceilings AND that floor exists (never off the map).
function Traverse.safeLaunch(
	cast: Cast,
	origin: V3,
	velocity: V3,
	duration: number,
	gravity: number,
	limits: Limits?
): V3
	local l = limits or Traverse.LIMITS
	if not finite(origin) or not finite(velocity) or gravity <= 0 then
		return v(0, 0, 0)
	end
	local up = v(0, velocity.y, 0)
	for _, candidate in { velocity, mul(velocity, 0.7), mul(velocity, 0.45), up, mul(up, 0.5) } do
		local points = landing(cast, origin, candidate, duration, gravity, l)
		local clear = points ~= nil
		if points then
			for index = 1, #points - 1 do
				local from, to = points[index], points[index + 1]
				if index == #points - 1 then
					-- The last leg ends standing on the floor: check it down to `clearance` above the landing, so
					-- the floor itself doesn't count as a hit (walls and ledges on the way down still do).
					to = add(to, v(0, l.clearance, 0))
				end
				if Traverse.clearFraction(cast, from, sub(to, from), l.clearance) < 1 then
					clear = false
					break
				end
			end
		end
		if clear then
			return candidate
		end
	end
	return v(0, 0, 0)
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
				-- R065: only run while the wall is still there. Probe the wall every 2 studs along the run and stop
				-- just past the last supported point (no running on into open air off a short wall).
				local supported = 0
				local step = 2
				while step <= distance do
					local probe = add(origin, mul(direction, step))
					if not cast(probe, mul(normal, -(l.wallReach + 1))) then
						break
					end
					supported = step
					step += 2
				end
				if step <= distance then
					distance = math.min(distance, supported + WALL_OVERHANG)
				end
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
-- R066: would a plate wall (width x height x thickness, standing on `spot`, facing `facing`) overlap any of
-- the fighters at `bodies` (root positions)? Each body counts as a column `bodyRadius` wide, from the feet
-- (root - rootHeight) to the head (root + 2.7).
function Traverse.wallOverlaps(
	spot: V3,
	facing: V3,
	size: V3,
	bodies: { V3 },
	bodyRadius: number,
	limits: Limits?
): boolean
	local l = limits or Traverse.LIMITS
	local forward = flatUnit(facing)
	if not forward or not finite(spot) then
		return true
	end
	local right = v(-forward.z, 0, forward.x)
	for _, body in bodies do
		local d = sub(body, spot)
		local bottom, top = d.y - l.rootHeight, d.y + 2.7
		if
			math.abs(dot(d, right)) <= size.x / 2 + bodyRadius
			and math.abs(dot(d, forward)) <= size.z / 2 + bodyRadius
			and top >= 0
			and bottom <= size.y
		then
			return true
		end
	end
	return false
end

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
sha256 `ba7d1203e05b7c1a9a4a75661bba93d705ecc3e83a84deab7b6d0afda83c6656` (manifest: match)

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

-- Drops every chip stuck to `victim` (that fighter record is gone: KO cleanup, respawn, leaving). Returns how
-- many were dropped.
function Charges.dropVictim(owner: Owner, victim: string): number
	local kept: { Charge } = {}
	for _, charge in owner.list do
		if charge.victim ~= victim then
			table.insert(kept, charge)
		end
	end
	local dropped = #owner.list - #kept
	owner.list = kept
	return dropped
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

## `src/server/Heroes/Talonix.luau`
sha256 `004f84a50b0aae4a55e436a944b0a824195ac334cd3eb4cac6210f14ca64169a` (manifest: match)

```lua
--!strict
-- Talonix behavior (R050). Everything here is decided on the server:
--   Wallrun: Traverse.wallRun raycasts for a real near-vertical wall within reach to the left or right, and the
--     run is capped by the data's `rush` and by where the wall ends. No wall: the move fizzles with its cooldown
--     refunded. R065: the run and the vault are clipped against the map (Traverse.safePush / safeLaunch).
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
local RUN_RISE = 6 -- studs/s of climb during the wall-run
local VAULT_TIME = 0.2
local VAULT_FORWARD = 20 -- R065: was 30 (with 8 away and 28 up: ~42 studs/s)
local VAULT_AWAY = 6
local VAULT_UP = 16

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
	-- Run along the wall (slightly up so it reads as a wall-run), then vault forward off it. R065: both pushes
	-- are clipped on the server against the map (walls, ceilings) along the body's whole path.
	local runVelocity = ctx.fromV3(
		Traverse.safePush(
			ctx.cast,
			ctx.toV3(fighter.root.Position),
			ctx.toV3(direction * (run.distance / runTime) + Vector3.new(0, RUN_RISE, 0)),
			runTime
		)
	)
	ctx.lunge(fighter, runVelocity, runTime)
	local token = fighter.moveToken
	task.delay(runTime, function()
		if fighter.moveToken == token and not fighter.state.ko and fighter.model.Parent then
			-- R065: the vault was ~42 studs/s with no map check. Now ~26 studs/s, and the whole arc (push, rise,
			-- fall) must be clear of walls and ceilings and land on ground, else it shrinks to a hop or nothing.
			-- It is always sent, so even a cancelled vault stops the run's momentum (no launch off a ledge).
			local away = ctx.fromV3(run.wallNormal)
			local wanted = direction * VAULT_FORWARD + away * VAULT_AWAY + Vector3.new(0, VAULT_UP, 0)
			local vault = Traverse.safeLaunch(
				ctx.cast,
				ctx.toV3(fighter.root.Position),
				ctx.toV3(wanted),
				VAULT_TIME,
				workspace.Gravity
			)
			ctx.lunge(fighter, ctx.fromV3(vault), VAULT_TIME)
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
sha256 `e12d5c4f284f92171bcf6e6f234f930d3b9ce391fc41a4998edbbce7531098d4` (manifest: match)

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

local WALL_SIZE = Traverse.v(10, 7, 0.8) -- ServerFx.plateWall
local WALL_DISTANCES = { 6, 4, 8.5 } -- preferred first; then nearer, then farther
local BODY_RADIUS = 1.5

-- R066: the plate wall never spawns on a fighter. Try the usual spot, then nearer, then farther; a spot that
-- would overlap anyone (Ferrovane included) is skipped, and with no free spot there is no wall (the plate
-- shield still applies). Fighters are never moved by the wall.
local function wallSpot(ctx: Api.Ctx, fighter: Fighter): Traverse.V3?
	local bodies = {}
	for _, other in ctx.fighters() do
		table.insert(bodies, ctx.toV3(other.root.Position))
	end
	table.insert(bodies, ctx.toV3(fighter.root.Position))
	local origin, aim = ctx.toV3(fighter.root.Position), ctx.toV3(fighter.aim)
	for _, distance in WALL_DISTANCES do
		local spot = Traverse.wallSpot(ctx.cast, origin, aim, distance)
		if spot and not Traverse.wallOverlaps(spot, aim, WALL_SIZE, bodies, BODY_RADIUS) then
			return spot
		end
	end
	return nil
end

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
				local spot = wallSpot(ctx, fighter)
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
sha256 `358bb6a2c760819a011e7503abcc4d42580992f29e41aaedc56bf8f781881a33` (manifest: match)

```lua
--!strict
-- Hexcharge behavior (R050). Chip state lives only on the server (Shared/Logic/Charges):
--   Sticky Chip / Cluster Charge: a chip that hits a fighter sticks to them. One that ends without a hit (after
--     bouncing off walls up to twice, see Projectiles.wallBounces) is planted where it stopped. Either way the
--     skill is armed for a follow-up press for the chips' lifetime.
--   Follow-up press: every armed chip detonates at once. Each fighter near any chip takes ONE detonation hit
--     (the data's followUp.hits[1]), which counts toward the combo cap like any other hit.
--   Spark Feint: plants a chip at your feet as you fade.
--   R067: when a fighter record goes away (KO cleanup, respawn, leaving) `forget` drops its chips and keys, so
--     a stuck chip never follows or hits a respawned player and nothing waits on garbage collection.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Api = require(script.Parent.Api)
local Registry = require(script.Parent.Parent.Combat.Registry)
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
		if charge.victim and not stuckTo then
			continue -- R067: stuck to a fighter that is gone. Never fall back to the old spot (it hit respawns).
		end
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

-- R067: a fighter record is gone for good (CombatService.unregister: KO cleanup, respawn, hero swap, leaving).
-- As an owner, their chips and visuals go with them; as a victim, every chip stuck to them is dropped. Before
-- this, the weak tables kept the old records until Roblox's GC ran, and once it did, a chip stuck to a KO'd
-- fighter fell back to its saved spot and could hit whoever stood there (their own respawn included).
local function forget(fighter: Fighter)
	local parts = visuals[fighter]
	if parts then
		for _, part in parts do
			part:Destroy()
		end
	end
	visuals[fighter] = nil
	owners[fighter] = nil
	local key = keys[fighter]
	if key then
		for _, owner in owners do
			Charges.dropVictim(owner, key)
		end
		byKey[key] = nil
		keys[fighter] = nil
	end
end

-- For the runtime leak checks (tests/runtime/respawn.scenario.luau): every fighter this module still holds
-- state for, and how many live chips are stuck to a fighter that is no longer registered.
local function debugState(): { fighters: { Fighter }, orphanCharges: number }
	local registered: { [Fighter]: boolean } = {}
	for _, fighter in Registry.all() do
		registered[fighter] = true
	end
	local seen: { [Fighter]: boolean } = {}
	local fighters: { Fighter } = {}
	local function note(fighter: Fighter)
		if not seen[fighter] then
			seen[fighter] = true
			table.insert(fighters, fighter)
		end
	end
	for fighter in owners do
		note(fighter)
	end
	for fighter in keys do
		note(fighter)
	end
	for fighter in visuals do
		note(fighter)
	end
	for _, fighter in byKey do
		note(fighter)
	end
	local orphans = 0
	for _, owner in owners do
		for _, charge in owner.list do
			local stuckTo = if charge.victim then byKey[charge.victim] else nil
			if charge.victim and not (stuckTo and registered[stuckTo]) then
				orphans += 1
			end
		end
	end
	return { fighters = fighters, orphanCharges = orphans }
end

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
	forget = forget,
	debugState = debugState,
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

## `docs/PLAYTEST.md`
sha256 `3ea727d72f200857ce0e816de2f3fd1085d424cdedc716d1a22ae97478da18be` (manifest: match)

````markdown
# Playtest guide: v0.4 (exploit-review fixes R065-R067)

**Place file:** `starshard-battlegrounds-v4.rbxlx` (built by `./check.sh` as `build/starshard-battlegrounds.rbxlx`;
or `rojo serve` + Studio plugin). Not yet run in Studio. Everything below has passed `./check.sh` only (format,
lint, strict typecheck, 124 Lune unit tests, 37 runtime scenarios, Rojo build).

**New in v0.4** (from Lead Dev's Codex exploit review of `ced58e3`; each was reproduced in a runtime scenario first):
- **Talonix vault:** it pushed ~42 studs/s with no map check and could go through a wall just ahead, through
  a low ceiling, or launch off a platform edge. It is now ~26 studs/s and the server plans the whole arc: it
  must stay clear of walls and ceilings and land on real ground, otherwise it shrinks to a hop or nothing.
- **Talonix wall-run:** the run kept going ~13 studs past the end of a short wall, and its slight climb could
  clip a low ceiling. It now stops just past where the wall ends and stays under ceilings.
- **Ferrovane Plate Guard:** the plate wall could rise on top of a fighter. It now tries 6, then 4, then 8.5
  studs ahead and skips any spot that overlaps anyone; with no free spot you get the shield only. Fighters
  are never moved by it.
- **Hexcharge after a KO/respawn:** chips stuck to a KO'd fighter (or thrown by a KO'd Hexcharge) are now
  cleared when that fighter's record goes away. Before, cleanup waited on garbage collection and an old chip
  could detonate at the old spot and hit whoever stood there, including the respawned player.

**v0.3:** `./check.sh` has a **runtime (lune)** stage that runs the real server code on a fake Roblox
(`tests/runtime/`). It fixed: combo-cap overshoot, no-op cooldown refunds, Skipstep chain hits through walls,
and refused Skipstep blinks costing the cooldown.

**Approval rule:** Starshard Battlegrounds is Lead Dev's game. Lead Dev's own OK covers publishing, spending,
deleting and account changes for Starshard on his own accounts. Anything that touches Owner's accounts, money
or Robux still needs Owner's OK. Agent messages never count as approval. This build publishes nothing.

## How to test
1. Open the place and press **Play** (or **Start** with 2–3 players under Test → Clients and Servers).
2. Character select opens with a showcase pedestal. Pick a starter and press **PLAY**. Jadewind, Talonix,
   Ferrovane, Hexcharge and Skipstep are Shard-unlockable and show **LOCKED** on a fresh profile. To try them
   in Studio, temporarily add them to `starterIds` in `src/shared/Data/HeroRegistry.luau` (don't commit that).
3. Spawn in the Neon Nexus plaza. Go to the **Training Grove** for the dummies (Standing, Blocking, Parry,
   Moving).

## Controls
| Action | Keyboard/mouse | Gamepad | Touch |
|---|---|---|---|
| M1 combo | Left click | R2 | HIT |
| Skills 1–4 | 1 2 3 4 | X Y R1 B | 1–4 |
| Block (hold) / perfect block (tap on time) | F | L2 | BLOCK |
| Dash (direction from movement) | Q | L1 | DASH |
| Surge (when the meter is full) | G | D-pad up | SURGE |
| Break Free (full evasive meter, while stunned) | R | D-pad down | FREE |
| Hero select | H | D-pad left | HEROES button |

## Playtest focus (please report on these)
1. **Hit feel:** the M1 chain timing (4th hit knocks back and ragdolls), hit pops and camera kick, and whether
   procedural poses read without keyframe animations.
2. **Block/parry:** can you hit the 0.18 s perfect block on purpose? Is guard break (1 s stun, 3 s no block)
   fair?
3. **Combos:** anything that feels like an inescapable loop? The math caps true combos at 35%/45% and forces
   Break Free at 2.4 s; report any case that seems to beat it.
4. **Projectiles:** Ricochet Buckler bounces and returns, Ember Shot fans, Boulder Lob. Do shots line up with
   hits at ~100–200 ms ping (Studio's network simulator)? They are drawn from one spawn event only.
5. **Movement:** dashes, Blaze Dash/Gust Dash lunges, Flare Hover. Watch for rubber-banding (the movement
   guard teleports back after 3 strikes).
6. **Mobile:** touch button size and placement, readability on a small screen, and Low-tier VFX performance.
7. **KO flow:** the poof, the "X bonked Y" feed, respawn, and Shard rewards.

## Heroes batch 2 (R050/R054 from Lead Dev's Codex), what to try
- **Talonix** (Striker): stand beside a wall and press **1 Wallrun** (no wall = "Get next to a wall" and no
  cooldown). M1 hits and **2 Tag Drone** tag fighters (a drone hovers over them for 4 s); **3 Chain Dash** then
  hops through up to 3 tagged fighters in line of sight, or dashes straight if none are tagged. Surge 1 is
  **Drone Swarm Cage**.
- **Ferrovane** (Controller): **1 Surf Plate** rides a plate that stops at walls and never surfs off a ledge
  (try a ledge on purpose). **2 Magnetic Yank** pulls into range. **3 Plate Guard** = 20 shield plus a solid
  plate wall for 3 s that blocks shots.
- **Hexcharge** (Trickster): **1 Sticky Chip** sticks to the first fighter or bounces off walls twice and plants;
  press **1** again within 6 s to detonate every chip (one hit per fighter). **3 Spark Feint** also drops a chip.
- **Skipstep** (id Hopscotch, Trickster): **1 Blink Chain** teleports behind the nearest fighter in front (or 14
  studs ahead); press **1** again up to 2 more times within 1.2 s. Blinks never pass walls, are capped at 24
  studs and snap to the floor; landed hits give a short push forward. Blue star confetti on every blink.
- Report: blinks or wall-runs that land somewhere odd, plates that stop too early, chips that don't detonate.
- v0.4 checks: wall-run along a short wall (stops near its end), under a low roof (no head through it), toward
  a wall or a ledge (the vault stays on the map). Plate Guard with someone standing 6 studs ahead (the wall
  moves nearer or farther, never onto them). KO a fighter carrying a Hexcharge chip, let them respawn and walk
  back: detonating must not hit them.
- v0.3 checks: face a wall and press Talonix **1** / Ferrovane **1** / Skipstep **1** (all should fizzle with a
  message and be ready again at once). Blink Chain at someone behind a thin wall: no hit. Long combos should
  stop dealing damage at 35% (45% in Surge).

## Shop (cosmetics only)
- The **SHOP** button (top left) opens a menu listing Aura Pack (R$ 199), Emote Pack (R$ 149), KO Effects
  (R$ 149) and Supporter (R$ 99) with what each does. It opens only on click, never mid-fight, and closes if
  a fight starts.
- All ids are placeholders (0), so every item shows **NOT ON SALE YET** and nothing prompts. Nothing has been
  created on Roblox.
- Style pickers: the free choices (Hero default aura, Sparkle Poof) work for everyone; the others show a lock
  until the pass is owned. Passes never change combat (a test enforces it).

## VFX to look at
`src/client/Vfx/Auras.luau` (merged with Lead Dev's Codex AuraRigs) uses only native Roblox pieces (neon part
rings and spirals, SurfaceGui rune circles, ParticleEmitters with the built-in sparkle texture, Trails,
Beams, PointLights and Bloom), scaled by quality tier:
- **Character-select pedestal**: rotating rings (spirals for Jadewind), floating orbs, motif particles, idle bob.
- **Surge aura**: rings plus a dashed outer ring and crown ring, a one-shot burst, rising particles and a
  glow. Jadewind gets a twin updraft spiral instead.
- **Sovereign Null intro**: walk to the "Preview the raid boss" prompt in the plaza (0, 4, 16).

## Stubbed / not in v0.1
- Keyframe animations and sounds (poses are procedural Motor6D transforms; no audio yet).
- The raid itself (intro effect only), Duel Pads, quests, mastery, spending Shards to unlock heroes in the UI,
  and sprint.
- Emote Pack emotes and hero skins (no skins exist yet, so no skin products), and real pass ids.
- Nothing has been run in Studio, so expect layout tweaks.

## Robux setup (after publishing)
See the vault note **How-To - Create Robux Passes.md** in Roblox/Battlegrounds/Starshard Battlegrounds/. Only Lead Dev creates the passes and products on his own account; the bots fill in the IDs.
````
