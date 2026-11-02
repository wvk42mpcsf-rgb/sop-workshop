local CombatRules = require("../src/shared/Logic/CombatRules")
local Config = require("../src/shared/Config")
local FighterState = require("../src/shared/Logic/FighterState")
local Resolve = require("../src/shared/Logic/Resolve")
local expect = require("./lib/expect")

local function pair(now: number)
	local a = FighterState.new("Shield", now - 10)
	local v = FighterState.new("Prism", now - 10)
	return a, v
end

local function ctx(now: number, overrides: { [string]: any }?)
	local c = {
		now = now,
		crowd = false,
		projectile = false,
		unblockable = false,
		guardBreak = false,
		facingDot = 1,
		victimPing = 0,
		victimMoveArmor = 0,
		damageScale = 1,
		m1 = false,
	}
	for k, v in overrides or {} do
		(c :: any)[k] = v
	end
	return c
end

local hit = { at = 0, damage = 10, stun = 0.5 }
local cases = {}

cases["clean hit deals damage, stuns, fills meters"] = function()
	local a, v = pair(100)
	local r = CombatRules.applyHit(a, v, hit, ctx(100))
	expect.equal(r.result, "Hit")
	expect.equal(v.hp, 90)
	expect.truthy(v.stunUntil > 100, "stunned")
	expect.truthy(a.surge > 0 and v.surge > 0 and v.evasive > 0, "meters filled")
	expect.truthy(a.surge > v.surge, "dealing fills Surge faster than taking")
end

cases["the hit that reaches the combo cap only deals what is left (35%, 45% in Surge)"] = function()
	for _, surge in { false, true } do
		local a, v = pair(100)
		a.surgeActive = surge
		local cap = FighterState.combatCap(a)
		local total, now = 0, 100
		for _ = 1, 20 do
			local r = CombatRules.applyHit(a, v, { at = 0, damage = 4, stun = 0.5 }, ctx(now))
			total += r.damage
			now += 0.15
			if r.result ~= "Hit" then
				break
			end
		end
		expect.equal(total, cap)
		expect.equal(v.hp, Config.Fighter.MaxHealth - cap)
	end
end

cases["spawn protection makes you immune"] = function()
	local a = FighterState.new("Shield", 0)
	local v = FighterState.new("Prism", 0)
	expect.equal(CombatRules.applyHit(a, v, hit, ctx(1)).result, "Immune")
	expect.equal(v.hp, Config.Fighter.MaxHealth)
end

cases["parry inside the window stuns the attacker; late block only blocks"] = function()
	local a, v = pair(100)
	FighterState.startBlock(v, 100)
	expect.equal(CombatRules.applyHit(a, v, hit, ctx(100 + Config.Parry.Window - 0.01)).result, "Parried")
	expect.truthy(a.stunUntil > 100, "attacker stunned")
	local a2, v2 = pair(200)
	FighterState.startBlock(v2, 200)
	expect.equal(CombatRules.applyHit(a2, v2, hit, ctx(200.5)).result, "Blocked")
	expect.equal(v2.hp, 100 - 10 * Config.Block.ChipFraction) -- R029 chip
	expect.truthy(v2.guard < Config.Block.GuardMax, "guard drained")
end

cases["parry grace from ping is capped"] = function()
	expect.equal(Resolve.parryWindow(10), Config.Parry.Window + Config.Parry.MaxPingGrace)
	expect.equal(Resolve.parryWindow(0 / 0), Config.Parry.Window)
end

cases["mash-blocking loses parry eligibility"] = function()
	local a, v = pair(100)
	FighterState.startBlock(v, 100)
	FighterState.endBlock(v, 100.2)
	FighterState.startBlock(v, 100.5)
	expect.equal(v.parryEligible, false)
	expect.equal(CombatRules.applyHit(a, v, hit, ctx(100.55)).result, "Blocked")
end

cases["block only covers the front"] = function()
	local a, v = pair(100)
	FighterState.startBlock(v, 99)
	expect.equal(CombatRules.applyHit(a, v, hit, ctx(100, { facingDot = -0.8 })).result, "Hit")
end

cases["unblockable goes through, guard break breaks"] = function()
	local a, v = pair(100)
	FighterState.startBlock(v, 99)
	expect.equal(CombatRules.applyHit(a, v, hit, ctx(100, { unblockable = true })).result, "Hit")
	local a2, v2 = pair(100)
	FighterState.startBlock(v2, 99)
	local r = CombatRules.applyHit(a2, v2, hit, ctx(100, { guardBreak = true }))
	expect.equal(r.result, "GuardBroken")
	expect.equal(v2.blocking, false)
	expect.truthy(v2.stunUntil >= 100 + Config.Block.GuardBreakStun - 0.001, "guard break stun")
end

cases["guard runs out and breaks"] = function()
	local a, v = pair(100)
	FighterState.startBlock(v, 99)
	v.guard = 5
	expect.equal(CombatRules.applyHit(a, v, hit, ctx(100)).result, "GuardBroken")
end

cases["counter negates and punishes"] = function()
	local a, v = pair(100)
	FighterState.addStatus(v, { kind = "Counter", duration = 1, value = 9 }, 100)
	local r = CombatRules.applyHit(a, v, hit, ctx(100.2))
	expect.equal(r.result, "Countered")
	expect.equal(v.hp, 100)
	expect.equal(a.hp, 91)
	expect.equal(FighterState.statusValue(v, "Counter", 100.3), nil)
end

cases["shield absorbs before health"] = function()
	local a, v = pair(100)
	FighterState.addStatus(v, { kind = "Shield", duration = 4, value = 6 }, 100)
	CombatRules.applyHit(a, v, hit, ctx(100))
	expect.equal(v.hp, 96)
	expect.equal(v.statuses.Shield, nil)
end

cases["armor cuts damage and ignores stun"] = function()
	local a, v = pair(100)
	local r = CombatRules.applyHit(a, v, hit, ctx(100, { victimMoveArmor = 0.3 }))
	expect.equal(v.hp, 93)
	expect.equal(r.stun, 0)
end

cases["Crowd Guard reduces second attacker damage and stun"] = function()
	local a, v = pair(100)
	local r = CombatRules.applyHit(a, v, hit, ctx(100, { crowd = true }))
	expect.equal(v.hp, 100 - 10 * Config.CrowdGuard.DamageMultiplier)
	expect.truthy(r.stun < 0.5, "less stun")
end

cases["KO at zero health"] = function()
	local a, v = pair(100)
	v.hp = 5
	local r = CombatRules.applyHit(a, v, hit, ctx(100))
	expect.equal(r.ko, true)
	expect.equal(v.ko, true)
	expect.equal(v.hp, 0)
	expect.equal(CombatRules.applyHit(a, v, hit, ctx(100.1)).result, "Immune")
end

cases["combo ender knocks down and protects"] = function()
	local a, v = pair(100)
	local r = CombatRules.applyHit(a, v, { at = 0, damage = 20, stun = 0, ragdoll = 1.2, ender = true }, ctx(100))
	expect.equal(r.ender, true)
	expect.equal(CombatRules.applyHit(a, v, hit, ctx(101)).result, "Immune")
end

return cases
