-- R050 anti-exploit geometry: wall-run and chain routing (Talonix), plate paths (Ferrovane) and blink
-- destinations (Skipstep, id Hopscotch). The server decides every destination; these prove the rules on a fake map.
local Traverse = require("../src/shared/Logic/Traverse")
local expect = require("./lib/expect")
local world = require("./lib/world")

local v = Traverse.v
local L = Traverse.LIMITS
local ROOT = 3 -- root height above the floor

local cases = {}

local function near(a: number, b: number, eps: number?): boolean
	return math.abs(a - b) <= (eps or 1e-3)
end

-- ───────── Talonix: wall-run ─────────

cases["wall-run needs a real wall beside you"] = function()
	local cast = world.cast({ world.floor() })
	expect.equal(Traverse.wallRun(cast, v(0, ROOT, 0), v(0, 0, -1)), nil, "open floor: no wall-run")
end

cases["wall-run follows a wall on the right and stops before what's ahead"] = function()
	-- Wall to the right (x = 3..4), running along -z; a blocking wall ahead at z = -15.
	local cast = world.cast({ world.floor(), world.box(3, 0, -50, 4, 12, 50), world.box(-10, 0, -16, 10, 12, -15) })
	local run = Traverse.wallRun(cast, v(0, ROOT, 0), v(0.3, 0, -1))
	assert(run, "a wall within reach allows the run")
	expect.truthy(near(run.direction.x, 0) and near(run.direction.z, -1), "the run follows the wall, not into it")
	expect.truthy(run.distance <= 15 - L.clearance + 1e-3, "stops short of the wall ahead")
	expect.truthy(near(run.wallNormal.x, -1), "wall normal faces the runner")
end

cases["wall-run ignores walls out of reach, floors and ramps"] = function()
	local far = world.cast({ world.floor(), world.box(L.wallReach + 1, 0, -50, L.wallReach + 2, 12, 50) })
	expect.equal(Traverse.wallRun(far, v(0, ROOT, 0), v(0, 0, -1)), nil, "too far away")
	expect.equal(Traverse.wallRun(world.cast({ world.floor() }), v(0, ROOT, 0), v(0, -1, 0)), nil, "straight down")
end

cases["wall-run rejects NaN and a cramped run"] = function()
	local cast = world.cast({ world.floor(), world.box(3, 0, -50, 4, 12, 50), world.box(-10, 0, -3, 10, 12, -2) })
	expect.equal(Traverse.wallRun(cast, v(0, ROOT, 0), v(0, 0, -1)), nil, "less than 4 studs to run")
	expect.equal(Traverse.wallRun(cast, v(0 / 0, ROOT, 0), v(0, 0, -1)), nil, "NaN origin")
	expect.equal(Traverse.wallRun(cast, v(0, ROOT, 0), v(0 / 0, 0, 1)), nil, "NaN aim")
end

cases["wall-run stops where its wall ends (no departure into open air)"] = function()
	-- A 6-stud wall (z = +2..-4) to the right; open floor after it.
	local cast = world.cast({ world.floor(), world.box(3, 0, -4, 4, 12, 2) })
	local run = Traverse.wallRun(cast, v(0, ROOT, 0), v(0, 0, -1))
	assert(run, "the wall allows a short run")
	expect.truthy(run.distance <= 4 + 1.5 + 1e-3, `ran {run.distance} studs past a 4-stud stretch of wall`)
	local tiny = world.cast({ world.floor(), world.box(3, 0, -1, 4, 12, 2) })
	expect.equal(Traverse.wallRun(tiny, v(0, ROOT, 0), v(0, 0, -1)), nil, "a stub of wall is no wall-run")
end

-- ───────── server-sent motion (R065) ─────────

local G = 196.2
local VAULT = v(0, 16, -20)

cases["safe launch: the full vault on open ground"] = function()
	local cast = world.cast({ world.floor() })
	local out = Traverse.safeLaunch(cast, v(0, ROOT, 0), VAULT, 0.2, G)
	expect.truthy(near(out.y, 16) and near(out.z, -20), "unchanged")
end

cases["safe launch: shrinks before a wall, drops the rise under a ceiling"] = function()
	local wall = world.cast({ world.floor(), world.box(-10, 0, -9, 10, 12, -8) })
	local out = Traverse.safeLaunch(wall, v(0, ROOT, 0), VAULT, 0.2, G)
	expect.truthy(out.z > -20 and out.z <= 0, "shortened toward the wall")
	local points = Traverse.launchPath(v(0, ROOT, 0), out, 0.2, G, ROOT)
	for index = 1, #points - 1 do
		expect.truthy(points[index + 1].z > -8, "the arc stays this side of the wall")
	end
	local ceiling = world.cast({ world.floor(), world.box(-50, 6.5, -50, 50, 8, 50) })
	local low = Traverse.safeLaunch(ceiling, v(0, ROOT, 0), VAULT, 0.2, G)
	local apex = Traverse.launchPath(v(0, ROOT, 0), low, 0.2, G, ROOT)
	for _, p in apex do
		expect.truthy(p.y + 2.2 < 6.5, `head at {p.y + 2.2} under a 6.5 ceiling`)
	end
end

cases["safe launch: never off a ledge into the void, fine onto a lower floor"] = function()
	local platform = world.box(-100, -2, -3, 100, 0, 100) -- the floor ends 3 studs ahead (z = -3)
	local ledge = world.cast({ platform })
	local out = Traverse.safeLaunch(ledge, v(0, ROOT, 0), VAULT, 0.2, G)
	expect.truthy(near(out.z, 0) and near(out.x, 0), "only straight up (or nothing) at a ledge")
	local step = world.cast({ platform, world.box(-100, -6, -100, 100, -4, -3) }) -- a floor 4 lower
	local down = Traverse.safeLaunch(step, v(0, ROOT, 0), VAULT, 0.2, G)
	expect.truthy(down.z < -10, "a launch down onto a real floor is allowed")
	expect.equal(Traverse.safeLaunch(ledge, v(0 / 0, ROOT, 0), VAULT, 0.2, G).y, 0, "NaN: nothing")
end

cases["safe push: drops the rise under a ceiling, stops short of a wall"] = function()
	local ceiling = world.cast({ world.floor(), world.box(-50, 6.5, -50, 50, 8, 50) })
	local push = Traverse.safePush(ceiling, v(0, ROOT, 0), v(0, 6, -40), 0.4)
	expect.truthy(near(push.y, 0) and near(push.z, -40), "flat run under the ceiling")
	local wall = world.cast({ world.floor(), world.box(-10, 0, -9, 10, 12, -8) })
	local short = Traverse.safePush(wall, v(0, ROOT, 0), v(0, 0, -40), 0.4)
	expect.truthy(short.z * 0.4 >= -8 + L.clearance - 1e-3, "stops clearance short of the wall")
end

cases["plate wall overlap: fighters inside the wall's footprint are detected"] = function()
	local size = v(10, 7, 0.8)
	local spot = v(0, 0, -6)
	expect.truthy(Traverse.wallOverlaps(spot, v(0, 0, -1), size, { v(0, ROOT, -6) }, 1.5), "standing in it")
	expect.truthy(Traverse.wallOverlaps(spot, v(0, 0, -1), size, { v(5.5, ROOT, -6.5) }, 1.5), "at its edge")
	expect.equal(Traverse.wallOverlaps(spot, v(0, 0, -1), size, { v(0, ROOT, -3) }, 1.5), false, "in front")
	expect.equal(Traverse.wallOverlaps(spot, v(0, 0, -1), size, { v(0, ROOT + 12, -6) }, 1.5), false, "above")
end

-- ───────── Talonix: chain routing ─────────

local function candidate(id: string, x: number, z: number, tagged: boolean): Traverse.Candidate
	return { id = id, position = v(x, ROOT, z), tagged = tagged }
end

cases["chain dash routes only drone-tagged targets, nearest first"] = function()
	local cast = world.cast({ world.floor() })
	local route = Traverse.chainRoute(cast, v(0, ROOT, 0), {
		candidate("far", 0, -20, true),
		candidate("untagged", 0, -3, false),
		candidate("near", 5, 0, true),
	})
	expect.equal(#route, 2)
	expect.equal(route[1].id, "near")
	expect.equal(route[2].id, "far")
end

cases["chain dash never routes through walls or past hop range"] = function()
	local cast = world.cast({ world.floor(), world.box(-10, 0, -6, 10, 12, -5) })
	local route = Traverse.chainRoute(cast, v(0, ROOT, 0), {
		candidate("behindWall", 0, -10, true),
		candidate("tooFar", L.hopRange + 5, 0, true),
	})
	expect.equal(#route, 0)
end

cases["chain dash visits at most maxHops targets, each once"] = function()
	local cast = world.cast({ world.floor() })
	local list = {}
	for i = 1, 6 do
		table.insert(list, candidate(`t{i}`, i * 4, 0, true))
	end
	local route = Traverse.chainRoute(cast, v(0, ROOT, 0), list)
	expect.equal(#route, L.maxHops)
	local seen = {}
	for _, stop in route do
		expect.truthy(not seen[stop.id], "no target twice")
		seen[stop.id] = true
	end
end

-- ───────── Ferrovane: plate path and plate wall ─────────

cases["plate surf goes the full validated distance on open ground"] = function()
	local cast = world.cast({ world.floor() })
	local finish, distance = Traverse.platePath(cast, v(0, ROOT, 0), v(0, 0, -1), 18)
	expect.truthy(near(distance, 18), `surfed {distance}`)
	expect.truthy(near(finish.z, -18) and near(finish.y, ROOT), "ends on the path")
end

cases["plate surf is capped and stops at walls"] = function()
	local open = world.cast({ world.floor() })
	local _, capped = Traverse.platePath(open, v(0, ROOT, 0), v(0, 0, -1), 500)
	expect.truthy(capped <= L.plateMax + 1e-6, "range cap")
	local walled = world.cast({ world.floor(), world.box(-10, 0, -11, 10, 12, -10) })
	local finish, distance = Traverse.platePath(walled, v(0, ROOT, 0), v(0, 0, -1), 25)
	expect.truthy(distance <= 10 - L.clearance + 1e-3, `stopped at {distance}`)
	expect.truthy(finish.z > -10, "never passes the wall")
end

cases["plate surf never carries anyone off a ledge"] = function()
	-- The floor ends at z = -7 (the floor box spans z <= -7 .. 100 when flipped: use a box from -7 to 100).
	local cast = world.cast({ world.box(-100, -2, -7, 100, 0, 100) })
	local finish, distance = Traverse.platePath(cast, v(0, ROOT, 0), v(0, 0, -1), 25)
	expect.truthy(distance <= 7, `stopped at {distance} before the drop`)
	expect.truthy(finish.z >= -7, "still over ground")
end

cases["plate surf rejects NaN and zero aim"] = function()
	local cast = world.cast({ world.floor() })
	local _, a = Traverse.platePath(cast, v(0, ROOT, 0), v(0 / 0, 0, 1), 20)
	local _, b = Traverse.platePath(cast, v(0, ROOT, 0), v(0, 0, 0), 20)
	expect.equal(a, 0)
	expect.equal(b, 0)
end

cases["plate wall stands on the ground and never inside a wall"] = function()
	local open = world.cast({ world.floor() })
	local spot = Traverse.wallSpot(open, v(0, ROOT, 0), v(0, 0, -1), 6)
	assert(spot, "open ground: a wall spot")
	expect.truthy(near(spot.y, 0) and near(spot.z, -6), "on the floor 6 studs ahead")
	local tight = world.cast({ world.floor(), world.box(-10, 0, -2, 10, 12, -1) })
	expect.equal(Traverse.wallSpot(tight, v(0, ROOT, 0), v(0, 0, -1), 6), nil, "no room against a wall")
	local void = world.cast({})
	expect.equal(Traverse.wallSpot(void, v(0, ROOT, 0), v(0, 0, -1), 6), nil, "no floor")
end

-- ───────── Skipstep (id Hopscotch): blink destinations ─────────

cases["blink lands on the floor at the requested spot"] = function()
	local cast = world.cast({ world.floor() })
	local spot = Traverse.blink(cast, v(0, ROOT, 0), v(0, ROOT, -10))
	assert(spot, "a clear blink")
	expect.truthy(near(spot.z, -10) and near(spot.y, ROOT), "ground-snapped root height")
end

cases["blink never passes through walls"] = function()
	local cast = world.cast({ world.floor(), world.box(-10, 0, -6, 10, 30, -5) })
	local spot = Traverse.blink(cast, v(0, ROOT, 0), v(0, ROOT, -12))
	assert(spot, "stops short instead")
	expect.truthy(spot.z > -5, `landed at z {spot.z}, wall at -5`)
end

cases["blink range is capped"] = function()
	local cast = world.cast({ world.floor() })
	local spot = Traverse.blink(cast, v(0, ROOT, 0), v(0, ROOT, -500))
	assert(spot)
	expect.truthy(math.abs(spot.z) <= L.blinkRange + 1e-3, `blinked {math.abs(spot.z)} studs`)
end

cases["blink snaps down to the ground and refuses the void"] = function()
	local cast = world.cast({ world.floor() })
	local spot = Traverse.blink(cast, v(0, ROOT, 0), v(0, ROOT + 8, -10))
	assert(spot, "a high target snaps down")
	expect.truthy(near(spot.y, ROOT), `snapped to {spot.y}`)
	local ledge = world.cast({ world.box(-100, -2, -4, 100, 0, 100) })
	expect.equal(Traverse.blink(ledge, v(0, ROOT, 0), v(0, ROOT, -15)), nil, "no floor there: no blink")
end

cases["blink can't go under the floor or use NaN"] = function()
	local cast = world.cast({ world.floor() })
	local under = Traverse.blink(cast, v(0, ROOT, 0), v(0, -20, -10))
	expect.truthy(under == nil or under.y >= 0, "never below the floor")
	expect.equal(Traverse.blink(cast, v(0, ROOT, 0), v(0 / 0, ROOT, -10)), nil)
	expect.equal(Traverse.blink(cast, v(0, ROOT, 0), v(0, ROOT, 0)), nil, "zero distance")
end

cases["behind() puts the landing spot on the far side of the target"] = function()
	local p = Traverse.behind(v(0, ROOT, -10), v(0, 0, 1), 2.5) -- target faces +z (towards us)
	expect.truthy(near(p.z, -12.5), `behind at {p.z}`)
end

return cases
