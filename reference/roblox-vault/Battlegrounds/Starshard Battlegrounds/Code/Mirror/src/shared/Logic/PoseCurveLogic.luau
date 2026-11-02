--!strict
-- R213 pose-curves branch (Combat Feel Plan step 3, spec A2-A4): the pure timing curve behind CombatFx's attack
-- poses and the victim flinch. CombatFx only applies what this returns to Motor6D.Transform.
--
-- An attack pose is scaled by one number per frame, `strike`:
--   anticipation  0 .. Anticipation x at1: eases out to -pull (the pose mirrored, at most CounterPullDeg), with
--                 the root dipping RootDip studs;
--   wind-up held  until SnapTime before the contact;
--   snap          to Overshoot (110%) exactly at hits[i].at (ease in, so it accelerates into the contact);
--   contact hold  settles from Overshoot to 1 over Hold[weight] (capped by HoldShare of the time left);
--   between hits  multi-hit moves ease to BetweenHits, then snap again onto the next hit's own at;
--   recover       ease in-out from 1 to 0 by the move's duration.
-- Every time comes from the move's own hits[i].at and duration, which Common.m1 already multiplies by the hero's
-- pace, so a slow Stone (1.15) and a quick Talonix (0.94) contact exactly on the server's at. Hit-stop is applied
-- by the caller (it shifts the start while the fighter is frozen), never here.
--
-- Presentation-clock contract (R-review 2026-10-23, recorded): `age` is os.clock() since the MoveFx arrived,
-- minus every frame the posed fighter spent frozen in hit-stop (CombatFx.applyPoses shifts startedAt by dt while
-- Feel.frozen(model)). So poses stop with hit-stop and resume; contacts stay on the server's at plus the frozen
-- time. Audio cues (whoosh, thud) and the hit-vfx smear run on real time (task.delay from the MoveFx), not
-- shifted by hit-stop, and are cancelled through HitAudioLogic's swing seam instead.
--
-- Tight multi-hit gaps (R-review): when the gap to the next contact is shorter than hold + snap, both are capped
-- to that gap (hold at most GapHoldShare of it, snap the rest) and the snap starts from the value the curve
-- actually holds there, so the scale never jumps between hits.
local Types = require("../Data/Types")

export type Weight = "Light" | "Heavy" | "Ender"
export type FlinchShape = { snap: number, hold: number, recover: number }
export type CurveConfig = {
	Heroes: { [string]: boolean },
	Anticipation: number,
	CounterPullDeg: number,
	RootDip: number,
	SnapTime: number,
	Overshoot: number,
	Hold: { Light: number, Heavy: number, Ender: number },
	HoldShare: number,
	BetweenHits: number,
	Flinch: { Light: FlinchShape, Heavy: FlinchShape },
	Entry: number, -- gap 5 fix: seconds the stance hands a curve-driven joint over to the curve pose
}
export type Deg = { x: number, y: number, z: number }
export type CurvePose = { [string]: Deg }
export type Curve = {
	contacts: { number }, -- seconds from the move start, one per hit (sorted)
	duration: number,
	anticEnd: number,
	snap: number, -- seconds before each contact the snap starts
	hold: number,
	pull: number, -- the wind-up scale (negative), so the largest joint angle is CounterPullDeg
	overshoot: number,
	between: number,
	dip: number,
}
export type Sample = { strike: number, dip: number }

local GAP_HOLD_SHARE = 0.5 -- of a between-hits gap that the contact hold may take (the snap gets the rest)

local PoseCurveLogic = {}

local function finite(x: number, default: number): number
	if x ~= x or x == math.huge or x == -math.huge then
		return default
	end
	return x
end

local function easeOut(t: number): number
	t = math.clamp(t, 0, 1)
	return 1 - (1 - t) * (1 - t)
end

local function easeIn(t: number): number
	t = math.clamp(t, 0, 1)
	return t * t
end

local function easeInOut(t: number): number
	t = math.clamp(t, 0, 1)
	return t * t * (3 - 2 * t)
end

local function lerp(a: number, b: number, t: number): number
	return a + (b - a) * t
end

-- Whether the per-hero A/B flag puts this hero on curves (R211: Stone and Shield only).
function PoseCurveLogic.enabled(heroId: string?, cfg: CurveConfig): boolean
	return heroId ~= nil and cfg.Heroes[heroId] == true
end

-- The hold weight of a move: the launcher and slam are M1 enders; chain 4, grabs and ragdolling hits are heavy.
function PoseCurveLogic.moveWeight(move: Types.Move, chainIndex: number?): Weight
	local id = move.id
	if string.sub(id, -12) == ".M1.Launcher" or string.sub(id, -8) == ".M1.Slam" then
		return "Ender"
	end
	if chainIndex == 4 or move.kind == "Grab" then
		return "Heavy"
	end
	local hits = move.hits
	if hits then
		for _, hit in hits do
			if (hit.ragdoll or 0) > 0 then
				return "Heavy"
			end
		end
	end
	return "Light"
end

-- Builds the curve for one move start, or nil when the move has no contact inside its duration (the caller then
-- keeps the old blend). `maxAngleDeg` is the pose's largest joint angle.
function PoseCurveLogic.curve(move: Types.Move, weight: Weight, maxAngleDeg: number, cfg: CurveConfig): Curve?
	local duration = finite(move.duration, 0)
	local hits = move.hits
	if duration <= 0 or not hits or #hits == 0 then
		return nil
	end
	local contacts = {}
	for _, hit in hits do
		local at = finite(hit.at, -1)
		if at > 0 and at < duration then
			table.insert(contacts, at)
		end
	end
	if #contacts == 0 then
		return nil
	end
	table.sort(contacts)
	local first, last = contacts[1], contacts[#contacts]
	local anticEnd = first * math.clamp(cfg.Anticipation, 0, 0.9)
	local snap = math.clamp(cfg.SnapTime, 0, first - anticEnd)
	local hold = math.min(cfg.Hold[weight] or cfg.Hold.Light, (duration - last) * math.clamp(cfg.HoldShare, 0, 1))
	local pull = if maxAngleDeg > 0 then -math.min(cfg.CounterPullDeg / maxAngleDeg, 1) else 0
	return {
		contacts = contacts,
		duration = duration,
		anticEnd = anticEnd,
		snap = snap,
		hold = math.max(hold, 0),
		pull = pull,
		overshoot = cfg.Overshoot,
		between = cfg.BetweenHits,
		dip = cfg.RootDip,
	}
end

-- The pose scale at `age` seconds after the move start. 0 at the start and from the duration on; never NaN.
function PoseCurveLogic.sample(curve: Curve, age: number): Sample
	age = finite(age, 0)
	local contacts = curve.contacts
	local first = contacts[1]
	if age <= 0 or age >= curve.duration then
		return { strike = 0, dip = 0 }
	end
	-- Before the first contact: wind up, hold the wind-up, then snap.
	if age < first then
		local snapStart = first - curve.snap
		if age < curve.anticEnd then
			local t = if curve.anticEnd > 0 then age / curve.anticEnd else 1
			local e = easeOut(t)
			return { strike = curve.pull * e, dip = curve.dip * e }
		elseif age < snapStart or curve.snap <= 0 then
			return { strike = curve.pull, dip = curve.dip }
		end
		local t = easeIn((age - snapStart) / curve.snap)
		return { strike = lerp(curve.pull, curve.overshoot, t), dip = curve.dip * (1 - t) }
	end
	-- From a contact on: hold (settle), then either the next hit's dip + snap, or the recover.
	local index = 1
	for i = #contacts, 1, -1 do
		if age >= contacts[i] then
			index = i
			break
		end
	end
	local at = contacts[index]
	local nextAt = contacts[index + 1]
	-- R-review: hold and snap are capped to the gap to the next contact, so the settle always finishes and the snap
	-- always starts before that contact (no jump when gap < hold + snap).
	local gap = if nextAt then nextAt - at else math.huge
	local hold = math.min(curve.hold, gap * GAP_HOLD_SHARE)
	local holdEnd = at + hold
	if age < holdEnd then
		local t = if hold > 0 then (age - at) / hold else 1
		return { strike = lerp(curve.overshoot, 1, easeOut(t)), dip = 0 }
	end
	if nextAt then
		local snap = math.min(curve.snap, nextAt - holdEnd)
		local snapStart = nextAt - snap
		local span = snapStart - holdEnd
		if age < snapStart then
			local t = if span > 0 then (age - holdEnd) / span else 1
			return { strike = lerp(1, curve.between, easeInOut(t)), dip = 0 }
		end
		-- from the value actually held at snapStart: `between` after a between phase, 1 straight off the hold
		local from = if span > 0 then curve.between else 1
		local t = if snap > 0 then easeIn((age - snapStart) / snap) else 1
		return { strike = lerp(from, curve.overshoot, t), dip = 0 }
	end
	local span = curve.duration - holdEnd
	local t = if span > 0 then (age - holdEnd) / span else 1
	return { strike = 1 - easeInOut(t), dip = 0 }
end

-- The victim flinch scale at `age`: a fast snap in, a short hold, an eased recover. 0 outside; never NaN.
function PoseCurveLogic.flinch(age: number, shape: FlinchShape): number
	age = finite(age, 0)
	local total = shape.snap + shape.hold + shape.recover
	if age <= 0 or age >= total then
		return 0
	end
	if age < shape.snap then
		return easeOut(age / shape.snap)
	elseif age < shape.snap + shape.hold then
		return 1
	end
	return 1 - easeInOut((age - shape.snap - shape.hold) / shape.recover)
end

function PoseCurveLogic.flinchLength(shape: FlinchShape): number
	return shape.snap + shape.hold + shape.recover
end

-- Light hits flinch to the side away from the attacker (2 sides); heavy and ender hits stagger back.
-- `side` is the attacker's position along the victim's right vector (positive = attacker on the right).
function PoseCurveLogic.flinchPose(weight: Weight, side: number): "FlinchLeft" | "FlinchRight" | "Stagger"
	if weight ~= "Light" then
		return "Stagger"
	end
	return if side > 0 then "FlinchLeft" else "FlinchRight"
end

-- R-review: a KO'd (Health <= 0) or ragdolled (the server's "Ragdolled" attribute) fighter is limp. A limp
-- fighter gets no swing pose and no flinch, and any pose it had is cleared the frame it goes limp.
function PoseCurveLogic.limp(ragdolled: any, health: number?): boolean
	return ragdolled == true or (health ~= nil and health <= 0)
end

-- R-review: whether one landed hit flinches its victim. Per hit, not per move: a Surge's plain hits flinch and only
-- its ragdolling hit (`goesLimp`, HitAudioLogic.thudsHit) skips; a victim that is already limp (a second attacker
-- landing during the ragdoll) never flinches.
function PoseCurveLogic.shouldFlinch(
	kind: number,
	attackerOnCurves: boolean,
	goesLimp: boolean,
	victimLimp: boolean
): boolean
	return PoseCurveLogic.flinches(kind) and attackerOnCurves and not goesLimp and not victimLimp
end

-- Which hit kinds flinch: a landed hit (0) and a guard break (3). Blocked, parried, counter, immune don't.
function PoseCurveLogic.flinches(kind: number): boolean
	return kind == 0 or kind == 3
end

-- R213 pose curves (Combat Feel Plan step 3): the A/B heroes' attack poses, in degrees so the curve can scale
-- them past 1 (the 110% snap) and below 0 (the wind-up counter-pull) exactly. Adds hips, Root yaw and Neck (the neck
-- turns against the waist and root so the head stays on the target). R15 joint names. Moved here unchanged from
-- Controllers/CombatFx (gap 5 fix) so the composition test can walk every pose.
local function deg(x: number, y: number, z: number): Deg
	return table.freeze({ x = x, y = y, z = z })
end
PoseCurveLogic.POSES = table.freeze({
	JabRight = table.freeze({
		RightShoulder = deg(90, 0, 0),
		LeftShoulder = deg(20, 0, 0),
		Waist = deg(0, -25, 0),
		Root = deg(0, -12, 0),
		Neck = deg(0, 25, 0),
		LeftHip = deg(-15, 0, 0),
		RightHip = deg(10, 0, 0),
	}),
	JabLeft = table.freeze({
		LeftShoulder = deg(90, 0, 0),
		RightShoulder = deg(20, 0, 0),
		Waist = deg(0, 25, 0),
		Root = deg(0, 12, 0),
		Neck = deg(0, -25, 0),
		RightHip = deg(-15, 0, 0),
		LeftHip = deg(10, 0, 0),
	}),
	Heavy = table.freeze({
		RightShoulder = deg(120, 0, -20),
		LeftShoulder = deg(120, 0, 20),
		Waist = deg(-15, 0, 0),
		Root = deg(-6, 0, 0),
		Neck = deg(12, 0, 0),
		LeftHip = deg(-20, 0, 0),
		RightHip = deg(15, 0, 0),
	}),
	Rush = table.freeze({
		RightShoulder = deg(60, 0, 0),
		LeftShoulder = deg(60, 0, 0),
		Waist = deg(-25, 0, 0),
		Root = deg(-8, 0, 0),
		Neck = deg(20, 0, 0),
		LeftHip = deg(-20, 0, 0),
		RightHip = deg(20, 0, 0),
	}),
	-- Victim flinch: two light sides (away from the attacker) and one heavy stagger back.
	FlinchLeft = table.freeze({
		Waist = deg(0, 0, 12),
		Neck = deg(0, 0, 10),
		Root = deg(0, 10, 0),
	}),
	FlinchRight = table.freeze({
		Waist = deg(0, 0, -12),
		Neck = deg(0, 0, -10),
		Root = deg(0, -10, 0),
	}),
	Stagger = table.freeze({
		Waist = deg(14, 0, 0),
		Neck = deg(12, 0, 0),
		Root = deg(6, 0, 0),
		LeftShoulder = deg(-15, 0, 0),
		RightShoulder = deg(-15, 0, 0),
	}),
}) :: { [string]: CurvePose }

-- Which pose a move start plays (moved unchanged from Controllers/CombatFx). Names without a curve pose
-- ("Cast", "Power", "Guard") use CombatFx's legacy blend.
function PoseCurveLogic.poseFor(move: Types.Move?, id: string): string
	if not move then
		return if string.find(id, "Dash", 1, true) then "Rush" else "Power"
	end
	if move.kind == "Projectile" then
		return "Cast"
	elseif move.kind == "Rush" then
		return "Rush"
	elseif move.kind == "Self" then
		return "Power"
	elseif move.kind == "Grab" then
		return "Heavy"
	elseif string.find(id, ".M1.", 1, true) then
		local index = tonumber(string.match(id, "%.M1%.(%d)$") or "")
		if index == 4 or index == nil then
			return "Heavy"
		end
		return if index % 2 == 1 then "JabRight" else "JabLeft"
	end
	return "Heavy"
end

-- Largest joint angle of a pose, degrees.
function PoseCurveLogic.maxAngle(pose: CurvePose): number
	local most = 0
	for _, a in pose do
		most = math.max(most, math.abs(a.x), math.abs(a.y), math.abs(a.z))
	end
	return most
end

-- Gap 5 fix (Claude's Gap Branch Spec Check, RED): how much of the stance is still under a curve-driven joint.
-- 1 at the pose's first frame, 0 once `entry` seconds have passed, so the curve pose REPLACES the stance on the
-- joints it drives instead of composing on it. A refused prediction (fade 1 -> 0) brings the stance back as the
-- pose fades, so the joint lands on the stance, never on identity.
--
-- R235 (Claude's re-check of 554a950, RED): the curve's own recover brings the stance back, so the last frame
-- lands ON the stance (strike 0, share 1) instead of on neutral. `recoverT` (PoseCurveLogic.recoverT) is 0 until
-- the last contact's hold ends and reaches 1 at the duration: share = 1 - into * fade * (1 - recoverT). A chained
-- move that starts during the hand-back then starts where the joint really is (no ~100 deg buckler pop), and a
-- single attack never dips the arm to neutral. Omitted (flinch) = 0, the 554a950 behaviour.
function PoseCurveLogic.stanceShare(age: number, entry: number, fade: number, recoverT: number?): number
	local into = if entry > 0 then math.clamp(age / entry, 0, 1) else 1
	local back = math.clamp(finite(recoverT or 0, 0), 0, 1)
	return 1 - into * math.clamp(fade, 0, 1) * (1 - back)
end

-- R235: how far the curve's final recover is at `age`: 0 until the last contact's hold ends, then the same
-- easeInOut the strike uses to fall to 0, exactly 1 from the duration on. Never NaN.
function PoseCurveLogic.recoverT(curve: Curve, age: number): number
	age = finite(age, 0)
	local contacts = curve.contacts
	local lastAt = contacts[#contacts]
	if lastAt == nil or age >= curve.duration then
		return if age >= curve.duration then 1 else 0
	end
	local holdEnd = lastAt + math.max(curve.hold, 0)
	if age <= holdEnd then
		return 0
	end
	local span = curve.duration - holdEnd
	return if span > 0 then easeInOut((age - holdEnd) / span) else 1
end

-- A curve-driven joint's Transform: the stance layer (Vfx/Stance's own contribution, `Stance.base`) weighted by
-- `share`, then the root dip (Root only), then the curve angles at `strike`. With share 0 this is exactly the
-- pre-stance curve pose; Root keeps only the curve's dip (the stance's lift fades out with the rest of it).
function PoseCurveLogic.compose(
	stance: CFrame,
	angles: Deg,
	strike: number,
	dip: number,
	isRoot: boolean,
	share: number
): CFrame
	local base = CFrame.new():Lerp(stance, math.clamp(share, 0, 1))
	local lift = if isRoot and dip ~= 0 then CFrame.new(0, -dip, 0) else CFrame.new()
	return base
		* lift
		* CFrame.Angles(math.rad(angles.x * strike), math.rad(angles.y * strike), math.rad(angles.z * strike))
end

-- R240 (guard-feedback MUST FIX): a new pose blends FROM the pose actually SHOWING on each joint (last frame's
-- rendered value, Stance.rendered), not from the stance layer or the old curve's end. A chained attack that
-- interrupts an entry, a hit-stop-frozen pose or a recover / hand-back in progress used to open on Stance.base and
-- jump. `entryBlend` goes from that rendered value to the new pose's own value at this age, smoothstepped over
-- `window`. The window ends no later than the first contact, so every contact frame is the authored pose (timing
-- and angles unchanged); on frame 0 (and while hit-stop holds the new pose at age <= 0) it is exactly what showed.

-- How long the blend takes: the stance's own Return, but over by `firstAt` (a curve's first contact; half the
-- length of a flinch / legacy pose), and never shorter than `entry` (the 60 ms stance handover).
function PoseCurveLogic.entryWindow(firstAt: number, ret: number, entry: number): number
	firstAt = finite(firstAt, entry)
	return math.max(finite(entry, 0), math.min(finite(ret, 0), firstAt))
end

-- The weight still on the rendered start: 1 at age <= 0 down to 0 at `window`, smoothstepped. Never NaN.
function PoseCurveLogic.entryResidual(age: number, window: number): number
	age = finite(age, 0)
	if window ~= window or window <= 0 then
		return if age > 0 then 0 else 1
	end
	return 1 - easeInOut(age / window)
end

function PoseCurveLogic.entryBlend(rendered: CFrame, target: CFrame, age: number, window: number): CFrame
	local keep = PoseCurveLogic.entryResidual(age, window)
	if keep <= 0 then
		return target
	end
	return target:Lerp(rendered, keep)
end

-- R232 (Codex R-review, block-vfx-fix MUST FIX 2): the perfect-block reactions run on the wall clock. Recoil
-- (Config.Parry.AttackerStun, 0.6 s) and PushOut (ParryFeel.PushOut, 0.15 s) are the S14 contract lengths; a
-- hit-stop freeze must not stretch them (the 90 ms parry freeze made them ~0.69 / ~0.24 s). Every other pose keeps
-- holding through hit-stop as before.
PoseCurveLogic.WALL_CLOCK = table.freeze({ Recoil = true, PushOut = true })

function PoseCurveLogic.wallClock(poseName: string): boolean
	return PoseCurveLogic.WALL_CLOCK[poseName] == true
end

-- How far a pose's start moves this frame: dt while its rig is frozen (hold where it is), 0 for wall-clock poses.
function PoseCurveLogic.freezeShift(frozen: boolean, wallClock: boolean?, dt: number): number
	if frozen and wallClock ~= true then
		return dt
	end
	return 0
end

return table.freeze(PoseCurveLogic)
