-- R096/R097 (Claude's re-review of ccfa996). Movement grants are directional displacements: a dash, rush, hop or
-- knockback lets a fighter be along ITS path (plus normal walking in any direction), never anywhere within its
-- speed x time. Grace only lengthens the time window, never the distance. And the victim side is anchored too:
-- a player victim's rewind history, projectile spheres and hero range checks use the trusted position, so a
-- client that keeps teleporting away can't dodge. The first five cases failed on 53ff7ac; the controls pass
-- before and after. (Claude's "spoofed rise during a dash or rush" case is axis.scenario.luau, fixed in 53ff7ac.)
local Boot = require("./harness/Boot")
local Motion = require("./harness/Motion")
local CFrame = require("@lune/roblox").CFrame

local v = Boot.v
local FORWARD = v(0, 0, -1)
local BACK = v(0, 0, 1)

local cases = {}

local function place(fighter, position)
	fighter.model:PivotTo(CFrame.lookAt(position, position + FORWARD))
end

-- The client re-asserts a root position every frame for `seconds` (a fixed spot or a function of time).
local function hold(world, fighter, position: any, seconds: number, each: ((number) -> ())?)
	local frames = math.max(1, math.floor(seconds * 60 + 0.5))
	for _ = 1, frames do
		place(fighter, if type(position) == "function" then position(world.now) else position)
		world.advance(1 / 60)
		if each then
			each(world.now)
		end
	end
end

local function setup(world, heroId: string?, ping: number?)
	local s = Boot.server(world)
	local player, fighter = Boot.player(s, "Ava", 1001, heroId, v(0, 3, 0), FORWARD, ping)
	world.advance(1)
	return s, player, fighter
end

-- ───────── must-fail (each failed on 53ff7ac) ─────────

cases["grant: dash then a 28-stud sidestep can't land the dash strike or an M1 to the side"] = function(world)
	local s, player, ava = setup(world)
	local dummy = Boot.dummy(s, "Stone", v(28, 3, -3), BACK)
	world.client("Dash", player, { Direction = 0, Aim = FORWARD }) -- a front dash: 18 studs along -Z
	local side = v(28, 3, 0)
	hold(world, ava, side, 0.25) -- the dash strike lands at 0.22 s
	Boot.useMove(s, player, 0, FORWARD)
	hold(world, ava, side, 0.4)
	assert(#Boot.hitsOn(s, dummy) == 0, "a sidestep off the dash path let a hit land 28 studs to the side")
end

cases["grant: drifting sideways at 80 studs/s through a dash's grace is never accepted"] = function(world)
	local s, player, ava = setup(world)
	local _ = s
	world.client("Dash", player, { Direction = 0, Aim = FORWARD })
	hold(world, ava, v(0, 3, 0), 0.22)
	local start = world.now
	local farthest = 0
	hold(
		world,
		ava,
		function(t)
			return v(80 * (t - start), 3, 0)
		end,
		0.6,
		function()
			farthest = math.max(farthest, ava.lastLegal.X)
		end
	)
	assert(farthest < 15, `the guard accepted {farthest} studs of sideways drift after a forward dash`)
end

cases["grant: a victim holding a teleport 50 studs away still takes an M1 at their legal spot"] = function(world)
	local s, ava = setup(world)
	local ben, benFighter = Boot.player(s, "Ben", 1002, nil, v(0, 3, -4), BACK)
	world.advance(1)
	local away = v(0, 3, -54)
	hold(world, benFighter, away, 0.1)
	Boot.useMove(s, ava, 0, FORWARD)
	hold(world, benFighter, away, 0.4)
	local _ = ben
	assert(#Boot.hitsOn(s, benFighter) == 1, "a victim dodged an M1 by holding a client teleport")
end

cases["grant: a victim holding a teleport 50 studs away still takes a projectile at their legal spot"] = function(world)
	local s, ava, ember = setup(world, "Ember")
	local _, benFighter = Boot.player(s, "Ben", 1002, nil, v(0, 3, -15), BACK)
	world.advance(1)
	local away = v(50, 3, -15)
	hold(world, benFighter, away, 0.1)
	Boot.useMove(s, ava, Boot.slotOf(s, ember, "Ember.EmberShot"), FORWARD)
	hold(world, benFighter, away, 1.0)
	assert(#Boot.hitsOn(s, benFighter) >= 1, "a victim dodged a projectile by holding a client teleport")
end

cases["grant: a spoofed Talonix hop-2 start can't reach a tagged fighter beyond hop range"] = function(world)
	local s, player, talonix = setup(world, "Talonix")
	local first = Boot.dummy(s, "Stone", v(0, 3, -15), BACK)
	local second = Boot.dummy(s, "Prism", v(0, 3, -35), BACK)
	for _, dummy in { first, second } do
		s.FighterState.addStatus(dummy.state, { kind = "Mark", duration = 4, value = 0 }, world.now)
	end
	Boot.useMove(s, player, Boot.slotOf(s, talonix, "Talonix.ChainDash"), FORWARD)
	-- The route is planned (start -> first -> second). Then the second fighter steps 35 studs to the side, out
	-- of hop range of the first, and the client claims its hop-1 landing right next to them.
	world.advance(1 / 60)
	second.model:PivotTo(CFrame.lookAt(v(35, 3, -15), v(35, 3, -14)))
	hold(world, talonix, v(31, 3, -15), 1.0)
	assert(#Boot.hitsOn(s, second) == 0, "a spoofed hop start reached a tagged fighter out of hop range")
end

-- ───────── controls (pass before and after) ─────────

cases["grant (control): a legit forward dash, then an M1, hits"] = function(world)
	local s, player = setup(world)
	Motion.install(world)
	local dummy = Boot.dummy(s, "Stone", v(0, 3, -23), BACK)
	world.client("Dash", player, { Direction = 0, Aim = FORWARD })
	world.advance(0.3)
	Boot.useMove(s, player, 0, FORWARD)
	world.advance(0.4)
	assert(#Boot.hitsOn(s, dummy) >= 1, "an M1 right after a legit dash missed")
end

cases["grant (control): a legit knockback, then an M1 where Ava landed, hits"] = function(world)
	local s, player, ava = setup(world)
	-- Hit from the front: knocked back along +Z. The owning client slides back as told, then stops.
	local source = Boot.dummy(s, "Prism", v(0, 3, -6), BACK)
	s.CombatService.applyHit(
		source,
		ava,
		{ at = 0, damage = 1, stun = 0, knockback = 60 },
		{ id = "Test.Shove", name = "Shove", kind = "Melee", hint = "", duration = 0.1, cooldown = 0 } :: any,
		v(0, 3, -6),
		false
	)
	local packet = world.sentOf("Knockback", player)[1]
	assert(packet, "no knockback packet")
	local velocity = packet.Velocity
	local start = world.now
	hold(world, ava, function(t)
		local dt = math.min(t - start, 0.3)
		return v(velocity.X * dt, 3, velocity.Z * dt)
	end, 0.35)
	local landed = ava.root.Position
	local dummy = Boot.dummy(s, "Stone", landed + v(0, 0, -4), BACK)
	Boot.useMove(s, player, 0, FORWARD)
	hold(world, ava, landed, 0.4)
	assert(landed.Z > 12, `the knockback only carried Ava to z = {landed.Z}`)
	assert(#Boot.hitsOn(s, dummy) == 1, "an M1 after a legit knockback missed")
end

cases["grant (control): a 150 ms ping forward dash, then an M1, hits"] = function(world)
	local s, player = setup(world, nil, 0.15)
	Motion.install(world)
	local dummy = Boot.dummy(s, "Stone", v(0, 3, -23), BACK)
	world.client("Dash", player, { Direction = 0, Aim = FORWARD })
	world.advance(0.3)
	Boot.useMove(s, player, 0, FORWARD)
	world.advance(0.4)
	assert(#Boot.hitsOn(s, dummy) >= 1, "a lagging dash-then-M1 missed")
end

return cases
