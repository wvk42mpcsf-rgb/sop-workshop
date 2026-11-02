-- R110/R111 (Claude's re-check of fc0ffef). The jump allowance is one real jump arc x JumpTolerance (1.1) plus
-- JumpSlack (2 studs): ~9 studs, not the ~12.6 (about 2x a real jump) it was. The arc is re-based from the
-- FLOOR under a legal sample (hit height + stand height), never from a root already partway up a jump, so
-- samples taken low in a jump can't farm a fresh arc. And every fighter's Humanoid is put in JumpPower mode
-- (UseJumpPower = true), so the stunned JumpPower = 0 really stops jumps. The must-fail cases failed on 9987049.
local Boot = require("./harness/Boot")
local fs = require("@lune/fs")
local serde = require("@lune/serde")
local CFrame = require("@lune/roblox").CFrame

local v = Boot.v
local FORWARD = v(0, 0, -1)
local GRAVITY = 196.2
local JUMP = 50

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

local function setup(world, at: any?, build: ((any) -> ())?)
	local s = Boot.server(world)
	if build then
		build(world)
	end
	local player, fighter = Boot.player(s, "Ava", 1001, nil, at or v(0, 3, 0), FORWARD)
	world.advance(1)
	return s, player, fighter
end

-- Height of a jump from `fromY` that started at `start`, at time t.
local function jumpY(start: number, fromY: number, t: number): number
	local dt = math.max(0, t - start)
	return fromY + JUMP * dt - GRAVITY / 2 * dt * dt
end

-- ───────── must-fail (each failed on 9987049) ─────────

cases["jump: a client teleporting onto a 10-stud ledge in one sample is refused"] = function(world)
	local _, _, ava = setup(world, nil, function(w)
		w.part(v(8, 10, 8), v(0, 5, -8), "Ledge10") -- top at y = 10, from z = -4 to -12
	end)
	local highest = fly(world, ava, function()
		return v(0, 13, -6)
	end, 0.8)
	assert(highest < 8, `the guard accepted a 10-stud super jump onto the ledge (y = {highest})`)
end

cases["jump: an over-height jump (11 studs up in open air) is refused"] = function(world)
	local _, _, ava = setup(world)
	local start = world.now
	local highest = fly(world, ava, function(t)
		return v(0, math.min(14, 3 + 60 * (t - start)), 0)
	end, 0.8)
	assert(highest < 13, `the guard accepted an 11-stud jump (y = {highest}); a real jump peaks ~6.4 up`)
end

cases["jump: mid-jump re-base farming (a sample 1.4 studs up, then a full allowance on top) is refused"] = function(
	world
)
	local _, _, ava = setup(world)
	-- Hover just 1.4 studs up (the floor is still inside the ground probe) through a few samples...
	fly(world, ava, function()
		return v(0, 4.4, 0)
	end, 0.6)
	-- ...then claim a full jump arc from there.
	local start = world.now
	local highest = fly(world, ava, function(t)
		return v(0, math.min(12.9, 4.4 + 60 * (t - start)), 0)
	end, 0.8)
	-- From the floor the allowance tops out at 3 + 6.37 x 1.1 + 2 = 12.0; re-based from 4.4 it was 13.4.
	assert(highest < 12.5, `the guard accepted a re-based jump to y = {highest}`)
end

cases["jump: every fighter's Humanoid uses JumpPower, and a stunned fighter's JumpPower is 0"] = function(world)
	local s, _, ava = setup(world)
	local dummy = Boot.dummy(s, "Stone", v(0, 3, -6), v(0, 0, 1))
	for _, fighter in { ava, dummy } do
		assert(fighter.humanoid.UseJumpPower == true, `{fighter.model.Name}: UseJumpPower not set (JumpHeight mode)`)
		assert(fighter.humanoid.JumpPower == JUMP, `{fighter.model.Name}: JumpPower {fighter.humanoid.JumpPower}`)
	end
	s.CombatService.applyHit(
		dummy,
		ava,
		{ at = 0, damage = 1, stun = 0.8 },
		{ id = "Test.Stun", name = "Stun", kind = "Melee", hint = "", duration = 0.1, cooldown = 0 } :: any,
		dummy.root.Position,
		false
	)
	world.advance(0.1)
	assert(ava.humanoid.UseJumpPower == true, "UseJumpPower stays on")
	assert(ava.humanoid.JumpPower == 0, `a stunned fighter can still jump (JumpPower {ava.humanoid.JumpPower})`)
	world.advance(1.5)
	assert(ava.humanoid.JumpPower == JUMP, "JumpPower comes back after the stun")
	-- New characters default to JumpPower mode too (StarterPlayer.CharacterUseJumpPower).
	local project = serde.decode("json", fs.readFile("default.project.json"))
	assert(project.tree.StarterPlayer["$properties"].CharacterUseJumpPower == true, "CharacterUseJumpPower not set")
end

-- ───────── controls (pass before and after) ─────────

cases["jump (control): a legit running jump onto a 5-stud ledge is never struck"] = function(world)
	local _, _, ava = setup(world, nil, function(w)
		w.part(v(8, 5, 20), v(0, 2.5, -14), "Ledge5") -- top at y = 5, from z = -4 to -24
	end)
	local start = world.now
	local highest, strikes = fly(world, ava, function(t)
		local z = -16 * (t - start)
		local y = jumpY(start, 3, t)
		local floor = if z <= -4 then 8 else 3
		local falling = t - start > JUMP / GRAVITY
		return v(0, if falling then math.max(y, floor) else math.max(y, 3), z)
	end, 1)
	assert(strikes == 0, `a legit jump onto a 5-stud ledge took {strikes} strike(s)`)
	assert(highest > 7.5 and math.abs(ava.lastLegal.Y - 8) < 0.5, `ended at y = {ava.lastLegal.Y}`)
end

cases["jump (control): walking off a 10-stud ledge and falling is never struck"] = function(world)
	local _, _, ava = setup(world, v(0, 13, 0), function(w)
		w.part(v(8, 10, 8), v(0, 5, 0), "Ledge10") -- top at y = 10, from z = 4 to -4
	end)
	local start = world.now
	local _, strikes = fly(world, ava, function(t)
		local dt = t - start
		local z = -16 * dt
		local edge = 4 / 16 -- off the edge at z = -4
		local fall = math.max(0, dt - edge)
		return v(0, math.max(3, 13 - GRAVITY / 2 * fall * fall), z)
	end, 1.2)
	assert(strikes == 0, `walking off a ledge took {strikes} strike(s)`)
	assert(math.abs(ava.lastLegal.Y - 3) < 0.5, `landed at y = {ava.lastLegal.Y}`)
end

cases["jump (control): a legit jump reaches its full height without a strike"] = function(world)
	local _, _, ava = setup(world)
	local start = world.now
	local highest, strikes = fly(world, ava, function(t)
		return v(0, math.max(3, jumpY(start, 3, t)), 0)
	end, 0.7)
	assert(strikes == 0, `a legit jump took {strikes} strike(s)`)
	assert(highest > 8, `the jump was accepted only up to y = {highest}`)
end

return cases
