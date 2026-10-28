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
