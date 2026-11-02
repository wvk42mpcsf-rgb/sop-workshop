-- codex/release-fixes-r1 (Release Test Run v32 row 9 follow-up and 3.9 / F5): the server's real
-- CombatService.applyHit path. (1) For Config.Stun.WakeImmunity (0.5 s) after ANY ragdoll ends, a melee hit deals
-- damage but no stun and no ragdoll (v32: a grounded hit 0.16 s after waking re-ragdolled for 0.44 s). After the
-- window the next hit stuns as normal. (2) One continuous knockdown never lasts over Config.Stun.MaxRagdoll (1.5 s),
-- however many hits extend it (v32 measured 1.63 s from a slam into a launcher's ragdoll).
local Boot = require("./harness/Boot")

local v = Boot.v
local FORWARD = v(0, 0, -1)

local function skill(hero: any, id: string): any
	for _, m in hero.skills do
		if m.id == id then
			return m
		end
	end
	error(`no {id}`)
end

local cases = {}

cases["getup: 0.5 s after a ragdoll ends, melee deals damage but no stun or ragdoll; then hits stun again"] = function(
	world
)
	local s = Boot.server(world)
	local Config = s.Config
	local player, ava = Boot.player(s, "Ava", 1001, nil, v(0, 3, 0), FORWARD)
	local tenfold = Boot.dummy(s, "Tenfold", v(0, 3, 4), FORWARD)
	world.advance(1)
	local hero = tenfold.hero
	local cyclone = skill(hero, "Tenfold.RisingCyclone")
	s.CombatService.applyHit(tenfold, ava, cyclone.hits[1], cyclone, tenfold.root.Position, false)
	local downUntil = ava.state.ragdollUntil
	assert(downUntil > world.now, "Cyclone knocks down")
	assert(Boot.near(ava.state.getupUntil, downUntil + Config.Stun.WakeImmunity, 1e-6), "get-up window set")

	-- 0.16 s after standing (the v32 case): the 4th M1 (a ragdoll hit) lands damage only.
	world.advance(math.max(ava.state.ragdollUntil, ava.state.stunUntil) - world.now + 0.16)
	assert(world.now >= ava.state.ragdollUntil, "standing")
	assert(world.now < ava.state.getupUntil, "inside the get-up window")
	local knocksBefore = #world.sentOf("Knockback", player)
	local hp = ava.state.hp
	local m4 = hero.m1.chain[#hero.m1.chain]
	assert((m4.hits[1].ragdoll or 0) > 0, "the last M1 ragdolls normally")
	s.CombatService.applyHit(tenfold, ava, m4.hits[1], m4, tenfold.root.Position, false)
	assert(ava.state.hp < hp, "damage still lands")
	assert(ava.state.ragdollUntil <= world.now, `no re-ragdoll (until {ava.state.ragdollUntil - world.now})`)
	assert(ava.state.stunUntil <= world.now + 1e-6, `no stun (until {ava.state.stunUntil - world.now})`)
	for index = knocksBefore + 1, #world.sentOf("Knockback", player) do
		assert(world.sentOf("Knockback", player)[index].Ragdoll == 0, "no ragdoll packet")
	end
	local m1 = hero.m1.chain[1]
	s.CombatService.applyHit(tenfold, ava, m1.hits[1], m1, tenfold.root.Position, false)
	assert(ava.state.stunUntil <= world.now + 1e-6, "an M1 inside the window doesn't stun either")

	-- After the window: hits stun again (immunity is exactly the window, not longer).
	world.advance(ava.state.getupUntil - world.now + 1 / 30)
	s.CombatService.applyHit(tenfold, ava, m1.hits[1], m1, tenfold.root.Position, false)
	assert(ava.state.stunUntil > world.now, "stuns again after 0.5 s")
end

cases["getup: Break Free out of a ragdoll gets the same 0.5 s window"] = function(world)
	local s = Boot.server(world)
	local Config = s.Config
	local _, ava = Boot.player(s, "Ava", 1001, nil, v(0, 3, 0), FORWARD)
	local tenfold = Boot.dummy(s, "Tenfold", v(0, 3, 4), FORWARD)
	world.advance(1)
	local cyclone = skill(tenfold.hero, "Tenfold.RisingCyclone")
	s.CombatService.applyHit(tenfold, ava, cyclone.hits[1], cyclone, tenfold.root.Position, false)
	world.advance(0.2)
	local FighterState = s.FighterState
	FighterState.escape(ava.state, world.now)
	assert(
		Boot.near(ava.state.getupUntil, world.now + Config.Stun.WakeImmunity, 1e-6),
		"window from the moment you stand"
	)
	assert(FighterState.getupImmune(ava.state, world.now + 0.1), "immune just after")
	assert(not FighterState.getupImmune(ava.state, world.now + 0.51), "not after 0.5 s")
end

cases["getup: a slam into a launcher's ragdoll never keeps the victim down over 1.5 s (MaxRagdoll)"] = function(world)
	local s = Boot.server(world)
	local Config = s.Config
	local _, ava = Boot.player(s, "Ava", 1001, nil, v(0, 3, 0), FORWARD)
	local tenfold = Boot.dummy(s, "Tenfold", v(0, 3, 4), FORWARD)
	world.advance(1)
	local hero = tenfold.hero
	for i = 1, 3 do
		local m = hero.m1.chain[i]
		s.CombatService.applyHit(tenfold, ava, m.hits[1], m, tenfold.root.Position, false)
		world.advance(0.3)
	end
	local cyclone = skill(hero, "Tenfold.RisingCyclone")
	s.CombatService.applyHit(tenfold, ava, cyclone.hits[1], cyclone, tenfold.root.Position, false)
	local downFrom = world.now
	assert(ava.state.ragdollUntil > world.now, "Cyclone knocks down")
	-- late in the Cyclone ragdoll, so the slam's own knockdown would run past 1.5 s from the first fall
	world.advance(ava.state.ragdollUntil - world.now - 2 / 60)
	assert(world.now < ava.state.ragdollUntil, "slam lands inside the Cyclone ragdoll")
	s.CombatService.applyHit(tenfold, ava, hero.m1.slam.hits[1], hero.m1.slam, tenfold.root.Position, false)
	local total = ava.state.ragdollUntil - downFrom
	assert(total <= Config.Stun.MaxRagdoll + 1 / 60, `continuous ragdoll {total} s <= 1.5 s`)
	assert(ava.state.slamLockUntil == ava.state.ragdollUntil, "the slam still takes the slam lock (Option B)")
	-- the victim really stands up on that time (no hidden re-extension)
	local downUntil = ava.state.ragdollUntil
	world.advance(downUntil - world.now + 1 / 30)
	assert(world.now >= ava.state.ragdollUntil, "standing by 1.5 s")
end

cases["getup: two separate knockdown hits inside one ragdoll still cap the knockdown at 1.5 s"] = function(world)
	local s = Boot.server(world)
	local Config = s.Config
	local _, ava = Boot.player(s, "Ava", 1001, nil, v(0, 3, 0), FORWARD)
	local p1 = Boot.dummy(s, "Tenfold", v(0, 3, 4), FORWARD)
	local p2 = Boot.dummy(s, "Stone", v(4, 3, 0), v(-1, 0, 0))
	world.advance(1)
	local cyclone = skill(p1.hero, "Tenfold.RisingCyclone")
	s.CombatService.applyHit(p1, ava, cyclone.hits[1], cyclone, p1.root.Position, false)
	local downFrom = world.now
	world.advance(ava.state.ragdollUntil - world.now - 2 / 60)
	local big = { damage = 2, stun = 0, knockback = 8, lift = 0, ragdoll = 1.5 }
	s.CombatService.applyHit(p2, ava, big, p2.hero.m1.chain[1], p2.root.Position, false)
	local total = ava.state.ragdollUntil - downFrom
	assert(total <= Config.Stun.MaxRagdoll + 1 / 60, `continuous ragdoll {total} s <= 1.5 s`)
end

return cases
