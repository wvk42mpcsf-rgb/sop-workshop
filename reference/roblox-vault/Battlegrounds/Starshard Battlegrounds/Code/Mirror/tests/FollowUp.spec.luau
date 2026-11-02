-- R050 follow-up presses (Skipstep's (id Hopscotch) chained blinks, Hexcharge's detonation) and the server-side cap that
-- switches with Surge. All server rules, no client input trusted.
local CombatRules = require("../src/shared/Logic/CombatRules")
local Config = require("../src/shared/Config")
local FighterState = require("../src/shared/Logic/FighterState")
local HeroRegistry = require("../src/shared/Data/HeroRegistry")
local HeroNames = require("../src/shared/Data/HeroNames")
local MoveLookup = require("../src/shared/Logic/MoveLookup")
local Validate = require("../src/shared/Logic/Validate")
local expect = require("./lib/expect")

local cases = {}

local function hero(id: string)
	local h = HeroRegistry.byId[id]
	assert(h, `missing hero {id}`)
	return h
end

local function slotOf(h, moveId: string): number
	local slot = MoveLookup.slotOf(h, moveId)
	assert(slot, `{moveId} not on a slot`)
	return slot
end

cases["Skipstep (id Hopscotch): up to 3 chained blinks, then the cooldown"] = function()
	local h = hero("Hopscotch")
	local slot = slotOf(h, "Hopscotch.BlinkChain")
	local s = FighterState.new("Hopscotch", 0)
	local t = 100
	local move, why, step = FighterState.tryMove(s, h, slot, t, false, false)
	assert(move, why)
	expect.equal(step, 0, "first blink")
	t += 0.35
	_, _, step = FighterState.tryMove(s, h, slot, t, false, false)
	expect.equal(step, 1, "second blink")
	t += 0.35
	_, _, step = FighterState.tryMove(s, h, slot, t, false, false)
	expect.equal(step, 2, "third blink")
	t += 0.35
	local fourth, reason = FighterState.tryMove(s, h, slot, t, false, false)
	expect.equal(fourth, nil, "no fourth blink")
	expect.equal(reason, "cooldown")
end

cases["follow-up window closes"] = function()
	local h = hero("Hopscotch")
	local slot = slotOf(h, "Hopscotch.BlinkChain")
	local s = FighterState.new("Hopscotch", 0)
	assert(FighterState.tryMove(s, h, slot, 100, false, false))
	local late, reason = FighterState.tryMove(s, h, slot, 100 + 0.3 + 1.3, false, false)
	expect.equal(late, nil, "window passed")
	expect.equal(reason, "cooldown")
end

cases["follow-ups are refused while stunned or busy"] = function()
	local h = hero("Hopscotch")
	local slot = slotOf(h, "Hopscotch.BlinkChain")
	local s = FighterState.new("Hopscotch", 0)
	assert(FighterState.tryMove(s, h, slot, 100, false, false))
	expect.equal((FighterState.tryMove(s, h, slot, 100.1, false, false)), nil, "still busy with the first blink")
	s.stunUntil = 101
	expect.equal((FighterState.tryMove(s, h, slot, 100.5, false, false)), nil, "stunned")
end

cases["Hexcharge: detonation only after a chip armed it"] = function()
	local h = hero("Hexcharge")
	local slot = slotOf(h, "Hexcharge.StickyChip")
	local s = FighterState.new("Hexcharge", 0)
	local _, _, step = FighterState.tryMove(s, h, slot, 100, false, false)
	expect.equal(step, 0, "throw")
	expect.equal((FighterState.tryMove(s, h, slot, 100.5, false, false)), nil, "no chip yet: cooldown")
	-- The server arms detonation when a chip sticks or plants (Heroes/Hexcharge via ctx.armFollowUp).
	FighterState.armFollowUp(s, MoveLookup.cooldownKey(slot, false), "Hexcharge.StickyChip", 1, 106)
	_, _, step = FighterState.tryMove(s, h, slot, 101, false, false)
	expect.equal(step, 1, "detonate")
	expect.equal((FighterState.tryMove(s, h, slot, 101.5, false, false)), nil, "one detonation per arming")
end

cases["Validate refuses oversized follow-ups and wall bounces"] = function()
	local base = hero("Hopscotch").skills[1]
	local tooMany = table.clone(base) :: any
	tooMany.followUp = { presses = 9, window = 1, duration = 0.2 }
	expect.equal((Validate.move(tooMany)), false, "9 presses")
	local longWindow = table.clone(base) :: any
	longWindow.followUp = { presses = 2, window = 99, duration = 0.2 }
	expect.equal((Validate.move(longWindow)), false, "99 s window")
	local chip = table.clone(hero("Hexcharge").skills[1]) :: any
	local projectile = table.clone(chip.projectiles[1])
	projectile.wallBounces = 12
	chip.projectiles = { projectile }
	expect.equal((Validate.move(chip)), false, "12 wall bounces")
end

cases["batch 2 heroes: Shard-unlockable with display names from HeroNames"] = function()
	for _, id in { "Talonix", "Ferrovane", "Hexcharge", "Hopscotch" } do
		local h = hero(id)
		expect.truthy(h.tier > 0, `{id} is Shard-unlockable`)
		expect.equal(h.name, HeroNames[id], `{id} display name`)
	end
end

cases["Hopscotch is shown as Skipstep (renamed; the id stays)"] = function()
	expect.equal(HeroNames.Hopscotch, "Skipstep")
	expect.equal(hero("Hopscotch").name, "Skipstep")
end

-- (a) The 45% Surge cap is server-authoritative: CombatRules reads the ATTACKER's surgeActive, which only the
-- server sets (FighterState.tryActivateSurge). Same hits, same victim: 35 normally, 45 in Surge.
local function comboDamage(attackerSurge: boolean): number
	local a = FighterState.new("Shield", 0)
	local v = FighterState.new("Prism", 0)
	a.surgeActive = attackerSurge
	local total = 0
	for i = 0, 40 do
		local report = CombatRules.applyHit(a, v, { at = 0, damage = 5, stun = 0.5 }, {
			now = 100 + i * 0.15,
			crowd = false,
			projectile = false,
			unblockable = false,
			guardBreak = false,
			facingDot = 1,
			victimPing = 0,
			victimMoveArmor = 0,
			damageScale = 1,
			m1 = false,
		})
		if report.result ~= "Hit" then
			break
		end
		total += report.damage
		if report.forcedBreak then
			break
		end
	end
	return total
end

cases["server-side combo cap switches with the attacker's Surge (35 -> 45)"] = function()
	expect.equal(comboDamage(false), Config.ComboCap.Normal)
	expect.equal(comboDamage(true), Config.ComboCap.Surge)
end

cases["Surge state comes only from the server meter"] = function()
	local s = FighterState.new("Shield", 0)
	local ok = FighterState.tryActivateSurge(s, 100)
	expect.equal(ok, false, "an empty meter can't start Surge")
	expect.equal(FighterState.combatCap(s), Config.ComboCap.Normal)
	s.surge = Config.Surge.Max
	expect.truthy((FighterState.tryActivateSurge(s, 100)), "a full meter can")
	expect.equal(FighterState.combatCap(s), Config.ComboCap.Surge)
end

return cases
