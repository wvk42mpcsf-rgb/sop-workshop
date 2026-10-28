-- Melee through the real server path: Net.UseMove / Net.SetBlock intents -> CombatService -> Hitboxes ->
-- CombatRules, with the real scheduled hit timings, lag-compensation history and Heartbeat stepping.
local Boot = require("./harness/Boot")

local v = Boot.v
local CFrame = require("@lune/roblox").CFrame
local FORWARD = v(0, 0, -1)
local BACK = v(0, 0, 1)

local cases = {}

cases["M1 chain: four hits land on a dummy, then the finisher ragdolls it"] = function(world)
	local s = Boot.server(world)
	local player, attacker = Boot.player(s, "Ava", 1001, nil, v(0, 3, 0), FORWARD)
	local dummy = Boot.dummy(s, "Stone", v(0, 3, -4), BACK)
	local before = dummy.state.hp
	local damages = {}
	for _ = 1, 4 do
		local hpBefore = dummy.state.hp
		Boot.useMove(s, player, 0, FORWARD)
		world.advance(0.36)
		table.insert(damages, hpBefore - dummy.state.hp)
	end
	local chain = attacker.hero.m1.chain
	for index = 1, 4 do
		local expected = (chain[index].hits :: any)[1].damage
		assert(Boot.near(damages[index], expected), `M1 {index} dealt {damages[index]}, data says {expected}`)
	end
	assert(Boot.near(before - dummy.state.hp, 13), `chain total {before - dummy.state.hp}`)
	assert(#Boot.hitsOn(s, dummy) == 4, "one HitFx per M1")
	assert(dummy.state.ragdollUntil > world.now - 0.4, "the finisher ragdolls")
	assert(attacker.state.chainIndex == 1, "chain resets after the finisher")
	-- The finisher's cooldown blocks an immediate fifth swing.
	Boot.useMove(s, player, 0, FORWARD)
	world.advance(0.3)
	assert(#Boot.hitsOn(s, dummy) == 4, "no hit during the finisher cooldown")
end

cases["block: a held block takes chip damage and guard damage, no combo"] = function(world)
	local s = Boot.server(world)
	local ava = Boot.player(s, "Ava", 1001, nil, v(0, 3, 0), FORWARD)
	local ben, defender = Boot.player(s, "Ben", 1002, nil, v(0, 3, -4), BACK)
	world.client("SetBlock", ben, { Down = true })
	world.advance(0.5) -- well past the perfect-block window
	local hp, guard = defender.state.hp, defender.state.guard
	Boot.useMove(s, ava, 0, FORWARD)
	world.advance(0.3)
	local fx = Boot.hitsOn(s, defender)
	assert(#fx == 1 and fx[1].Kind == 1, `expected one Blocked HitFx, got {#fx} kind {fx[1] and fx[1].Kind}`)
	assert(Boot.near(hp - defender.state.hp, 3 * s.Config.Block.ChipFraction), `chip {hp - defender.state.hp}`)
	assert(Boot.near(guard - defender.state.guard, s.Config.Block.M1GuardDamage), "M1 guard damage")
	assert(defender.state.blocking, "still blocking")
	assert(defender.state.stun.hits == 0, "a blocked hit never starts a combo")
end

cases["perfect block: blocking just before the hit parries and stuns the attacker"] = function(world)
	local s = Boot.server(world)
	local ava, attacker = Boot.player(s, "Ava", 1001, nil, v(0, 3, 0), FORWARD)
	local ben, defender = Boot.player(s, "Ben", 1002, nil, v(0, 3, -4), BACK)
	local hp, guard = defender.state.hp, defender.state.guard
	Boot.useMove(s, ava, 0, FORWARD) -- lands 0.12 s later
	world.advance(0.05)
	world.client("SetBlock", ben, { Down = true }) -- 0.07 s before impact: inside Parry.Window
	world.advance(0.15)
	local fx = Boot.hitsOn(s, defender)
	assert(#fx == 1 and fx[1].Kind == 2, `expected one Parried HitFx, got {#fx} kind {fx[1] and fx[1].Kind}`)
	assert(defender.state.hp == hp, "a parry takes no damage")
	assert(defender.state.guard >= guard, "a parry refunds guard")
	assert(attacker.state.stunUntil > world.now, "the attacker is stunned")
	assert(defender.state.counterWindowUntil > world.now - 0.15, "the counter window opened")
	-- The parried attacker can't swing while stunned.
	Boot.useMove(s, ava, 0, FORWARD)
	world.advance(0.2)
	assert(#Boot.hitsOn(s, defender) == 1, "no swing out of parry stun")
end

cases["guard break: an M1 into an empty guard breaks the block and stuns"] = function(world)
	local s = Boot.server(world)
	local ava = Boot.player(s, "Ava", 1001, nil, v(0, 3, 0), FORWARD)
	local ben, defender = Boot.player(s, "Ben", 1002, nil, v(0, 3, -4), BACK)
	world.client("SetBlock", ben, { Down = true })
	world.advance(0.5)
	defender.state.guard = 20 -- worn down earlier in the fight: two M1s (12 each) empty it
	Boot.useMove(s, ava, 0, FORWARD)
	world.advance(0.36)
	Boot.useMove(s, ava, 0, FORWARD)
	world.advance(0.15)
	local fx = Boot.hitsOn(s, defender)
	assert(#fx == 2, `two hits, got {#fx}`)
	assert(fx[1].Kind == 1 and fx[2].Kind == 3, `Blocked then GuardBroken, got {fx[1].Kind}, {fx[2].Kind}`)
	assert(not defender.state.blocking, "the block is broken")
	assert(defender.state.stunUntil - world.now > s.Config.Block.GuardBreakStun - 0.1, "guard-break stun")
	-- Blocking again is locked out for a moment.
	world.client("SetBlock", ben, { Down = true })
	assert(not defender.state.blocking, "can't re-block during the guard-break lockout")
end

-- Hits through CombatService.applyHit (the service path every melee, projectile and behavior hit uses) until
-- the per-victim combo cap grants immunity. Returns the combo's total damage.
local function comboUntilCap(world, s, attacker, victim): number
	local move = { id = "Shield.RuntimeProbe", name = "Probe", kind = "Melee", hint = "", duration = 0.1, cooldown = 0 }
	local hit = { at = 0, damage = 4, stun = 0.5 }
	local start = victim.state.hp
	for _ = 1, 30 do
		local before = victim.state.hp
		s.CombatService.applyHit(attacker, victim, hit, move :: any, attacker.root.Position, false)
		world.advance(0.15)
		if victim.state.hp == before then
			break
		end
	end
	return start - victim.state.hp
end

cases["combo cap: 35% outside Surge, through the service"] = function(world)
	local s = Boot.server(world)
	local _, attacker = Boot.player(s, "Ava", 1001, nil, v(0, 3, 0), FORWARD)
	local dummy = Boot.dummy(s, "Stone", v(0, 3, -4), BACK)
	assert(not attacker.state.surgeActive)
	local total = comboUntilCap(world, s, attacker, dummy)
	assert(total <= s.Config.ComboCap.Normal + 1e-6, `combo dealt {total}% (cap {s.Config.ComboCap.Normal}%)`)
	assert(total >= s.Config.ComboCap.Normal - 4, `combo stopped early at {total}%`)
	assert(dummy.state.protectedUntil > world.now - 0.15, "cap immunity granted")
end

cases["combo cap: 45% in Surge, activated through Net.ActivateSurge"] = function(world)
	local s = Boot.server(world)
	local ava, attacker = Boot.player(s, "Ava", 1001, nil, v(0, 3, 0), FORWARD)
	local dummy = Boot.dummy(s, "Stone", v(0, 3, -4), BACK)
	attacker.state.surge = s.Config.Surge.Max
	world.client("ActivateSurge", ava, nil)
	assert(attacker.state.surgeActive, "Surge activated")
	world.advance(2.5) -- past the cinematic
	assert(attacker.state.surgeActive, "Surge still running")
	local total = comboUntilCap(world, s, attacker, dummy)
	assert(total <= s.Config.ComboCap.Surge + 1e-6, `Surge combo dealt {total}% (cap {s.Config.ComboCap.Surge}%)`)
	assert(total > s.Config.ComboCap.Normal, `Surge combo stopped at the normal cap ({total}%)`)
end

-- Rewind cap: the dummy stands in the M1 box, then steps behind the attacker (still within the real-distance
-- slack). The attacker claims a 2 s ping; the server rewinds at most Config.Hitbox.LagCompensationCap.
local function rewindCase(world, leftAgo: number): boolean
	local s = Boot.server(world)
	local ava = Boot.player(s, "Ava", 1001, nil, v(0, 3, 0), FORWARD, 2.0)
	local dummy = Boot.dummy(s, "Stone", v(0, 3, -4), BACK)
	world.advance(1)
	dummy.model:PivotTo(CFrame.lookAt(v(0, 3, 4), v(0, 3, 0)))
	-- The hit is checked 0.12 s after the request, `leftAgo` seconds after the dummy left the box.
	world.advance(leftAgo - 0.12)
	Boot.useMove(s, ava, 0, FORWARD)
	world.advance(0.2)
	return #Boot.hitsOn(s, dummy) > 0
end

cases["rewind: capped at 150 ms even when the attacker claims a 2 s ping"] = function(world)
	assert(world.require("ReplicatedStorage.Shared.Config").Hitbox.LagCompensationCap == 0.15)
	assert(not rewindCase(world, 0.25), "hit a target that left the box 250 ms ago")
end

cases["rewind: a target that left the box 100 ms ago is still hit (lag compensation works)"] = function(world)
	assert(rewindCase(world, 0.10), "lag compensation did not rewind 100 ms")
end

cases["distance check: in the box when rewound, but really 30 studs away -> rejected"] = function(world)
	local s = Boot.server(world)
	local ava = Boot.player(s, "Ava", 1001, nil, v(0, 3, 0), FORWARD, 0.2)
	local dummy = Boot.dummy(s, "Stone", v(0, 3, -4), BACK)
	world.advance(1)
	Boot.useMove(s, ava, 0, FORWARD)
	world.advance(0.08)
	dummy.model:PivotTo(CFrame.new(v(30, 3, -4))) -- 40 ms before the hit check: inside the rewind window
	world.advance(0.2)
	assert(#Boot.hitsOn(s, dummy) == 0, "hit a fighter 30 studs away")
	-- Control: the same timing with the dummy only stepping 1 stud sideways is a hit.
	dummy.model:PivotTo(CFrame.lookAt(v(0, 3, -4), v(0, 3, 0)))
	world.advance(1.5)
	Boot.useMove(s, ava, 0, FORWARD)
	world.advance(0.08)
	dummy.model:PivotTo(CFrame.lookAt(v(1, 3, -4), v(0, 3, 0)))
	world.advance(0.2)
	assert(#Boot.hitsOn(s, dummy) == 1, "control hit missed")
end

cases["line of sight: a wall between attacker and dummy stops the M1"] = function(world)
	local s = Boot.server(world)
	local ava = Boot.player(s, "Ava", 1001, nil, v(0, 3, 0), FORWARD)
	local dummy = Boot.dummy(s, "Stone", v(0, 3, -5), BACK)
	world.part(v(10, 10, 0.5), v(0, 5, -2.5), "Wall")
	Boot.useMove(s, ava, 0, FORWARD)
	world.advance(0.3)
	assert(#Boot.hitsOn(s, dummy) == 0, "hit through a wall")
end

return cases
