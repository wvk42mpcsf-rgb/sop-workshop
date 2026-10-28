--!strict
-- Server movement sanity check. Honest running, dashing and knockback never trip it; teleports and speed
-- hacks do. The server samples each root every Movement.SampleInterval (CombatService.guardMovement), and
-- every hit origin is clamped into the same region (Fighter.trustedPosition).
--
-- R096/R097: the legal region since the last legal sample is
--   * a walk disc in any direction: the server-set walk speed over time (slowdowns honored a little late for
--     replication, see `walkDistance`) x Tolerance + slack, plus
--   * each server movement grant (dash, rush, hop, lunge, knockback) as a DIRECTIONAL displacement: up to its
--     unused distance x Tolerance along its own direction only. Grace only lengthens a grant's time window,
--     never its distance, and what a sample already used is consumed, so a grant can't be spent twice;
--   * vertically: one jump arc under gravity (if the fighter could move at all) plus upward grants (R094).

export type Rules = {
	Tolerance: number,
	Slack: number,
}

export type Grant = {
	dirX: number, -- unit horizontal direction of the granted displacement
	dirZ: number,
	distance: number, -- horizontal studs along (dirX, dirZ)
	rise: number, -- upward studs
	from: number,
	untilTime: number, -- from + duration + grace (time window only)
	usedDistance: number,
	usedRise: number,
	-- R105: how the rise is reached over time (0 upSpeed = all at once). Driven at upSpeed for `drive` s, then
	-- a ballistic arc under `gravity`; see `availableRise`.
	upSpeed: number,
	drive: number,
	gravity: number,
	-- R115: horizontal speed of a KNOCK (0 = ungated: dashes and lunges, which the mover's client predicts).
	-- A knock's path is available only as fast as it really carries the victim; see `availableDistance`.
	flatSpeed: number,
}

export type SpeedMark = { at: number, speed: number }

local MoveGuard = {}

MoveGuard.MAX_GRANTS = 8
MoveGuard.MAX_GRANT_DISTANCE = 150 -- studs; nothing in the game carries a fighter farther in one go
MoveGuard.MAX_GRANT_RISE = 80

-- distance: studs moved since the last good sample; dt: seconds since then; maxSpeed: the fastest legal studs/s.
function MoveGuard.isLegal(rules: Rules, distance: number, dt: number, maxSpeed: number): boolean
	if distance ~= distance or dt ~= dt or maxSpeed ~= maxSpeed then
		return false
	end
	if distance == math.huge or dt < 0 then
		return false
	end
	local allowed = maxSpeed * dt * rules.Tolerance + rules.Slack
	return distance <= allowed
end

-- How high a jump launched at `jumpSpeed` can rise within `dt` under `gravity` (it peaks at jumpSpeed / gravity).
function MoveGuard.ballisticRise(jumpSpeed: number, gravity: number, dt: number): number
	if jumpSpeed ~= jumpSpeed or gravity ~= gravity or dt ~= dt or dt <= 0 or jumpSpeed <= 0 then
		return 0
	end
	if gravity <= 0 then
		return jumpSpeed * dt
	end
	local t = math.min(dt, jumpSpeed / gravity)
	return jumpSpeed * t - gravity * t * t / 2
end

-- The walk speed the server had set at time `t` (the last mark at or before it), else `fallback`.
function MoveGuard.speedAt(log: { SpeedMark }, t: number, fallback: number): number
	local speed = fallback
	for _, mark in log do
		if mark.at <= t then
			speed = mark.speed
		else
			break
		end
	end
	return speed
end

-- Studs a fighter could walk between `a` and `b`. A slowdown (stun, attacking, slow) only counts `lag` seconds
-- after the server set it (the client hears it late); a speed-up counts at once. Never below `floor` studs/s.
function MoveGuard.walkDistance(
	log: { SpeedMark },
	a: number,
	b: number,
	lag: number,
	fallback: number,
	floor: number
): number
	if a ~= a or b ~= b or b <= a then
		return 0
	end
	local points = { a, b }
	for _, mark in log do
		for _, at in { mark.at, mark.at + lag } do
			if at > a and at < b then
				table.insert(points, at)
			end
		end
	end
	table.sort(points)
	local distance = 0
	for index = 1, #points - 1 do
		local startTime, endTime = points[index], points[index + 1]
		if endTime > startTime then
			local middle = (startTime + endTime) / 2
			local speed =
				math.max(MoveGuard.speedAt(log, middle, fallback), MoveGuard.speedAt(log, middle - lag, fallback))
			distance += math.max(speed, floor) * (endTime - startTime)
		end
	end
	return distance
end

-- Records a directional grant (capped), dropping grants that ended before `keepAfter` and the oldest past
-- MAX_GRANTS. A zero direction with distance is ignored (nothing to follow).
function MoveGuard.grant(
	grants: { Grant },
	dirX: number,
	dirZ: number,
	distance: number,
	rise: number,
	from: number,
	untilTime: number,
	keepAfter: number,
	upSpeed: number?,
	drive: number?,
	gravity: number?,
	flatSpeed: number?
)
	for index = #grants, 1, -1 do
		if grants[index].untilTime < keepAfter then
			table.remove(grants, index)
		end
	end
	local up, driven, g, flat = upSpeed or 0, drive or 0, gravity or 0, flatSpeed or 0
	local values = { dirX, dirZ, distance, rise, from, untilTime, up, driven, g, flat }
	for _, value in values do
		if value ~= value or value == math.huge or value == -math.huge then
			return
		end
	end
	if untilTime <= from then
		return
	end
	local length = math.sqrt(dirX * dirX + dirZ * dirZ)
	if length < 1e-6 then
		distance = 0
		dirX, dirZ = 0, 0
	else
		dirX, dirZ = dirX / length, dirZ / length
	end
	distance = math.clamp(distance, 0, MoveGuard.MAX_GRANT_DISTANCE)
	rise = math.clamp(rise, 0, MoveGuard.MAX_GRANT_RISE)
	if distance <= 0 and rise <= 0 then
		return
	end
	table.insert(grants, {
		dirX = dirX,
		dirZ = dirZ,
		distance = distance,
		rise = rise,
		from = from,
		untilTime = untilTime,
		usedDistance = 0,
		usedRise = 0,
		upSpeed = math.max(0, up),
		drive = math.max(0, driven),
		gravity = math.max(0, g),
		flatSpeed = math.max(0, flat),
	})
	while #grants > MoveGuard.MAX_GRANTS do
		table.remove(grants, 1)
	end
end

local function active(grant: Grant, a: number, b: number): boolean
	return grant.from <= b and grant.untilTime > a
end

-- R105: the part of a grant's rise its real motion can have reached by time `t`: driven at upSpeed for `drive`
-- seconds, then a ballistic arc. A launch's whole peak is never available on its first frame.
function MoveGuard.availableRise(grant: Grant, t: number): number
	if grant.upSpeed <= 0 then
		return grant.rise
	end
	local dt = t - grant.from
	if dt ~= dt or dt <= 0 then
		return 0
	end
	local driven = grant.upSpeed * math.min(dt, grant.drive)
	local free = MoveGuard.ballisticRise(grant.upSpeed, grant.gravity, dt - grant.drive)
	return math.min(grant.rise, driven + free)
end

-- R115: the part of a grant's horizontal path its real motion can have covered by time `t` (knocks only; a
-- knock's horizontal speed is constant through its arc). Ungated grants (flatSpeed 0) offer it all at once.
function MoveGuard.availableDistance(grant: Grant, t: number): number
	if grant.flatSpeed <= 0 then
		return grant.distance
	end
	local dt = t - grant.from
	if dt ~= dt or dt <= 0 then
		return 0
	end
	return math.min(grant.distance, grant.flatSpeed * dt)
end

-- Fits a horizontal offset (dx, dz) from the last legal spot into the region: each active grant's unused path
-- (along its direction, 0..unused x tolerance), then a walk disc of `walkRadius` for whatever is left.
-- Returns the fitted offset, how far outside the region it was (0 = legal) and each grant's use (unscaled).
function MoveGuard.fitHorizontal(
	grants: { Grant },
	a: number,
	b: number,
	tolerance: number,
	walkRadius: number,
	dx: number,
	dz: number,
	clock: number? -- R115: when the grant clocks are read (b minus the round trip); defaults to b
): (number, number, number, { number })
	local uses = table.create(#grants, 0)
	if dx ~= dx or dz ~= dz then
		return 0, 0, math.huge, uses
	end
	local restX, restZ = dx, dz
	for index, grant in grants do
		local available = if active(grant, a, b) then MoveGuard.availableDistance(grant, clock or b) else 0
		if available > grant.usedDistance then
			local unused = (available - grant.usedDistance) * tolerance
			local along = restX * grant.dirX + restZ * grant.dirZ
			local take = math.clamp(along, 0, unused)
			restX -= grant.dirX * take
			restZ -= grant.dirZ * take
			uses[index] = take / tolerance
		end
	end
	local rest = math.sqrt(restX * restX + restZ * restZ)
	local radius = math.max(0, walkRadius)
	if rest <= radius then
		return dx, dz, 0, uses
	end
	local scale = radius / rest
	return dx - restX + restX * scale, dz - restZ + restZ * scale, rest - radius, uses
end

-- Fits an upward offset: `base` (jump + slack) plus active grants' unused rise x tolerance. Falling is not
-- limited here. Returns the fitted dy, how far above the limit it was and each grant's use (unscaled).
function MoveGuard.fitRise(
	grants: { Grant },
	a: number,
	b: number,
	tolerance: number,
	base: number,
	dy: number,
	clock: number? -- R115: when the grant clocks are read (b minus the round trip); defaults to b
): (number, number, { number })
	local uses = table.create(#grants, 0)
	if dy ~= dy then
		return 0, math.huge, uses
	end
	local rest = dy - base -- base can be below 0: past the arc's peak budget, only grants may lift further
	if rest <= 0 then
		return dy, 0, uses
	end
	for index, grant in grants do
		if rest <= 0 then
			break
		end
		local available = if active(grant, a, b) then MoveGuard.availableRise(grant, clock or b) else 0
		if available > grant.usedRise then
			local take = math.min(rest, (available - grant.usedRise) * tolerance)
			rest -= take
			uses[index] = take / tolerance
		end
	end
	if rest <= 0 then
		return dy, 0, uses
	end
	return dy - rest, rest, uses
end

-- A sample was accepted: what it used of each grant can't be used again.
function MoveGuard.consume(grants: { Grant }, distanceUses: { number }, riseUses: { number })
	for index, grant in grants do
		grant.usedDistance = math.min(grant.distance, grant.usedDistance + (distanceUses[index] or 0))
		grant.usedRise = math.min(grant.rise, grant.usedRise + (riseUses[index] or 0))
	end
end

return table.freeze(MoveGuard)
