-- S18 · R235 (Claude's re-check of guard-feedback 554a950, RED; branch codex/guard-feedback): after 554a950 the
-- curve pose replaced the stance from the 60 ms entry to the END of the move, so the recover headed to neutral and
-- the hand-back started there. A chained M1 starting during that 0.25 s hand-back opened on the full stance on its
-- frame 0: up to ~100 deg in one frame on Shieldwright's buckler shoulder. The fix brings the stance back over the
-- curve's own recover (share = 1 - into * fade * (1 - recoverT)) so every curve ends on the stance.
--
-- Runs the REAL shared modules (PoseCurveLogic, StanceLogic, Config) with Roblox CFrames through CombatFx's frame
-- order: hand-back returns first (StanceLogic.returnAlpha from the pose's last value to the live stance), then the
-- active curve pose on the joints it drives (compose over the live stance layer), stance everywhere else. For
-- Shield and Stone, M1.1 -> M1.4 with every next move starting 0..10 frames after the previous one ended:
--   at every handover frame (a move's frame 0, its last frame, the hand-back and the gap frames) every joint
--     moves <= 15 deg per frame; while a move runs (age > 0) a joint moves at most max(15, what the same move does
--     from a settled stance at that age + 1 deg), because the authored curve itself is faster than 15 deg/frame in
--     places (Shield jab recover 15.9, the 60 ms entry onto the buckler shoulder ~38) and a chain must add nothing
--     on top of it; and
--   every curve's last frame is within 1 deg (0.01 studs) of the stance.
local roblox = require("@lune/roblox")

local CFrame = roblox.CFrame
local FRAME = 1 / 60
local MAX_STEP_DEG = 15
local END_DEG = 1 -- frame-aligned arrival
local END_TAIL_DEG = 3 -- sub-frame arrival: one frame of the recover's smoothstep tail

local cases = {}

local function stanceLayer(v: any): any
	if not v then
		return CFrame.new()
	end
	return CFrame.new(0, v.lift or 0, 0) * CFrame.Angles(math.rad(v.x), math.rad(v.y), math.rad(v.z))
end

local function angleBetween(p: any, q: any): number
	local _, angle = (p:Inverse() * q):ToAxisAngle()
	local deg = math.deg(math.abs(angle)) % 360
	return if deg > 180 then 360 - deg else deg -- the shortest rotation
end

-- R240 (guard-feedback MUST FIX): CombatFx's frame order, now with every way a next attack can start:
--   "visual"    the next move `gap` frames after the previous curve's last frame (the R235 chain);
--   "wall"      the next move on the server / prediction wall clock: `gap` frames after the previous move's
--               DURATION from its start (PredictLogic.busyUntil, the server's acceptance), whatever its pose is
--               showing. With hit-stop (`freeze` frames held per contact, Feel.onHit freezes both bodies) or a
--               negative gap, that lands mid-recover, mid-hold or on a still-frozen pose;
--   "interrupt" the next move `gap` frames after the previous one STARTED (inside its 60 ms entry);
--   "refuse"    the first move is a refused prediction: it blends out from frame `refuseAt` (PredictLogic.fadeAlpha
--               over BlendOut, then hands back) and the next press starts `gap` frames after the refusal (mid-fade
--               or mid-hand-back), the rest of the chain then "visual" gap 0.
-- Each new pose starts from what each joint RENDERED last frame and blends onto its own value
-- (PoseCurveLogic.entryBlend over PoseCurveLogic.entryWindow, CombatFx.entered).
-- Branch heads without entryBlend (dd370f3) open on the stance layer: that is what fails.
--
-- Tolerances (R240, definitions in guard-feedback's BRANCH.md):
--   STRICT FIRST-RENDER HANDOVER: the first rendered frame after ANY attack start, whatever its age on that frame
--     (0, a sub-frame `phase` > 0, or <= 0 under hit-stop), is held to <= 15 deg per joint against the previous
--     rendered frame, on EVERY joint (the new pose's and the old pose's hand-back). Tracked explicitly
--     (`justStarted`), never inferred from age. Hand-back, gap and idle frames are held to the same 15 deg.
--   RUNNING frames (every later frame of a pose): max(15, authored + carried + 1) deg, where `authored` is the
--     same move from a settled stance between the ages actually rendered (0 while frozen) and `carried` is the
--     entry blend's own share of the step (the change in blend weight x the rendered-start-to-pose angle);
--     `carried` is separately bounded by the smoothstep's peak slope (1.5 x angle x frame / window), so the
--     blend cannot hide a pop.
--   FINITE-SAMPLE ENDPOINT SCOPE: only a curve that COMPLETES (its next rendered frame has visual age > duration,
--     not faded out, not replaced) has an endpoint: its last rendered frame within 1 deg / 0.01 studs of the stance
--     when frame-aligned (phase 0, hit-stop holds whole frames), within 3 deg when the start is sub-frame (that
--     last frame is up to 1/60 s before the duration, inside the recover's smoothstep tail: a sampling tolerance,
--     not a pose tolerance). A replaced or refused curve has no endpoint; its successor's first render is strict.
local function simulate(world: any, heroId: string, opts: { [string]: any }): { [string]: any }
	local Config = world.require("ReplicatedStorage.Shared.Config")
	local HeroRegistry = world.require("ReplicatedStorage.Shared.Data.HeroRegistry")
	local PoseCurveLogic = world.require("ReplicatedStorage.Shared.Logic.PoseCurveLogic")
	local FeelLogic = world.require("ReplicatedStorage.Shared.Logic.FeelLogic")
	local StanceLogic = world.require("ReplicatedStorage.Shared.Logic.StanceLogic")
	local PredictLogic = world.require("ReplicatedStorage.Shared.Logic.PredictLogic")
	local curveCfg = Config.Feel.PoseCurves
	local stanceCfg = Config.Feel.Stance
	local predictCfg = Config.Feel.Predict
	local mode, gap, phase, freeze = opts.mode, opts.gap or 0, opts.phase or 0, opts.freeze or 0
	local blend = PoseCurveLogic.entryBlend -- nil on dd370f3: the pose opens on the stance layer
	local hero = HeroRegistry.get(heroId)
	local stance = StanceLogic.forHero(heroId)
	local moves = {}
	for i, move in hero.m1.chain do
		local poseName = PoseCurveLogic.poseFor(move, move.id)
		local pose = PoseCurveLogic.POSES[poseName]
		assert(pose, `{heroId} M1.{i} has a curve pose`)
		local weight = PoseCurveLogic.moveWeight(move, FeelLogic.chainIndexOf(hero, move))
		local curve = PoseCurveLogic.curve(move, weight, PoseCurveLogic.maxAngle(pose), curveCfg)
		assert(curve, `{heroId} M1.{i} has a curve`)
		table.insert(moves, { id = move.id, pose = pose, curve = curve })
	end
	assert(#moves >= 4, `{heroId}: M1.1 -> M1.4`)
	local joints: { [string]: boolean } = {}
	for _, m in moves do
		for joint in m.pose do
			joints[joint] = true
		end
	end
	local function shareAt(c: any, at: number, fade: number): number
		return PoseCurveLogic.stanceShare(
			at,
			curveCfg.Entry,
			fade,
			if PoseCurveLogic.recoverT then PoseCurveLogic.recoverT(c, at) else nil
		)
	end
	local function poseAt(a: any, c: any, layer: any, isRoot: boolean, at: number, fade: number): any
		local sample = PoseCurveLogic.sample(c, at)
		return PoseCurveLogic.compose(layer, a, sample.strike * fade, sample.dip * fade, isRoot, shareAt(c, at, fade))
	end
	local values: { [string]: any } = {}
	local returning: { [string]: { from: any, at: number } } = {}
	local r = {
		first = 0,
		firstAt = "",
		run = 0,
		runAt = "",
		handover = 0,
		handoverAt = "",
		ends = 0,
		endAt = "",
		completed = 0,
		replaced = 0,
		frozenStarts = 0,
		carryBound = 0,
		starts = 0,
	}
	local t = 1.3 -- a mid-breath stance phase
	local prevKey = StanceLogic.sample(stance, t - 1 / 60, stanceCfg)
	local index, nextStart = 1, t
	local active: any = nil
	local frozenUntil = -1
	for frame = 0, 900 do
		local key = StanceLogic.sample(stance, t, stanceCfg)
		local justStarted = false
		if index <= #moves and nextStart and t >= nextStart - 1e-9 then
			local m = moves[index]
			if active then
				-- clearPose: the replaced pose hands back from its last write (gap 5)
				for joint in active.m.pose do
					returning[joint] = { from = active.last[joint] or values[joint], at = t }
				end
				r.replaced += 1
			end
			local entry, window = {}, nil
			if blend then
				window = PoseCurveLogic.entryWindow(m.curve.contacts[1], stanceCfg.Return, curveCfg.Entry)
				for joint in m.pose do
					local layer = stanceLayer(prevKey[joint]) -- Stance.base: last frame's layer
					entry[joint] = values[joint] or layer
				end
			end
			active = {
				m = m,
				startedAt = t - phase * FRAME,
				wallStart = t,
				last = {},
				entry = entry,
				window = window,
				prevAge = nil,
				prevFade = 1,
				fadeFrom = nil,
				predicted = mode == "refuse" and index == 1,
			}
			if t < frozenUntil then
				r.frozenStarts += 1
			end
			justStarted = true
			r.starts += 1
			index += 1
			nextStart = nil
			if index <= #moves then
				if mode == "wall" then
					nextStart = t + m.curve.duration + gap * FRAME
				elseif mode == "interrupt" then
					nextStart = t + gap * FRAME -- every move but the last is cut inside its entry
				elseif mode == "refuse" and active.predicted then
					active.refuseAt = t + opts.refuseAt * FRAME
					nextStart = active.refuseAt + gap * FRAME
				end
			end
		end
		-- hit-stop (Feel.frozen): the pose holds where it is; a pose started this frame is held at age <= 0 too
		if active and t < frozenUntil - 1e-9 then
			active.startedAt += FRAME
		end
		if active and active.predicted and active.refuseAt and t >= active.refuseAt - 1e-9 and not active.fadeFrom then
			active.fadeFrom = t -- expirePrediction, before this frame's poses
		end
		local written: { [string]: any } = {}
		local allowance: { [string]: number } = {}
		for joint, back in returning do
			local alpha = StanceLogic.returnAlpha(t - back.at, stanceCfg)
			written[joint] = back.from:Lerp(stanceLayer(key[joint]), alpha)
			if alpha >= 1 then
				returning[joint] = nil
			end
		end
		if active then
			local age = t - active.startedAt
			local fade = if active.fadeFrom then PredictLogic.fadeAlpha(t - active.fadeFrom, predictCfg) else 1
			local c = active.m.curve
			if age > c.duration or fade <= 0 then
				for joint in active.m.pose do
					local value = active.last[joint] or values[joint]
					if fade > 0 and age > c.duration then
						-- a COMPLETED curve: its last frame (CombatFx's final write) sits on the stance
						local want = stanceLayer(prevKey[joint])
						local off = angleBetween(value, want)
						local drift = (value.Position - want.Position).Magnitude
						off = math.max(off, if drift > 0.01 then 99 else 0)
						if off > r.ends then
							r.ends = off
							r.endAt = `{active.m.id} {joint} at {string.format("%.3f", active.prevAge or 0)} s`
						end
					end
					returning[joint] = { from = value, at = t }
					written[joint] = value
				end
				if fade > 0 then
					r.completed += 1
				end
				active = nil
				if
					mode == "visual"
					or (mode == "refuse" and nextStart == nil)
					or (mode == "interrupt" and nextStart == nil)
				then
					nextStart = if index <= #moves then t + (if mode == "visual" then gap else 0) * FRAME else nil
				end
			else
				-- hit-stop on each contact the visual curve crosses this frame (both bodies freeze)
				local prevAge = active.prevAge
				if freeze > 0 and prevAge then
					for _, contact in c.contacts do
						if prevAge < contact and age >= contact then
							frozenUntil = t + freeze * FRAME
						end
					end
				end
				for joint, a in active.m.pose do
					local layer = stanceLayer(key[joint])
					local isRoot = joint == "Root"
					local target = poseAt(a, c, layer, isRoot, age, fade)
					local from0 = active.entry[joint]
					local value = if from0 then blend(from0, target, age, active.window) else target
					if not justStarted then
						local from = poseAt(a, c, layer, isRoot, prevAge or age, active.prevFade)
						local authored = angleBetween(from, target)
						local carried = 0
						if from0 then
							local dw = math.abs(
								PoseCurveLogic.entryResidual(prevAge or age, active.window)
									- PoseCurveLogic.entryResidual(age, active.window)
							)
							local span = angleBetween(from0, target)
							carried = dw * span
							local bound = span * 1.5 * FRAME / active.window + 1e-6
							r.carryBound = math.max(r.carryBound, carried - bound)
						end
						allowance[joint] = math.max(authored + carried + 1, MAX_STEP_DEG)
					end
					written[joint] = value
					active.last[joint] = value
					returning[joint] = nil
				end
				active.prevAge = age
				active.prevFade = fade
			end
		end
		for joint in joints do
			local value = written[joint] or stanceLayer(key[joint])
			local before = values[joint]
			if before then
				local step = angleBetween(before, value)
				local limit = allowance[joint]
				local where = `{joint} frame {frame} (move {index - 1}, age {if active
					then string.format("%.3f", t - active.startedAt)
					else "-"})`
				if justStarted then
					if step > r.first then
						r.first, r.firstAt = step, where
					end
				elseif limit then
					local excess = step - limit
					if excess > r.run then
						r.run, r.runAt = excess, where
					end
				elseif step > r.handover then
					r.handover, r.handoverAt = step, where
				end
			end
			values[joint] = value
		end
		prevKey = key
		if not active and index > #moves and next(returning) == nil then
			break
		end
		t += FRAME
	end
	assert(index > #moves and not active, `{heroId} {mode}: the whole chain ran`)
	return r
end

local function check(label: string, res: { [string]: any }, endLimit: number?)
	assert(
		res.first <= MAX_STEP_DEG,
		`{label}: first render moved {string.format("%.1f", res.first)} deg ({res.firstAt})`
	)
	assert(res.run <= 1e-9, `{label}: a running frame exceeded its allowance by {res.run} deg ({res.runAt})`)
	assert(
		res.handover <= MAX_STEP_DEG,
		`{label}: a hand-back frame moved {string.format("%.1f", res.handover)} deg ({res.handoverAt})`
	)
	assert(res.carryBound <= 1e-9, `{label}: the carried entry offset outran its smoothstep bound`)
	if endLimit then
		assert(res.ends <= endLimit, `{label}: a completed curve ended {res.ends} deg off the stance ({res.endAt})`)
	end
end

cases["S18 R235/R240: Shield and Stone M1 chains starting 0-10 frames into the hand-back never pop, every curve ends on the stance"] = function(
	world
)
	local runs = 0
	for _, heroId in { "Shield", "Stone" } do
		for gap = 0, 10 do
			local res = simulate(world, heroId, { mode = "visual", gap = gap })
			check(`{heroId} gap {gap}`, res, END_DEG)
			assert(res.completed == res.starts and res.replaced == 0, "every curve completed")
			runs += 1
			-- Sub-frame arrival phases: the first render has POSITIVE age and is still strict (justStarted).
			for _, phase in { 0.2, 0.4, 0.6, 0.8 } do
				check(
					`{heroId} gap {gap} phase {phase}`,
					simulate(world, heroId, { mode = "visual", gap = gap, phase = phase }),
					END_TAIL_DEG
				)
				runs += 1
			end
		end
	end
	assert(runs == 110, "both heroes x 11 gaps x 5 phases")
end

cases["S18 R240: the next M1 on the server / prediction wall clock while the old pose is hit-stop FROZEN or mid-recover opens from the rendered pose"] = function(
	world
)
	local runs, replaced, frozenStarts = 0, 0, 0
	for _, heroId in { "Shield", "Stone" } do
		-- 0 = no hit-stop; 3 / 6 / 9 frames = HitStopLight / HitStopHeavy / HitStopEnder (0.04 / 0.09 / 0.14 s)
		for _, freeze in { 0, 3, 6, 9 } do
			for gap = -10, 4 do
				for _, phase in { 0, 0.5 } do
					local res = simulate(world, heroId, { mode = "wall", gap = gap, phase = phase, freeze = freeze })
					check(
						`{heroId} wall freeze {freeze} gap {gap} phase {phase}`,
						res,
						if phase == 0 then END_DEG else END_TAIL_DEG
					)
					replaced += res.replaced
					frozenStarts += res.frozenStarts
					runs += 1
				end
			end
		end
	end
	assert(runs == 2 * 4 * 15 * 2, "every hero x hit-stop x gap x phase")
	assert(replaced > 100, `chains really started over unfinished poses ({replaced})`)
	assert(frozenStarts > 0, "some next moves started while the old pose was still frozen")
end

cases["S18 R240: a next attack interrupting the 60 ms entry (1-3 frames in) opens from the rendered pose"] = function(
	world
)
	for _, heroId in { "Shield", "Stone" } do
		for gap = 1, 3 do
			for _, phase in { 0, 0.5 } do
				local res = simulate(world, heroId, { mode = "interrupt", gap = gap, phase = phase })
				check(`{heroId} interrupt {gap} phase {phase}`, res, if phase == 0 then END_DEG else END_TAIL_DEG)
				assert(res.replaced == res.starts - 1, `{heroId} interrupt {gap}: every entry but the last cut`)
			end
		end
	end
end

cases["S18 R240: a refused prediction blending out (or handing back) then a new press opens from the rendered pose"] = function(
	world
)
	for _, heroId in { "Shield", "Stone" } do
		for _, refuseAt in { 3, 9, 15 } do
			for gap = 0, 10 do
				local res = simulate(world, heroId, { mode = "refuse", refuseAt = refuseAt, gap = gap })
				check(`{heroId} refuse {refuseAt} +{gap}`, res, END_DEG)
			end
		end
	end
end

cases["S18 R240 control: without the rendered entry, a wall-clock chain over a frozen Shield jab opens > 15 deg off"] = function(
	world
)
	local PoseCurveLogic = world.require("ReplicatedStorage.Shared.Logic.PoseCurveLogic")
	-- The review's case: Shield LeftShoulder stance (65,-90,-12), JabRight's (20,0,0) at prior age 0.27 of 0.32
	-- (a 50 ms freeze): recoverT 0.70845, ~30 deg off the full stance. Opening on the stance layer jumps that far.
	local layer = CFrame.Angles(math.rad(65), math.rad(-90), math.rad(-12))
	local a = { x = 20, y = 0, z = 0 }
	local shown = PoseCurveLogic.compose(layer, a, 0, 0, false, 1 - (1 - 0.70845))
	local old = PoseCurveLogic.compose(layer, a, 0, 0, false, PoseCurveLogic.stanceShare(0, 0.06, 1, 0))
	assert(angleBetween(shown, old) > 15, `the old first frame jumps {angleBetween(shown, old)} deg`)
	if PoseCurveLogic.entryBlend then
		assert(
			angleBetween(PoseCurveLogic.entryBlend(shown, old, 0, 0.12), shown) < 1e-3,
			"R240 opens on it (f32 CFrames)"
		)
		assert(angleBetween(PoseCurveLogic.entryBlend(shown, old, 0.12, 0.12), old) < 1e-3, "the pose by the window")
	end
end

return cases
