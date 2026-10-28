-- R213 pose-curves branch (Combat Feel Plan step 3, spec A2-A4): the pure curve behind CombatFx's attack poses and
-- the victim flinch. Phase boundaries just before / on / just after, 0 at neutral, never NaN, contact exactly on the
-- move's own (pace-scaled) at, the R211 two-hero A/B flag, and a source audit that CombatFx only applies it.
local Config = require("../src/shared/Config")
local HitAudioLogic = require("../src/shared/Logic/HitAudioLogic")
local PoseCurveLogic = require("../src/shared/Logic/PoseCurveLogic")
local expect = require("./lib/expect")
local fs = require("@lune/fs")

local cfg = Config.Feel.PoseCurves :: PoseCurveLogic.CurveConfig
local cases = {}
local EPS = 1e-6

local function near(a: number, b: number, msg: string)
	expect.truthy(math.abs(a - b) < 1e-9, `{msg}: expected {b}, got {a}`)
end

local function isNumber(x: number): boolean
	return x == x and x ~= math.huge and x ~= -math.huge
end

local function move(at: { number }, duration: number, id: string?): any
	local hits = {}
	for _, a in at do
		table.insert(hits, { at = a })
	end
	return { id = id or "T.M1.1", kind = "Melee", duration = duration, hits = hits }
end

local function allMoves(hero: any): { any }
	local out = {}
	for _, m in hero.m1.chain do
		table.insert(out, m)
	end
	table.insert(out, hero.m1.launcher)
	table.insert(out, hero.m1.slam)
	for _, m in hero.skills do
		table.insert(out, m)
	end
	for _, m in hero.surge.skills do
		table.insert(out, m)
	end
	return out
end

cases["R213 A/B flag: curves are on for Stone and Shield only (R211); every other hero keeps today's poses"] = function()
	local on = {}
	for id, flag in cfg.Heroes do
		expect.equal(flag, true, id)
		table.insert(on, id)
	end
	table.sort(on)
	expect.equal(table.concat(on, ","), "Shield,Stone")
	for _, id in { "Ember", "Ferrovane", "Hexcharge", "Hopscotch", "Prism", "Talonix", "Tenfold", "Common" } do
		expect.equal(PoseCurveLogic.enabled(id, cfg), false, id)
	end
	expect.equal(PoseCurveLogic.enabled(nil, cfg), false)
	expect.equal(PoseCurveLogic.enabled("Stone", cfg), true)
	expect.equal(PoseCurveLogic.enabled("Shield", cfg), true)
end

cases["R213 phases: wind-up, held, snap to 110% exactly on at, hold, recover to 0 at duration"] = function()
	local c = PoseCurveLogic.curve(move({ 0.12 }, 0.32), "Light", 90, cfg) :: PoseCurveLogic.Curve
	expect.truthy(c ~= nil)
	local pull = -cfg.CounterPullDeg / 90
	near(c.pull, pull, "counter-pull sized to CounterPullDeg")
	-- neutral at both ends
	expect.equal(PoseCurveLogic.sample(c, 0).strike, 0)
	expect.equal(PoseCurveLogic.sample(c, 0.32).strike, 0)
	expect.equal(PoseCurveLogic.sample(c, 0.5).strike, 0)
	-- anticipation ends at 50% of at, fully pulled back with the root dipped
	local anticEnd = 0.12 * cfg.Anticipation
	local mid = PoseCurveLogic.sample(c, anticEnd * 0.5)
	expect.truthy(mid.strike < 0 and mid.strike > pull, "mid wind-up is between 0 and the full pull")
	local wound = PoseCurveLogic.sample(c, anticEnd + EPS)
	near(wound.strike, pull, "wound up")
	near(wound.dip, cfg.RootDip, "root dipped")
	-- still wound just before the snap starts, then the snap reaches the overshoot exactly on at
	local snapStart = 0.12 - cfg.SnapTime
	near(PoseCurveLogic.sample(c, snapStart - EPS).strike, pull, "held until the snap")
	expect.truthy(PoseCurveLogic.sample(c, 0.12 - EPS).strike > 1, "just before at it is already past the pose")
	near(PoseCurveLogic.sample(c, 0.12).strike, cfg.Overshoot, "overshoot on at")
	near(PoseCurveLogic.sample(c, 0.12).dip, 0, "the dip is spent by contact")
	-- hold: settles from 1.1 to 1 over the Light hold, then recovers
	local holdEnd = 0.12 + cfg.Hold.Light
	local justAfter = PoseCurveLogic.sample(c, 0.12 + EPS).strike
	expect.truthy(justAfter > 1 and justAfter <= cfg.Overshoot, "just after at it is still past the pose")
	near(PoseCurveLogic.sample(c, holdEnd).strike, 1, "settled at the end of the hold")
	local recovering = PoseCurveLogic.sample(c, (holdEnd + 0.32) / 2).strike
	expect.truthy(recovering > 0 and recovering < 1, "recovering")
	expect.truthy(PoseCurveLogic.sample(c, 0.32 - EPS).strike < 0.01, "back to neutral by the duration")
end

cases["R213 hold: 60 / 90 / 120 ms by weight, capped at HoldShare of the time after contact"] = function()
	for weight, ms in { Light = 0.06, Heavy = 0.09, Ender = 0.12 } do
		local c = PoseCurveLogic.curve(move({ 0.15 }, 0.6), weight :: any, 90, cfg) :: PoseCurveLogic.Curve
		near(c.hold, ms, weight)
	end
	-- a short tail: 0.45 - 0.15 = 0.3 s; Ender 0.12 fits; a 0.2 s tail caps it at 0.1
	local short = PoseCurveLogic.curve(move({ 0.15 }, 0.35), "Ender", 90, cfg) :: PoseCurveLogic.Curve
	near(short.hold, 0.1, "capped")
end

cases["R213 weights: launcher / slam are enders, chain 4 / grab / ragdoll heavy, the rest light"] = function()
	expect.equal(PoseCurveLogic.moveWeight(move({ 0.1 }, 0.3, "Stone.M1.Launcher"), nil), "Ender")
	expect.equal(PoseCurveLogic.moveWeight(move({ 0.1 }, 0.3, "Stone.M1.Slam"), nil), "Ender")
	expect.equal(PoseCurveLogic.moveWeight(move({ 0.1 }, 0.3, "Stone.M1.4"), 4), "Heavy")
	expect.equal(
		PoseCurveLogic.moveWeight({ id = "S.Grab", kind = "Grab", duration = 1, hits = {} } :: any, nil),
		"Heavy"
	)
	local rag = { id = "S.X", kind = "Melee", duration = 1, hits = { { at = 0.2, ragdoll = 1 } } } :: any
	expect.equal(PoseCurveLogic.moveWeight(rag, nil), "Heavy")
	expect.equal(PoseCurveLogic.moveWeight(move({ 0.1 }, 0.3, "Stone.M1.2"), 2), "Light")
end

cases["R213 pace (R211): the snap lands on the move's own at for pace 1 / 1.15 / 0.94 / 0.95"] = function()
	local Common = require("../src/shared/Data/Heroes/Common")
	for _, pace in { 1, 1.15, 0.94, 0.95 } do
		local set = Common.m1({ prefix = "T", names = { "a", "b", "c", "d" }, speed = pace } :: any)
		local all = table.clone(set.chain)
		table.insert(all, set.launcher)
		table.insert(all, set.slam)
		for index, m in all do
			local c = PoseCurveLogic.curve(m :: any, "Light", 90, cfg) :: PoseCurveLogic.Curve
			expect.truthy(c ~= nil, `pace {pace} move {index}`)
			local at = (m.hits :: any)[1].at
			near(c.contacts[1], at, `contact = server at, pace {pace} move {index}`)
			near(c.duration, m.duration, `duration, pace {pace} move {index}`)
			near(PoseCurveLogic.sample(c, at).strike, cfg.Overshoot, `peak on at, pace {pace} move {index}`)
			expect.truthy(PoseCurveLogic.sample(c, at - cfg.SnapTime - EPS).strike < 0, "still wound up")
		end
	end
	-- the slower hero winds up longer: Stone's first contact is 1.15x the standard one
	local std = Common.m1({ prefix = "A", names = { "a", "b", "c", "d" }, speed = 1 } :: any)
	local slow = Common.m1({ prefix = "B", names = { "a", "b", "c", "d" }, speed = 1.15 } :: any)
	local a = PoseCurveLogic.curve(std.chain[1] :: any, "Light", 90, cfg) :: PoseCurveLogic.Curve
	local b = PoseCurveLogic.curve(slow.chain[1] :: any, "Light", 90, cfg) :: PoseCurveLogic.Curve
	near(b.anticEnd, a.anticEnd * 1.15, "wind-up scales with pace")
end

cases["R213 multi-hit: the snap and the hold land on each hit's own at; between hits it eases to 70%"] = function()
	local c = PoseCurveLogic.curve(move({ 0.1, 0.3, 0.5 }, 0.8), "Light", 90, cfg) :: PoseCurveLogic.Curve
	for _, at in { 0.1, 0.3, 0.5 } do
		near(PoseCurveLogic.sample(c, at).strike, cfg.Overshoot, `peak on {at}`)
	end
	local gap = PoseCurveLogic.sample(c, 0.3 - cfg.SnapTime - EPS).strike
	expect.truthy(math.abs(gap - cfg.BetweenHits) < 1e-3, `eased to BetweenHits between hits, got {gap}`)
	-- contacts are sorted even when the data isn't
	local unsorted = PoseCurveLogic.curve(move({ 0.5, 0.1 }, 0.8), "Light", 90, cfg) :: PoseCurveLogic.Curve
	expect.equal(unsorted.contacts[1], 0.1)
end

cases["R213 never NaN: no hits, zero / negative / NaN times, contact past the duration, zero-angle poses"] = function()
	expect.equal(PoseCurveLogic.curve({ id = "X", kind = "Self", duration = 0.5 } :: any, "Light", 90, cfg), nil)
	expect.equal(PoseCurveLogic.curve(move({}, 0.5), "Light", 90, cfg), nil)
	expect.equal(PoseCurveLogic.curve(move({ 0.6 }, 0.5), "Light", 90, cfg), nil, "contact past the duration")
	expect.equal(PoseCurveLogic.curve(move({ 0 }, 0.5), "Light", 90, cfg), nil, "contact at 0")
	expect.equal(PoseCurveLogic.curve(move({ 0.1 }, 0), "Light", 90, cfg), nil, "zero duration")
	expect.equal(PoseCurveLogic.curve(move({ 0 / 0 }, 0.5), "Light", 90, cfg), nil, "NaN at")
	local tiny = PoseCurveLogic.curve(move({ 0.001 }, 0.002), "Ender", 0, cfg) :: PoseCurveLogic.Curve
	expect.equal(tiny.pull, 0, "a zero-angle pose has no counter-pull")
	for _, age in { -1, 0, 0.0005, 0.001, 0.0015, 0.002, 1, 0 / 0, math.huge } do
		local s = PoseCurveLogic.sample(tiny, age)
		expect.truthy(isNumber(s.strike) and isNumber(s.dip), `age {age}`)
	end
end

cases["R213 real heroes: every Stone and Shield move samples finite and peaks on each contact"] = function()
	for _, name in { "Stone", "Shield" } do
		local hero = require(`../src/shared/Data/Heroes/{name}`) :: any
		for _, m in allMoves(hero) do
			local c = PoseCurveLogic.curve(m, PoseCurveLogic.moveWeight(m, nil), 120, cfg)
			if c then
				for step = 0, 100 do
					local s = PoseCurveLogic.sample(c, c.duration * step / 100)
					expect.truthy(isNumber(s.strike) and isNumber(s.dip), `{m.id} step {step}`)
					expect.truthy(s.strike <= cfg.Overshoot + 1e-9 and s.strike >= c.pull - 1e-9, m.id)
				end
				for _, at in c.contacts do
					near(PoseCurveLogic.sample(c, at).strike, cfg.Overshoot, `{m.id} peak at {at}`)
				end
			end
		end
	end
end

cases["R213 victim flinch: snap in, hold, eased recover; two light sides away from the attacker, heavy stagger"] = function()
	local light = cfg.Flinch.Light
	expect.equal(PoseCurveLogic.flinch(0, light), 0)
	near(PoseCurveLogic.flinch(light.snap, light), 1, "snapped in")
	near(PoseCurveLogic.flinch(light.snap + light.hold - EPS, light), 1, "holding")
	local mid = PoseCurveLogic.flinch(light.snap + light.hold + light.recover / 2, light)
	expect.truthy(mid > 0 and mid < 1)
	expect.equal(PoseCurveLogic.flinch(PoseCurveLogic.flinchLength(light), light), 0)
	expect.equal(PoseCurveLogic.flinch(0 / 0, light), 0)
	expect.truthy(PoseCurveLogic.flinchLength(cfg.Flinch.Heavy) > PoseCurveLogic.flinchLength(light))
	expect.equal(PoseCurveLogic.flinchPose("Light", 3), "FlinchLeft", "attacker on the right: lean left")
	expect.equal(PoseCurveLogic.flinchPose("Light", -3), "FlinchRight")
	expect.equal(PoseCurveLogic.flinchPose("Heavy", 3), "Stagger")
	expect.equal(PoseCurveLogic.flinchPose("Ender", -3), "Stagger")
	-- only landed hits and guard breaks flinch
	for kind, want in { [0] = true, [1] = false, [2] = false, [3] = true, [4] = false, [5] = false } do
		expect.equal(PoseCurveLogic.flinches(kind), want, `kind {kind}`)
	end
end

cases["R213 audit: CombatFx applies the curve behind the flag, keeps hit-stop, and touches no server timing"] = function()
	local src = fs.readFile("src/client/Controllers/CombatFx.luau")
	expect.truthy(string.find(src, "PoseCurveLogic.enabled(hero.id, curveConfig)", 1, true) ~= nil, "flag on attacks")
	-- R451: the flinch call site goes through victimFlinchEnabled, which keeps the R213 rollout when its flag is OFF.
	expect.truthy(
		string.find(src, "victimFlinchEnabled(if attackerHero then attackerHero.id else nil)", 1, true) ~= nil,
		"flag on flinches"
	)
	expect.truthy(
		string.find(src, "return PoseCurveLogic.enabled(heroId, curveConfig)", 1, true) ~= nil,
		"R213 rollout OFF"
	)
	expect.truthy(string.find(src, "PoseCurveLogic.sample(curve, age)", 1, true) ~= nil)
	expect.truthy(
		string.find(
			src,
			"active.startedAt += PoseCurveLogic.freezeShift(Feel.frozen(model), active.wallClock, dt)",
			1,
			true
		) ~= nil,
		"hit-stop still holds poses (R232: all but the wall-clock Recoil / PushOut)"
	)
	-- every curve pose names a real R15 joint, and the attack poses carry hips, root and neck
	local joints = {
		RightShoulder = true,
		LeftShoulder = true,
		Waist = true,
		Neck = true,
		Root = true,
		LeftHip = true,
		RightHip = true,
	}
	-- Gap 5 fix: the pose data moved (unchanged) to Shared/Logic/PoseCurveLogic.POSES; CombatFx reads it there.
	expect.truthy(string.find(src, "local CURVE_POSES = PoseCurveLogic.POSES", 1, true) ~= nil, "CombatFx reads POSES")
	local logic = fs.readFile("src/shared/Logic/PoseCurveLogic.luau")
	local first = string.find(logic, "PoseCurveLogic.POSES = table.freeze({", 1, true) :: number
	local last = string.find(logic, "}) :: { [string]: CurvePose }", first, true) :: number
	local block = string.sub(logic, first, last)
	local count = 0
	for name in string.gmatch(block, "\n\t\t(%u%a+) = deg%(") do
		count += 1
		expect.truthy(joints[name], `unknown joint {name}`)
	end
	expect.truthy(count >= 30, "the curve poses were found")
	for _, pose in { "JabRight", "JabLeft", "Heavy", "Rush" } do
		local at = string.find(block, "\n\t" .. pose .. " = table.freeze({", 1, true) :: number
		local body = string.sub(block, at, string.find(block, "\n\t}),", at, true) :: number)
		for _, joint in { "Root", "Neck", "LeftHip", "RightHip" } do
			expect.truthy(string.find(body, `\t{joint} = `, 1, true) ~= nil, `{pose} has {joint}`)
		end
	end
	local server = fs.readDir("src/server")
	expect.truthy(#server > 0)
	for _, file in { "src/shared/Data/Heroes/Common.luau", "src/shared/Data/Heroes/Stone.luau" } do
		expect.equal(string.find(fs.readFile(file), "PoseCurve", 1, true), nil, `{file} untouched`)
	end
end

-- ── R-review 2026-10-23 (Audio and Pose Review) ──

local function maxStep(c: PoseCurveLogic.Curve): (number, number)
	local worst, at = 0, 0
	local prev = PoseCurveLogic.sample(c, 0).strike
	-- 0.1 ms steps: the fastest designed slope (the ~2-frame snap) moves < 0.01 per step; a jump does not shrink.
	local steps = math.floor(c.duration / 0.0001)
	for i = 1, steps do
		local strike = PoseCurveLogic.sample(c, i * 0.0001).strike
		local d = math.abs(strike - prev)
		if d > worst then
			worst, at = d, i * 0.0001
		end
		prev = strike
	end
	return worst, at
end

cases["R-review: tight multi-hit gaps never jump (gap < hold + snap is capped to the gap)"] = function()
	-- Shield's Surge shape: four quick hits and a ragdoll hit, gaps of 0.1 s and 0.15 s.
	local surge = move({ 0.15, 0.25, 0.35, 0.45, 0.6 }, 0.9, "Shield.Surge")
	for _, weight in { "Light", "Heavy", "Ender" } :: { PoseCurveLogic.Weight } do
		local c = PoseCurveLogic.curve(surge, weight, 90, cfg) :: PoseCurveLogic.Curve
		if weight == "Ender" then
			expect.truthy(c.hold + c.snap > 0.1, "Ender: the case really is tighter than hold + snap")
		end
		local worst, at = maxStep(c)
		expect.truthy(worst < 0.02, `{weight}: a {worst} jump at {at} s`)
		for _, contact in c.contacts do
			near(
				PoseCurveLogic.sample(c, contact).strike,
				c.overshoot,
				`{weight}: overshoot on the contact at {contact}`
			)
		end
	end
	-- the very tight case: hits 30 ms apart still land on overshoot with no jump
	local c = PoseCurveLogic.curve(move({ 0.2, 0.23, 0.26 }, 0.6), "Ender", 90, cfg) :: PoseCurveLogic.Curve
	local worst = maxStep(c)
	expect.truthy(worst < 0.02, `30 ms gaps: {worst}`)
end

cases["R-review: wide gaps keep the full hold, between-hits ease and snap (unchanged)"] = function()
	local c = PoseCurveLogic.curve(move({ 0.2, 0.8 }, 1.2), "Light", 90, cfg) :: PoseCurveLogic.Curve
	near(PoseCurveLogic.sample(c, 0.2 + c.hold).strike, 1, "the hold settles to 1")
	near(PoseCurveLogic.sample(c, 0.8 - c.snap).strike, c.between, "between-hits value before the snap")
	near(PoseCurveLogic.sample(c, 0.8).strike, c.overshoot, "snap onto the second contact")
end

cases["R-review: a KO'd or ragdolled fighter is limp (no swing pose, no flinch)"] = function()
	expect.equal(PoseCurveLogic.limp(nil, 100), false)
	expect.equal(PoseCurveLogic.limp(true, 100), true, "ragdolled")
	expect.equal(PoseCurveLogic.limp(false, 0), true, "KO'd")
	expect.equal(PoseCurveLogic.limp(nil, nil), false, "no Humanoid: not limp")
	expect.equal(PoseCurveLogic.limp("yes", 50), false, "only a real true attribute counts")
end

cases["R-review: flinch is decided per hit; a second attacker landing during the ragdoll never flinches"] = function()
	expect.equal(PoseCurveLogic.shouldFlinch(0, true, false, false), true, "a Surge's plain hit flinches")
	expect.equal(PoseCurveLogic.shouldFlinch(0, true, true, false), false, "its ragdolling hit goes limp instead")
	expect.equal(PoseCurveLogic.shouldFlinch(0, true, false, true), false, "second attacker, victim already ragdolled")
	expect.equal(PoseCurveLogic.shouldFlinch(3, true, false, false), true, "guard break")
	expect.equal(PoseCurveLogic.shouldFlinch(1, true, false, false), false, "blocked")
	expect.equal(PoseCurveLogic.shouldFlinch(0, false, false, false), false, "attacker not on curves")
end

cases["R-review: CombatFx gates swing poses, flinches and live poses on limp, and flinches per hit"] = function()
	local code = string.gsub(fs.readFile("src/client/Controllers/CombatFx.luau"), "%-%-[^\n]*", "")
	local function body(header: string): string
		local s = string.find(code, header, 1, true)
		assert(s, header)
		return string.sub(code, s, s + 400)
	end
	expect.truthy(string.find(body("local function startPose("), "if isLimp(model) then", 1, true), "startPose")
	-- R451: the limp guard stays first; Reduced Motion (flag ON only) joins it.
	expect.truthy(
		string.find(body("local function playFlinch("), "if isLimp(model) or reducedFlinch() then", 1, true),
		"playFlinch"
	)
	expect.truthy(string.find(body("local function applyPoses("), "or isLimp(model) then", 1, true), "clears on KO")
	expect.truthy(string.find(code, "PoseCurveLogic.shouldFlinch(", 1, true))
	expect.equal(string.find(code, "HitAudioLogic.thuds(", 1, true), nil, "no move-level skip left")
end

-- R232 MUST FIX (Codex R-review 2026-10-23, inherited by poses): flinch classification uses the server-named
-- contact (HitFx.Move + HitFx.Hit), so a delayed ordinary hit is never mistaken for the ragdoll contact.
cases["R232: a delayed ordinary Surge hit still flinches; only the named ragdoll contact goes limp"] = function()
	local surge = {
		id = "Shield.Surge",
		kind = "Melee",
		hits = { { at = 0.15 }, { at = 0.25 }, { at = 0.35 }, { at = 0.45 }, { at = 0.6, ragdoll = 1 } },
	} :: any
	local function flinch(index: number): boolean
		local landed = HitAudioLogic.landedHit(surge, "Shield.Surge", index)
		return PoseCurveLogic.shouldFlinch(0, true, HitAudioLogic.thudsHit(surge, landed), false)
	end
	expect.equal(flinch(4), true, "contact 4 arriving at elapsed 0.55 is still contact 4: it flinches")
	expect.equal(flinch(5), false, "control: the ragdoll contact goes limp")
	for _, index in { 3, 1, 2 } do
		expect.equal(flinch(index), true, `batched contact {index}`)
	end
end

cases["R232: CombatFx's flinch reads the server-named contact, never the attacker's last MoveFx"] = function()
	local code = string.gsub(fs.readFile("src/client/Controllers/CombatFx.luau"), "%-%-[^\n]*", "")
	local s = string.find(code, "PoseCurveLogic.shouldFlinch(", 1, true)
	assert(s, "shouldFlinch call")
	local call = string.sub(code, s, (string.find(code, ")\n", s, true)) or s + 300)
	-- R353 Y2: knocksDown = thudsHit on the same server-named contact, minus a NoKnock (blocked slam) HitFx.
	expect.truthy(
		string.find(call, "HitAudioLogic.knocksDown(landedMove, landed, data.NoKnock)", 1, true),
		"server identity"
	)
	expect.equal(string.find(call, "ref.move", 1, true), nil, "no arrival-time ref in the flinch decision")
end

-- R240 (guard-feedback MUST FIX): every new pose blends from the RENDERED pose, not Stance.base.
cases["R240: entryResidual is 1 on frame 0 (and frozen at age <= 0), 0 by the window, monotonic, never NaN"] = function()
	expect.equal(PoseCurveLogic.entryResidual(0, 0.12), 1, "frame 0 is what showed")
	expect.equal(PoseCurveLogic.entryResidual(-0.05, 0.12), 1, "hit-stop holds it")
	expect.equal(PoseCurveLogic.entryResidual(0.12, 0.12), 0, "gone at the window")
	expect.equal(PoseCurveLogic.entryResidual(0.5, 0.12), 0, "and after")
	local prev = 1
	for i = 1, 120 do
		local v = PoseCurveLogic.entryResidual(i / 1000, 0.12)
		expect.truthy(v <= prev + 1e-12 and v >= 0 and v <= 1, `monotonic at {i} ms`)
		prev = v
	end
	for _, bad in { 0 / 0, math.huge, -math.huge } do
		expect.truthy(isNumber(PoseCurveLogic.entryResidual(bad, 0.12)), "finite")
		expect.truthy(isNumber(PoseCurveLogic.entryResidual(0.03, bad)), "finite window")
	end
	expect.equal(PoseCurveLogic.entryResidual(0.01, 0), 0, "no window: the pose")
end

cases["R240: the entry window ends by the first contact, never under the 60 ms entry, never over Return"] = function()
	local ret = Config.Feel.Stance.Return
	near(PoseCurveLogic.entryWindow(0.12, ret, cfg.Entry), 0.12, "jab: by the contact")
	near(PoseCurveLogic.entryWindow(0.5, ret, cfg.Entry), ret, "slow move: Return")
	near(PoseCurveLogic.entryWindow(0.02, ret, cfg.Entry), cfg.Entry, "early contact: the entry")
	near(PoseCurveLogic.entryWindow(0 / 0, ret, cfg.Entry), cfg.Entry, "NaN contact")
	for _, hero in require("../src/shared/Data/HeroRegistry").order do
		for _, m in allMoves(hero) do
			local hits = m.hits
			if hits and hits[1] and hits[1].at >= cfg.Entry then
				expect.truthy(
					PoseCurveLogic.entryWindow(hits[1].at, ret, cfg.Entry) <= hits[1].at + 1e-9,
					`{m.id}: the blend is over by its first contact`
				)
			end
		end
	end
end

cases["R240: CombatFx starts every pose kind from Stance.rendered and blends every write through entered()"] = function()
	local code = string.gsub(fs.readFile("src/client/Controllers/CombatFx.luau"), "%-%-[^\n]*", "")
	expect.truthy(string.find(code, "entry[motor] = Stance.rendered(motor)", 1, true), "captured from the render")
	local _, captures = string.gsub(code, "entry = entryFrom%(motors%)", "")
	expect.equal(captures, 3, "curve, flinch and legacy poses all capture it")
	local _, windows = string.gsub(code, "entryWindow = PoseCurveLogic%.entryWindow%(", "")
	expect.equal(windows, 3, "each with its window")
	expect.truthy(string.find(code, "curve.contacts[1], stanceConfig.Return, curveConfig.Entry", 1, true), "by contact")
	expect.truthy(
		string.find(
			code,
			"PoseCurveLogic.entryBlend(from, pose, age, active.entryWindow or curveConfig.Entry)",
			1,
			true
		),
		"blended"
	)
	local _, blended = string.gsub(code, "local pose = entered%(", "")
	expect.equal(blended, 2, "the curve / flinch write and the legacy write")
	expect.equal(string.find(code, "motor.Transform = PoseCurveLogic.compose", 1, true), nil, "no raw compose write")
	local stance = fs.readFile("src/client/Vfx/Stance.luau")
	expect.truthy(string.find(stance, "return settled[motor] or motor.Transform", 1, true), "the settled render")
end

return cases
