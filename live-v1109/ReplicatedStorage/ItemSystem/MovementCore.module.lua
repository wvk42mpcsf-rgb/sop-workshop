-- MovementCore (overnight Nov 2 2026, job B lane itemsM): the shared maths of the movement items, used by BOTH
-- MovementItemsServer (the authority) and MovementItemsClient (the aim marker), so what you see is exactly where you go.
-- Pure functions over a raycast function, so they run the same on the server, the client and in tests.
-- GROUND = the top of a solid non-terrain part (a pillar, a cloud, a bridge): never terrain, never water, never the kill plane.
local Core = { VERSION = 1 }

local function flat(v) return Vector3.new(v.X, 0, v.Z) end
Core.flat = flat
function Core.finite(v)
	return typeof(v) == "Vector3" and v.X == v.X and v.Y == v.Y and v.Z == v.Z
		and math.abs(v.X) < 1e6 and math.abs(v.Y) < 1e6 and math.abs(v.Z) < 1e6
end
function Core.unitFlat(v, fallback)
	local f = flat(v)
	if f.Magnitude > 0.05 then return f.Unit end
	return fallback or Vector3.new(0, 0, -1)
end

-- the shared raycast exclusion list: every character, the bots, item FX folders, the arena's invisible barrier
function Core.params(Workspace, Players, extra)
	local p = RaycastParams.new()
	p.FilterType = Enum.RaycastFilterType.Exclude
	p.IgnoreWater = false
	local ex = {}
	for _, pl in ipairs(Players:GetPlayers()) do if pl.Character then table.insert(ex, pl.Character) end end
	for _, n in ipairs({ "Bots", "LabFX", "SOPItemVFX", "LabR4Aim", "MvAim" }) do
		local f = Workspace:FindFirstChild(n)
		if f then table.insert(ex, f) end
	end
	local arena = Workspace:FindFirstChild("Arena")
	local bar = arena and arena:FindFirstChild("ArenaBarrier")
	if bar then table.insert(ex, bar) end
	if extra then for _, e in ipairs(extra) do table.insert(ex, e) end end
	p.FilterDescendantsInstances = ex
	return p
end

function Core.isGround(r)
	if not r or not r.Instance then return false end
	local inst = r.Instance
	if inst:IsA("Terrain") or not inst:IsA("BasePart") then return false end
	if r.Material == Enum.Material.Water then return false end
	if inst.Name == "KillPlane" then return false end
	return r.Normal.Y > 0.6
end

-- cast(origin, dir) -> RaycastResult-like { Instance, Position, Normal, Material } or nil
-- ground under a column: from topY straight down `depth` studs
function Core.groundAt(cast, p, topY, depth)
	local r = cast(Vector3.new(p.X, topY, p.Z), Vector3.new(0, -depth, 0))
	if Core.isGround(r) then return r.Position, r end
	return nil
end

-- BLINK: land on the ground under the crosshair (or the nearest ground short of it, walking back toward you), at most
-- T.range studs (flat) from you. origin/dir = the aim ray (camera through the crosshair).
function Core.blinkSpot(cast, rootPos, origin, dir, T)
	local feetY = rootPos.Y - 3
	local toRoot = (rootPos - origin).Magnitude
	local len = math.min(toRoot + T.range + 8, 400)
	local hit = cast(origin, dir * len)
	local cand = hit and hit.Position or (origin + dir * len)
	if not hit and cand.Y > feetY + T.upTol then return nil end -- the sky: nothing to land on
	local off = flat(cand - rootPos)
	if off.Magnitude < T.minDist then return nil end
	local look = off.Unit
	if hit and Core.isGround(hit) and off.Magnitude <= T.range and cand.Y <= feetY + T.upTol and cand.Y >= feetY - T.downTol then
		return cand, off.Magnitude
	end
	-- the water, a wall or too far: the nearest ground short of it, walking back toward you
	local d = math.min(off.Magnitude, T.range)
	local topY = feetY + T.upTol
	while d >= T.minDist do
		local g = Core.groundAt(cast, rootPos + look * d, topY, T.upTol + T.downTol)
		if g then return g, d end
		d -= T.step
	end
	return nil
end

-- CANNON: the ground under the crosshair if it is in reach, else the farthest ground along where you face
function Core.cannonSpot(cast, rootPos, origin, dir, T)
	local feetY = rootPos.Y - 3
	local toRoot = (rootPos - origin).Magnitude
	local len = math.min(toRoot + T.maxDist + 10, 500)
	local hit = cast(origin, dir * len)
	if hit and Core.isGround(hit) then
		local off = flat(hit.Position - rootPos)
		if off.Magnitude >= T.minDist and off.Magnitude <= T.maxDist and hit.Position.Y <= feetY + T.upTol and hit.Position.Y >= feetY - T.downTol then
			return hit.Position, off.Magnitude
		end
	end
	local look = Core.unitFlat(dir)
	local d = T.maxDist
	while d >= T.minDist do
		local g = Core.groundAt(cast, rootPos + look * d, feetY + T.upTol, T.upTol + T.downTol)
		if g then return g, d end
		d -= T.step
	end
	return nil
end

-- the cannon's flight: horizontal steady, a parabola of apex h on top of the straight line from -> to (as the Comet's leap)
function Core.arcTime(T, dist) return math.min(T.maxFlight, T.flight + T.flightPerStud * dist) end
function Core.arcApex(T, dist) return T.apex + T.apexPerStud * dist end
function Core.arcVel(from, to, dur, h, s)
	local horiz = (to - from) / dur
	return Vector3.new(horiz.X, horiz.Y + 4 * h * (1 - 2 * s) / dur, horiz.Z)
end
function Core.arcPos(from, to, h, s)
	return from:Lerp(to, s) + Vector3.new(0, 4 * h * s * (1 - s), 0)
end

-- CLOUD: the cloud's TOP centre. Where the crosshair points (clamped to T.range flat and between T.below under and
-- T.above over your feet). Aiming close under yourself (inside T.underMe) puts it right under your feet: a save.
function Core.cloudSpot(cast, rootPos, origin, dir, T)
	local feetY = rootPos.Y - 3
	local toRoot = (rootPos - origin).Magnitude
	local len = math.min(toRoot + T.range + 8, 400)
	local hit = cast(origin, dir * len)
	local cand
	if hit and hit.Normal.Y < 0.6 and Core.flat(hit.Normal).Magnitude > 0.1 then
		-- a pillar's side: the cloud sits beside it, not inside it
		cand = hit.Position + Core.flat(hit.Normal).Unit * (T.size / 2 + 0.3)
	elseif hit then
		cand = hit.Position + hit.Normal * 0.2
	else
		-- nothing under the crosshair: the point on the aim ray nearest to "T.range in front of you"
		local along = math.clamp((rootPos - origin):Dot(dir) + T.range * 0.6, 0, len)
		cand = origin + dir * along
	end
	local off = flat(cand - rootPos)
	if off.Magnitude > T.range then cand = Vector3.new(rootPos.X, cand.Y, rootPos.Z) + off.Unit * T.range off = flat(cand - rootPos) end
	local y = math.clamp(cand.Y, feetY - T.below, feetY + T.above)
	local under = false
	if off.Magnitude < T.underMe then
		-- aiming close around yourself: it goes right under your feet (the save when you're falling)
		y = feetY - 0.6
		cand = Vector3.new(rootPos.X, y, rootPos.Z)
		under = true
	end
	return Vector3.new(cand.X, y, cand.Z), under
end

-- BRIDGE: across the gap in front of you. Walks out along where you face: first to the edge of the ground you stand on
-- (at most T.edgeMax studs away), then on to the next ground within T.maxDist of that edge. The deck runs from just
-- before your edge to just onto the far ground; with no ground across, a plank T.freeLen long sticks out over the water.
function Core.bridgeSpan(cast, rootPos, look, T)
	local feetY = rootPos.Y - 3
	look = Core.unitFlat(look)
	local base = Vector3.new(rootPos.X, 0, rootPos.Z)
	local function ground(d) return Core.groundAt(cast, base + look * d, feetY + T.upTol, T.upTol + T.downTol) end
	if not ground(0) then return nil, "air" end -- you must be standing on something
	local d, edge, far = 0, nil, nil
	local edgeMax = T.edgeMax or 60
	while d <= edgeMax do
		if not ground(d) then edge = d break end
		d += 1
	end
	if not edge then return nil, "no edge" end -- solid ground the whole way: no gap in front of you
	d = edge + T.step
	while d <= edge + T.maxDist do
		local g = ground(d)
		if g then far = g break end
		d += T.step
	end
	local startD = math.max(0.5, edge - 2)
	local start = Vector3.new(base.X, feetY, base.Z) + look * startD
	local to, reached
	if far then
		to = Vector3.new(far.X, math.min(far.Y, feetY + T.upTol), far.Z) + look * 2.5
		reached = true
	else
		to = start + look * T.freeLen
		reached = false
	end
	-- anything solid across the deck's path (a taller pillar's side): stop just short of it
	local a = start + Vector3.new(0, 0.6, 0) + look * 2
	local b = to + Vector3.new(0, 0.6, 0)
	if (b - a).Magnitude > 0.5 then
		local block = cast(a, b - a)
		if block and not Core.isGround(block) then
			local stop = flat(block.Position - start).Magnitude - 0.6
			if stop < 4 then return nil, "blocked" end
			to = start + (to - start).Unit * stop
			reached = false
		end
	end
	return { from = start, to = to, reached = reached, edge = edge }
end

-- the user's launch / thrust directions (the server clamps; the client uses the same numbers)
function Core.dashDir(dir, maxY)
	local f = flat(dir)
	if f.Magnitude < 0.05 then return nil end
	local y = math.clamp(dir.Unit.Y, -maxY, maxY)
	return (f.Unit * math.sqrt(1 - y * y) + Vector3.new(0, y, 0)).Unit
end
function Core.jetDir(dir, minY, maxY)
	local f = flat(dir)
	if f.Magnitude < 0.05 then return Vector3.new(0, 1, 0) end
	local y = math.clamp(dir.Unit.Y, minY, maxY)
	return (f.Unit * math.sqrt(1 - y * y) + Vector3.new(0, y, 0)).Unit
end

-- ============================================================================================================
-- round 2 (lane itemsM2)
-- ============================================================================================================
-- a solid wall for Climbing Claws: a steep face of a non-terrain, collidable part (a pillar's side)
function Core.isWall(r, maxNY)
	if not r or not r.Instance then return false end
	local inst = r.Instance
	if inst:IsA("Terrain") or not inst:IsA("BasePart") then return false end
	if r.Material == Enum.Material.Water or inst.Name == "KillPlane" then return false end
	if inst.CanCollide == false then return false end
	return math.abs(r.Normal.Y) < (maxNY or 0.35)
end

-- SKY STAIRS: a staircase climbing along `look` from just in front of your feet. Steps are look-only slabs; one invisible
-- ramp under them (through the middle of every step's top) is what you walk on, then a landing at the top.
-- Returns { base, look, n, rise, run, top } (n = the steps that fit before something solid is in the way) or nil, why.
function Core.stairsPlan(cast, rootPos, look, T)
	local feetY = rootPos.Y - 3
	look = Core.unitFlat(look)
	if not Core.groundAt(cast, rootPos, feetY + 1.5, 4.5) then return nil, "air" end
	local base = Vector3.new(rootPos.X, feetY, rootPos.Z) + look * T.start
	local up = Vector3.new(0, 1, 0)
	local n, top = T.steps, T.top
	-- something solid in the way (a taller pillar's side, a wall): the stairs stop before it
	local prev = Vector3.new(rootPos.X, feetY + 2.6, rootPos.Z)
	for i = 1, T.steps do
		local p = base + look * (T.run * i) + up * (T.rise * i + 2.6)
		local r = cast(prev, p - prev)
		if r then n = i - 1 top = 0 break end
		prev = p
	end
	if n == T.steps then
		local p = base + look * (T.run * n + T.top) + up * (T.rise * n + 2.6)
		local r = cast(prev, p - prev)
		if r then top = math.max(0, (Core.flat(r.Position - prev)).Magnitude - 1.2) end
	end
	if n < (T.minSteps or 3) then return nil, "blocked" end
	return { base = base, look = look, n = n, rise = T.rise, run = T.run, top = top }
end
-- the parts of a staircase: { name, size, cf, collide, glow } (the server builds them; the client's marker draws the ramp)
function Core.stairsParts(plan, T)
	local out = {}
	local look, base, up = plan.look, plan.base, Vector3.new(0, 1, 0)
	local function frame(c) return CFrame.lookAt(c, c + look) end
	for i = 1, plan.n do
		local c = base + look * (plan.run * (i - 0.5)) + up * (plan.rise * i - T.thick / 2)
		table.insert(out, { name = "Step", size = Vector3.new(T.width, T.thick, plan.run), cf = frame(c), collide = false })
		local e = base + look * (plan.run * (i - 1) + 0.15) + up * (plan.rise * i - 0.05)
		table.insert(out, { name = "Edge", size = Vector3.new(T.width + 0.1, 0.14, 0.3), cf = frame(e), collide = false, glow = true })
	end
	-- the ramp you actually walk on: from half a step back at your feet to the top step's middle
	local A = base - look * (plan.run / 2)
	local B = base + look * (plan.run * (plan.n - 0.5)) + up * (plan.rise * plan.n)
	local mid = (A + B) / 2
	local rf = CFrame.lookAt(mid, B)
	table.insert(out, { name = "Ramp", size = Vector3.new(T.width - 0.4, 0.6, (B - A).Magnitude), cf = rf * CFrame.new(0, -0.3, 0), collide = true, ramp = true })
	-- the landing at the top (flush with the ramp's end)
	local len = plan.top + plan.run / 2
	local lc = base + look * (plan.run * (plan.n - 0.5) + len / 2) + up * (plan.rise * plan.n - T.thick / 2)
	table.insert(out, { name = "Landing", size = Vector3.new(T.width, T.thick, len), cf = frame(lc), collide = true })
	return out, A, B
end

-- POGO: the bounce speed of bounce number n (1, 2, ...)
function Core.pogoVy(n, T) return math.min(T.base + T.step * (n - 1), T.max) end

-- the nearest point of segment a-b to p: distance, s (0..1 along a->b), the point
function Core.segDist(p, a, b)
	local ab = b - a
	local L2 = ab:Dot(ab)
	local s = L2 > 1e-6 and math.clamp((p - a):Dot(ab) / L2, 0, 1) or 0
	local q = a + ab * s
	return (p - q).Magnitude, s, q
end

-- ZIPLINE: from a post on the ground you stand on to a post on the ground under the crosshair (or the farthest ground
-- along where you face), up to T.maxDist. The rope runs T.postH over each end's ground; riders hang T.hang under it.
-- Refused when the rope or a rider's body would run through something solid.
function Core.zipPlan(cast, rootPos, origin, dir, T)
	local gA = Core.groundAt(cast, rootPos, rootPos.Y - 1.5, 4.5)
	if not gA then return nil, "air" end
	local spot = Core.cannonSpot(cast, rootPos, origin, dir, T)
	if not spot then return nil, "noground" end
	local up = Vector3.new(0, 1, 0)
	local b = spot + up * T.postH
	if spot.Y > gA.Y + T.upTol then return nil, "uphill" end
	local bR = b - up * T.hang -- where a rider's root arrives
	if Core.flat(bR - rootPos).Magnitude < T.minDist then return nil, "noground" end
	-- the rope from a post at your spot (taller when the rope or a rider's body would scrape your own pillar) to the far
	-- post; the rope and a rider's body (root and knees, hanging under it) must have a clear run
	for _, extra in ipairs({ 0, 3, 6, 9 }) do
		local a = gA + up * (T.postH + extra)
		local aR = a - up * T.hang
		local clear = true
		for _, line in ipairs({ { a, b, 0 }, { aR, bR, 0 }, { aR, bR, 1.6 } }) do
			local s0, e0 = line[1] - up * line[3], line[2] - up * line[3]
			local u = (e0 - s0).Unit
			local s, e = s0 + u * 1, e0 - u * 2.5
			if cast(s, e - s) then clear = false break end
		end
		if clear then
			return { a = a, b = b, aR = aR, bR = bR, groundA = gA, groundB = spot, len = (aR - rootPos).Magnitude + (bR - aR).Magnitude }
		end
	end
	return nil, "blocked"
end

-- ROPE LADDER: the edge of your pillar in front of you (within T.edgeMax) and the pillar's side wall under it; the ladder
-- hangs down that wall from just above the edge.
function Core.ladderPlan(cast, rootPos, look, T)
	local feetY = rootPos.Y - 3
	look = Core.unitFlat(look)
	local base = Vector3.new(rootPos.X, 0, rootPos.Z)
	local function ground(d) return Core.groundAt(cast, base + look * d, feetY + 2, 5) end
	if not ground(0) then return nil, "air" end
	local edge
	for d = 1, T.edgeMax do
		if not ground(d) then edge = d break end
	end
	if not edge then return nil, "noedge" end
	local g0
	for d = edge - 1, 0, -1 do g0 = ground(d) if g0 then break end end
	if not g0 then return nil, "air" end
	local topY = g0.Y
	local o = Vector3.new(base.X, topY - 1.5, base.Z) + look * (edge + 3)
	local hit = cast(o, -look * 6)
	if not hit or math.abs(hit.Normal.Y) > 0.5 then return nil, "noedge" end
	local n = Core.unitFlat(hit.Normal, -look)
	local wallP = hit.Position
	local center = Vector3.new(wallP.X, topY + 1.5 - T.length / 2, wallP.Z) + n * 1.05
	-- the space the ladder hangs in must be clear (another pillar right there, a bridge, ...)
	local s = Vector3.new(wallP.X, topY + 1, wallP.Z) + n * 2.3
	if cast(s, Vector3.new(0, -(T.length - 2), 0)) then return nil, "blocked" end
	return { center = center, n = n, topY = topY, edgeP = Vector3.new(wallP.X, topY, wallP.Z), len = T.length }
end

-- SWING HOOK: a hook bites the sky over the gap in front of you and you swing across on its rope to the next pillar.
-- Walks out along where you face to your edge (within T.edgeMax), then on to the next ground (within T.maxGap of the
-- edge, at most T.upTol higher / T.downTol lower). S = where you take off (just past your edge), E = where you let go
-- (just before the far edge); the pivot hangs over the middle of the gap, T.lift above the higher end.
function Core.swingPlan(cast, rootPos, look, T)
	local feetY = rootPos.Y - 3
	look = Core.unitFlat(look)
	local base = Vector3.new(rootPos.X, 0, rootPos.Z)
	local function ground(d, top, depth) return Core.groundAt(cast, base + look * d, top, depth) end
	if not ground(0, feetY + 2, 5) then return nil, "air" end
	local edge
	for d = 1, T.edgeMax do
		if not ground(d, feetY + 2, 5) then edge = d break end
	end
	if not edge then return nil, "noedge" end
	local gA
	for d = edge - 1, 0, -1 do gA = ground(d, feetY + 2, 5) if gA then break end end
	if not gA then return nil, "air" end
	local far, farD
	for d = edge + 2, edge + T.maxGap, 1 do
		local g = ground(d, gA.Y + T.upTol, T.upTol + T.downTol)
		if g then far, farD = g, d break end
	end
	if not far then return nil, "noground" end
	local up = Vector3.new(0, 1, 0)
	local S = Vector3.new(base.X, gA.Y + 3, base.Z) + look * (edge + 0.5)
	local E = Vector3.new(base.X, far.Y + 3, base.Z) + look * (farD - 1.5)
	local P = (S + E) / 2
	local gap = Core.flat(E - S).Magnitude
	P = Vector3.new(P.X, math.max(S.Y, E.Y) + math.clamp(gap * T.liftPer, T.liftMin, T.liftMax), P.Z)
	local plan = { S = S, E = E, P = P, u = look, landing = far + look * 2.5, rS = (S - P).Magnitude, rE = (E - P).Magnitude }
	plan.thS = math.atan2((S - P):Dot(look), -(S - P).Y)
	plan.thE = math.atan2((E - P):Dot(look), -(E - P).Y)
	plan.time = math.pi * math.sqrt(((plan.rS + plan.rE) / 2) / T.g)
	-- the swing's path (root and feet) must be clear
	local prev
	for i = 0, 16 do
		local q = Core.swingPos(plan, i / 16)
		if prev then
			for _, off in ipairs({ 0, 2.4 }) do
				local a, b = prev - up * off, q - up * off
				if (b - a).Magnitude > 0.05 and cast(a, b - a) then return nil, "blocked" end
			end
		end
		prev = q
	end
	-- and the rope (pivot to the middle of the swing)
	local mid = Core.swingPos(plan, 0.5)
	if cast(P, (mid - P) * 0.95) then return nil, "blocked" end
	return plan
end
-- where the swinger is at s = 0..1 of the swing (pendulum timing: slow at both ends, fastest at the bottom)
function Core.swingPos(plan, s)
	s = math.clamp(s, 0, 1)
	local k = (1 - math.cos(math.pi * s)) / 2
	local th = plan.thS + (plan.thE - plan.thS) * k
	local r = plan.rS + (plan.rE - plan.rS) * k
	return plan.P + plan.u * (math.sin(th) * r) - Vector3.new(0, math.cos(th) * r, 0)
end

-- OFFLINE ROUTE REWORK: persistent item routes bind to support-local points, not stale world coordinates.
function Core.bindSupport(cast, pos)
	local ground, result = Core.groundAt(cast, pos, pos.Y + 2, 6)
	if not ground or not result or not result.Instance then return nil end
	local part = result.Instance
	return { part=part, localPos=part.CFrame:PointToObjectSpace(ground), initialY=ground.Y }
end
function Core.resolveSupport(binding, world)
	if not binding or not binding.part or not binding.part.Parent or not binding.part:IsDescendantOf(world) then return nil end
	local part=binding.part
	if not part:IsA("BasePart") or not part.CanCollide or part.CFrame.UpVector.Y < 0.6 then return nil end
	local pos=part.CFrame:PointToWorldSpace(binding.localPos)
	if binding.initialY and pos.Y<binding.initialY-3 then return nil end
	return Core.finite(pos) and pos or nil
end
function Core.routeFrame(a,b,maxLen,maxRise)
	if not Core.finite(a) or not Core.finite(b) then return nil end
	local delta=b-a local len=delta.Magnitude
	if len<2 or len>maxLen or math.abs(delta.Y)>maxRise then return nil end
	return CFrame.lookAt((a+b)/2,b),len
end

return Core

