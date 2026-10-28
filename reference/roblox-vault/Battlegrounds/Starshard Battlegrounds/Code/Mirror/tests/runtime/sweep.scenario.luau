-- R076: rush-path hit sweeps (Hitboxes) are bounded by the server's own view of the fighter. The sweep starts
-- at the fighter's trusted position at move start (the root only if the movement guard could have allowed it,
-- else the last legal sample), ends no farther than the move's `rush` plus a small tolerance, stops at the
-- first wall on the way, still needs line of sight to each victim, and (R085) never reaches a floor above or below.
local World = require("./harness/World")
local Boot = require("./harness/Boot")
local Motion = require("./harness/Motion")
local CFrame = require("@lune/roblox").CFrame

local v = Boot.v
local FORWARD = v(0, 0, -1)
local BACK = v(0, 0, 1)
local FERROVANE = "src/server/Heroes/Ferrovane.luau"

local cases = {}

-- A behavior that asks ctx.rushTo for a path the server must not trust as-is (a stand-in for a buggy or
-- future behavior module): Surf Plate rushes to `distance` studs ahead along the aim, ignoring the map.
local function rushAhead(distance: number)
	return function(real: any)
		local copy = table.clone(real)
		copy.moves = table.clone(real.moves)
		copy.moves["Ferrovane.SurfPlate"] = {
			onStart = function(ctx, fighter, move)
				ctx.rushTo(fighter, move, fighter.root.Position + fighter.aim * distance)
				return true
			end,
		}
		return copy
	end
end

local function shieldCharge(s, player, fighter)
	Boot.useMove(s, player, Boot.slotOf(s, fighter, "Shield.ShieldCharge"), FORWARD)
	s.world.advance(0.6)
end

cases["rush sweep (control): a legit Shield Charge hits a dummy on its path"] = function(world)
	local s = Boot.server(world)
	local ava, shield = Boot.player(s, "Ava", 1001, "Shield", v(0, 3, 0), FORWARD)
	Motion.install(world)
	local dummy = Boot.dummy(s, "Stone", v(0, 3, -12), BACK)
	shieldCharge(s, ava, shield)
	assert(#Boot.hitsOn(s, dummy) == 1, "the charge missed a dummy 12 studs down its path")
end

cases["rush sweep (control): a legit Surf Plate (ctx.rushTo) hits a dummy on its path"] = function(world)
	local s = Boot.server(world)
	local ava, ferro = Boot.player(s, "Ava", 1001, "Ferrovane", v(0, 3, 0), FORWARD)
	local dummy = Boot.dummy(s, "Stone", v(0, 3, -12), BACK)
	Boot.useMove(s, ava, Boot.slotOf(s, ferro, "Ferrovane.SurfPlate"), FORWARD)
	world.advance(0.5)
	assert(#Boot.hitsOn(s, dummy) == 1, "the surf missed a dummy 12 studs down its path")
end

cases["rush sweep: a spoofed start (teleport right before the move) is not trusted"] = function(world)
	local s = Boot.server(world)
	local ava, shield = Boot.player(s, "Ava", 1001, "Shield", v(0, 3, 0), FORWARD)
	Motion.install(world)
	local dummy = Boot.dummy(s, "Stone", v(0, 3, -40), BACK)
	world.advance(1) -- the movement guard has sampled Ava standing at the origin
	-- The exploiting client teleports 30 studs forward and charges in the same frame, before the guard's
	-- next sample: the server must sweep from where Ava could legally be, not from the claimed spot.
	shield.model:PivotTo(CFrame.lookAt(v(0, 3, -30), v(0, 3, -31)))
	shieldCharge(s, ava, shield)
	assert(#Boot.hitsOn(s, dummy) == 0, "a teleported start let the charge hit a dummy 40 studs away")
end

cases["rush sweep: a stale start (lagging client far from its last legal spot) is not trusted"] = function(world)
	local s = Boot.server(world)
	local ava, shield = Boot.player(s, "Ava", 1001, "Shield", v(0, 3, 0), FORWARD)
	local dummy = Boot.dummy(s, "Stone", v(0, 3, 25), BACK)
	world.advance(1)
	-- The client's replicated root jumps 25 studs back (a stale/rubber-banded position) with the dummy right
	-- in front of it; the guard last saw Ava at the origin facing away from the dummy.
	shield.model:PivotTo(CFrame.lookAt(v(0, 3, 37), v(0, 3, 36)))
	shieldCharge(s, ava, shield)
	assert(#Boot.hitsOn(s, dummy) == 0, "the charge swept from a position the server never accepted")
end

cases["rush sweep: an end beyond the move's max travel is clamped"] = function()
	local world = World.new({ patch = { [FERROVANE] = rushAhead(60) } })
	local s = Boot.server(world)
	local ava, ferro = Boot.player(s, "Ava", 1001, "Ferrovane", v(0, 3, 0), FORWARD)
	local far = Boot.dummy(s, "Stone", v(0, 3, -50), BACK)
	local near = Boot.dummy(s, "Prism", v(0, 3, -10), BACK)
	Boot.useMove(s, ava, Boot.slotOf(s, ferro, "Ferrovane.SurfPlate"), FORWARD)
	world.advance(0.5)
	assert(#Boot.hitsOn(s, near) == 1, "the in-range dummy should still be hit")
	assert(#Boot.hitsOn(s, far) == 0, "a 60-stud sweep hit a dummy 50 studs away (Surf Plate rush is 18)")
	world.assertClean("end beyond max travel")
end

cases["rush sweep: never through a wall (the path stops at the first wall)"] = function()
	local world = World.new({ patch = { [FERROVANE] = rushAhead(18) } })
	local s = Boot.server(world)
	local ava, ferro = Boot.player(s, "Ava", 1001, "Ferrovane", v(0, 3, 0), FORWARD)
	world.part(v(2, 12, 1), v(0, 6, -4.5), "Pillar") -- a pillar straight ahead: x -1..1, z -4..-5
	-- Off to the side behind the pillar: in clear sight of the start, but only reachable by rushing through it.
	local dummy = Boot.dummy(s, "Stone", v(5, 3, -12), BACK)
	Boot.useMove(s, ava, Boot.slotOf(s, ferro, "Ferrovane.SurfPlate"), FORWARD)
	world.advance(0.5)
	assert(#Boot.hitsOn(s, dummy) == 0, "the sweep went through the pillar")
	world.assertClean("through a wall")
end

-- R085 vertical limit: a wide rush (Comet Dive: 12 x 8 box, sweep width 6) must not reach a floor above or
-- below its path. Dummies float with no floor parts so only the vertical limit (not line of sight) decides.
local function cometDive(world, dummyY: number)
	local s = Boot.server(world, { floor = false })
	local ava, ember = Boot.player(s, "Ava", 1001, "Ember", v(0, 3, 0), FORWARD)
	local dummy = Boot.dummy(s, "Stone", v(0, dummyY, -4), BACK)
	Boot.useMove(s, ava, Boot.slotOf(s, ember, "Ember.CometDive"), FORWARD)
	world.advance(0.8)
	return #Boot.hitsOn(s, dummy)
end

cases["rush sweep (control): a same-floor target on a wide rush is hit"] = function(world)
	assert(cometDive(world, 3) == 1, "Comet Dive missed a dummy on its own floor")
end

cases["rush sweep: a target on the floor above (8 studs up) is not hit"] = function(world)
	assert(cometDive(world, 11) == 0, "Comet Dive hit a dummy 8 studs above its path")
end

cases["rush sweep: a target on the floor below (8 studs down) is not hit"] = function(world)
	assert(cometDive(world, -5) == 0, "Comet Dive hit a dummy 8 studs below its path")
end

return cases
