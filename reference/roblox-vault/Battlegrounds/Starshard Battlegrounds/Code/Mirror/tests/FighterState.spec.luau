-- Anti-exploit and state-machine rules: everything the client asks for is checked here on the server.
local Config = require("../src/shared/Config")
local FighterState = require("../src/shared/Logic/FighterState")
local HeroRegistry = require("../src/shared/Data/HeroRegistry")
local expect = require("./lib/expect")

local hero = HeroRegistry.byId.Shield
local cases = {}

local function fresh()
	return FighterState.new("Shield", -10)
end

cases["M1 chain advances and resets after idle"] = function()
	local s = fresh()
	local m1 = FighterState.tryMove(s, hero, 0, 0, false, false)
	expect.equal(m1 and m1.id, hero.m1.chain[1].id)
	local m2 = FighterState.tryMove(s, hero, 0, 0.5, false, false)
	expect.equal(m2 and m2.id, hero.m1.chain[2].id)
	local again = FighterState.tryMove(s, hero, 0, 5, false, false)
	expect.equal(again and again.id, hero.m1.chain[1].id)
end

cases["can't attack while already attacking (no animation-cancel spam)"] = function()
	local s = fresh()
	FighterState.tryMove(s, hero, 1, 0, false, false)
	local move, reason = FighterState.tryMove(s, hero, 2, 0.05, false, false)
	expect.equal(move, nil)
	expect.equal(reason, "Attacking")
end

cases["cooldowns are enforced on the server"] = function()
	local s = fresh()
	expect.truthy(FighterState.tryMove(s, hero, 1, 0, false, false), "first use")
	local move, reason = FighterState.tryMove(s, hero, 1, 2, false, false)
	expect.equal(move, nil)
	expect.equal(reason, "cooldown")
	expect.truthy(FighterState.tryMove(s, hero, 1, hero.skills[1].cooldown + 0.01, false, false), "ready again")
end

cases["can't act, block or dash while stunned or ragdolled"] = function()
	local s = fresh()
	s.stunUntil = 1
	local move, reason = FighterState.tryMove(s, hero, 0, 0.5, false, false)
	expect.equal(move, nil)
	expect.equal(reason, "Stunned")
	expect.equal((FighterState.startBlock(s, 0.5)), false)
	expect.equal((FighterState.tryDash(s, 2, 0.5)), nil)
	s.ragdollUntil = 3
	s.stunUntil = 3
	expect.equal(select(2, FighterState.tryMove(s, hero, 0, 2, false, false)), "Ragdolled")
end

cases["can't attack while knocked out"] = function()
	local s = fresh()
	FighterState.knockOut(s)
	expect.equal(select(2, FighterState.tryMove(s, hero, 0, 1, false, false)), "KO")
end

cases["bad slots and dash directions are rejected"] = function()
	local s = fresh()
	for _, slot in { -1, 5, 1.5, 0 / 0, math.huge } do
		expect.equal(select(2, FighterState.tryMove(s, hero, slot, 1, false, false)), "bad_slot", tostring(slot))
	end
	for _, dir in { -1, 4, 0.5, 0 / 0 } do
		expect.equal(select(2, FighterState.tryDash(s, dir, 1)), "bad_direction", tostring(dir))
	end
end

cases["side dash shrinks at low health; dash cooldowns"] = function()
	local s = fresh()
	local full = FighterState.tryDash(s, 2, 0)
	s.hp = 10
	local _, reason = FighterState.tryDash(s, 3, 1)
	expect.equal(reason, "cooldown")
	local low = FighterState.tryDash(s, 3, 0 + Config.Dash.SideCooldown + 0.01)
	expect.truthy(full and low and low < full, "shorter")
	expect.truthy(FighterState.tryDash(s, 0, 3), "front dash has its own cooldown")
end

cases["Break Free needs a full bar and a stun"] = function()
	local s = fresh()
	s.stunUntil = 2
	expect.equal(select(2, FighterState.tryBreakFree(s, 1)), "not_ready")
	s.evasive = Config.Evasive.Max
	expect.equal((FighterState.tryBreakFree(s, 1)), true)
	expect.equal(s.evasive, 0)
	expect.truthy(FighterState.invulnerable(s, 1.5), "i-frames")
	s.evasive = Config.Evasive.Max
	expect.equal(select(2, FighterState.tryBreakFree(s, 3)), "not_stunned")
end

cases["Surge needs a full meter; heals; swaps the skill set; shares a lockout"] = function()
	local s = fresh()
	expect.equal(select(2, FighterState.tryActivateSurge(s, 0)), "not_ready")
	s.surge = Config.Surge.Max
	s.hp = 50
	expect.equal((FighterState.tryActivateSurge(s, 0)), true)
	expect.equal(s.hp, 50 + Config.Surge.Heal)
	expect.truthy(FighterState.invulnerable(s, 0.5), "cinematic invulnerable")
	local move = FighterState.tryMove(s, hero, 1, 2, false, false)
	expect.equal(move and move.id, hero.surge.skills[1].id)
	local _, reason = FighterState.tryMove(s, hero, 2, 2 + hero.surge.skills[1].duration + 0.01, false, false)
	expect.equal(reason, "cooldown")
	FighterState.tick(s, 100, 0.1)
	expect.equal(s.surgeActive, false)
end

cases["guard regenerates after a delay, not while blocking"] = function()
	local s = fresh()
	s.guard = 10
	s.guardHitAt = 0
	FighterState.tick(s, 0.5, 0.5)
	expect.equal(s.guard, 10)
	FighterState.tick(s, 2, 1)
	expect.truthy(s.guard > 10, "regen")
end

return cases
