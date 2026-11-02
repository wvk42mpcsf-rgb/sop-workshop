-- R105/R106 (follow-up to fc0ffef): a victim launched off the ground (the M1 Launcher: lift 58, stun 0.9, no
-- ragdoll) who spoofs straight up to the top of the launch arc right away. In fc0ffef the jump arc was already
-- cleared at the launch (`launched`), but the launch grant's WHOLE ballistic rise (~17 studs with tolerance)
-- counted from the first frame, while the real body rises ~5.8 studs in 0.1 s. So for ~0.2 s the trusted
-- position could sit up to ~12 studs above the real arc: a ground follow-up that should land was dodged. A
-- launch's rise now counts only as fast as its real arc gets there (`MoveGuard.availableRise`). The two
-- must-fail cases failed on fc0ffef; the controls pass before and after.
local Boot = require("./harness/Boot")
local CFrame = require("@lune/roblox").CFrame

local v = Boot.v
local FORWARD = v(0, 0, -1)
local GRAVITY = 196.2
local LIFT = 58 -- Common.m1 Launcher
local DRIVE = 0.12 -- Config.Movement.KnockDrive (Controllers/Motion drives a knock for 0.12 s)

local cases = {}

-- Height of a launched root `dt` after the launch: driven at LIFT for DRIVE, then ballistic, never below the floor.
local function arc(dt: number): number
	local driven = math.min(dt, DRIVE)
	local free = math.max(0, dt - DRIVE)
	return math.max(3, 3 + LIFT * driven + LIFT * free - GRAVITY / 2 * free * free)
end

local function launch(s, fighter)
	local source = Boot.dummy(s, "Stone", v(30, 3, 30), FORWARD)
	s.CombatService.applyHit(
		source,
		fighter,
		{ at = 0, damage = 4, stun = 0.9, lift = LIFT },
		{ id = "Test.Launcher", name = "Launcher", kind = "Melee", hint = "", duration = 0.1, cooldown = 0 } :: any,
		fighter.root.Position,
		false
	)
end

-- Ava (victim) at the origin, Ben (attacker) 3.5 studs behind her on the ground, facing her. Ben presses M1
-- so it resolves `delta` s after Ava is launched; Ava's client holds `height(dt)` every frame. Returns how many
-- hits landed on Ava after the launch and the most the trusted position exceeded the real arc.
local function followUp(world, delta: number, height: (number) -> number)
	local s = Boot.server(world)
	local _, ava = Boot.player(s, "Ava", 1001, nil, v(0, 3, 0), FORWARD)
	local ben = Boot.player(s, "Ben", 1002, nil, v(0, 3, 3.5), FORWARD)
	world.advance(1)
	local m1At = 0.12 -- Common.m1 hit 1 `at` (pace 1)
	local start = world.now
	local launchAt = start + math.max(0, m1At - delta)
	local pressAt = start + math.max(0, delta - m1At)
	local launchedAt, pressed = nil, false
	local ahead = 0
	for _ = 1, 45 do
		if not pressed and world.now >= pressAt - 1e-6 then
			Boot.useMove(s, ben, 0, FORWARD)
			pressed = true
		end
		if not launchedAt and world.now >= launchAt - 1e-6 then
			launch(s, ava)
			launchedAt = world.now
		end
		local y = if launchedAt then height(world.now - launchedAt) else 3
		ava.model:PivotTo(CFrame.lookAt(v(0, y, 0), v(0, y, -1)))
		world.advance(1 / 60)
		-- Measured over the rise (the 0.35 s trust window after the launch). Holding the peak afterwards is the
		-- separate peak-hold issue noted in Collab (R107), not this case.
		if launchedAt and world.now - launchedAt <= 0.35 then
			ahead = math.max(ahead, s.Fighter.trustedPosition(ava, world.now).Y - arc(world.now - launchedAt))
		end
	end
	assert(launchedAt, "launched")
	return #Boot.hitsOn(s, ava, launchedAt + 1e-3), ahead
end

-- ───────── must-fail (each failed on fc0ffef) ─────────

cases["launch: a victim spoofing to the launch peak still takes a ground follow-up 0.06 s later"] = function(world)
	local hits = followUp(world, 0.06, function()
		return 3 + 15
	end)
	assert(hits >= 1, "a launched victim dodged a ground M1 by spoofing to the top of the launch arc")
end

cases["launch: the trusted position never runs ahead of the real launch arc"] = function(world)
	local _, ahead = followUp(world, 0.3, function()
		return 3 + 15
	end)
	-- 2-stud trust slack plus the 1.1 grant tolerance on the rise so far; never the whole arc at once.
	assert(ahead < 4, `the trusted position ran {ahead} studs above the real arc`)
end

-- ───────── controls (pass before and after) ─────────

cases["launch (control): a legit launched victim takes a ground follow-up while still low"] = function(world)
	local hits, ahead = followUp(world, 0.06, arc)
	assert(hits >= 1, "a legit launched victim was not hit while still in reach")
	assert(ahead < 1, `the trusted position left the real arc by {ahead} studs`)
end

cases["launch (control): a legit launched victim high in the air is out of a ground M1's reach"] = function(world)
	local hits = followUp(world, 0.3, arc)
	assert(hits == 0, "a ground M1 reached a victim already ~17 studs up")
end

cases["launch (control): an air combo (attacker launched with the victim) still lands"] = function(world)
	local s = Boot.server(world)
	local _, ava = Boot.player(s, "Ava", 1001, nil, v(0, 3, 0), FORWARD)
	local ben, benFighter = Boot.player(s, "Ben", 1002, nil, v(0, 3, 3.5), FORWARD)
	world.advance(1)
	launch(s, ava)
	launch(s, benFighter)
	local start = world.now
	local pressed = false
	for _ = 1, 45 do
		local dt = world.now - start
		if not pressed and dt >= 0.2 then
			-- In a real combo the attacker launches himself (no stun); clear the test launch's stun so he can swing.
			benFighter.state.stunUntil = 0
			Boot.useMove(s, ben, 0, FORWARD)
			pressed = true
		end
		local y = arc(dt)
		ava.model:PivotTo(CFrame.lookAt(v(0, y, 0), v(0, y, -1)))
		benFighter.model:PivotTo(CFrame.lookAt(v(0, y, 3.5), v(0, y, 2.5)))
		world.advance(1 / 60)
	end
	assert(#Boot.hitsOn(s, ava, start + 0.2) >= 1, "an air follow-up between two launched fighters missed")
end

return cases
