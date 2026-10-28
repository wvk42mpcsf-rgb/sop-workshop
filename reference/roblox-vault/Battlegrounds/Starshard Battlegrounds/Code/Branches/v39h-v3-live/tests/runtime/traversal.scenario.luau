-- R065-R067 (Lead Dev's Codex exploit review of ced58e3): server-sent movement must never put anyone inside or
-- through map geometry or off the map. harness/Motion plays the owning client: it follows every Net.Lunge
-- exactly (no collision while the lunge lasts, the worst case for a max-force mover), then lets momentum and
-- gravity finish the jump. `clips` lists every frame a commanded motion put the body inside or through a part.
local Boot = require("./harness/Boot")
local Motion = require("./harness/Motion")

local v = Boot.v
local FORWARD = v(0, 0, -1)

local cases = {}

local function describe(clips): string
	local parts = {}
	for index, clip in clips do
		if index > 4 then
			break
		end
		table.insert(parts, `{clip.part} at y{clip.offset} {clip.position}`)
	end
	return table.concat(parts, "; ")
end

-- Talonix at the origin facing -z, a map built by `build`, then one Wallrun press and `seconds` of play.
local function wallRun(world, build: (any) -> (), options: { floor: boolean? }?, seconds: number?)
	local s = Boot.server(world, options)
	build(world)
	local ava, talonix = Boot.player(s, "Ava", 1001, "Talonix", v(0, 3, 0), FORWARD)
	local motion = Motion.install(world)
	Boot.useMove(s, ava, Boot.slotOf(s, talonix, "Talonix.Wallrun"), FORWARD)
	world.advance(seconds or 2.5)
	return s, talonix, motion
end

local function sideWall(world, fromZ: number, toZ: number)
	-- The wall to Talonix's right: x = 2.5..3.5, from z = fromZ down to z = toZ, 14 tall.
	world.part(v(1, 14, fromZ - toZ), v(3, 7, (fromZ + toZ) / 2), "SideWall")
end

cases["Talonix wall-run (control): runs along an open wall, vaults, lands on the floor"] = function(world)
	local _, talonix, motion = wallRun(world, function(w)
		sideWall(w, 10, -60)
	end)
	assert(#motion.lunges >= 2, `run + vault lunges, got {#motion.lunges}`)
	local run = motion.lunges[1]
	assert((run.velocity * run.duration).Magnitude >= 12, "the run covers real distance")
	assert(#motion.clips == 0, `clipped: {describe(motion.clips)}`)
	local at = talonix.root.Position
	assert(math.abs(at.Y - 3) < 0.05, `landed on the floor (y = {at.Y})`)
	assert(at.Z < -12, `moved along the wall (z = {at.Z})`)
end

cases["Talonix vault: a wall just past the run end is never clipped through"] = function(world)
	local _, talonix, motion = wallRun(world, function(w)
		sideWall(w, 10, -60)
		w.part(v(30, 14, 1), v(0, 7, -20.5), "WallAhead") -- face at z = -20
	end)
	assert(#motion.clips == 0, `clipped: {describe(motion.clips)}`)
	assert(talonix.root.Position.Z > -20 + 0.5, `ended past the wall face (z = {talonix.root.Position.Z})`)
end

cases["Talonix wall-run: a low ceiling is never clipped (run rise or vault)"] = function(world)
	local _, talonix, motion = wallRun(world, function(w)
		sideWall(w, 10, -60)
		w.part(v(40, 1, 80), v(0, 7.9, -20), "Ceiling") -- underside at y = 7.4: 1.7 studs over the head
	end)
	assert(#motion.clips == 0, `clipped: {describe(motion.clips)}`)
	assert(motion.maxY + 2.2 < 7.4, `head reached y = {motion.maxY + 2.2}`)
	assert(math.abs(talonix.root.Position.Y - 3) < 0.05, "back on the floor")
end

cases["Talonix vault: never launches off the end of a platform"] = function(world)
	local _, talonix, motion = wallRun(world, function(w)
		-- A platform from z = +10 to z = -20 over the void, the wall along its whole right edge.
		w.part(v(40, 2, 30), v(0, -1, -5), "Platform")
		sideWall(w, 10, -20)
	end, { floor = false }, 3)
	assert(#motion.clips == 0, `clipped: {describe(motion.clips)}`)
	local at = talonix.root.Position
	assert(at.Y > 2.9 and at.Z > -20, `left the platform: ended at {at}`)
	assert(not talonix.state.ko, "fell off the map")
end

cases["Talonix wall-run: no departure past the end of a short wall"] = function(world)
	local _, talonix, motion = wallRun(world, function(w)
		sideWall(w, 2, -4) -- only 6 studs of wall, then open floor
	end)
	assert(#motion.lunges >= 1, "the run started")
	local run = motion.lunges[1]
	local runEnd = run.from + run.velocity * run.duration
	assert(runEnd.Z > -4 - 2.01, `the run left the wall: run ends at z = {runEnd.Z} (wall ends at -4)`)
	assert(#motion.clips == 0, `clipped: {describe(motion.clips)}`)
	local _ = talonix
end

-- ───────── Ferrovane: Plate Guard wall vs fighters (R066) ─────────

local function plateWall(world): any?
	local holder = world.workspace:FindFirstChild("CombatWalls")
	return holder and holder:FindFirstChild("PlateWall")
end

-- Does fighter `f`'s body (feet..head column, 1 stud wide) overlap the wall box?
local function overlaps(wall: any, f: any): boolean
	local half = wall.Size / 2
	for _, offset in { -2.5, -1.8, 0, 1.5, 2.6 } do
		local p = wall.CFrame:PointToObjectSpace(f.root.Position + v(0, offset, 0))
		if math.abs(p.X) <= half.X + 1 and math.abs(p.Y) <= half.Y and math.abs(p.Z) <= half.Z + 1 then
			return true
		end
	end
	return false
end

local function plateGuard(world, others: { any })
	local s = Boot.server(world)
	local ava, ferro = Boot.player(s, "Ava", 1001, "Ferrovane", v(0, 3, 0), FORWARD)
	local fighters = { ferro }
	for index, position in others do
		table.insert(fighters, Boot.dummy(s, if index % 2 == 0 then "Prism" else "Stone", position))
	end
	local before = {}
	for _, f in fighters do
		before[f] = f.root.Position
	end
	Boot.useMove(s, ava, Boot.slotOf(s, ferro, "Ferrovane.PlateGuard"), FORWARD)
	world.advance(0.2)
	for _, f in fighters do
		assert((f.root.Position - before[f]).Magnitude < 1e-6, `{f.name} was moved by the wall`)
	end
	return s, ava, ferro, fighters
end

cases["Ferrovane Plate Guard (control): open ground puts the wall 6 studs ahead"] = function(world)
	local _, _, _, fighters = plateGuard(world, {})
	local wall = plateWall(world)
	assert(wall, "a wall was raised")
	assert(math.abs(wall.Position.Z - -6) < 0.6, `wall at z = {wall.Position.Z}`)
	assert(not overlaps(wall, fighters[1]), "not on Ferrovane")
end

cases["Ferrovane Plate Guard: never spawns the wall on top of a fighter"] = function(world)
	local _, _, _, fighters = plateGuard(world, { v(0, 3, -6), v(4, 3, -6.3) })
	local wall = plateWall(world)
	assert(wall, "a wall should still fit (nearer or farther)")
	for _, f in fighters do
		assert(not overlaps(wall, f), `the wall spawned on {f.name}`)
	end
end

cases["Ferrovane Plate Guard: no free spot means no wall, never a trapped fighter"] = function(world)
	local _, ava, ferro, fighters = plateGuard(world, {
		v(0, 3, -3.2),
		v(-4, 3, -4.5),
		v(4, 3, -4.5),
		v(0, 3, -6),
		v(-4, 3, -7.5),
		v(4, 3, -7.5),
		v(0, 3, -9),
	})
	local wall = plateWall(world)
	if wall then
		for _, f in fighters do
			assert(not overlaps(wall, f), `the wall spawned on {f.name}`)
		end
	else
		local notices = world.sentOf("Notice", ava)
		assert(#notices >= 1, "told there is no room for the wall")
	end
	assert(ferro.state.statuses.Shield, "the plate shield still applies")
end

return cases
