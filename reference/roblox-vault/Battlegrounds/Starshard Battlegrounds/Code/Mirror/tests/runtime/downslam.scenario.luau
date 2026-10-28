-- R353 T13 (Claude R347 review of R327): two attackers slam the same victim inside one knockdown. The server's real
-- CombatService.applyHit path: the second slam is damage only, its Knockback packet carries Ragdoll 0 and no launch,
-- its HitFx carries NoKnock (Y2), and the victim's knockdown still ends on the first slam's timer.
local Boot = require("./harness/Boot")

local v = Boot.v
local FORWARD = v(0, 0, -1)

local cases = {}

cases["downslam: a second attacker's slam inside one knockdown is damage only (Ragdoll 0, NoKnock, same timer)"] = function(
	world
)
	local s = Boot.server(world)
	local player, ava = Boot.player(s, "Ava", 1001, nil, v(0, 3, 0), FORWARD)
	local p1 = Boot.dummy(s, "Stone", v(0, 3, 4), FORWARD)
	local p2 = Boot.dummy(s, "Ember", v(4, 3, 0), v(-1, 0, 0))
	world.advance(1)
	local slam1, slam2 = p1.hero.m1.slam, p2.hero.m1.slam
	local before = #world.sentOf("Knockback", player)
	local since = world.now
	s.CombatService.applyHit(p1, ava, slam1.hits[1], slam1, p1.root.Position, false)
	local downUntil = ava.state.ragdollUntil
	assert(downUntil > world.now, "the first slam knocks down")
	world.advance(0.3)
	local hp = ava.state.hp
	s.CombatService.applyHit(p2, ava, slam2.hits[1], slam2, p2.root.Position, false)
	assert(ava.state.hp < hp, "the second slam still deals damage")
	assert(Boot.near(ava.state.ragdollUntil, downUntil, 1 / 60), "the knockdown ends on the first slam's timer")

	local knocks = world.sentOf("Knockback", player)
	assert(#knocks - before >= 1, "the first slam sent a knock")
	local first = knocks[before + 1]
	assert(first.Ragdoll > 0, "first packet ragdolls")
	-- The blocked slam's knock (if any: none is sent when no stun remains) never ragdolls or launches.
	assert(#knocks - before == 2, `one knock for the blocked slam (stun left), got {#knocks - before - 1}`)
	for index = before + 2, #knocks do
		assert(knocks[index].Ragdoll == 0, `second packet Ragdoll {knocks[index].Ragdoll}`)
		assert(knocks[index].Velocity.Magnitude == 0, "no second launch")
	end

	local fx = Boot.hitsOn(s, ava, since)
	assert(#fx == 2, `two HitFx, got {#fx}`)
	assert(fx[1].NoKnock == nil, "the real slam is presented as a knockdown")
	assert(fx[2].NoKnock == true, "the blocked slam carries NoKnock")
	assert(fx[2].Weight == "Light", `blocked slam weight {fx[2].Weight}`)

	-- The victim stands up on the first slam's time (not later) and is free shortly after.
	world.advance(downUntil - world.now + 1 / 30)
	assert(world.now >= ava.state.ragdollUntil, "standing on time")
end

cases["downslam: the solo route Tenfold M1 x3 -> Rising Cyclone -> slam still knocks down on the server (Option B)"] = function(
	world
)
	local s = Boot.server(world)
	local _, ava = Boot.player(s, "Ava", 1001, nil, v(0, 3, 0), FORWARD)
	local tenfold = Boot.dummy(s, "Tenfold", v(0, 3, 4), FORWARD)
	world.advance(1)
	local hero = tenfold.hero
	for i = 1, 3 do
		local m = hero.m1.chain[i]
		s.CombatService.applyHit(tenfold, ava, m.hits[1], m, tenfold.root.Position, false)
		world.advance(0.3)
	end
	local cyclone
	for _, m in hero.skills do
		if m.id == "Tenfold.RisingCyclone" then
			cyclone = m
		end
	end
	assert(cyclone, "Rising Cyclone data")
	s.CombatService.applyHit(tenfold, ava, cyclone.hits[1], cyclone, tenfold.root.Position, false)
	assert(ava.state.ragdollUntil > world.now, "Cyclone knocks down")
	world.advance(0.52)
	local since = world.now
	assert(world.now < ava.state.ragdollUntil, "slam lands inside the Cyclone ragdoll")
	s.CombatService.applyHit(tenfold, ava, hero.m1.slam.hits[1], hero.m1.slam, tenfold.root.Position, false)
	local fx = Boot.hitsOn(s, ava, since)
	assert(#fx == 1 and fx[1].NoKnock == nil, "the slam lands as a real knockdown")
	assert(ava.state.slamLockUntil == ava.state.ragdollUntil, "and takes the slam lock")
end

return cases
