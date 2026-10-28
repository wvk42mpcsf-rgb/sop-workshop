-- R136: HitFx carries Attacker and Weight, both set by the server from its own fighters and move data
-- (Visual Direction Plan §7 tiers). Client intents can't influence either field.
local Boot = require("./harness/Boot")

local v = Boot.v
local FORWARD = v(0, 0, -1)
local BACK = v(0, 0, 1)

local cases = {}

-- The §7 tier the move data implies for one chain M1.
local function chainWeight(chain: { any }, index: number): string
	local hit = (chain[index].hits :: { any })[1]
	return if hit.ender then "Ender" elseif index < #chain then "Light" else "Heavy"
end

cases["HitFx: every M1 names the attacker and carries the §7 weight from move data"] = function(world)
	local s = Boot.server(world)
	local player, attacker = Boot.player(s, "Ava", 1001, nil, v(0, 3, 0), FORWARD)
	local dummy = Boot.dummy(s, "Stone", v(0, 3, -4), BACK)
	for _ = 1, 4 do
		Boot.useMove(s, player, 0, FORWARD)
		world.advance(0.36)
	end
	local fx = Boot.hitsOn(s, dummy)
	assert(#fx == 4, `one HitFx per M1, got {#fx}`)
	local chain = attacker.hero.m1.chain
	for index, packet in fx do
		assert(packet.Attacker == attacker.model, `M1 {index}: Attacker is not the attacker's character`)
		local want = chainWeight(chain, index)
		assert(packet.Weight == want, `M1 {index}: Weight {packet.Weight}, move data says {want}`)
	end
	assert(fx[1].Weight == "Light" and fx[2].Weight == "Light" and fx[3].Weight == "Light", "M1 1-3 are Light")
	assert(fx[4].Weight ~= "Light", "the last M1 is Heavy or an Ender, never Light")
end

cases["HitFx: extra fields on a client intent never reach Attacker or Weight"] = function(world)
	local s = Boot.server(world)
	local player, attacker = Boot.player(s, "Ava", 1001, nil, v(0, 3, 0), FORWARD)
	local _, other = Boot.player(s, "Ben", 1002, nil, v(20, 3, 0), FORWARD)
	local dummy = Boot.dummy(s, "Stone", v(0, 3, -4), BACK)
	world.client("UseMove", player, { Slot = 0, Aim = FORWARD, Jump = false, Weight = "Ender", Attacker = other.model })
	world.advance(0.36)
	local fx = Boot.hitsOn(s, dummy)
	assert(#fx == 1, `one HitFx, got {#fx}`)
	assert(fx[1].Attacker == attacker.model, "Attacker came from the packet, not the server")
	assert(fx[1].Weight == "Light", `M1 1 must be Light, got {fx[1].Weight}`)
end

cases["HitFx: a parry still names the attacker; skills are Heavy, enders Ender, dash strikes Light"] = function(world)
	local s = Boot.server(world)
	local ava, attacker = Boot.player(s, "Ava", 1001, nil, v(0, 3, 0), FORWARD)
	local ben, defender = Boot.player(s, "Ben", 1002, nil, v(0, 3, -4), BACK)
	Boot.useMove(s, ava, 0, FORWARD)
	world.advance(0.05)
	world.client("SetBlock", ben, { Down = true }) -- inside Parry.Window
	world.advance(0.15)
	local fx = Boot.hitsOn(s, defender)
	assert(#fx == 1 and fx[1].Kind == 2, "one Parried HitFx")
	assert(
		fx[1].Attacker == attacker.model and fx[1].Weight == "Light",
		"parried M1 1: attacker set, move weight Light"
	)

	-- Service path every hit uses, with hero skills and the dash strike id.
	world.client("SetBlock", ben, { Down = false })
	world.advance(3)
	local dummy = Boot.dummy(s, "Stone", v(0, 3, -4), BACK)
	local function weightOf(move: any, hit: any): string?
		local since = world.now
		dummy.state.protectedUntil = 0
		s.CombatService.applyHit(attacker, dummy, hit, move, attacker.root.Position, false)
		local got = Boot.hitsOn(s, dummy, since)
		world.advance(0.05)
		return if got[1] then got[1].Weight else nil
	end
	local skill = attacker.hero.skills[1]
	assert(weightOf(skill, { at = 0, damage = 1, stun = 0 }) == "Heavy", "skills are Heavy")
	assert(weightOf(skill, { at = 0, damage = 1, stun = 0, ender = true }) == "Ender", "ender hits are Ender")
	local dash = { id = "Dash.Forward", name = "Dash Strike", kind = "Melee", hint = "", duration = 0.2, cooldown = 0 }
	assert(weightOf(dash, { at = 0, damage = 1, stun = 0 }) == "Light", "the dash strike is Light")
end

cases["HitFx: a counter swaps the roles (Attacker = the counterer, Victim = the original attacker) and is Heavy"] = function(
	world
)
	local s = Boot.server(world)
	local _, attacker = Boot.player(s, "Ava", 1001, nil, v(0, 3, 0), FORWARD)
	local _, defender = Boot.player(s, "Ben", 1002, nil, v(0, 3, -4), BACK)
	local FighterState = world.require("ReplicatedStorage.Shared.Logic.FighterState")
	FighterState.addStatus(defender.state, { kind = "Counter", duration = 1, value = 9 }, os.clock())
	local since = world.now
	local m1 = attacker.hero.m1.chain[1]
	s.CombatService.applyHit(attacker, defender, (m1.hits :: { any })[1], m1, attacker.root.Position, false)
	local fx = Boot.hitsOn(s, attacker, since)
	assert(#fx == 1 and fx[1].Kind == 4, `one Countered HitFx on the attacker, got {#fx}`)
	assert(fx[1].Attacker == defender.model, "the counterer is the Attacker")
	assert(fx[1].Weight == "Heavy", `a counter is Heavy, got {fx[1].Weight}`)
end

return cases
