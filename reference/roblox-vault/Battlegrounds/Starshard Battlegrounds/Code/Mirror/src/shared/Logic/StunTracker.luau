--!strict
-- Per-victim combo tracking: stun decay inside a combo, the 2.4 s automatic Break Free, and a runtime
-- damage cap (belt and braces behind the data-level true-combo test).
local Config = require("../Config")

export type Tracker = {
	comboStart: number,
	stunUntil: number,
	scale: number,
	damage: number,
	hits: number,
	pinned: boolean, -- codex/movement-optin gap 9a: this combo already used its one wall pin
}

export type Applied = {
	stun: number, -- effective stun after decay (0 when the combo was force-ended)
	stunUntil: number,
	forcedBreak: boolean, -- the victim should break free now (cap or 2.4 s rule)
	capped: boolean, -- the combo damage cap was reached (R029: short hit immunity follows)
	newCombo: boolean,
}

local StunTracker = {}

function StunTracker.new(): Tracker
	return { comboStart = -math.huge, stunUntil = -math.huge, scale = 1, damage = 0, hits = 0, pinned = false }
end

function StunTracker.inCombo(tracker: Tracker, now: number): boolean
	return now <= tracker.stunUntil + Config.Stun.ComboWindow
end

-- Record a landed hit. `stun` includes ragdoll time. `cap` is the combo damage cap for this attacker. `noDecay`
-- (gap 9a wall pin) applies `stun` without the combo's decay; the 2.4 s rule and the cap still apply.
function StunTracker.apply(
	tracker: Tracker,
	now: number,
	stun: number,
	damage: number,
	cap: number,
	noDecay: boolean?
): Applied
	local newCombo = not StunTracker.inCombo(tracker, now)
	if newCombo then
		tracker.comboStart = now
		tracker.scale = 1
		tracker.damage = 0
		tracker.hits = 0
		tracker.pinned = false
	end
	tracker.hits += 1
	tracker.damage += math.max(0, damage)

	local effective = math.max(0, stun) * (if noDecay then 1 else tracker.scale)
	if stun > 0 then
		tracker.scale *= Config.Stun.DecayPerHit
	end
	local stunUntil = math.max(tracker.stunUntil, now + effective)
	local forced = false
	local capped = false
	local limit = tracker.comboStart + Config.Stun.AutoBreakFree
	if stunUntil > limit then
		stunUntil = math.max(now, limit)
		forced = true
	end
	if tracker.damage >= cap then
		stunUntil = now
		forced = true
		capped = true
	end
	tracker.stunUntil = stunUntil
	return {
		stun = math.max(0, stunUntil - now),
		stunUntil = stunUntil,
		forcedBreak = forced,
		capped = capped,
		newCombo = newCombo,
	}
end

-- The victim escaped (Break Free, KO, or forced): the next hit starts a fresh combo.
function StunTracker.reset(tracker: Tracker, now: number)
	tracker.stunUntil = now - Config.Stun.ComboWindow - 0.001
	tracker.scale = 1
	tracker.damage = 0
	tracker.hits = 0
	tracker.pinned = false
end

return table.freeze(StunTracker)
