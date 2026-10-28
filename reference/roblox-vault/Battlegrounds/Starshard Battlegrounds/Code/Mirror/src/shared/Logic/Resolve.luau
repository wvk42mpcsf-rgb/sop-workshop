--!strict
-- Decides what one incoming hit does to a defender: immune, countered, parried, blocked, guard-broken or a
-- clean hit (with armor, shields, marks and Crowd Guard applied). Pure: the server builds the snapshots
-- from its own state (never from client claims) and applies the outcome.
local Config = require("../Config")

export type Defender = {
	now: number,
	invulnerable: boolean, -- i-frames, Surge cinematic or spawn protection
	counterDamage: number?, -- a Counter status is up: negate this hit and punish for this much
	blocking: boolean,
	blockStartedAt: number,
	parryEligible: boolean, -- false when the block started inside the parry lockout (no mashing)
	pingSeconds: number,
	facingDot: number, -- dot(defender look, unit(attacker - defender)), ground plane
	guard: number,
	armor: number, -- 0..1, the largest active armor
	shield: number, -- damage a Shield status can still absorb
	mark: number, -- extra damage taken (0..1)
	wakeImmune: boolean, -- just stood up from a ragdoll: melee can't stun or ragdoll yet
}

export type Incoming = {
	damage: number,
	stun: number,
	ragdoll: number,
	guardDamage: number?,
	unblockable: boolean,
	guardBreak: boolean,
	projectile: boolean,
	crowd: boolean, -- Crowd Guard applies (2nd+ attacker in the window)
	weaken: number, -- attacker's outgoing damage reduction (0..1)
	m1: boolean, -- M1s drain Config.Block.M1GuardDamage by default, skills SkillGuardDamage (R029)
}

export type Result = "Immune" | "Countered" | "Parried" | "Blocked" | "GuardBroken" | "Hit"

export type Outcome = {
	result: Result,
	damage: number, -- health actually lost
	shieldUsed: number,
	stun: number,
	ragdoll: number,
	guard: number, -- defender's guard afterwards
	counterDamage: number, -- for "Countered": damage dealt back to the attacker
}

local Resolve = {}

function Resolve.parryWindow(pingSeconds: number): number
	local grace = if pingSeconds == pingSeconds then math.clamp(pingSeconds * 0.5, 0, Config.Parry.MaxPingGrace) else 0
	return Config.Parry.Window + grace
end

local function outcome(result: Result, guard: number): Outcome
	return { result = result, damage = 0, shieldUsed = 0, stun = 0, ragdoll = 0, guard = guard, counterDamage = 0 }
end

function Resolve.hit(defender: Defender, incoming: Incoming): Outcome
	if defender.invulnerable then
		return outcome("Immune", defender.guard)
	end
	if defender.counterDamage then
		local countered = outcome("Countered", defender.guard)
		countered.counterDamage = defender.counterDamage
		return countered
	end

	local blockable = not incoming.unblockable
	if blockable and defender.blocking and defender.facingDot > Config.Block.ArcDot then
		local sinceBlock = defender.now - defender.blockStartedAt
		if defender.parryEligible and sinceBlock >= 0 and sinceBlock <= Resolve.parryWindow(defender.pingSeconds) then
			return outcome("Parried", math.min(Config.Block.GuardMax, defender.guard + Config.Parry.GuardRefund))
		end
		if incoming.guardBreak then
			local broken = outcome("GuardBroken", Config.Block.GuardRefillAfterBreak)
			broken.stun = Config.Block.GuardBreakStun
			return broken
		end
		local drain = incoming.guardDamage
			or (if incoming.m1 then Config.Block.M1GuardDamage else Config.Block.SkillGuardDamage)
		local guard = defender.guard - drain
		if guard <= 0 then
			local broken = outcome("GuardBroken", Config.Block.GuardRefillAfterBreak)
			broken.stun = Config.Block.GuardBreakStun
			return broken
		end
		local blocked = outcome("Blocked", guard)
		blocked.damage = incoming.damage * Config.Block.ChipFraction
		return blocked
	end

	local damage = incoming.damage * (1 - math.clamp(incoming.weaken, 0, 0.9))
	local stun = incoming.stun
	local ragdoll = incoming.ragdoll
	if incoming.crowd then
		damage *= Config.CrowdGuard.DamageMultiplier
		stun *= Config.CrowdGuard.StunMultiplier
		ragdoll *= Config.CrowdGuard.StunMultiplier
	end
	damage *= (1 - math.clamp(defender.armor, 0, 0.95)) * (1 + math.clamp(defender.mark, 0, 1))
	if defender.wakeImmune and not incoming.projectile then
		stun, ragdoll = 0, 0
	end
	local shieldUsed = math.min(defender.shield, damage)
	local hit = outcome("Hit", defender.guard)
	hit.damage = damage - shieldUsed
	hit.shieldUsed = shieldUsed
	hit.stun = stun
	hit.ragdoll = ragdoll
	return hit
end

return table.freeze(Resolve)
