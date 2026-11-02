-- Combat Feel Plan step 4 (codex/hit-vfx): the FOV punch channel (Shared/Logic/SurgeCameraLogic, owner
-- Controllers/SurgeCamera), the hit flash / sparks / smear rules (Shared/Logic/HitVfxLogic, Vfx/HitVfx) and the
-- shared flash rate counter (Shared/Logic/ImpactFrameLogic.recordFlash). Values are PROPOSALS (Config).
local fs = require("@lune/fs")
local Config = require("../src/shared/Config")
local Impact = require("../src/shared/Logic/ImpactFrameLogic")
local Logic = require("../src/shared/Logic/HitVfxLogic")
local Surge = require("../src/shared/Logic/SurgeCameraLogic")
local expect = require("./lib/expect")

local punch = Config.Camera.Punch :: Surge.PunchConfig
-- Feel v40: Ender expectations follow Config (pinned separately in the "plan's kicks" case); ENDER_END is just past
-- the envelope so "exactly 0 after" still checks the end.
local ENDER_PEAK = punch.Ender.peak
local ENDER_END = punch.Ender.rise + punch.Ender.fall + 0.01
local surgeConfig = Config.Camera.Surge :: Surge.SurgeConfig
local vfx = Config.Feel.HitVfx :: Logic.HitVfxConfig
local BASE = Config.Camera.BaseFov
local EPS = 1e-6
local cases = {}

local function prefs(over: { [string]: any }?): Surge.PunchPrefs
	local p: Surge.PunchPrefs =
		{ tier = "High", reducedEffects = false, reducedMotion = false, cameraMotion = 1, held = false }
	for k, v in over or {} do
		(p :: any)[k] = v
	end
	return p
end

-- Feel v40 (Claude drop 2026-10-24): Ender punch +5 rise 0.05 fall 0.24 (was +4 / 0.2).
cases["punch: the plan's kicks (Heavy +2 50/150, Ender +5 50/240, Dash +3 over Dash.Duration / 180) and +6/-12"] = function()
	expect.equal(punch.Heavy.peak, 2)
	expect.equal(punch.Heavy.rise, 0.05)
	expect.equal(punch.Heavy.fall, 0.15)
	expect.equal(punch.Ender.peak, 5)
	expect.equal(punch.Ender.fall, 0.24)
	expect.equal(punch.Dash.peak, 3)
	expect.equal(punch.Dash.rise, Config.Dash.Duration)
	expect.equal(punch.Dash.fall, 0.18)
	expect.equal(punch.Max, 6)
	expect.equal(punch.Min, -12)
	expect.equal(punch.LowScale, 0.5)
end

cases["punch gates: none while held / picker, Reduced Motion, Reduced Effects or Camera Motion 0; Low x0.5"] = function()
	expect.equal(Surge.punchAmplitude(prefs(), punch), 1)
	expect.equal(Surge.punchAmplitude(prefs({ held = true }), punch), 0)
	expect.equal(Surge.punchAmplitude(prefs({ reducedMotion = true }), punch), 0)
	expect.equal(Surge.punchAmplitude(prefs({ reducedEffects = true }), punch), 0)
	expect.equal(Surge.punchAmplitude(prefs({ cameraMotion = 0 }), punch), 0)
	expect.equal(Surge.punchAmplitude(prefs({ tier = "Low" }), punch), 0.5)
	expect.equal(Surge.punchAmplitude(prefs({ tier = "Low", cameraMotion = 0.5 }), punch), 0.25)
	expect.equal(Surge.punchAmplitude(prefs({ cameraMotion = 3 }), punch), 1, "Camera Motion is clamped to 0-1")
	local state = Surge.newPunches()
	expect.equal(Surge.addPunch(state, 0, "Ender", 0, punch), false, "amplitude 0 adds nothing")
	expect.equal(#state.punches, 0)
end

cases["punch envelope: rises to the peak, eases back, exactly 0 at and after the end"] = function()
	local p: Surge.Punch = { at = 0, peak = 2, rise = 0.05, fall = 0.15 }
	expect.equal(Surge.punchEnvelope(p, 0), 0)
	expect.truthy(math.abs(Surge.punchEnvelope(p, 0.05) - 2) < EPS, "peak at rise end")
	local mid = Surge.punchEnvelope(p, 0.125)
	expect.truthy(mid > 0 and mid < 2, "easing back")
	expect.equal(Surge.punchEnvelope(p, 0.2), 0)
	expect.equal(Surge.punchEnvelope(p, 5), 0)
	for i = 0, 40 do
		local v = Surge.punchEnvelope(p, i / 200)
		expect.truthy(v >= 0 and v <= 2 + EPS, "inside 0..peak")
	end
end

cases["punch sum: overlapping enders clamp at +6, Low halves, and the channel ends on exactly 0"] = function()
	local state = Surge.newPunches()
	for _ = 1, 3 do
		Surge.addPunch(state, 0, "Ender", 1, punch)
	end
	local peak = Surge.punchOffset(state, 0.05, punch)
	expect.equal(peak, 6, "3 x 5 = 15 clamps to +6")
	local off, done = Surge.punchOffset(state, ENDER_END, punch)
	expect.equal(off, 0)
	expect.equal(done, true)
	expect.equal(#state.punches, 0)
	local low = Surge.newPunches()
	Surge.addPunch(low, 0, "Heavy", Surge.punchAmplitude(prefs({ tier = "Low" }), punch), punch)
	expect.truthy(math.abs(Surge.punchOffset(low, 0.05, punch) - 1) < EPS, "Low heavy peaks at +1")
end

cases["punch cap: past MaxActive the oldest punch drops; clearPunches reports live punches"] = function()
	local state = Surge.newPunches()
	for i = 1, punch.MaxActive + 2 do
		Surge.addPunch(state, i * 0.001, "Heavy", 1, punch)
	end
	expect.equal(#state.punches, punch.MaxActive)
	expect.equal(state.punches[1].at, 0.003)
	expect.equal(Surge.clearPunches(state), true)
	expect.equal(Surge.clearPunches(state), false)
end

cases["punch + Surge: summed then clamped to -12..+6, and the frame after both end is exactly BaseFov 70"] = function()
	expect.equal(Surge.combine(BASE - 10, 4, BASE, punch), BASE - 6)
	expect.equal(Surge.combine(BASE + 2, 6, BASE, punch), BASE + 6, "Release beat +2 plus +6 clamps at +6")
	expect.equal(Surge.combine(BASE - 10, -5, BASE, punch), BASE - 12)
	expect.equal(Surge.combine(BASE, 0, BASE, punch), BASE)
	local channel = Surge.newChannel()
	local state = Surge.newPunches()
	Surge.start(channel, 0)
	local t, last, done = 0, 0, false
	while t < 3 do
		if math.abs(t - 0.75) < 1 / 120 then
			Surge.addPunch(state, t, "Ender", 1, punch)
			Surge.addPunch(state, t, "Dash", 1, punch)
		end
		local fov, surgeDone = Surge.sample(channel, t, BASE, 1, surgeConfig)
		local p, punchDone = Surge.punchOffset(state, t, punch)
		last = Surge.combine(fov, p, BASE, punch)
		expect.truthy(last >= BASE - 12 and last <= BASE + 6, `FOV {last} inside 58..76 at {t}`)
		done = surgeDone and punchDone
		t += 1 / 60
	end
	expect.equal(done, true)
	expect.equal(last, BASE)
end

cases["punch triggers: only your own landed Heavy / Ender (hit, guard break, counter) and your own dashes"] = function()
	expect.equal(Surge.punchForHit("Heavy", 0, true), "Heavy")
	expect.equal(Surge.punchForHit("Ender", 3, true), "Ender")
	expect.equal(Surge.punchForHit("Ender", 4, true), "Ender")
	expect.equal(Surge.punchForHit("Light", 0, true), nil)
	expect.equal(Surge.punchForHit("Ender", 1, true), nil, "blocked")
	expect.equal(Surge.punchForHit("Ender", 2, true), nil, "parried")
	expect.equal(Surge.punchForHit("Ender", 5, true), nil, "immune")
	expect.equal(Surge.punchForHit("Ender", 0, false), nil, "someone else's hit")
	expect.equal(Surge.punchForMove("Dash.Left", true), "Dash")
	expect.equal(Surge.punchForMove("Dash.Forward", true), "Dash")
	expect.equal(Surge.punchForMove("Dash.Left", false), nil)
	expect.equal(Surge.punchForMove("StoneM1_1", true), nil)
end

cases["R214: Reduced Motion or Reduced Effects forces the outline even with Flashing Lights on and rate room"] = function()
	expect.equal(Logic.flashMode(true, false, true, true), "outline", "Reduced Motion on: no white flash")
	expect.equal(Logic.flashMode(true, true, true, false), "outline", "Reduced Effects on: no white flash")
	expect.equal(Logic.flashMode(true, true, true, true), "outline", "both on: no white flash")
	expect.equal(Logic.flashMode(true, false, true, false), "white", "both off, Flashing Lights on, room: white")
	expect.equal(Logic.flashMode(false, false, true, true), "outline")
	expect.equal(Logic.flashMode(true, false, false, true), "outline")
end

cases["flash: white only with Flashing Lights on, Reduced Effects off and room in the rate counter; else outline"] = function()
	expect.equal(Logic.flashMode(true, false, true), "white")
	expect.equal(Logic.flashMode(false, false, true), "outline")
	expect.equal(Logic.flashMode(true, true, true), "outline")
	expect.equal(Logic.flashMode(true, false, false), "outline")
	expect.equal(Config.ImpactFrame.FlashingLightsDefault, false, "Flashing Lights defaults off: outline by default")
	expect.equal(Logic.flashLife("Light", vfx), 0.08)
	expect.equal(Logic.flashLife("Ender", vfx), 0.12)
	expect.truthy(vfx.FlashPriority < Config.Ui.SurgeCuePriority, "a flash never outranks a Surge cue")
	expect.equal(Logic.lands(0) and Logic.lands(3) and Logic.lands(4), true)
	expect.equal(Logic.lands(1) or Logic.lands(2) or Logic.lands(5), false)
end

cases["flash rate: white flashes and impact frames share one rolling counter (2 per second together)"] = function()
	local impact = Config.ImpactFrame :: Impact.ImpactConfig
	local c = Impact.newController()
	expect.equal(Impact.recordFlash(c, 0, impact), true)
	expect.equal(Impact.recordFlash(c, 0.1, impact), true)
	expect.equal(Impact.recordFlash(c, 0.2, impact), false, "third inside the window")
	local budget: Impact.Budget = {
		claim = function()
			return 1
		end,
		release = function() end,
	}
	local token, reason = Impact.request(c, {
		weight = "Ender",
		kind = 0,
		attacker = nil,
		now = 0.3,
		flashingLights = true,
		reducedEffects = false,
		tier = "High",
	}, budget, impact)
	expect.equal(token, nil)
	expect.equal(reason, "rate")
	expect.equal(Impact.recordFlash(c, 1.05, impact), true, "the window rolls on")
end

cases["sparks and smear: counts per weight, Reduced Motion halves, smear gates, hand and window"] = function()
	local n, core = Logic.sparkCounts("Light", false, vfx)
	expect.equal(n, 8)
	expect.equal(core, 3)
	n = Logic.sparkCounts("Ender", false, vfx)
	expect.equal(n, 14)
	n = Logic.sparkCounts("Ender", true, vfx)
	expect.equal(n, 7)
	local base: Logic.SmearPrefs =
		{ tier = "High", reducedEffects = false, reducedMotion = false, phone = false, isLocal = false }
	local function with(k: string, v: any): Logic.SmearPrefs
		local p = table.clone(base) :: any
		p[k] = v
		return p
	end
	expect.equal(Logic.smearAllowed(base), true)
	expect.equal(Logic.smearAllowed(with("reducedEffects", true)), false)
	expect.equal(Logic.smearAllowed(with("reducedMotion", true)), false)
	expect.equal(Logic.smearAllowed(with("tier", "Low")), false)
	expect.equal(Logic.smearAllowed(with("phone", true)), false, "a phone skips other fighters' smears")
	local mine = with("phone", true)
	mine.isLocal = true
	expect.equal(Logic.smearAllowed(mine), true)
	expect.equal(Logic.smearHand(1), "RightHand")
	expect.equal(Logic.smearHand(2), "LeftHand")
	expect.equal(Logic.smearHand(nil), "RightHand")
	local delay, life = Logic.smearWindow(0.1, vfx)
	expect.equal(delay, 0.1)
	expect.truthy(life >= 0.08 and life <= 0.12, "smear life 0.08-0.12 s")
	expect.equal((Logic.smearWindow(nil, vfx)), nil)
end

cases["audit: SurgeCamera is the only FOV writer; HitVfx goes through VfxBudget; CombatFx wires both"] = function()
	local writers = {}
	local function walk(dir: string)
		for _, name in fs.readDir(dir) do
			local path = `{dir}/{name}`
			if fs.isDir(path) then
				walk(path)
			else
				for line in string.gmatch(fs.readFile(path), "[^\n]+") do
					local code = string.gsub(line, "%-%-.*$", "") -- comments describe the owner; only code counts
					if string.find(code, "FieldOfView%s*=[^=]") then
						table.insert(writers, path)
						break
					end
				end
			end
		end
	end
	walk("src/client/Vfx")
	walk("src/client/Controllers")
	walk("src/shared")
	table.sort(writers)
	expect.equal(table.concat(writers, ","), "src/client/Controllers/SurgeCamera.luau")
	local hitvfx = fs.readFile("src/client/Vfx/HitVfx.luau")
	expect.equal(string.find(hitvfx, 'Instance.new("Highlight")', 1, true), nil, "Highlights only via VfxBudget")
	expect.equal(string.find(hitvfx, 'Instance.new("Trail")', 1, true) ~= nil, true, "the one smear template")
	for _, call in { "VfxBudget.flash(", "VfxBudget.claim(", "VfxBudget.burst(", "VfxBudget.acquire(" } do
		expect.truthy(string.find(hitvfx, call, 1, true), `HitVfx uses {call}`)
	end
	expect.truthy(string.find(hitvfx, "ImpactFrames.claimFlash()", 1, true), "white flash inside the rate counter")
	expect.equal(string.find(hitvfx, "rbxassetid", 1, true), nil, "no asset ids")
	local budget = fs.readFile("src/client/Vfx/VfxBudget.luau")
	local at = string.find(budget, "function VfxBudget.flash(", 1, true) or 0
	expect.truthy(
		at > 0 and string.find(budget, "if highlights[model] then\n\t\treturn false", at, true),
		"flash never replaces"
	)
	local camera = fs.readFile("src/client/Controllers/SurgeCamera.luau")
	expect.truthy(string.find(camera, "CameraFollow.held() or State.selectOpen:get()", 1, true), "held / picker gate")
	expect.truthy(string.find(camera, "VfxBudget.reducedMotion()", 1, true), "Reduced Motion gate")
	expect.truthy(string.find(camera, "VfxBudget.cameraMotion()", 1, true), "Camera Motion gate")
	local combat = fs.readFile("src/client/Controllers/CombatFx.luau")
	expect.truthy(string.find(combat, "HitVfx.onHit(", 1, true), "CombatFx calls HitVfx.onHit")
	expect.truthy(string.find(combat, "HitVfx.smear(", 1, true), "CombatFx calls HitVfx.smear")
	expect.truthy(string.find(combat, "SurgeCamera.punch(hitPunch)", 1, true), "hit punch")
	expect.truthy(string.find(combat, "SurgeCamera.punch(dashPunch)", 1, true), "dash punch")
end

-- ── R-review 2026-10-23 (Hit VFX Review) ──

local function source(path: string): string
	return (string.gsub(fs.readFile(path), "%-%-[^\n]*", ""))
end

cases["R-review 1: a live +4 Ender follows High->Low and motion 1->0.25 at once, clamped, back to exactly 70"] = function()
	local state = Surge.newPunches()
	local base = Config.Camera.BaseFov
	expect.truthy(Surge.addPunch(state, 0, "Ender", Surge.punchAmplitude(prefs(), punch), punch))
	expect.equal(state.punches[1].peak, ENDER_PEAK, "the stored peak is unscaled")
	local full = Surge.punchOffset(state, 0.05, punch, Surge.punchAmplitude(prefs(), punch))
	expect.truthy(math.abs(full - ENDER_PEAK) < EPS, `full +{ENDER_PEAK}, got {full}`)
	local low = Surge.punchOffset(state, 0.05, punch, Surge.punchAmplitude(prefs({ tier = "Low" }), punch))
	expect.truthy(math.abs(low - ENDER_PEAK * 0.5) < EPS, `High -> Low halves it now, got {low}`)
	local calm = Surge.punchOffset(state, 0.05, punch, Surge.punchAmplitude(prefs({ cameraMotion = 0.25 }), punch))
	expect.truthy(math.abs(calm - ENDER_PEAK * 0.25) < EPS, `motion 0.25 gives a quarter now, got {calm}`)
	expect.equal(state.punches[1].peak, ENDER_PEAK, "rescaling never writes into the punch (no drift toward 0)")
	for _ = 1, 50 do -- many live changes back and forth: the output is still the exact product, never decayed
		Surge.punchOffset(state, 0.05, punch, 0.25)
		Surge.punchOffset(state, 0.05, punch, 1)
	end
	expect.truthy(math.abs(Surge.punchOffset(state, 0.05, punch, 1) - ENDER_PEAK) < EPS, "no accumulated drift")
	local fov = Surge.combine(base, Surge.punchOffset(state, 0.05, punch, 1), base, punch)
	expect.truthy(fov <= base + punch.Max, "clamped")
	local off, done = Surge.punchOffset(state, ENDER_END, punch, 0.25)
	expect.equal(off, 0)
	expect.equal(done, true)
	expect.equal(Surge.combine(base, off, base, punch), base, "exactly BaseFov after")
end

cases["R-review 1: Low->High never jumps a playing punch up (no-jump policy); the next punch is full"] = function()
	local state = Surge.newPunches()
	Surge.addPunch(state, 0, "Ender", Surge.punchAmplitude(prefs({ tier = "Low" }), punch), punch)
	local after = Surge.punchOffset(state, 0.05, punch, Surge.punchAmplitude(prefs(), punch))
	expect.truthy(math.abs(after - ENDER_PEAK * 0.5) < EPS, `stays at its Low half, got {after}`)
	Surge.addPunch(state, 1, "Ender", 1, punch)
	local fresh = Surge.punchOffset(state, 1.05, punch, 1)
	expect.truthy(math.abs(fresh - ENDER_PEAK) < EPS, "a new punch starts at the new scale")
	expect.equal(Surge.liveScale(1, 0.5), 0.5)
	expect.equal(Surge.liveScale(0.5, 1), 0.5)
	expect.equal(Surge.liveScale(0 / 0, 1), 0, "NaN-safe")
end

cases["R-review 2: no FOV write while another holder owns the view; exact base once it comes back"] = function()
	-- a fake frame loop over the ownership rule: a non-picker holder takes over mid-punch / mid-Surge
	local writes: { number } = {}
	local yielded = false
	local active = true
	local base = Config.Camera.BaseFov
	local heldFrames = { false, false, true, true, true, false, false }
	for _, held in heldFrames do
		local own = Surge.ownership(held, yielded)
		if own == "yield" then
			yielded, active = true, false
		elseif own == "restore" then
			yielded = false
			table.insert(writes, base)
		elseif own == "write" and active then
			table.insert(writes, base + 2)
		end
	end
	expect.equal(#writes, 3, "two frames before the hold, one restore after, nothing during")
	expect.equal(writes[3], base, "the restore is exactly BaseFov")
	expect.equal(Surge.ownership(true, false), "yield")
	expect.equal(Surge.ownership(true, true), "wait")
	expect.equal(Surge.ownership(false, true), "restore")
	expect.equal(Surge.ownership(false, false), "write")
end

cases["R-review 2: SurgeCamera yields before writing, release skips the write while held, picker open writes nothing"] = function()
	local code = source("src/client/Controllers/SurgeCamera.luau")
	local _, s = string.find(code, "local function step()", 1, true)
	assert(s)
	local stepBody = string.sub(code, s, string.find(code, "\nend\n", s, true) :: number)
	local ownAt = string.find(stepBody, "Logic.lifeStep(life, camera, viewHeld())", 1, true)
	local writeAt = string.find(stepBody, "camera.FieldOfView =", 1, true)
	assert(ownAt and writeAt)
	expect.truthy(ownAt < writeAt, "ownership is decided before any FOV write")
	local _, r = string.find(code, "local function release()", 1, true)
	assert(r)
	local releaseBody = string.sub(code, r, r + 300)
	expect.truthy(
		string.find(releaseBody, "apply(Logic.lifeRelease(life, workspace.CurrentCamera, viewHeld()))", 1, true),
		"release"
	)
	local _, o = string.find(code, "State.selectOpen:observe(function(open)", 1, true)
	assert(o)
	expect.equal(string.find(string.sub(code, o, o + 300), "SurgeCamera.cancel()", 1, true), nil, "no write on open")
end

cases["R-review 3: the Surge and its reveal shake follow Reduced Motion and Camera Motion"] = function()
	local surgeConfig = Config.Camera.Surge :: Surge.SurgeConfig
	local function s(over: { [string]: any }): Surge.Settings
		local t: any = { tier = "High", reducedEffects = false, reducedShake = false }
		for k, v in over do
			t[k] = v
		end
		return t
	end
	expect.equal(Surge.amplitude(s({}), surgeConfig), 1, "callers without the fields keep R177")
	expect.equal(Surge.amplitude(s({ reducedMotion = true }), surgeConfig), 0)
	expect.equal(Surge.amplitude(s({ cameraMotion = 0 }), surgeConfig), 0)
	expect.equal(Surge.amplitude(s({ cameraMotion = 0.5 }), surgeConfig), 0.5)
	expect.equal(Surge.amplitude(s({ cameraMotion = 0.5, tier = "Low" }), surgeConfig), 0.5 * surgeConfig.LowScale)
	expect.equal(Surge.revealShake(s({ reducedMotion = true }), surgeConfig), 0, "reveal shake: RM")
	expect.equal(Surge.revealShake(s({ cameraMotion = 0 }), surgeConfig), 0, "reveal shake: Camera Motion 0")
	expect.truthy(Surge.revealShake(s({}), surgeConfig) > 0)
	local code = source("src/client/Controllers/SurgeCamera.luau")
	expect.truthy(string.find(code, "reducedMotion = VfxBudget.reducedMotion(),\n\t\tcameraMotion", 1, true) ~= nil)
	local _, m = string.find(code, "VfxBudget.onMotionChanged(function()", 1, true)
	assert(m)
	expect.truthy(
		string.find(string.sub(code, m, m + 400), "Logic.cancel(channel)", 1, true),
		"live change cancels the Surge"
	)
end

cases["R-review 4: the delayed smear uses the same cancellation seam as the whoosh"] = function()
	local code = source("src/client/Controllers/CombatFx.luau")
	local _, h = string.find(code, "HitVfx.smear(", 1, true)
	assert(h)
	local body = string.sub(code, h, h + 300)
	expect.truthy(string.find(body, "HitAudioLogic.swingLive(moveStarts, model, ref)", 1, true), "seam")
	expect.equal(string.find(code, "moveStarts[model] == ref", 1, true), nil, "no bare token compare left")
end

-- ── R232 MUST FIX (Codex R-review 2026-10-23, hit-vfx camera lifecycle) ──
-- A frame loop that applies SurgeCameraLogic's Life exactly as Controllers/SurgeCamera does (the audit below pins
-- the controller to these calls). Cameras are plain tables; every FOV write is recorded with camera and hold state.
local function rig()
	local nextId = 0
	local function camera()
		nextId += 1
		return { id = nextId, FieldOfView = BASE, Parent = true }
	end
	local e = { current = camera() :: any, held = false, bound = false, writes = {} :: { any }, now = 0 }
	local life = Surge.newLife()
	local channel = Surge.newChannel()
	local punches = Surge.newPunches()
	local function write(cam: any, fov: number)
		cam.FieldOfView = fov
		table.insert(e.writes, { cam = cam.id, fov = fov, held = e.held, current = cam == e.current })
	end
	local function apply(unbind: boolean, cam: any?)
		if cam and cam.Parent and cam == e.current then
			write(cam, BASE)
		end
		if unbind then
			e.bound = false
		end
	end
	local h = { e = e, life = life, camera = camera }
	function h.bind()
		if Surge.lifeBind(life, e.current) then
			e.bound = true
		end
	end
	function h.punch(kind: Surge.PunchKind): boolean
		if not e.current or not Surge.lifeAdmit(life, e.current) then
			return false
		end
		local amp = if e.held then 0 else 1
		if Surge.addPunch(punches, e.now, kind, amp, punch) then
			h.bind()
			return true
		end
		return false
	end
	function h.play(): boolean
		if not e.current or e.held or not Surge.lifeAdmit(life, e.current) then
			return false
		end
		if not Surge.start(channel, e.now) then
			return false
		end
		h.bind()
		return true
	end
	function h.cancel()
		Surge.cancel(channel)
		Surge.clearPunches(punches)
		apply(Surge.lifeCancel(life, e.current, e.held))
	end
	function h.cameraChanged()
		Surge.cancel(channel)
		Surge.clearPunches(punches)
		apply(Surge.lifeCameraChanged(life, e.current, e.held))
	end
	function h.replace()
		e.current = camera()
		h.cameraChanged() -- the CurrentCamera signal
	end
	function h.pickerOpen()
		e.held = true
		if life.bound then
			Surge.lifeYield(life)
			Surge.cancel(channel)
			Surge.clearPunches(punches)
		end
	end
	function h.step(dt: number)
		e.now += dt
		if not e.bound then
			return
		end
		local own = Surge.lifeStep(life, e.current, e.held)
		if own == "changed" or not e.current then
			h.cameraChanged()
		elseif own == "yield" then
			Surge.lifeYield(life)
			Surge.cancel(channel)
			Surge.clearPunches(punches)
		elseif own == "restore" then
			apply(Surge.lifeRelease(life, e.current, e.held))
		elseif own == "write" then
			local fov, surgeDone = Surge.sample(channel, e.now, BASE, 1, surgeConfig)
			local off, punchDone = Surge.punchOffset(punches, e.now, punch, 1)
			write(e.current, Surge.combine(fov, off, BASE, punch))
			if surgeDone and punchDone then
				apply(Surge.lifeRelease(life, e.current, e.held))
			end
		end
	end
	return h
end

local function noBadWrites(h: any, label: string)
	for i, w in h.e.writes do
		expect.truthy(not w.held, `{label}: write {i} landed during another holder's hold`)
		expect.truthy(w.current, `{label}: write {i} hit an obsolete camera ({w.cam})`)
	end
end

cases["R232: the old conditional cleanup wedges (control): yield, replace, nothing releases"] = function()
	-- the reviewed 6904843 rule, modelled: cleanup only `if surge or punch` were still live
	local yielded, bound = true, true -- a punch yielded to a hold; both channels are now empty
	local surgeLive, punchLive = false, false
	if surgeLive or punchLive then
		yielded, bound = false, false
	end
	expect.truthy(yielded and bound, "the old controller stays yielded: every later punch()/play() refused")
end

cases["R232: punch -> non-picker hold -> replace camera -> release -> a fresh punch is admitted"] = function()
	local h = rig()
	local first = h.e.current
	expect.truthy(h.punch("Ender"), "first punch admitted")
	h.step(1 / 60)
	expect.truthy(first.FieldOfView > BASE, "punch is driving the first camera")
	h.e.held = true -- a non-picker CameraFollow holder takes the view
	h.step(1 / 60) -- yield: drops the punch, writes nothing
	expect.equal(h.life.yielded, true)
	local writesBefore = #h.e.writes
	h.replace() -- CurrentCamera replaced during the hold
	h.step(1 / 60)
	h.step(1 / 60)
	expect.equal(#h.e.writes, writesBefore, "nothing written while held, old or new camera")
	expect.equal(h.punch("Ender"), false, "still refused during the hold")
	h.e.held = false -- the holder lets go
	h.step(1 / 60)
	local last = h.e.writes[#h.e.writes]
	expect.equal(last.cam, h.e.current.id, "the restore lands on the NEW camera")
	expect.equal(last.fov, BASE, "exact base 70")
	expect.equal(h.e.bound, false, "idle again")
	expect.equal(h.life.yielded, false, "no stale yield")
	expect.truthy(h.punch("Ender"), "a fresh punch is admitted after recovery")
	h.step(0.05)
	expect.truthy(h.e.current.FieldOfView > BASE, "and it drives the new camera")
	for _ = 1, 60 do
		h.step(1 / 60)
	end
	expect.equal(h.e.current.FieldOfView, BASE, "and ends on exactly 70")
	noBadWrites(h, "non-picker hold")
	local firstWrites = 0
	for _, w in h.e.writes do
		if w.cam == first.id then
			firstWrites += 1
		end
	end
	expect.equal(first.FieldOfView > BASE, true, "the obsolete camera is left alone (never reset after detach)")
	expect.truthy(firstWrites >= 1, "control: the first camera was written while it was current")
end

cases["R232: Surge -> picker -> replace camera -> close -> a fresh Surge is admitted"] = function()
	local h = rig()
	expect.truthy(h.play(), "Surge admitted")
	h.step(0.3)
	expect.truthy(h.e.current.FieldOfView ~= BASE, "Surge deviates from 70 at 0.3 s (negative beat allowed)")
	h.pickerOpen()
	local writesBefore = #h.e.writes
	h.replace()
	h.step(1 / 60)
	expect.equal(#h.e.writes, writesBefore, "no write into the picker's view")
	expect.equal(h.play(), false, "no Surge while the picker holds")
	h.e.held = false -- picker closes
	h.step(1 / 60)
	expect.equal(h.e.writes[#h.e.writes].fov, BASE, "exact base on the new camera once")
	expect.equal(h.e.writes[#h.e.writes].cam, h.e.current.id)
	expect.truthy(h.play(), "a fresh Surge is admitted")
	noBadWrites(h, "picker hold")
end

cases["R232: replacement while driving: obsolete camera untouched, base 70 on the new camera, recovery"] = function()
	local h = rig()
	local first = h.e.current
	expect.truthy(h.punch("Heavy"))
	h.step(0.05)
	local stale = first.FieldOfView
	h.replace()
	expect.equal(first.FieldOfView, stale, "the obsolete camera is never written")
	expect.equal(h.e.current.FieldOfView, BASE, "the new camera is on exactly 70")
	expect.equal(h.e.bound, false, "binding released")
	expect.truthy(h.punch("Heavy"), "fresh punch admitted on the new camera")
	noBadWrites(h, "driving")
	-- the step finding a mismatch (signal missed) behaves the same
	local g = rig()
	expect.truthy(g.punch("Heavy"))
	g.e.current = g.camera()
	g.step(1 / 60)
	expect.equal(g.e.bound, false, "mismatch releases the binding")
	expect.equal(g.e.current.FieldOfView, BASE)
	expect.truthy(g.punch("Heavy"), "and admits again")
end

cases["R232: cancel with empty channels after a yield still recovers (no wedge)"] = function()
	local h = rig()
	expect.truthy(h.punch("Ender"))
	h.pickerOpen()
	h.cancel() -- death / respawn during the hold: both channels already empty
	expect.equal(h.e.bound, true, "keeps waiting to restore once the holder lets go")
	h.e.held = false
	h.step(1 / 60)
	expect.equal(h.e.current.FieldOfView, BASE)
	expect.equal(h.life.yielded, false)
	expect.truthy(h.punch("Ender"), "fresh effect admitted")
	noBadWrites(h, "cancel after yield")
end

cases["R232: SurgeCamera routes cancel, camera replacement, step and admission through the Life"] = function()
	local code = source("src/client/Controllers/SurgeCamera.luau")
	for _, call in
		{
			"apply(Logic.lifeCancel(life, workspace.CurrentCamera, viewHeld()))",
			"apply(Logic.lifeCameraChanged(life, workspace.CurrentCamera, viewHeld()))",
			'workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(cameraChanged)',
			"Logic.lifeStep(life, camera, viewHeld())",
			"Logic.lifeAdmit(life, camera)",
			"Logic.lifeBind(life, camera)",
		}
	do
		expect.truthy(string.find(code, call, 1, true), call)
	end
	expect.equal(string.find(code, "if surge or punch then", 1, true), nil, "no envelope-conditional cleanup")
	local _, a = string.find(code, "local function apply(", 1, true)
	assert(a)
	expect.truthy(
		string.find(string.sub(code, a, a + 200), "camera == workspace.CurrentCamera", 1, true),
		"writes only ever hit the current camera"
	)
end

-- "Never reach zero" (Codex 01:31 interpretation, confirmed in the R-review): no numerical decay from repeated
-- rescaling, and a real Camera Motion 0 clears the punch.
cases["R232: never-reach-zero = no rescale drift; Camera Motion 0 clears a playing punch"] = function()
	local state = Surge.newPunches()
	Surge.addPunch(state, 0, "Ender", 1, punch)
	for _ = 1, 200 do
		Surge.punchOffset(state, 0.05, punch, 0.3)
		Surge.punchOffset(state, 0.05, punch, 1)
	end
	expect.truthy(math.abs(Surge.punchOffset(state, 0.05, punch, 1) - ENDER_PEAK) < EPS, "no drift after 400 rescales")
	local zero = Surge.punchAmplitude(prefs({ cameraMotion = 0 }), punch)
	expect.equal(zero, 0, "Camera Motion 0 amplitude is exactly 0")
	expect.equal(Surge.punchOffset(state, 0.05, punch, zero), 0, "and the live offset is exactly 0")
	local code = source("src/client/Controllers/SurgeCamera.luau")
	expect.truthy(string.find(code, "if punchAmp <= 0 then\n\t\tLogic.clearPunches(punches)", 1, true), "cleared")
end

-- ── R244 MUST FIX (Codex R242 fix review 2026-10-23): smoke S07 / S11 coverage gaps ──

-- S07: the replaced ref's delayed SMEAR (Trail) never enables. Real seam (HitAudioLogic) + this move's real smear
-- window (HitVfxLogic.smearWindow at the whoosh delay), per ref, with a positive and a sensitivity control.
local HitAudioLogic = require("../src/shared/Logic/HitAudioLogic")
local function perRefSmear(events: { { at: number, ref: string } }, gate: ((any, any, any) -> boolean)?)
	local live = gate or HitAudioLogic.swingLive
	local starts: { [string]: any } = {}
	local timers: { { at: number, ref: any } } = {}
	local enabled: { [string]: number } = {}
	local afterCancel: { [string]: number } = {}
	local canceledAt: { [string]: number } = {}
	local move = { id = "S.Skill", kind = "Melee", hits = { { at = 0.6 } } } :: any
	local smearOn = HitAudioLogic.whooshDelay(move, Config.Feel.Audio :: any)
	local delay = Logic.smearWindow(smearOn, vfx) :: number
	local function advance(to: number)
		table.sort(timers, function(a, b)
			return a.at < b.at
		end)
		while timers[1] and timers[1].at <= to do
			local timer = table.remove(timers, 1) :: any
			if live(starts, "rig", timer.ref) then -- HitVfx.smear: `if not stillCurrent() ... return`
				enabled[timer.ref.name] = (enabled[timer.ref.name] or 0) + 1
				local cut = canceledAt[timer.ref.name]
				if cut and timer.at >= cut then
					afterCancel[timer.ref.name] = (afterCancel[timer.ref.name] or 0) + 1
				end
			end
		end
	end
	for _, event in events do
		advance(event.at)
		local old = starts["rig"]
		if old then
			canceledAt[old.name] = event.at
		end
		HitAudioLogic.swingCancel(starts, "rig")
		local ref = { name = event.ref }
		HitAudioLogic.swingStart(starts, "rig", ref)
		table.insert(timers, { at = event.at + delay, ref = ref })
	end
	advance(math.huge)
	return enabled, afterCancel, delay
end

cases["R244: S07 replace: the replaced ref's delayed smear enables 0 Trails after canceledAt; the newer ref's 1"] = function()
	local control = perRefSmear({ { at = 0, ref = "control" } })
	expect.equal(control.control, 1, "control: an unreplaced swing's smear enables once")
	local enabled, afterCancel, delay = perRefSmear({ { at = 0, ref = "old" }, { at = 0.05, ref = "newer" } })
	expect.truthy(delay > 0.05, "the newer MoveFx lands before the old ref's smear timer")
	expect.equal(enabled.old, nil, "replaced ref: 0 Trails enabled")
	expect.equal(afterCancel.old, nil, "replaced ref: 0 Trails enabled after canceledAt")
	expect.equal(enabled.newer, 1, "the newer ref keeps its own smear")
	local mutant = function(starts: any, key: any, ref: any): boolean
		return ref ~= nil and starts[key] ~= nil
	end
	local leaked = perRefSmear({ { at = 0, ref = "old" }, { at = 0.05, ref = "newer" } }, mutant)
	expect.equal(leaked.old, 1, "sensitivity: a 'something is live' gate leaks the replaced ref's smear")
end

cases["R244: HitVfx.smear's delayed callback asks stillCurrent() before it acquires the Trail"] = function()
	local code = source("src/client/Vfx/HitVfx.luau")
	local at = string.find(code, "function HitVfx.smear(", 1, true)
	assert(at, "HitVfx.smear")
	local delayAt = string.find(code, "task.delay(delay, function()", at, true)
	local currentAt = string.find(code, "if not stillCurrent()", delayAt or at, true)
	local acquireAt = string.find(code, "VfxBudget.acquire(template", delayAt or at, true)
	assert(delayAt and currentAt and acquireAt, "delay, gate, acquire")
	expect.truthy(delayAt < currentAt and currentAt < acquireAt, "the gate runs at fire time, before the Trail")
	expect.equal(
		select(2, string.gsub(string.sub(code, at, acquireAt), "VfxBudget.acquire%(", "")),
		0,
		"no Trail before the gate"
	)
end

-- S11: on an UNOCCUPIED target every forbidden-white cell still shows the fallback hero-tint outline for its
-- FlashLife. flash() in HitVfx: wantsWhite = FL and not RE and not RM; mode = flashMode(wantsWhite, RE, room, RM).
cases["R244: S11 matrix: the 7 forbidden-white cells get the fallback outline (control: the 1 white cell)"] = function()
	local whites, outlines = 0, 0
	for _, fl in { false, true } do
		for _, rm in { false, true } do
			for _, re in { false, true } do
				local wantsWhite = fl and not re and not rm
				local mode = Logic.flashMode(wantsWhite, re, wantsWhite, rm) -- room: claimFlash only when wanted
				if fl and not rm and not re then
					expect.equal(mode, "white", "control cell FL=on RM=off RE=off")
					whites += 1
				else
					expect.equal(mode, "outline", `FL={fl} RM={rm} RE={re}: fallback outline`)
					outlines += 1
				end
			end
		end
	end
	expect.equal(whites, 1, "positive control: exactly one white cell")
	expect.equal(outlines, 7, "7 forbidden-white cells, each with an outline")
	expect.equal(Logic.flashMode(true, false, false, false), "outline", "rate counter full: outline, not nothing")
	-- the expected lifetimes the smoke asserts (S11 R9)
	expect.equal(Logic.flashLife("Light", vfx), 0.08)
	expect.equal(Logic.flashLife("Heavy", vfx), 0.1)
	expect.equal(Logic.flashLife("Ender", vfx), 0.12)
end

cases["R244: S11 fallback outline is admitted on an unoccupied target: glow outline, no fill, FlashLife, no early out"] = function()
	local code = source("src/client/Vfx/HitVfx.luau")
	local at = string.find(code, "local function flash(", 1, true)
	local stop = string.find(code, "\nend", at or 1, true)
	assert(at and stop, "flash()")
	local body = string.sub(code, at, stop)
	expect.truthy(
		string.find(body, "else { priority = config.FlashPriority, outline = glow }", 1, true),
		"outline mode: the attacker's glow outline and no fill"
	)
	expect.truthy(
		string.find(body, "VfxBudget.flash(victim, options, Logic.flashLife(weight, config))", 1, true),
		"both modes are admitted for FlashLife"
	)
	expect.equal(string.find(body, "return", 1, true), nil, "no early return: the outline is never skipped")
	local onHit = string.find(code, "function HitVfx.onHit(", 1, true)
	assert(onHit)
	expect.truthy(
		string.find(
			string.sub(code, onHit, (string.find(code, "\nend", onHit, true))),
			"flash(victim, glow, weight)",
			1,
			true
		),
		"every landed hit with a victim flashes"
	)
	local budget = source("src/client/Vfx/VfxBudget.luau")
	expect.truthy(
		string.find(budget, "entry.fillTransparency = if opts.fill then 0.75 else 1", 1, true),
		"no fill => outline only"
	)
	local f = string.find(budget, "function VfxBudget.flash(", 1, true)
	assert(f)
	local fb = string.sub(budget, f, (string.find(budget, "\nend", f, true)))
	local occupied = string.find(fb, "if highlights[model] then", 1, true)
	local admit = string.find(fb, "VfxBudget.highlight(model, options)", 1, true)
	local expire = string.find(fb, "task.delay(seconds, function()", 1, true)
	assert(occupied and admit and expire, "occupied check, admit, timed end")
	expect.truthy(occupied < admit and admit < expire, "unoccupied: admitted, then ends after FlashLife")
end

return cases
