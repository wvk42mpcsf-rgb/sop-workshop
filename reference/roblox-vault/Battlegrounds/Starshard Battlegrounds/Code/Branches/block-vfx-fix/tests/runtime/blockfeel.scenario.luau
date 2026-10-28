-- S14 / S16 · gaps 4 + 8 (Claude, Starshard Feel Gap Review 2026-10-23; branch codex/block-vfx-fix). The client's
-- perfect-block moment and Surge confirm beat are presentation only; these cases pin what the REAL server sends
-- (HitFx Kind / roles / the new optional Finisher flag) and that the parry / block gameplay is unchanged.
local Boot = require("./harness/Boot")

local v = Boot.v
local FORWARD = v(0, 0, -1)
local BACK = v(0, 0, 1)

local cases = {}

local function surgeSkill(fighter: any, id: string): any
	for _, skill in fighter.hero.surge.skills do
		if skill.id == id then
			return skill
		end
	end
	error(`no Surge skill {id}`)
end

cases["S14 gap 4: a perfect block sends one Kind 2 HitFx (Victim = blocker) and the stun is the server's own"] = function(
	world
)
	local s = Boot.server(world)
	local ava, attacker = Boot.player(s, "Ava", 1001, nil, v(0, 3, 0), FORWARD)
	local ben, defender = Boot.player(s, "Ben", 1002, nil, v(0, 3, -4), BACK)
	Boot.useMove(s, ava, 0, FORWARD) -- lands 0.12 s later
	world.advance(0.05)
	world.client("SetBlock", ben, { Down = true }) -- inside Parry.Window
	world.advance(0.07)
	local fx = Boot.hitsOn(s, defender)
	assert(#fx == 1 and fx[1].Kind == 2, `one Parried HitFx, got {#fx}`)
	assert(fx[1].Victim == defender.model and fx[1].Attacker == attacker.model, "Victim = blocker, Attacker = attacker")
	assert(fx[1].Finisher == nil, "a parry is never a Surge confirm")
	-- the attacker recoil pose lasts Config.Parry.AttackerStun because that IS the server stun (read, not changed)
	local left = attacker.state.stunUntil - world.now
	assert(
		Boot.near(left, s.Config.Parry.AttackerStun, 0.05),
		`attacker stun {left} = Parry.AttackerStun {s.Config.Parry.AttackerStun}`
	)
	assert(s.Config.Parry.AttackerStun == 0.6, "unchanged from master")
	world.client("SetBlock", ben, { Down = false })
	world.advance(1)
	world.assertClean("perfect block")
end

cases["S14 gap 4: a plain block sends Kind 1 (guard sparks / 30 ms tick) with chip and guard rules unchanged"] = function(
	world
)
	local s = Boot.server(world)
	local ava = Boot.player(s, "Ava", 1001, nil, v(0, 3, 0), FORWARD)
	local ben, defender = Boot.player(s, "Ben", 1002, nil, v(0, 3, -4), BACK)
	world.client("SetBlock", ben, { Down = true })
	world.advance(0.5)
	local hp, guard = defender.state.hp, defender.state.guard
	Boot.useMove(s, ava, 0, FORWARD)
	world.advance(0.3)
	local fx = Boot.hitsOn(s, defender)
	assert(#fx == 1 and fx[1].Kind == 1, `one Blocked HitFx, got {#fx}`)
	assert(fx[1].Finisher == nil, "no confirm on a block")
	assert(Boot.near(hp - defender.state.hp, 3 * s.Config.Block.ChipFraction), "chip unchanged")
	assert(Boot.near(guard - defender.state.guard, s.Config.Block.M1GuardDamage), "guard damage unchanged")
	world.client("SetBlock", ben, { Down = false })
	world.advance(0.5)
	world.assertClean("plain block")
end

cases["S16 gap 8: a landed Surge-skill ender (Stone Mountain Toss) is the only HitFx with Finisher = true"] = function(
	world
)
	local s = Boot.server(world)
	local _ava, stone = Boot.player(s, "Ava", 1001, "Stone", v(0, 3, 0), FORWARD)
	local dummy = Boot.dummy(s, "Stone", v(0, 3, -4), BACK)
	world.advance(0.1)
	stone.state.surgeActive = true
	local toss = surgeSkill(stone, "Stone.MountainToss")
	local function send(move: any, hit: any): any
		local since = world.now
		dummy.state.protectedUntil = 0
		s.CombatService.applyHit(stone, dummy, hit, move, stone.root.Position, false)
		local got = Boot.hitsOn(s, dummy, since)
		world.advance(0.05)
		assert(#got == 1, `one HitFx, got {#got}`)
		return got[1]
	end
	local ender = send(toss, { at = 0, damage = 1, stun = 0, ender = true })
	assert(ender.Finisher == true and ender.Kind == 0, "Surge ender: Finisher")
	assert(ender.Weight == "Ender", "and it is still the server's Ender weight (existing 140 ms hit-stop)")
	local mid = send(toss, { at = 0, damage = 1, stun = 0 })
	assert(mid.Finisher == nil, "a non-ender Surge hit is not a confirm")
	local m1 = stone.hero.m1.chain[#stone.hero.m1.chain]
	local m1Fx = send(m1, { at = 0, damage = 1, stun = 0, ender = true })
	assert(m1Fx.Finisher == nil, "a Surge-boosted M1 ender is not a confirm")
	local skill = stone.hero.skills[1]
	assert(send(skill, { at = 0, damage = 1, stun = 0, ender = true }).Finisher == nil, "a normal skill ender")
	stone.state.surgeActive = false
	world.advance(1)
end

cases["S16 gap 8: a guarded Surge ender carries no Finisher; the server never pauses for the beat"] = function(world)
	local s = Boot.server(world)
	local _ava, stone = Boot.player(s, "Ava", 1001, "Shield", v(0, 3, 0), FORWARD)
	local dummy = Boot.dummy(s, "Stone", v(0, 3, -4), BACK)
	world.advance(0.1)
	-- DummyService does not run here: hold the dummy's block like its Blocking mode does
	table.insert(world.preStep, function()
		if not dummy.state.blocking then
			s.CombatService.setBlock(dummy, true)
		end
	end)
	world.advance(0.5) -- past the perfect-block window: a plain block
	stone.state.surgeActive = true
	local toss = surgeSkill(stone, "Shield.DaybreakDrop") -- blockable (Mountain Toss is an unblockable grab)
	local since = world.now
	s.CombatService.applyHit(
		stone,
		dummy,
		{ at = 0, damage = 1, stun = 0, ender = true },
		toss,
		stone.root.Position,
		false
	)
	local fx = Boot.hitsOn(s, dummy, since)
	-- a Surge ender on a guard breaks it (Kind 3) or is blocked (Kind 1); either way it did not land clean
	assert(
		#fx == 1 and (fx[1].Kind == 1 or fx[1].Kind == 3),
		`one guarded HitFx, got {#fx} kind {fx[1] and fx[1].Kind}`
	)
	assert(fx[1].Finisher == nil, "guarded: no confirm")
	-- no server-side freeze: the attacker's own state is untouched by the flag (no stun, no extra lock)
	assert(stone.state.stunUntil <= world.now, "the attacker is never stunned by its own confirm")
	stone.state.surgeActive = false
	world.advance(1)
end

return cases
