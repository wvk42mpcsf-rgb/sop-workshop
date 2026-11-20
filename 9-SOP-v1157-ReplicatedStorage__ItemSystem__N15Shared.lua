-- N15Shared (ReplicatedStorage.ItemSystem ModuleScript, Nov 15 2026 overnight): the PURE math the Nov 15 items share
-- between the server (LabItemsNov15Server), the client aim helpers (LabItemsNov15Client) and the offline fixtures.
-- No game services, no instances, no I/O: Vector3 arithmetic only, so the fixture runner executes these exact code paths.
local M = {}

function M.clamp(x, a, b)
	if x ~= x then return a end
	if x < a then return a end
	if x > b then return b end
	return x
end

function M.flat(v) return Vector3.new(v.X, 0, v.Z) end

function M.unitFlat(v, fb)
	local f = M.flat(v)
	if f.Magnitude > 0.05 then return f.Unit end
	return fb or Vector3.new(0, 0, -1)
end

function M.finite(v)
	-- Vector3 in Roblox; a metatable vector (the Lune fixture shim) is accepted too. A plain table is not.
	local okType = typeof(v) == "Vector3" or (type(v) == "table" and type(v.X) == "number" and getmetatable(v) ~= nil)
	return okType and v.X == v.X and v.Y == v.Y and v.Z == v.Z
		and math.abs(v.X) < 1e6 and math.abs(v.Y) < 1e6 and math.abs(v.Z) < 1e6
end

-- launch velocity for a thrown/shot projectile: flat-biased toward the aim, never straight down into your own feet
function M.solveV0(origin, dir, speed)
	local d = (M.finite(dir) and dir.Magnitude > 0.3) and dir.Unit or Vector3.new(0, 0, -1)
	return origin + d * 0.9 + Vector3.new(0, 0.6, 0), d * speed
end

-- parabola samples for the client's aim arc (same family as ItemSystem.Ballistics: g = (0,-grav,0))
function M.arcPoints(origin, v0, grav, tMax, n)
	local pts = {}
	for i = 0, n do
		local t = tMax * i / n
		pts[i + 1] = origin + v0 * t + Vector3.new(0, -0.5 * grav * t * t, 0)
	end
	return pts
end

-- flight time until the parabola first drops to y (up to tMax); nil if never
function M.dropTime(origin, v0, grav, y, tMax, steps)
	for i = 1, (steps or 40) do
		local t = tMax * i / (steps or 40)
		if origin.Y + v0.Y * t - 0.5 * grav * t * t <= y then return t end
	end
	return nil
end

-- the best target in a flat aim cone. targets: array of tables with .pos (Vector3) and optional .dy extra height slack.
-- Returns (best, dist). Owner filtering happens before the call.
function M.conePick(origin, dirFlat, targets, range, minDot, dy)
	local look = M.unitFlat(dirFlat)
	local best, bestD = nil, nil
	for _, t in ipairs(targets) do
		if M.finite(t.pos) then
			local to = t.pos - origin
			local f = M.flat(to)
			local d = f.Magnitude
			if d <= range and d >= 0.01 and math.abs(to.Y) < (dy or 7) + (t.dy or 0) then
				local dot = d < 1.5 and 1 or f.Unit:Dot(look)
				if dot >= minDot and (bestD == nil or d < bestD) then best, bestD = t, d end
			end
		end
	end
	return best, bestD
end

-- outward flat knock direction for a blast centered at c, hitting at p (never NaN, a dead-center hit goes up-ish)
function M.blastDir(c, p)
	local f = M.flat(p - c)
	if f.Magnitude < 0.15 then return Vector3.new(0, 0.2, -1).Unit end
	return f.Unit
end

-- snowball: radius grows from r0 to r1 over growDist travelled studs
function M.snowballSize(dist, r0, r1, growDist)
	return r0 + (r1 - r0) * M.clamp(dist / math.max(growDist, 1), 0, 1)
end

-- tether: velocities (studs/s, flat) to pull a and b back inside maxDist this step; capped at `cap` each. Zero when inside.
function M.tetherPull(aPos, bPos, maxDist, cap)
	local ab = bPos - aPos
	local f = M.flat(ab)
	local d = f.Magnitude
	if d <= maxDist or d < 0.05 then return Vector3.new(), Vector3.new() end
	local over = math.min(d - maxDist, cap)
	local u = f.Unit
	return u * (over * 0.5) + Vector3.new(0, ab.Y > 0 and math.min(ab.Y, 10) * 0.25 or 0, 0),
		-u * (over * 0.5) + Vector3.new(0, ab.Y < 0 and math.max(ab.Y, -10) * 0.25 or 0, 0)
end

-- homing bee: steer vel toward target with a bounded turn rate (rad/s) at fixed speed
function M.beeSteer(pos, vel, targetPos, speed, turn, dt)
	local want = targetPos - pos
	if want.Magnitude < 0.05 then return vel end
	want = want.Unit * speed
	local cur = M.finite(vel) and vel or Vector3.new(0, 0, -1)
	local a = math.clamp(turn * dt, 0, 1)
	local v = cur:Lerp(want, a)
	if v.Magnitude < 0.05 then return want end
	return v.Unit * speed
end

-- ground roller step (snowball): the next position following the fall line; the caller raycasts for real ground
function M.rollStep(pos, dirFlat, speed, dt)
	return pos + M.unitFlat(dirFlat) * speed * dt
end

-- echo recall validity: the mark must still be within maxDist and not wildly above/below the fighter
function M.echoOk(mark, pos, maxDist)
	if not (M.finite(mark) and M.finite(pos)) then return false end
	local d = (mark - pos).Magnitude
	return d <= maxDist and math.abs(mark.Y - pos.Y) < 120
end

-- dash lane hits: is `p` within `width` of the segment a -> a+dirFlat*dist (flat)?
function M.inLane(a, dirFlat, dist, p, width, dy)
	local u = M.unitFlat(dirFlat)
	local rel = M.flat(p - a)
	local along = rel:Dot(u)
	if along < -1 or along > dist + 1 then return false end
	if math.abs(p.Y - a.Y) > (dy or 6) then return false end
	local side = (rel - u * along).Magnitude
	return side <= width, along
end

return M
