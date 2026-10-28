--!strict
-- Applies one landed hit between two FighterStates: Resolve (immune/counter/parry/block/guard break/hit),
-- shields, armor, Crowd Guard, stun decay and the combo cap, meters, combo enders and KO. Pure so every
-- rule is unit-tested; Server/Services/CombatService turns the Report into physics, VFX and network events.
local Config = require("../Config")
local FighterState = require("./FighterState")
local Meters = require("./Meters")
local Resolve = require("./Resolve")
local StunTracker = require("./StunTracker")
local Types = require("../Data/Types")

export type Context = {
	now: number,
	crowd: boolean,
	projectile: boolean,
	unblockable: boolean,
	guardBreak: boolean,
	facingDot: number, -- victim's look vs direction to attacker
	victimPing: number,
	victimMoveArmor: number, -- armor from the victim's own current move (super armor), 0 if none
	damageScale: number, -- e.g. the Surge M1 multiplier
	m1: boolean, -- the hit comes from an M1 (default guard damage, R029)
	-- codex/movement-optin gap 9a: an M1 finisher with a wall behind the victim. The pin's stun (seconds) replaces
	-- the ragdoll once per combo; nil = no wall (or the gap is off).
	wallPin: number?,
}

export type Report = {
	result: Resolve.Result,
	damage: number,
	stun: number,
	ragdoll: number,
	ko: boolean,
	counterDamage: number,
	attackerKo: boolean,
	forcedBreak: boolean,
	ender: boolean,
	armored: boolean,
	wallPinned: boolean, -- gap 9a: the ragdoll became a wall pin (stun only, no launch)
	slamBlocked: boolean, -- R327/R353: a Downslam inside a slam knockdown or its wake-up: damage only, no ragdoll, no launch
}

local CombatRules = {}

local function stunVictim(
	victim: FighterState.State,
	now: number,
	stun: number,
	ragdoll: number,
	damage: number,
	cap: number,
	noDecay: boolean?
)
	local applied = StunTracker.apply(victim.stun, now, math.max(stun, ragdoll), damage, cap, noDecay)
	if applied.stun > 0 then
		victim.stunUntil = math.max(victim.stunUntil, applied.stunUntil)
		if ragdoll > 0 then
			FighterState.ragdoll(victim, now, math.min(ragdoll, applied.stun))
			if now < victim.slamLockUntil then
				-- R327: a longer knockdown during a Downslam's ragdoll moves its wake-up window with it.
				victim.slamLockUntil = victim.ragdollUntil
			end
		end
		victim.busyUntil = math.min(victim.busyUntil, now)
		victim.currentMove = nil
		victim.blocking = false
	end
	return applied
end

function CombatRules.applyHit(
	attacker: FighterState.State,
	victim: FighterState.State,
	hit: Types.Hit,
	context: Context
): Report
	local now = context.now
	local armor = math.max(FighterState.statusValue(victim, "Armor", now) or 0, context.victimMoveArmor)
	local wakeImmune = now < victim.wakeUntil
		or FighterState.slamWakeImmune(victim, now)
		or FighterState.getupImmune(victim, now)
	local outcome = Resolve.hit({
		now = now,
		invulnerable = FighterState.invulnerable(victim, now),
		counterDamage = FighterState.statusValue(victim, "Counter", now),
		blocking = victim.blocking,
		blockStartedAt = victim.blockStartedAt,
		parryEligible = victim.parryEligible,
		pingSeconds = context.victimPing,
		facingDot = context.facingDot,
		guard = victim.guard,
		armor = armor,
		shield = FighterState.statusValue(victim, "Shield", now) or 0,
		mark = FighterState.statusValue(victim, "Mark", now) or 0,
		wakeImmune = wakeImmune,
	}, {
		damage = hit.damage * context.damageScale,
		stun = hit.stun,
		ragdoll = hit.ragdoll or 0,
		guardDamage = hit.guardDamage,
		unblockable = context.unblockable,
		guardBreak = context.guardBreak,
		projectile = context.projectile,
		crowd = context.crowd,
		weaken = FighterState.statusValue(attacker, "Weaken", now) or 0,
		m1 = context.m1,
	})

	local report: Report = {
		result = outcome.result,
		damage = 0,
		stun = 0,
		ragdoll = 0,
		ko = false,
		counterDamage = 0,
		attackerKo = false,
		forcedBreak = false,
		ender = false,
		armored = armor > 0,
		wallPinned = false,
		slamBlocked = false,
	}

	if outcome.result == "Immune" then
		return report
	elseif outcome.result == "Countered" then
		FighterState.clearStatus(victim, "Counter")
		report.counterDamage = outcome.counterDamage
		if not FighterState.invulnerable(attacker, now) then
			attacker.hp = math.max(0, attacker.hp - outcome.counterDamage)
			stunVictim(
				attacker,
				now,
				Config.Parry.AttackerStun,
				0,
				outcome.counterDamage,
				FighterState.combatCap(victim)
			)
			if attacker.hp <= 0 then
				FighterState.knockOut(attacker)
				report.attackerKo = true
			end
		end
		return report
	elseif outcome.result == "Parried" then
		-- R029: a perfect block ends the combo and opens a short counter window for the blocker.
		victim.guard = outcome.guard
		FighterState.onParrySuccess(victim, now)
		StunTracker.reset(victim.stun, now)
		stunVictim(attacker, now, Config.Parry.AttackerStun, 0, 0, Config.ComboCap.Normal)
		return report
	elseif outcome.result == "Blocked" then
		-- R029: a normal block ends the combo; chip damage never counts toward the cap and can't KO.
		victim.guard = outcome.guard
		victim.guardHitAt = now
		StunTracker.reset(victim.stun, now)
		local chip = math.min(outcome.damage, math.max(0, victim.hp - 1))
		victim.hp -= chip
		report.damage = chip
		return report
	elseif outcome.result == "GuardBroken" then
		victim.guard = outcome.guard
		victim.guardHitAt = now
		victim.blocking = false
		victim.lastBlockEnd = now
		victim.blockLockedUntil = now + Config.Block.GuardBreakBlockLockout
		local applied = stunVictim(victim, now, outcome.stun, 0, 0, FighterState.combatCap(attacker))
		report.stun = applied.stun
		return report
	end

	-- Clean hit.
	if outcome.shieldUsed > 0 then
		local shield = victim.statuses.Shield
		if shield then
			shield.value -= outcome.shieldUsed
			if shield.value <= 0.001 then
				FighterState.clearStatus(victim, "Shield")
			end
		end
	end
	-- The combo cap is a hard ceiling: the hit that reaches it only deals what is left of the budget, so no
	-- combo ever totals more than 35% (45% in Surge). Found by the runtime harness (a 4% hit took 32% to 36%).
	local cap = FighterState.combatCap(attacker)
	local spent = if StunTracker.inCombo(victim.stun, now) then victim.stun.damage else 0
	local damage = math.min(outcome.damage, victim.hp, math.max(0, cap - spent))
	victim.hp -= damage
	report.damage = damage

	if not attacker.surgeActive then
		attacker.surge =
			Meters.add(attacker.surge, Meters.surgeFromDealt(damage + outcome.shieldUsed), Config.Surge.Max)
	end
	if not victim.surgeActive then
		victim.surge = Meters.add(victim.surge, Meters.surgeFromTaken(damage), Config.Surge.Max)
	end
	victim.evasive =
		Meters.add(victim.evasive, Meters.evasiveFromTaken(damage, victim.hp, context.crowd), Config.Evasive.Max)

	if victim.hp <= 0 then
		FighterState.knockOut(victim)
		report.ko = true
		return report
	end

	-- Super armor (Armor status or an armored move) shrugs off stun and ragdoll.
	local stun = if armor > 0 then 0 else outcome.stun
	local ragdoll = if armor > 0 then 0 else math.min(outcome.ragdoll, Config.Stun.MaxRagdoll)
	-- R327 (TSB parity): one Downslam per slam knockdown, from ANY attacker. A slam while an earlier slam's knockdown
	-- is still running (FighterState.slamLockUntil) lands as damage only: no stun, no re-ragdoll, no launch.
	-- R353 Y1 = Option B (decided 2:46 PM local): only the slam lock counts, so a skill launcher's ragdoll can still
	-- be slammed once (Tenfold M1 x3 -> Rising Cyclone -> jump-slam). Option A would add `or now < victim.ragdollUntil`.
	-- R353 Y3: a slam inside the slam wake-up window (zeroed by Resolve's wakeImmune) is presented and pushed the
	-- same way: slamBlocked, so CombatService skips the launch and HitFx carries NoKnock.
	local downslam = hit.downslam == true
	if downslam and (hit.ragdoll or 0) > 0 then
		local locked = outcome.ragdoll > 0 and now < victim.slamLockUntil
		local waking = outcome.ragdoll <= 0 and wakeImmune and not context.projectile
		if locked or waking then
			stun, ragdoll = 0, 0
			report.slamBlocked = true
		end
	end
	if hit.ender and ragdoll > 0 then
		-- Big finisher: knocked down, combo over, protected until standing again.
		local downUntil = FighterState.ragdoll(victim, now, ragdoll)
		ragdoll = downUntil - now
		victim.stunUntil = math.max(victim.stunUntil, downUntil)
		victim.busyUntil = math.min(victim.busyUntil, now)
		victim.blocking = false
		victim.protectedUntil = downUntil + Config.Stun.WakeImmunity
		StunTracker.reset(victim.stun, now)
		report.ragdoll = ragdoll
		report.stun = ragdoll
		report.ender = true
		return report
	end
	-- Gap 9a: the first wall pin of a combo trades the launch for a fixed stun against the wall. A second one in
	-- the same combo (or super armor) falls back to the normal finisher.
	local pin = context.wallPin
	local pinning = pin ~= nil
		and pin > 0
		and ragdoll > 0
		and not (StunTracker.inCombo(victim.stun, now) and victim.stun.pinned)
	if pinning then
		stun = pin :: number
		ragdoll = 0
	end
	local applied = stunVictim(victim, now, stun, ragdoll, damage, cap, pinning)
	if pinning then
		victim.stun.pinned = true
		report.wallPinned = true
	end
	report.stun = applied.stun
	report.ragdoll = if ragdoll > 0 and applied.stun > 0 then math.max(0, victim.ragdollUntil - now) else 0
	if downslam and report.ragdoll > 0 then
		-- R327: this knockdown is the victim's one slam; wake-up immunity follows it (FighterState.slamWakeImmune).
		victim.slamLockUntil = victim.ragdollUntil
	end
	if applied.forcedBreak then
		report.forcedBreak = true
		-- The 2.4 s rule / damage cap: the victim gets a short wake-up immunity once the stun runs out.
		victim.wakeUntil = applied.stunUntil + Config.Stun.WakeImmunity
	end
	if applied.capped then
		-- R029: hitting the cap grants a short full hit immunity (shared by Crowd Guard: the cap is per victim).
		victim.protectedUntil = math.max(victim.protectedUntil, now + Config.ComboCap.ImmunityAfterCap)
	end
	return report
end

return table.freeze(CombatRules)
