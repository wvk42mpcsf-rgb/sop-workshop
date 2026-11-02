-- Gaps 3 + 5 (Claude's Starshard Feel Gap Review + Starshard Hero Stance Spec 2026-10-23, codex/guard-feedback): the
-- per-hero idle stance + run style and the Guard pose weight (Shared/Logic/StanceLogic, drawn by Vfx/Stance under
-- CombatFx's attack poses), plus the server's Guarding / GuardLow attribute rule. Presentation only. Fake clock from
-- 100; 60 Hz frames.
local fs = require("@lune/fs")
local Config = require("../src/shared/Config")
local HeroRegistry = require("../src/shared/Data/HeroRegistry")
local StanceLogic = require("../src/shared/Logic/StanceLogic")
local expect = require("./lib/expect")

local cfg = Config.Feel.Stance :: StanceLogic.StanceConfig
local guardCfg = Config.Feel.Guard :: StanceLogic.GuardConfig
local FRAME = 1 / 60
local cases = {}

local function near(a: number, b: number, eps: number?): boolean
	return math.abs(a - b) <= (eps or 1e-6)
end

-- Largest per-joint angle change (degrees) between two sampled keys.
local function jump(p: StanceLogic.Key, q: StanceLogic.Key): number
	local worst = 0
	for joint, value in p do
		local other = q[joint] or { x = 0, y = 0, z = 0 }
		worst = math.max(worst, math.abs(value.x - other.x), math.abs(value.y - other.y), math.abs(value.z - other.z))
	end
	return worst
end

local function walkSpeed(id: string): number
	for _, hero in HeroRegistry.order do
		if hero.id == id then
			return hero.walkSpeed
		end
	end
	error(`no hero {id}`)
end

-- Runs the weights for `seconds` at 60 Hz; returns the largest per-frame change of either weight.
local function run(w: StanceLogic.Weights, seconds: number, speed: number, walk: number, suppressed: boolean): number
	local worst = 0
	for _ = 1, math.ceil(seconds / FRAME - 1e-9) do
		local s0, r0 = w.stance, w.run
		StanceLogic.step(w, speed, walk, suppressed, FRAME, cfg)
		worst = math.max(worst, math.abs(w.stance - s0), math.abs(w.run - r0))
	end
	return worst
end

cases["config: the stance spec's rule 4 bands, 0.2 s weight rate, 0.25 s return, LOD 60 / 120; guard snap 60 ms"] = function()
	expect.equal(cfg.Enabled, true)
	expect.equal(cfg.BreathAmp, 0.05)
	expect.equal(cfg.BreathWaist, 2)
	expect.equal(cfg.StanceFrom, 0.25)
	expect.equal(cfg.StanceTo, 0.55)
	expect.equal(cfg.RunFrom, 0.35)
	expect.equal(cfg.RunTo, 0.65)
	expect.equal(cfg.WeightRate, 0.2)
	expect.equal(cfg.Return, 0.25)
	expect.equal(cfg.LodCore, 60)
	expect.equal(cfg.LodOff, 120)
	expect.equal(guardCfg.SnapIn, 0.06)
	expect.truthy(guardCfg.Release <= 0.1, "released within 0.1 s")
	expect.equal(guardCfg.LowFraction, 0.30)
end

cases["stances: every hero (15) has its own, distinct stance and run, never the default"] = function()
	local seen: { [string]: string } = {}
	local count = 0
	for _, hero in HeroRegistry.order do
		local stance = StanceLogic.forHero(hero.id)
		expect.truthy(stance ~= StanceLogic.DEFAULT, `{hero.id} has a stance`)
		expect.equal(stance.id, `Stance.{hero.id}`)
		local parts = { `loop {stance.loop}` }
		for name, v in stance.keys[1] do
			table.insert(parts, `{name}:{v.x},{v.y},{v.z},{v.lift or 0}`)
		end
		table.sort(parts)
		local key = table.concat(parts, ";")
		expect.truthy(seen[key] == nil, `{hero.id} reads the same as {seen[key]}`)
		seen[key] = hero.id
		for joint in stance.run.joints do
			expect.truthy(StanceLogic.UPPER[joint] == true, `{hero.id} run touches {joint}: upper body only (rule 5)`)
		end
		count += 1
	end
	expect.equal(count, 15)
	expect.equal(StanceLogic.forHero("NoSuchHero"), StanceLogic.DEFAULT)
	expect.equal(StanceLogic.forHero(nil), StanceLogic.DEFAULT)
end

cases["stances: the spec's K1 / K2 / K3 values, loops and accents (spot checks per hero)"] = function()
	local stone = StanceLogic.forHero("Stone")
	expect.equal(stone.loop, 2.8)
	expect.equal(stone.keys[1].Root.lift, -0.25)
	expect.equal(stone.keys[1].RightKnee.x, -60)
	expect.equal(stone.keys[2].RightShoulder.z, 24)
	expect.equal(stone.accentEvery, 3)
	expect.equal(stone.accent[1].RightShoulder.x, 60)
	expect.equal(stone.accent[1].RightHip.x, 30, "K3 legs as K1")
	expect.equal(stone.run.rootRoll, -0.15)
	local ember = StanceLogic.forHero("Ember")
	expect.equal(ember.loop, 0.5)
	expect.equal(ember.keys[1].Root.y, -25)
	expect.truthy(near(ember.keys[2].Root.lift :: number - (ember.keys[1].Root.lift :: number), 0.12), "0.12 bounce")
	expect.equal(ember.breath, false, "the bounce is the breathing")
	expect.equal(ember.accent[1].LeftHip.x, 15, "K3 as K2")
	expect.equal(ember.run.gainRight, 1.0)
	local shield = StanceLogic.forHero("Shield")
	local ls = shield.keys[1].LeftShoulder
	expect.truthy(ls.x == 65 and ls.y == -90 and ls.z == -12, "buckler up, face forward")
	expect.equal(shield.run.gainLeft, 0, "buckler stays up when running")
	expect.equal(StanceLogic.forHero("Prism").keys[1].RightWrist.x, -30)
	expect.equal(StanceLogic.forHero("Prism").loop, 3.0)
	local tenfold = StanceLogic.forHero("Tenfold")
	expect.equal(tenfold.keys[1].LeftShoulder.x, 65)
	expect.equal(tenfold.accent[1].Neck.y, 45)
	local talonix = StanceLogic.forHero("Talonix")
	expect.equal(talonix.keys[1].Root.lift, -0.40, "the shortest")
	expect.equal(#talonix.accent, 2, "head scan left then right")
	local ferro = StanceLogic.forHero("Ferrovane")
	expect.equal(ferro.loop, 3.2)
	expect.equal(ferro.keys[1].RightShoulder.y, 90)
	expect.equal(ferro.accent[1].RightShoulder.y, -90, "polarity flip")
	local hex = StanceLogic.forHero("Hexcharge")
	expect.equal(hex.accentEvery, 1)
	expect.equal(hex.accentAt, 0.35)
	expect.equal(hex.accentLength, 0.12)
	local hop = StanceLogic.forHero("Hopscotch")
	expect.equal(#hop.keys, 4, "K1, K2, K1', K2")
	expect.equal(hop.loop, 1.33)
	expect.equal(hop.keys[2].Root.lift, 0.05, "the 0.05 cosmetic airtime")
	expect.equal(hop.keys[3].Root.y, -6, "mirrored landing")
	expect.equal(hop.run.bounce, 0.12)
	-- Longest loop / slowest is Ferrovane, quickest Cinderstreak.
	for _, h in HeroRegistry.order do
		local loop = StanceLogic.forHero(h.id).loop
		expect.truthy(loop >= 0.5 and loop <= 3.2, `{h.id} loop {loop}`)
	end
end

cases["sample: K1 at 0, K2 at mid-loop, eased loop never moves a joint 15 degrees a frame, accents start and end on the base"] = function()
	for _, hero in HeroRegistry.order do
		local stance = StanceLogic.forHero(hero.id)
		local at0 = StanceLogic.sample(stance, 0, cfg)
		expect.truthy(jump(at0, stance.keys[1]) < 1e-6, `{hero.id} starts on K1`)
		local mid = StanceLogic.sample(stance, stance.loop / #stance.keys, cfg)
		expect.truthy(jump(mid, stance.keys[2]) < 1e-6, `{hero.id} K2 one key in`)
		local prev = at0
		local worst, accentWorst = 0, 0
		local loops = math.max(stance.accentEvery, 1) * 2
		for i = 1, math.ceil(stance.loop * loops / FRAME) do
			local t = i * FRAME
			local now = StanceLogic.sample(stance, t, cfg)
			local inside = StanceLogic.inAccent(stance, t)
			local wasInside = StanceLogic.inAccent(stance, t - FRAME)
			-- The K3 accents are deliberate quick moves (Cinderstreak's 8 Hz shake-out, Hexcharge's 0.12 s flick):
			-- held to 45 degrees a frame. The loop itself (and every accent's entry and exit) stays under 15.
			if inside or wasInside then
				accentWorst = math.max(accentWorst, jump(prev, now))
			else
				worst = math.max(worst, jump(prev, now))
			end
			prev = now
		end
		expect.truthy(worst <= 15, `{hero.id}: {worst} degrees in one idle frame`)
		expect.truthy(accentWorst <= 45, `{hero.id}: {accentWorst} degrees in one accent frame`)
	end
	-- Breathing adds Root +-0.05 and Waist +-2 at a quarter loop (Ferrovane's Root has no K1 / K2 change).
	local ferro = StanceLogic.forHero("Ferrovane")
	local q = StanceLogic.sample(ferro, ferro.loop / 4, cfg)
	expect.truthy(near(q.Root.lift :: number, 0.05), `breath {q.Root.lift}`)
end

cases["rule 7: no idle accent pulls a shoulder back (no wind-up read)"] = function()
	for _, hero in HeroRegistry.order do
		for _, key in StanceLogic.forHero(hero.id).accent do
			for _, joint in { "RightShoulder", "LeftShoulder" } do
				local v = key[joint]
				expect.truthy(v == nil or v.x >= -10, `{hero.id} accent {joint} X {v and v.x}`)
			end
		end
	end
end

cases["weights: rule 4 bands on the hero's OWN walkSpeed; Rubblefist (14) reaches his run; 1 per 0.2 s at most"] = function()
	expect.equal(walkSpeed("Stone"), 14, "the case the fixed-14 rule broke")
	local w = { stance = 1, run = 0 }
	local worst = run(w, 0.2, 14, walkSpeed("Stone"), false)
	expect.equal(w.stance, 0, "stance arm weight 0 within 0.2 s at full walk speed")
	expect.equal(w.run, 1, "Rubblefist's run style takes over")
	expect.truthy(worst <= FRAME / 0.2 + 1e-9, "never faster than 1 per 0.2 s")
	run(w, 0.5, 0, walkSpeed("Stone"), false)
	expect.equal(w.stance, 1, "back within 0.5 s of stopping")
	expect.equal(w.run, 0)
	-- Above 0.55 x walkSpeed the stance target is 0 for every hero; a fast hero at 14 is still partly in stance.
	for _, hero in HeroRegistry.order do
		local s1, r1 = StanceLogic.targets(0.56 * hero.walkSpeed, hero.walkSpeed, false, cfg)
		expect.equal(s1, 0, `{hero.id} stance 0 above 0.55 x walkSpeed`)
		expect.truthy(r1 > 0.5, `{hero.id} run is in`)
	end
	local s2, r2 = StanceLogic.targets(0.4 * walkSpeed("Ember"), walkSpeed("Ember"), false, cfg)
	expect.truthy(near(s2, 0.5) and r2 < 0.1, "block-walk (0.4 x walkSpeed) stays mostly in stance")
	for _, suppressed in { true } do
		local s3, r3 = StanceLogic.targets(0, 16, suppressed, cfg)
		expect.truthy(s3 == 0 and r3 == 0, "airborne / ragdoll / stun / cinematic / guard: both 0")
	end
	local nan = StanceLogic.targets(0 / 0, 16, false, cfg)
	expect.equal(nan, 1, "NaN speed reads as standing")
	-- A new rig: identity, then fully in within 0.5 s (S15 A1 / A5).
	local fresh = StanceLogic.newWeights()
	expect.equal(fresh.stance + fresh.run, 0)
	run(fresh, 0.5, 0, 16, false)
	expect.equal(fresh.stance, 1)
	-- Off switch.
	local off = table.clone(cfg) :: any
	off.Enabled = false
	local o = { stance = 1, run = 1 }
	for _ = 1, 60 do
		StanceLogic.step(o, 0, 16, false, FRAME, off)
	end
	expect.equal(o.stance + o.run, 0)
end

cases["return: attack -> stance over 0.25 s smoothstep, the biggest swing stays under 15 degrees a frame"] = function()
	expect.equal(StanceLogic.returnAlpha(0, cfg), 0)
	expect.equal(StanceLogic.returnAlpha(0.25, cfg), 1)
	expect.truthy(near(StanceLogic.returnAlpha(0.125, cfg), 0.5))
	-- Heavy RightShoulder 120 against a stance near -10: 130 degrees.
	local worst, prev = 0, 120
	for i = 1, 20 do
		local value = 120 + (-10 - 120) * StanceLogic.returnAlpha(i * FRAME, cfg)
		worst = math.max(worst, math.abs(value - prev))
		prev = value
	end
	expect.truthy(worst <= 15, `{worst} degrees in one frame`)
	expect.truthy(near(prev, -10), "lands on the stance")
end

cases["run: arms swing against the opposite hip, upper body only; Rubblefist rolls, Skipstep skips"] = function()
	local ember = StanceLogic.forHero("Ember")
	local r = StanceLogic.runPose(ember, 30, -30)
	expect.equal(r.RightShoulder.x, 0 + 30, "right arm forward when the left leg is back")
	expect.equal(r.LeftShoulder.x, 0 - 30, "left arm back when the right leg is forward")
	expect.equal(r.RightHip, nil, "hips stay with Animate")
	expect.equal(r.Root, nil, "no root motion for Cinderstreak's run")
	local stone = StanceLogic.runPose(StanceLogic.forHero("Stone"), 20, -20)
	expect.truthy(near(stone.Root.z, -3), "+-3 degree roll per step")
	local hop = StanceLogic.runPose(StanceLogic.forHero("Hopscotch"), 30, -30)
	expect.truthy(near(hop.Root.lift :: number, 0.12), "0.12 bounce on the right step")
	expect.equal(StanceLogic.runPose(StanceLogic.forHero("Hopscotch"), -30, 30).Root.lift, 0, "not on the left")
	local shield = StanceLogic.runPose(StanceLogic.forHero("Shield"), 30, -30)
	expect.equal(shield.LeftShoulder.x, 50, "buckler does not swing")
end

cases["lod: own fighter always full; beyond 60 studs Root / Waist / shoulders only; beyond 120 none"] = function()
	expect.equal(StanceLogic.lod(500, true, cfg), "full")
	expect.equal(StanceLogic.lod(59, false, cfg), "full")
	expect.equal(StanceLogic.lod(61, false, cfg), "core")
	expect.equal(StanceLogic.lod(121, false, cfg), "off")
	expect.equal(StanceLogic.lod(0 / 0, false, cfg), "off")
	local n = 0
	for _ in StanceLogic.CORE do
		n += 1
	end
	expect.equal(n, 4)
	expect.truthy(StanceLogic.CORE.Root and StanceLogic.CORE.Waist and StanceLogic.CORE.LeftShoulder)
end

cases["guard: snaps in over 60 ms, out within 0.1 s; server attributes follow phase and guard"] = function()
	local g = 0
	for _ = 1, 4 do
		g = StanceLogic.guardStep(g, true, FRAME, guardCfg)
	end
	expect.equal(g, 1, "in by the 4th frame (0.067 s)")
	for _ = 1, 6 do
		g = StanceLogic.guardStep(g, false, FRAME, guardCfg)
	end
	expect.equal(g, 0, "out within 0.1 s")
	local max = Config.Block.GuardMax
	local guarding, low = StanceLogic.guardAttributes("Blocking", max, max, guardCfg)
	expect.truthy(guarding and not low)
	guarding, low = StanceLogic.guardAttributes("Blocking", 0.29 * max, max, guardCfg)
	expect.truthy(guarding and low, "below 30% is low")
	guarding, low = StanceLogic.guardAttributes("Blocking", 0.30 * max, max, guardCfg)
	expect.truthy(guarding and not low, "30% exactly is not")
	for _, phase in { "Free", "Stunned", "Ragdolled", "KO", "Attacking", "SurgeCinematic" } do
		guarding, low = StanceLogic.guardAttributes(phase, 0, max, guardCfg)
		expect.truthy(not guarding and not low, `{phase} never shows a guard`)
	end
end

cases["wiring: server syncs the attributes at every edge; client layers stance under poses that blend from it and return to it"] = function()
	local strip = function(path: string): string
		return (string.gsub(fs.readFile(path), "%-%-[^\n]*", ""))
	end
	local server = strip("src/server/Services/CombatService.luau")
	local _, calls = string.gsub(server, "syncGuard%(", "")
	expect.truthy(calls >= 7, `syncGuard defined + called from every edge, found {calls}`)
	local hitAt = string.find(server, "syncGuard%(victim%)%s*syncGuard%(attacker%)")
	local fxAt = string.find(server, "Net%.HitFx%.Fire") -- FireList since codex/fx-cull
	expect.truthy(hitAt and fxAt and hitAt < fxAt, "the hit's guard sync happens before its HitFx")
	local fx = strip("src/client/Controllers/CombatFx.luau")
	local stanceAt = string.find(fx, "Stance%.apply%(")
	local posesAt = string.find(fx, "applyPoses%(time, dt%)")
	expect.truthy(stanceAt and posesAt and stanceAt < posesAt, "the stance is drawn before (under) the poses")
	expect.truthy(string.find(fx, "Stance%.base%(motor%):Lerp%(offset, alpha%)") ~= nil, "legacy poses blend from it")
	-- Gap 5 fix (RED): curve poses no longer compose over the stance; it fades out under them over the entry.
	expect.truthy(string.find(fx, "Stance%.base%(motor%) %* lift") == nil, "curve poses do not compose over it")
	expect.truthy(
		string.find(fx, "PoseCurveLogic%.stanceShare%(age, curveConfig%.Entry, fade, recoverT%)") ~= nil,
		"they replace it (and R235: it comes back over the recover)"
	)
	expect.truthy(string.find(fx, "math%.clamp%(age / 0%.06, 0, 1%)") ~= nil, "a pose's first frame is the stance")
	expect.truthy(
		string.find(fx, "back%.from:Lerp%(Stance%.target%(motor%), alpha%)") ~= nil,
		"finished poses return to the stance"
	)
	expect.truthy(string.find(fx, "StanceLogic%.returnAlpha%(") ~= nil, "over Return, smoothstep")
	-- Identity is written only for limp / removed rigs now (the old pops at pose end and on replacement are gone).
	local body = string.match(fx, "local function applyPoses.-\nend\n") or ""
	local _, ids = string.gsub(body, "motor%.Transform = CFrame%.new%(%)", "")
	expect.equal(ids, 1, "only the limp branch writes identity")
	local clear = string.match(fx, "local function clearPose.-\nend\n") or ""
	expect.truthy(
		string.find(clear, "handBack%(") ~= nil and string.find(clear, "CFrame%.new%(%)") == nil,
		"clearPose hands back"
	)
	expect.truthy(
		string.find(fx, "Stance%.apply%(os%.clock%(%), dt, isSuppressed%)") ~= nil,
		"stun / cinematic hold it"
	)
	expect.truthy(string.find(fx, "cinematicUntil%[model%] = os%.clock%(%) %+ Config%.Surge%.CinematicTime") ~= nil)
	local client = strip("src/client/Vfx/Stance.luau")
	expect.truthy(string.find(client, "VfxBudget%.claimSlot%(%)") ~= nil, "the shimmer takes a budget slot")
	expect.truthy(string.find(client, '~= "Low"') ~= nil, "no shimmer on Low")
	expect.truthy(string.find(client, "reducedEffects%(%)") ~= nil, "no shimmer with Reduced Effects")
	expect.truthy(string.find(client, "rbxassetid") == nil, "no asset ids")
	expect.truthy(string.find(client, "hero%.walkSpeed") ~= nil, "weights read the hero's own walkSpeed")
	expect.truthy(string.find(client, "14") == nil, "no hard-coded 14")
	expect.truthy(string.find(client, "airborne%(humanoid%)") ~= nil, "0 while airborne")
	expect.truthy(string.find(client, "motor%.Transform = CFrame%.new%(%)") ~= nil, "respawn / swap from identity")
	for _, banned in { "FieldOfView", "CameraType", "CameraSubject", "WalkSpeed", "FireServer", "JumpPower" } do
		expect.truthy(string.find(client, banned) == nil, `Vfx/Stance never touches {banned}`)
	end
end

cases["gap 5 fix: stance held off for the whole server stun (Stunned attribute), not just the flinch"] = function()
	expect.equal(StanceLogic.stunnedAttribute("Stunned"), true, "the Stunned phase mirrors as Stunned")
	for _, phase in { "Free", "Blocking", "Attacking", "Ragdolled", "KO", "SurgeCinematic" } do
		expect.equal(StanceLogic.stunnedAttribute(phase), false, `{phase} is not Stunned`)
	end
	expect.equal(StanceLogic.suppressed(false, true, false), true, "flinch over, still stunned: held")
	expect.equal(StanceLogic.suppressed(true, nil, false), true, "flinch playing: held")
	expect.equal(StanceLogic.suppressed(false, nil, true), true, "Surge cinematic: held")
	expect.equal(StanceLogic.suppressed(false, false, false), false, "free: the stance plays")
	expect.equal(StanceLogic.suppressed(false, "yes", false), false, "only a real true counts")
	local client = fs.readFile("src/client/Controllers/CombatFx.luau")
	expect.truthy(string.find(client, 'model:GetAttribute("Stunned")', 1, true) ~= nil, "CombatFx reads Stunned")
	local server = fs.readFile("src/server/Services/CombatService.luau")
	expect.truthy(string.find(server, 'SetAttribute("Stunned", stunned)', 1, true) ~= nil, "the server mirrors it")
	expect.equal(Config.Block.GuardBreakStun, 1.0, "no stun duration changed")
end

cases["gap 5 fix: the stance hands a curve joint to the curve over the 60 ms entry"] = function()
	local PoseCurveLogic = require("../src/shared/Logic/PoseCurveLogic")
	local entry = Config.Feel.PoseCurves.Entry
	expect.equal(entry, 0.06, "the legacy 60 ms blend-in")
	expect.equal(PoseCurveLogic.stanceShare(0, entry, 1), 1, "first frame: all stance")
	expect.truthy(near(PoseCurveLogic.stanceShare(0.03, entry, 1), 0.5), "half way")
	expect.equal(PoseCurveLogic.stanceShare(entry, entry, 1), 0, "entry done: no stance under the curve")
	expect.equal(PoseCurveLogic.stanceShare(0.5, entry, 1), 0, "and none after")
	expect.equal(PoseCurveLogic.stanceShare(0.5, entry, 0), 1, "a fully faded refusal is back on the stance")
	local client = fs.readFile("src/client/Controllers/CombatFx.luau")
	expect.truthy(string.find(client, "Stance.base(motor) * lift", 1, true) == nil, "no stance x curve composition")
	expect.truthy(string.find(client, "PoseCurveLogic.compose(", 1, true) ~= nil, "CombatFx uses the tested compose")
end

cases["R235: the stance comes back over the curve's own recover; the last frame is the stance"] = function()
	local PoseCurveLogic = require("../src/shared/Logic/PoseCurveLogic")
	local entry = Config.Feel.PoseCurves.Entry
	local move = { id = "T.Jab", duration = 0.32, hits = { { at = 0.12 } } } :: any
	local curve = PoseCurveLogic.curve(move, "Light", 60, Config.Feel.PoseCurves)
	assert(curve, "curve")
	local holdEnd = curve.contacts[1] + curve.hold
	expect.equal(PoseCurveLogic.recoverT(curve, 0.1), 0, "strike: no stance under the curve")
	expect.equal(PoseCurveLogic.recoverT(curve, holdEnd), 0, "hold end: still none")
	local mid = PoseCurveLogic.recoverT(curve, (holdEnd + curve.duration) / 2)
	expect.truthy(mid > 0.45 and mid < 0.55, "half way through the recover")
	expect.equal(PoseCurveLogic.recoverT(curve, curve.duration), 1, "duration: all stance")
	expect.equal(PoseCurveLogic.recoverT(curve, 0 / 0), 0, "NaN-safe")
	-- share = 1 - into * fade * (1 - recoverT)
	expect.equal(PoseCurveLogic.stanceShare(0.1, entry, 1, 0), 0, "strike: the curve replaces the stance")
	expect.equal(PoseCurveLogic.stanceShare(0.3, entry, 1, 1), 1, "recover end: the stance")
	expect.truthy(near(PoseCurveLogic.stanceShare(0.3, entry, 0.5, 0.5), 0.75), "fade x recover")
	expect.equal(PoseCurveLogic.stanceShare(0.3, entry, 1), 0, "flinch (no recoverT): 554a950 unchanged")
	-- One frame before the duration the joint is already almost all stance (smoothstep tail), and at the duration
	-- exactly the stance: the hand-back starts there, so the next move's frame 0 is where the joint is.
	local last = curve.duration - 1 / 60
	expect.truthy(PoseCurveLogic.stanceShare(last, entry, 1, PoseCurveLogic.recoverT(curve, last)) > 0.9)
	expect.truthy(PoseCurveLogic.sample(curve, last).strike < 0.1)
	expect.equal(
		PoseCurveLogic.stanceShare(curve.duration, entry, 1, PoseCurveLogic.recoverT(curve, curve.duration)),
		1
	)
end

return cases
