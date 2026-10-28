-- R067: Hexcharge chip ownership across a KO and respawn. A respawned player is a NEW Fighter record
-- (HeroService.spawn), so chips stuck to the old body must never follow or hit the new one, a KO'd
-- Hexcharge's own chips must not survive into the next life, and no state may outlive the old records
-- (weak tables are not a cleanup: Roblox collects them whenever it likes, which made the old behavior
-- depend on GC timing).
local Boot = require("./harness/Boot")

local v = Boot.v
local CFrame = require("@lune/roblox").CFrame
local FORWARD = v(0, 0, -1)
local BACK = v(0, 0, 1)

local cases = {}

local function hexState(world): any
	local hex = world.require("ServerScriptService.Server.Heroes.Hexcharge")
	assert(type(hex.debugState) == "function", "Hexcharge exposes no debugState() to check for leaks")
	return hex.debugState()
end

-- Every fighter Hexcharge still remembers must be registered (alive in play or in their KO ragdoll).
local function assertNoStale(s, label: string)
	local live = {}
	for _, f in s.Registry.all() do
		live[f] = true
	end
	local state = hexState(s.world)
	for _, f in state.fighters do
		assert(live[f], `{label}: Hexcharge still holds state for an unregistered fighter ({f.name})`)
	end
	assert(state.orphanCharges == 0, `{label}: {state.orphanCharges} chip(s) stuck to a fighter that is gone`)
end

local function knockOut(s, attacker, victim)
	victim.state.hp = 1
	victim.state.protectedUntil = 0
	s.CombatService.applyHit(
		attacker,
		victim,
		{ at = 0, damage = 5, stun = 0.3 },
		{
			id = "Hexcharge.RuntimeProbe",
			name = "Probe",
			kind = "Melee",
			hint = "",
			duration = 0.1,
			cooldown = 0,
		} :: any,
		attacker.root.Position,
		false
	)
	assert(victim.state.ko, "knocked out")
end

cases["Hexcharge: a chip stuck to a KO'd fighter never follows or hits their respawn"] = function(world)
	local s = Boot.server(world)
	local ava, hex = Boot.player(s, "Ava", 1001, "Hexcharge", v(0, 3, 0), FORWARD)
	local ben, benOld = Boot.player(s, "Ben", 1002, nil, v(0, 3, -6), BACK)
	local chip = Boot.slotOf(s, hex, "Hexcharge.StickyChip")
	Boot.useMove(s, ava, chip, FORWARD)
	world.advance(0.5)
	assert(#Boot.hitsOn(s, benOld) == 1, "the chip stuck to Ben")
	knockOut(s, hex, benOld)
	world.advance(s.Config.Fighter.RespawnDelay + 0.3)
	local benNew = s.Registry.fromPlayer(ben)
	assert(benNew and benNew ~= benOld and not benNew.state.ko, "Ben respawned as a new fighter")
	-- Ben walks straight back to where he was KO'd (where the old chip was), inside the chip's lifetime.
	benNew.model:PivotTo(CFrame.lookAt(v(0, 3, -6), v(0, 3, 0)))
	s.CombatService.resetMovementGuard(benNew)
	benNew.state.protectedUntil = 0
	assertNoStale(s, "after respawn")
	local since = world.now
	Boot.useMove(s, ava, chip, FORWARD) -- would detonate any chip still armed
	world.advance(0.3)
	for _, packet in Boot.hitsOn(s, benNew, since) do
		assert(packet.Kind ~= 0, "the old chip hit the respawned Ben")
	end
	assert(benNew.state.hp == s.Config.Fighter.MaxHealth, "respawned Ben took damage from the old chip")
	assertNoStale(s, "after the press")
end

cases["Hexcharge: a KO'd Hexcharge's chips die with them (no detonation from the next life)"] = function(world)
	local s = Boot.server(world)
	local ava, hexOld = Boot.player(s, "Ava", 1001, "Hexcharge", v(0, 3, 0), FORWARD)
	local _, ben = Boot.player(s, "Ben", 1002, nil, v(0, 3, -20), BACK)
	local dummy = Boot.dummy(s, "Stone", v(0, 3, -2.5), BACK)
	-- Spark Feint plants a chip at Ava's feet, right next to the dummy.
	Boot.useMove(s, ava, Boot.slotOf(s, hexOld, "Hexcharge.FuseFeint"), FORWARD)
	world.advance(0.5)
	knockOut(s, ben, hexOld)
	world.advance(s.Config.Fighter.RespawnDelay + 0.3)
	local hexNew = s.Registry.fromPlayer(ava)
	assert(hexNew and hexNew ~= hexOld, "Ava respawned as a new fighter")
	assertNoStale(s, "after Ava's respawn")
	hexNew.model:PivotTo(CFrame.lookAt(v(30, 3, 0), v(30, 3, -1)))
	s.CombatService.resetMovementGuard(hexNew)
	local since = world.now
	local spawned = #world.sentOf("ProjectileSpawn")
	Boot.useMove(s, ava, Boot.slotOf(s, hexNew, "Hexcharge.StickyChip"), FORWARD)
	world.advance(0.4)
	assert(#world.sentOf("ProjectileSpawn") == spawned + 1, "a fresh life throws a fresh chip")
	assert(#Boot.hitsOn(s, dummy, since) == 0, "the old life's planted chip detonated")
	assertNoStale(s, "after the throw")
end

cases["Hexcharge: leaving the game clears that player's chips and keys"] = function(world)
	local s = Boot.server(world)
	local ava, hex = Boot.player(s, "Ava", 1001, "Hexcharge", v(0, 3, 0), FORWARD)
	local ben = Boot.player(s, "Ben", 1002, nil, v(0, 3, -6), BACK)
	Boot.useMove(s, ava, Boot.slotOf(s, hex, "Hexcharge.StickyChip"), FORWARD)
	world.advance(0.5)
	world.removePlayer(ben)
	world.advance(0.1)
	assertNoStale(s, "after Ben left")
	world.removePlayer(ava)
	world.advance(0.1)
	assertNoStale(s, "after Ava left")
	local state = hexState(world)
	assert(#state.fighters == 0, `{#state.fighters} fighter(s) still tracked after everyone left`)
end

return cases
