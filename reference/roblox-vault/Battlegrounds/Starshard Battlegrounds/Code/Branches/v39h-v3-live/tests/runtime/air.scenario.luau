-- R100/R101 (Claude's re-check of 53ff7ac). Rising is measured as ONE jump arc from where the fighter last
-- stood on ground (the guard probes down from each legal sample), not a fresh arc per 0.25 s sample, so a
-- steady climb in open air (a fly hack) never passes. Upward grants are ballistic launches (their speed's arc
-- under gravity, plus the short drive), and grace adds time only. The first two cases failed on 53ff7ac.
local Boot = require("./harness/Boot")
local Motion = require("./harness/Motion")
local CFrame = require("@lune/roblox").CFrame

local v = Boot.v
local FORWARD = v(0, 0, -1)
local GRAVITY = 196.2

local cases = {}

local function place(fighter, position)
	fighter.model:PivotTo(CFrame.lookAt(position, position + FORWARD))
end

-- Re-asserts a root position (a function of time) every frame; reports the highest accepted lastLegal and the
-- most strikes seen.
local function fly(world, fighter, path: (number) -> any, seconds: number)
	local highest, strikes = -math.huge, 0
	for _ = 1, math.floor(seconds * 60 + 0.5) do
		place(fighter, path(world.now))
		world.advance(1 / 60)
		highest = math.max(highest, fighter.lastLegal.Y)
		strikes = math.max(strikes, fighter.strikes)
	end
	return highest, strikes
end

local function setup(world)
	local s = Boot.server(world)
	local player, fighter = Boot.player(s, "Ava", 1001, nil, v(0, 3, 0), FORWARD)
	world.advance(1)
	return s, player, fighter
end

local function jumpArc(start: number, fromY: number)
	return function(t: number)
		local dt = t - start
		return v(0, math.max(fromY, fromY + 50 * dt - GRAVITY / 2 * dt * dt), 0)
	end
end

-- ───────── must-fail (each failed on 53ff7ac) ─────────

cases["air: a steady climb in open air (40 studs/s for 2 s) is never accepted"] = function(world)
	local _, _, ava = setup(world)
	local start = world.now
	local highest = fly(world, ava, function(t)
		return v(0, 3 + 40 * (t - start), 0)
	end, 2)
	assert(highest < 14, `the guard accepted a climb to y = {highest}`)
end

cases["air: a 20-stud spoofed rise during a finisher launch (lift 18) is refused"] = function(world)
	local s, _, ava = setup(world)
	local source = Boot.dummy(s, "Stone", v(0, 3, -6), v(0, 0, 1))
	s.CombatService.applyHit(
		source,
		ava,
		{ at = 0, damage = 1, stun = 0.6, lift = 18, ragdoll = 0.75 },
		{ id = "Test.Finisher", name = "Finisher", kind = "Melee", hint = "", duration = 0.1, cooldown = 0 } :: any,
		v(0, 3, -6),
		false
	)
	-- Rise 10 studs per sample (40 studs/s) to 20 studs up, then hold it through the ragdoll and grace.
	local start = world.now
	local highest = fly(world, ava, function(t)
		return v(0, math.min(23, 3 + 40 * (t - start)), 0)
	end, 1.4)
	local trusted = s.Fighter.trustedPosition(ava, world.now)
	assert(highest < 12, `the guard accepted a launched victim at y = {highest}`)
	assert(trusted.Y < 12, `the trusted position sat at y = {trusted.Y}`)
end

-- ───────── controls (pass before and after) ─────────

cases["air (control): jump, land, jump again is never struck"] = function(world)
	local _, _, ava = setup(world)
	local start = world.now
	local first = jumpArc(start, 3)
	local second = jumpArc(start + 0.7, 3)
	local highest, strikes = fly(world, ava, function(t)
		return if t < start + 0.7 then first(t) else second(t)
	end, 1.4)
	assert(strikes == 0, `a legit double jump took {strikes} strike(s)`)
	assert(highest > 6, `the jumps were accepted only up to y = {highest}`)
end

cases["air (control): walking up a staircase (1 stud per step) is never struck"] = function(world)
	local s = Boot.server(world)
	for step = 1, 16 do
		-- Steps from z = -2 on, each 1 deep and 1 higher (a 45 degree stair), 8 wide.
		world.part(v(8, step, 1), v(0, step / 2, -1.5 - step), `Step{step}`)
	end
	local _, ava = Boot.player(s, "Ava", 1001, nil, v(0, 3, 0), FORWARD)
	world.advance(1)
	local start = world.now
	local highest, strikes = fly(world, ava, function(t)
		local z = -14 * (t - start) -- 14 studs/s up the stair, standing on each step
		local stepIndex = math.clamp(math.floor(-z - 1.5 + 0.5), 0, 16)
		return v(0, 3 + stepIndex, z)
	end, 1.2)
	assert(strikes == 0, `walking up stairs took {strikes} strike(s)`)
	assert(highest > 12, `the climb was accepted only up to y = {highest}`)
end

cases["air (control): a launch (lift 80) arc is accepted all the way up"] = function(world)
	local s, player, ava = setup(world)
	local source = Boot.dummy(s, "Stone", v(0, 3, -6), v(0, 0, 1))
	s.CombatService.applyHit(
		source,
		ava,
		{ at = 0, damage = 1, stun = 0, lift = 80 },
		{ id = "Test.Launch", name = "Launch", kind = "Melee", hint = "", duration = 0.1, cooldown = 0 } :: any,
		v(0, 3, -6),
		false
	)
	local vy = world.sentOf("Knockback", player)[1].Velocity.Y
	local start = world.now
	local highest, strikes = fly(world, ava, function(t)
		local dt = t - start
		return v(0, math.max(3, 3 + vy * dt - GRAVITY / 2 * dt * dt), 0)
	end, 0.9)
	assert(strikes == 0, `a legit launch took {strikes} strike(s)`)
	assert(highest > 15, `the launch was accepted only up to y = {highest}`)
end

cases["air (control): Talonix wall-run and vault are never struck"] = function(world)
	local s = Boot.server(world)
	world.part(v(1, 14, 70), v(3, 7, -25), "SideWall")
	local ava, talonix = Boot.player(s, "Ava", 1001, "Talonix", v(0, 3, 0), FORWARD)
	Motion.install(world)
	Boot.useMove(s, ava, Boot.slotOf(s, talonix, "Talonix.Wallrun"), FORWARD)
	local strikes = 0
	for _ = 1, 150 do
		world.advance(1 / 60)
		strikes = math.max(strikes, talonix.strikes)
	end
	assert(strikes == 0, `a legit wall-run and vault took {strikes} strike(s)`)
	assert(talonix.root.Position.Z < -12, "the run went nowhere")
end

cases["air (control): Ember jumps, Flare Hovers at the jump's peak, and holds that altitude"] = function(world)
	local s = Boot.server(world)
	local player, ember = Boot.player(s, "Ava", 1001, "Ember", v(0, 3, 0), FORWARD)
	world.advance(1)
	local start = world.now
	local jump = jumpArc(start, 3)
	local highest, strikes = fly(world, ember, jump, 0.25)
	local peak = ember.root.Position.Y
	Boot.useMove(s, player, Boot.slotOf(s, ember, "Ember.FlareHover"), FORWARD)
	local lunge = world.sentOf("Lunge", player)
	assert(#lunge >= 1, "Flare Hover sent its lunge")
	local vy = lunge[#lunge].Velocity.Y
	local liftAt = world.now
	local top, more = fly(world, ember, function(t)
		local dt = t - liftAt
		if dt < 0.25 then
			return v(0, peak + vy * dt, 0)
		end
		local after = math.min(dt - 0.25, vy / GRAVITY)
		return v(0, peak + vy * 0.25 + vy * after - GRAVITY / 2 * after * after, 0)
	end, 2)
	highest, strikes = math.max(highest, top), math.max(strikes, more)
	assert(strikes == 0, `a legit jump + hover took {strikes} strike(s)`)
	assert(highest > peak + 8, `the hover was accepted only up to y = {highest}`)
end

return cases
