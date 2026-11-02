--!strict
-- The server-authoritative combat state machine for one fighter (player or dummy). Pure data + rules: every
-- client intent (attack, block, dash, Break Free, Surge) goes through a `try*` function that checks timing,
-- cooldowns and state, and only the server calls these. Server/Services/CombatService owns the instances.
--
-- States (derived from timestamps, so they can't get "stuck"):
--   KO > SurgeCinematic > Ragdolled > Stunned > Attacking > Blocking > Free
local Config = require("../Config")
local Cooldowns = require("./Cooldowns")
local Dash = require("./Dash")
local MoveLookup = require("./MoveLookup")
local StunTracker = require("./StunTracker")
local Types = require("../Data/Types")
local Validate = require("./Validate")

export type ActiveStatus = { kind: Types.StatusKind, untilTime: number, value: number }

export type FollowUpState = { moveId: string, left: number, untilTime: number, step: number }

export type State = {
	heroId: string,
	hp: number,
	guard: number,
	evasive: number,
	surge: number,
	surgeActive: boolean,
	surgeEndsAt: number,
	cinematicUntil: number,
	ko: boolean,
	busyUntil: number,
	currentMove: string?,
	stunUntil: number,
	ragdollUntil: number,
	blocking: boolean,
	blockStartedAt: number,
	parryEligible: boolean,
	parryLockoutUntil: number,
	guardHitAt: number,
	lastBlockEnd: number,
	blockLockedUntil: number, -- after a guard break (R029)
	counterWindowUntil: number, -- after a perfect block: may attack straight out of block (R029)
	iframesUntil: number,
	protectedUntil: number, -- spawn protection and combo-ender knockdowns
	wakeUntil: number, -- wake-up immunity after a ragdoll
	-- codex/release-fixes-r1: every knockdown's get-up. ragdollFrom = when the current continuous ragdoll began
	-- (caps it at Config.Stun.MaxRagdoll); getupUntil = its end + Config.Stun.WakeImmunity (FighterState.getupImmune).
	ragdollFrom: number,
	getupUntil: number,
	-- R327: when the current Downslam knockdown ends (-inf = none). Wake-up immunity runs for
	-- Config.Stun.WakeImmunity after it (FighterState.slamWakeImmune).
	slamLockUntil: number,
	cooldowns: Cooldowns.Cooldowns,
	chainIndex: number,
	lastM1End: number,
	statuses: { [string]: ActiveStatus },
	stun: StunTracker.Tracker,
	followUps: { [string]: FollowUpState }, -- by cooldown key (R050)
}

export type Phase = "KO" | "SurgeCinematic" | "Ragdolled" | "Stunned" | "Attacking" | "Blocking" | "Free"

local FighterState = {}

function FighterState.new(heroId: string, now: number): State
	return {
		heroId = heroId,
		hp = Config.Fighter.MaxHealth,
		guard = Config.Block.GuardMax,
		evasive = 0,
		surge = 0,
		surgeActive = false,
		surgeEndsAt = 0,
		cinematicUntil = 0,
		ko = false,
		busyUntil = 0,
		currentMove = nil,
		stunUntil = 0,
		ragdollUntil = 0,
		blocking = false,
		blockStartedAt = -math.huge,
		parryEligible = false,
		parryLockoutUntil = 0,
		guardHitAt = -math.huge,
		lastBlockEnd = -math.huge,
		blockLockedUntil = 0,
		counterWindowUntil = 0,
		iframesUntil = 0,
		protectedUntil = now + Config.Fighter.SpawnProtection,
		wakeUntil = 0,
		ragdollFrom = -math.huge,
		getupUntil = 0,
		slamLockUntil = -math.huge,
		cooldowns = Cooldowns.new(),
		chainIndex = 1,
		lastM1End = -math.huge,
		statuses = {},
		stun = StunTracker.new(),
		followUps = {},
	}
end

function FighterState.phase(s: State, now: number): Phase
	if s.ko then
		return "KO"
	elseif now < s.cinematicUntil then
		return "SurgeCinematic"
	elseif now < s.ragdollUntil then
		return "Ragdolled"
	elseif now < s.stunUntil then
		return "Stunned"
	elseif now < s.busyUntil then
		return "Attacking"
	elseif s.blocking then
		return "Blocking"
	end
	return "Free"
end

function FighterState.statusValue(s: State, kind: Types.StatusKind, now: number): number?
	local status = s.statuses[kind]
	if status and now < status.untilTime then
		return status.value
	end
	return nil
end

function FighterState.addStatus(s: State, status: Types.Status, now: number)
	s.statuses[status.kind] = { kind = status.kind, untilTime = now + status.duration, value = status.value or 0 }
end

function FighterState.clearStatus(s: State, kind: Types.StatusKind)
	s.statuses[kind] = nil
end

function FighterState.invulnerable(s: State, now: number): boolean
	return s.ko or now < s.iframesUntil or now < s.cinematicUntil or now < s.protectedUntil
end

function FighterState.combatCap(s: State): number
	return if s.surgeActive then Config.ComboCap.Surge else Config.ComboCap.Normal
end

local function busyOrDisabled(s: State, now: number): string?
	local phase = FighterState.phase(s, now)
	if phase == "Free" or phase == "Blocking" then
		return nil
	end
	return phase
end

-- An attack intent. Returns the move to perform or nil plus a reason (for logs and anti-exploit counters).
function FighterState.tryMove(
	s: State,
	hero: Types.Hero,
	slot: number,
	now: number,
	jumpHeld: boolean,
	airborne: boolean
): (Types.Move?, string?, number)
	if not Validate.slot(slot) then
		return nil, "bad_slot", 0
	end
	local blocked = busyOrDisabled(s, now)
	if blocked then
		return nil, blocked, 0
	end
	if s.blocking then
		if now >= s.counterWindowUntil then
			return nil, "Blocking", 0
		end
		FighterState.endBlock(s, now) -- perfect-block counter: attack straight out of block
	end
	if slot == 0 and now - s.lastM1End > Config.M1.ChainResetTime then
		s.chainIndex = 1
	end
	local move, endsChain = MoveLookup.resolve(hero, slot, {
		surge = s.surgeActive,
		chainIndex = s.chainIndex,
		jumpHeld = jumpHeld,
		airborne = airborne,
	})
	if not move then
		return nil, "no_move", 0
	end
	local key = MoveLookup.cooldownKey(slot, s.surgeActive)
	-- A live follow-up for this exact move: take the next step instead of a fresh use (ignores the cooldown).
	local follow = s.followUps[key]
	if follow and follow.moveId == move.id and move.followUp and follow.left > 0 and now <= follow.untilTime then
		follow.left -= 1
		follow.step += 1
		follow.untilTime = now + move.followUp.window
		if follow.left <= 0 then
			s.followUps[key] = nil
		end
		s.busyUntil = now + move.followUp.duration
		s.currentMove = move.id
		return move, nil, follow.step
	end
	s.followUps[key] = nil
	if not Cooldowns.ready(s.cooldowns, key, now) then
		return nil, "cooldown", 0
	end
	if slot ~= 0 and s.surgeActive and not Cooldowns.ready(s.cooldowns, "SurgeShared", now) then
		return nil, "cooldown", 0
	end
	s.busyUntil = now + move.duration
	s.currentMove = move.id
	if slot == 0 then
		s.chainIndex = if endsChain then 1 else s.chainIndex + 1
		s.lastM1End = s.busyUntil
		if endsChain then
			Cooldowns.start(s.cooldowns, key, now, move.cooldown)
		end
	else
		Cooldowns.start(s.cooldowns, key, now, move.cooldown)
		local followUp = move.followUp
		if followUp and followUp.auto and followUp.presses > 0 then
			s.followUps[key] =
				{ moveId = move.id, left = followUp.presses, untilTime = now + followUp.window, step = 0 }
		end
		if s.surgeActive then
			Cooldowns.start(s.cooldowns, "SurgeShared", now, Config.Surge.SharedLockout)
		end
	end
	return move, nil, 0
end

-- Lets `moveId` (on cooldown key `key`) be pressed again `presses` times until `untilTime` (Hexcharge arms
-- detonation this way while chips are live). Re-arming keeps the step count.
function FighterState.armFollowUp(s: State, key: string, moveId: string, presses: number, untilTime: number)
	local current = s.followUps[key]
	local step = if current and current.moveId == moveId then current.step else 0
	s.followUps[key] = { moveId = moveId, left = presses, untilTime = untilTime, step = step }
end

function FighterState.clearFollowUp(s: State, key: string)
	s.followUps[key] = nil
end

function FighterState.startBlock(s: State, now: number): (boolean, string?)
	local blocked = busyOrDisabled(s, now)
	if blocked then
		return false, blocked
	end
	if s.blocking then
		return false, "already"
	end
	if now < s.blockLockedUntil then
		return false, "guard_broken"
	end
	s.blocking = true
	s.blockStartedAt = now
	-- Parry only counts if you haven't fished for one recently (no mash-parrying).
	s.parryEligible = now >= s.parryLockoutUntil
	s.parryLockoutUntil = now + Config.Parry.Lockout
	return true, nil
end

function FighterState.endBlock(s: State, now: number)
	if s.blocking then
		s.blocking = false
		s.lastBlockEnd = now
	end
end

function FighterState.onParrySuccess(s: State, now: number)
	s.parryLockoutUntil = now -- a successful parry can be followed up by another
	s.counterWindowUntil = now + Config.Parry.CounterWindow
end

function FighterState.tryDash(s: State, direction: number, now: number): (number?, string?)
	if not Validate.dashDirection(direction) then
		return nil, "bad_direction"
	end
	local blocked = busyOrDisabled(s, now)
	if blocked then
		return nil, blocked
	end
	local key = Dash.cooldownKey(direction)
	if not Cooldowns.ready(s.cooldowns, key, now) then
		return nil, "cooldown"
	end
	Cooldowns.start(s.cooldowns, key, now, Dash.cooldown(direction))
	s.blocking = false
	s.busyUntil = now + Config.Dash.Duration
	s.iframesUntil = math.max(s.iframesUntil, now + Config.Dash.IFrames)
	return Dash.distance(direction, s.hp, Config.Fighter.MaxHealth), nil
end

-- Break Free: spend a full Evasive bar to escape stun or ragdoll with brief i-frames.
function FighterState.tryBreakFree(s: State, now: number): (boolean, string?)
	if s.ko then
		return false, "KO"
	end
	if s.evasive < Config.Evasive.Max then
		return false, "not_ready"
	end
	if now >= s.stunUntil and now >= s.ragdollUntil then
		return false, "not_stunned"
	end
	FighterState.escape(s, now)
	s.evasive = 0
	s.iframesUntil = now + Config.Evasive.IFrames
	return true, nil
end

-- R327: knockdown protection after a Downslam: for Config.Stun.WakeImmunity after the slam's ragdoll ends, new
-- hits deal damage but no stun or ragdoll (the same wake-up rule as the 2.4 s Break Free).
function FighterState.slamWakeImmune(s: State, now: number): boolean
	return now >= s.slamLockUntil and now < s.slamLockUntil + Config.Stun.WakeImmunity
end

-- codex/release-fixes-r1 (release test, v32 row 9 follow-up): for Config.Stun.WakeImmunity after ANY ragdoll ends
-- (not only a Downslam or the 2.4 s rule), melee hits deal damage but no stun or ragdoll: the Design Doc's get-up
-- immunity, enforced on the server. Before this a grounded hit 0.16 s after waking re-ragdolled for 0.44 s.
function FighterState.getupImmune(s: State, now: number): boolean
	return now >= s.ragdollUntil and now < s.getupUntil
end

-- A ragdoll from `now` for `seconds`: one continuous knockdown never lasts over Config.Stun.MaxRagdoll, however
-- many hits extend it (a slam into a launcher's ragdoll ran 1.63 s in the v32 run). Sets the get-up window.
function FighterState.ragdoll(s: State, now: number, seconds: number): number
	if now >= s.ragdollUntil then
		s.ragdollFrom = now
	end
	local untilTime = math.min(math.max(s.ragdollUntil, now + seconds), s.ragdollFrom + Config.Stun.MaxRagdoll)
	s.ragdollUntil = math.max(s.ragdollUntil, untilTime)
	s.getupUntil = math.max(s.getupUntil, s.ragdollUntil + Config.Stun.WakeImmunity)
	return s.ragdollUntil
end

-- Ends stun/ragdoll and the current combo (Break Free, the automatic 2.4 s rule, or a combo ender).
function FighterState.escape(s: State, now: number)
	if now < s.ragdollUntil then
		-- getting up early still gets the get-up window from the moment you stand
		s.getupUntil = now + Config.Stun.WakeImmunity
	end
	s.stunUntil = now
	s.ragdollUntil = math.min(s.ragdollUntil, now)
	s.slamLockUntil = math.min(s.slamLockUntil, now)
	s.busyUntil = math.min(s.busyUntil, now)
	StunTracker.reset(s.stun, now)
end

function FighterState.tryActivateSurge(s: State, now: number): (boolean, string?)
	if s.surgeActive then
		return false, "active"
	end
	if s.surge < Config.Surge.Max then
		return false, "not_ready"
	end
	local blocked = busyOrDisabled(s, now)
	if blocked then
		return false, blocked
	end
	s.surge = 0
	s.surgeActive = true
	s.blocking = false
	s.cinematicUntil = now + Config.Surge.CinematicTime
	s.surgeEndsAt = now + Config.Surge.CinematicTime + Config.Surge.Duration
	s.hp = math.min(Config.Fighter.MaxHealth, s.hp + Config.Surge.Heal)
	return true, nil
end

-- Called every server step.
function FighterState.tick(s: State, now: number, dt: number)
	if s.surgeActive and now >= s.surgeEndsAt then
		s.surgeActive = false
	end
	local quietSince = math.max(s.guardHitAt, s.lastBlockEnd)
	if not s.blocking and now - quietSince >= Config.Block.GuardRegenDelay then
		s.guard = math.min(Config.Block.GuardMax, s.guard + Config.Block.GuardRegenPerSecond * dt)
	end
	for kind, status in s.statuses do
		if now >= status.untilTime then
			s.statuses[kind] = nil
		end
	end
	-- Automatic Break Free: no combo may hold anyone longer than the limit.
	local held = math.max(s.stunUntil, s.ragdollUntil)
	if now < held and now - s.stun.comboStart >= Config.Stun.AutoBreakFree then
		FighterState.escape(s, now)
		s.wakeUntil = now + Config.Stun.WakeImmunity
	end
end

function FighterState.knockOut(s: State)
	s.ko = true
	s.hp = 0
	s.blocking = false
	s.surgeActive = false
	s.statuses = {}
end

return table.freeze(FighterState)
