-- Gaps 4 + 8 (Claude's Starshard Feel Gap Review 2026-10-23, codex/block-vfx-fix): the perfect / plain block feel
-- (hit-stop, ting / thud cues, flash, poses, blocker punch, guard sparks) and the Surge confirm beat (server
-- Finisher flag, SurgeCamera "Confirm" curve, vignette, dedupe, cuts). Presentation only. Fake clock from 100.
local fs = require("@lune/fs")
local Config = require("../src/shared/Config")
local ConfirmLogic = require("../src/shared/Logic/ConfirmLogic")
local FeelLogic = require("../src/shared/Logic/FeelLogic")
local HeroRegistry = require("../src/shared/Data/HeroRegistry")
local HitAudioLogic = require("../src/shared/Logic/HitAudioLogic")
local HitVfxLogic = require("../src/shared/Logic/HitVfxLogic")
local ImpactFrameLogic = require("../src/shared/Logic/ImpactFrameLogic")
local PoseCurveLogic = require("../src/shared/Logic/PoseCurveLogic")
local SurgeCameraLogic = require("../src/shared/Logic/SurgeCameraLogic")
local VfxLogic = require("../src/shared/Logic/VfxBudgetLogic")
local expect = require("./lib/expect")

local tune = Config.Feel :: FeelLogic.FeelConfig
local audio = Config.Feel.Audio :: HitAudioLogic.AudioConfig
local punchCfg = Config.Camera.Punch :: SurgeCameraLogic.PunchConfig
local confirmCfg = Config.Feel.Confirm :: ConfirmLogic.ConfirmConfig
-- graphics-r1: these R232 cells pin the "grade" style (the shipped "stack" style is RM-gated as a whole, see
-- tests/ImpactFrames.spec.luau "graphics-r1 item 9").
local impactCfg = table.clone(Config.ImpactFrame) :: ImpactFrameLogic.ImpactConfig
impactCfg.Style = "grade"
local hitVfxCfg = Config.Feel.HitVfx :: HitVfxLogic.HitVfxConfig
local T0 = 100
local cases = {}

local function near(a: number, b: number, eps: number?): boolean
	return math.abs(a - b) <= (eps or 1e-6)
end

local function half(): number
	return 0.5
end

local function strip(source: string): string
	return (string.gsub(source, "%-%-[^\n]*", ""))
end

-- ───────── gap 4 ─────────

cases["gap 4: perfect block pauses both bodies for the Heavy slot, a plain block 30 ms, immune stays light"] = function()
	expect.equal(tune.HitStopParry, 0.09)
	expect.equal(tune.HitStopParry, tune.HitStopHeavy)
	expect.equal(tune.HitStopBlock, 0.03)
	for _, weight in { "Light", "Heavy", "Ender" } do
		local w = weight :: FeelLogic.Weight
		expect.equal(FeelLogic.hitStopForWeight(w, 2, tune), 0.09)
		expect.equal(FeelLogic.hitStopForWeight(w, 1, tune), 0.03)
		expect.equal(FeelLogic.hitStopForWeight(w, 5, tune), tune.HitStopLight)
	end
	-- landed hits are unchanged
	expect.equal(FeelLogic.hitStopForWeight("Light", 0, tune), tune.HitStopLight)
	expect.equal(FeelLogic.hitStopForWeight("Heavy", 0, tune), tune.HitStopHeavy)
	expect.equal(FeelLogic.hitStopForWeight("Ender", 0, tune), tune.HitStopEnder)
	-- the presentation weight (audio scales, flinch, sparks) of a block is still Light
	expect.equal(FeelLogic.hitWeight(5, 2, true, "Ender", tune), "Light")
	expect.equal(FeelLogic.hitWeight(5, 1, true, "Ender", tune), "Light")
	-- Feel.onHit freezes both the attacker and the victim with the same value (client presentation only)
	local feel = strip(fs.readFile("src/client/Vfx/Feel.luau"))
	-- graphics-r1 feel pass: the attacker holds FeelLogic.attackerShare of the stop; block / parry kinds present as
	-- Light (share 1), so both bodies still pause for the same parry / block time.
	expect.truthy(
		string.find(feel, "Feel.hitStop(info.attacker, stop * FeelLogic.attackerShare(weight, tune))", 1, true) ~= nil
	)
	local FL = require("../src/shared/Logic/FeelLogic")
	local cfg = require("../src/shared/Config").Feel :: any
	expect.equal(FL.attackerShare(FL.hitWeight(20, 2, false, "Heavy", cfg), cfg), 1)
	expect.equal(FL.attackerShare(FL.hitWeight(20, 1, false, "Ender", cfg), cfg), 1)
	expect.truthy(string.find(feel, "Feel.hitStop(info.victim, stop)", 1, true) ~= nil)
end

cases["gap 4: ting / thud (v43: filled ids); pending = the old light stack, filled = the cue alone"] = function()
	-- v43: Claude's R410 free catalog picks fill both slots, so neither is pending any more.
	expect.equal(audio.Cues.Parry and audio.Cues.Parry.id, 9119747138)
	expect.equal(audio.Cues.BlockThud and audio.Cues.BlockThud.id, 9113516030)
	expect.equal(#audio.PendingIds, 0)
	local zeros = HitAudioLogic.zeroRoles(audio)
	expect.truthy(table.find(zeros, "Parry") == nil and table.find(zeros, "BlockThud") == nil)
	-- pending (a 0 id): a block is never silent (the light stack plays as before)
	local empty = table.clone(audio)
	empty.Cues = table.clone(audio.Cues)
	empty.Cues.Parry = table.clone(audio.Cues.Parry :: any)
	empty.Cues.Parry.id = 0
	empty.Cues.BlockThud = table.clone(audio.Cues.BlockThud :: any)
	empty.Cues.BlockThud.id = 0
	expect.equal(HitAudioLogic.blockCue(2, empty), nil)
	local stack = HitAudioLogic.plan("Light", 2, 0, "High", half, empty, tune)
	expect.equal(#stack, 3)
	expect.equal(stack[1].name, "Snap")
	-- filled: the ting replaces Snap / Body / Tail for Kind 2, the thud for Kind 1
	local filled = table.clone(audio)
	filled.Cues = table.clone(audio.Cues)
	filled.Cues.Parry = { id = 4242, volume = 0.55, pitch = 1.25, pitchJitter = 0.04, life = 0.8 }
	filled.Cues.BlockThud = { id = 4343, volume = 0.45, pitch = 0.8, pitchJitter = 0.05, life = 0.6 }
	local ting = HitAudioLogic.plan("Light", 2, 0, "High", half, filled, tune)
	expect.equal(#ting, 1)
	expect.equal(ting[1].name, "Parry")
	expect.equal(ting[1].id, 4242)
	local thud = HitAudioLogic.plan("Light", 1, 0, "High", half, filled, tune)
	expect.equal(#thud, 1)
	expect.equal(thud[1].name, "BlockThud")
	-- a landed hit still gets the full stack; the cue counts toward MaxVoices like any voice
	expect.equal(#HitAudioLogic.plan("Light", 0, 0, "High", half, filled, tune), 3)
	expect.equal(#HitAudioLogic.plan("Light", 2, audio.MaxVoices.High, "High", half, filled, tune), 0)
	-- the attacker's hero tone / ground thud stay off for blocks
	expect.equal(#HitAudioLogic.hitCues("Stone", "Light", 2, true, 0, "High", half, filled, tune), 0)
end

local function fakeBudget()
	local b = { active = 0, slots = VfxLogic.newSlots() }
	local budget: ImpactFrameLogic.Budget = {
		claim = function()
			local token = VfxLogic.openSlot(b.slots, b.active, 8, false)
			if token then
				b.active += 1
			end
			return token
		end,
		release = function(token)
			if VfxLogic.closeSlot(b.slots, token) then
				b.active -= 1
			end
		end,
	}
	return b, budget
end

local function parry(now: number, lights: boolean, attacker: any?): ImpactFrameLogic.Request
	return {
		weight = "Light",
		kind = 2,
		attacker = attacker,
		now = now,
		flashingLights = lights,
		reducedEffects = false,
		tier = "High",
	}
end

cases["gap 4: the white flash is one ImpactFrames cue, Flashing Lights only, at most one per 0.5 s"] = function()
	expect.equal(impactCfg.FlashingLightsDefault, false)
	local c = ImpactFrameLogic.newController()
	local _, budget = fakeBudget()
	local token, reason = ImpactFrameLogic.request(c, parry(T0, false, "a"), budget, impactCfg)
	expect.equal(token, nil)
	expect.equal(reason, "off")
	token, reason = ImpactFrameLogic.request(c, parry(T0, true, "a"), budget, impactCfg)
	expect.truthy(token ~= nil, reason)
	-- back-to-back perfect blocks (another attacker) inside 0.5 s: refused by MinGap
	local second, why = ImpactFrameLogic.request(c, parry(T0 + 0.3, true, "b"), budget, impactCfg)
	expect.equal(second, nil)
	expect.equal(why, "rate")
	local third = ImpactFrameLogic.request(c, parry(T0 + 0.55, true, "b"), budget, impactCfg)
	expect.truthy(third ~= nil, "after 0.5 s the next one may flash")
	-- the cue is white (no hero tint) with a brightness lift inside the global cap
	local peak = ImpactFrameLogic.parryPeak(impactCfg, tune.ImpactFrameContrastMax, tune.ImpactFrameBrightnessMax)
	expect.equal(table.concat(peak.tint, ","), "255,255,255")
	expect.truthy(peak.brightness > 0 and peak.brightness <= tune.ImpactFrameBrightnessMax)
	expect.truthy(peak.contrast <= tune.ImpactFrameContrastMax)
	-- the source picks parryPeak for Kind 2
	local frames = strip(fs.readFile("src/client/Vfx/ImpactFrames.luau"))
	expect.truthy(string.find(frames, "if kind == 2", 1, true) ~= nil and string.find(frames, "parryPeak", 1, true))
end

cases["gap 4: +2 deg FOV punch for the blocker only, through SurgeCamera's punch channel"] = function()
	expect.equal(punchCfg.Parry.peak, 2)
	expect.equal(SurgeCameraLogic.punchForHit("Light", 2, false, true), "Parry")
	expect.equal(SurgeCameraLogic.punchForHit("Ender", 2, true, false), nil, "the parried attacker gets no punch")
	expect.equal(SurgeCameraLogic.punchForHit("Ender", 2, false, false), nil, "spectators get no punch")
	expect.equal(SurgeCameraLogic.punchForHit("Heavy", 1, false, true), nil, "a plain block has no punch")
	expect.equal(SurgeCameraLogic.punchForHit("Heavy", 0, true), "Heavy", "landed hits unchanged")
	local state = SurgeCameraLogic.newPunches()
	expect.truthy(SurgeCameraLogic.addPunch(state, T0, "Parry", 1, punchCfg))
	local top = SurgeCameraLogic.punchOffset(state, T0 + punchCfg.Parry.rise, punchCfg)
	expect.truthy(near(top, 2, 1e-3), `peak {top}`)
	local offset, done = SurgeCameraLogic.punchOffset(state, T0 + 0.25, punchCfg)
	expect.equal(offset, 0)
	expect.truthy(done)
	expect.equal(SurgeCameraLogic.combine(70, offset, 70, punchCfg), 70, "back to exactly BaseFov")
	-- Reduced Motion: amplitude 0, no punch at all
	local amp = SurgeCameraLogic.punchAmplitude(
		{ tier = "High", reducedEffects = false, reducedMotion = true, cameraMotion = 1, held = false },
		punchCfg
	)
	expect.equal(SurgeCameraLogic.addPunch(SurgeCameraLogic.newPunches(), T0, "Parry", amp, punchCfg), false)
end

cases["gap 4: plain-block sparks sit on the guard side; recoil / push-out poses are wired"] = function()
	expect.truthy(HitVfxLogic.guardSparks(1))
	for _, kind in { 0, 2, 3, 4, 5 } do
		expect.truthy(not HitVfxLogic.guardSparks(kind), `kind {kind}`)
	end
	local x, z = HitVfxLogic.guardSide(0, -10, 0, 1, hitVfxCfg)
	expect.truthy(near(x, 0) and near(z, -hitVfxCfg.GuardSideOffset :: number), "toward the attacker")
	x, z = HitVfxLogic.guardSide(0, 0, 1, 0, hitVfxCfg)
	expect.truthy(near(x, hitVfxCfg.GuardSideOffset :: number) and near(z, 0), "no attacker: out of the look")
	expect.equal(HitVfxLogic.guardSparkCount(false, hitVfxCfg), 4)
	expect.equal(HitVfxLogic.guardSparkCount(true, hitVfxCfg), 2)
	local fx = strip(fs.readFile("src/client/Controllers/CombatFx.luau"))
	expect.truthy(string.find(fx, 'playPose(attacker, "Recoil", Config.Parry.AttackerStun)', 1, true) ~= nil)
	expect.truthy(string.find(fx, 'playPose(victim, "PushOut", Config.Feel.ParryFeel.PushOut, true)', 1, true) ~= nil)
	expect.equal(Config.Feel.ParryFeel.RecoilDegrees, 30)
	expect.equal(Config.Feel.ParryFeel.PushOut, 0.15)
	-- the gameplay numbers this branch reads stay exactly as on master
	expect.equal(Config.Parry.AttackerStun, 0.6)
	expect.equal(Config.Parry.Window, 0.18)
	expect.equal(Config.Parry.Lockout, 1.5)
end

-- ───────── gap 8 ─────────

cases["gap 8: the server Finisher flag is a landed Surge-skill ender only"] = function()
	local stone = HeroRegistry.get("Stone")
	assert(stone, "Stone")
	local toss
	for _, skill in stone.surge.skills do
		if skill.id == "Stone.MountainToss" then
			toss = skill
		end
	end
	assert(toss and toss.hits, "Mountain Toss is a Stone Surge skill")
	local hit = toss.hits[1]
	expect.truthy(ConfirmLogic.serverFinisher(stone, toss, hit, "Hit"))
	for _, result in { "Blocked", "Parried", "Countered", "Immune", "GuardBroken" } do
		expect.truthy(not ConfirmLogic.serverFinisher(stone, toss, hit, result), result)
	end
	local nonEnder = table.clone(hit)
	nonEnder.ender = false
	expect.truthy(not ConfirmLogic.serverFinisher(stone, toss, nonEnder, "Hit"), "a non-ender Surge hit")
	-- a normal M1 ender or a normal skill ender is never a finisher
	local m1 = stone.m1.chain[#stone.m1.chain]
	for _, h in m1.hits or {} do
		expect.truthy(not ConfirmLogic.serverFinisher(stone, m1, h, "Hit"), "M1 ender")
	end
	for _, skill in stone.skills do
		for _, h in skill.hits or {} do
			expect.truthy(not ConfirmLogic.serverFinisher(stone, skill, h, "Hit"), skill.id)
		end
	end
	-- every hero has at least one Surge skill whose ender can confirm
	for _, hero in HeroRegistry.order do
		local any = false
		for _, skill in hero.surge.skills do
			for _, h in skill.hits or {} do
				any = any or ConfirmLogic.serverFinisher(hero, skill, h, "Hit")
			end
		end
		expect.truthy(any, `{hero.id} has a Surge ender`)
	end
	local blink = fs.readFile("net/game.blink")
	expect.truthy(string.find(blink, "Finisher: boolean?", 1, true) ~= nil, "HitFx carries an optional Finisher")
	local server = strip(fs.readFile("src/server/Services/CombatService.luau"))
	expect.truthy(string.find(server, "ConfirmLogic.serverFinisher(attacker.hero, move, hit, report.result)", 1, true))
end

cases["gap 8: confirm curve is -6 over 0.1 s, then +4, then exactly BaseFov at 0.35 s"] = function()
	expect.equal(confirmCfg.Duration, 0.35)
	expect.equal(SurgeCameraLogic.total(punchCfg.Confirm.beats), 0.35)
	local state = SurgeCameraLogic.newPunches()
	expect.truthy(SurgeCameraLogic.addPunch(state, T0, "Confirm", 1, punchCfg))
	local low = SurgeCameraLogic.punchOffset(state, T0 + 0.1 - 1e-6, punchCfg)
	expect.truthy(near(low, -6, 1e-3), `-6 at 0.1 s, got {low}`)
	local high = SurgeCameraLogic.punchOffset(state, T0 + 0.22 - 1e-6, punchCfg)
	expect.truthy(near(high, 4, 1e-3), `+4 at 0.22 s, got {high}`)
	local minimum, maximum = 0, 0
	for i = 0, 40 do
		local o = SurgeCameraLogic.punchOffset(state, T0 + i * 0.01, punchCfg)
		minimum, maximum = math.min(minimum, o), math.max(maximum, o)
	end
	expect.truthy(minimum >= -6 - 1e-6 and maximum <= 4 + 1e-6)
	local offset, done = SurgeCameraLogic.punchOffset(state, T0 + 0.35, punchCfg)
	expect.equal(offset, 0)
	expect.truthy(done)
	expect.equal(SurgeCameraLogic.combine(70, offset, 70, punchCfg), 70)
	-- a cut drops only the confirm beat; a Parry punch already playing keeps going
	local mixed = SurgeCameraLogic.newPunches()
	SurgeCameraLogic.addPunch(mixed, T0, "Confirm", 1, punchCfg)
	SurgeCameraLogic.addPunch(mixed, T0, "Parry", 1, punchCfg)
	expect.truthy(SurgeCameraLogic.clearKind(mixed, "Confirm"))
	expect.equal(#mixed.punches, 1)
	expect.equal(mixed.punches[1].kind, "Parry")
	expect.equal(SurgeCameraLogic.clearKind(mixed, "Confirm"), false)
end

cases["gap 8: attacker and victim only, one beat per 0.5 s, camera / vignette gates"] = function()
	expect.truthy(ConfirmLogic.involved(true, 0, true, false))
	expect.truthy(ConfirmLogic.involved(true, 0, false, true))
	expect.truthy(not ConfirmLogic.involved(true, 0, false, false), "spectator")
	expect.truthy(not ConfirmLogic.involved(nil, 0, true, false), "no flag")
	expect.truthy(not ConfirmLogic.involved(false, 0, true, false), "flag false")
	expect.truthy(not ConfirmLogic.involved(true, 2, true, false), "not a landed hit")
	local state = ConfirmLogic.newState()
	expect.truthy(ConfirmLogic.accept(state, T0, confirmCfg))
	expect.truthy(not ConfirmLogic.accept(state, T0 + 0.2, confirmCfg), "second confirm inside 0.5 s")
	expect.truthy(not ConfirmLogic.accept(state, T0 + 0.49, confirmCfg))
	expect.truthy(ConfirmLogic.accept(state, T0 + 0.5, confirmCfg))
	local function parts(tier, re, rm, cm)
		return ConfirmLogic.parts({ tier = tier, reducedEffects = re, reducedMotion = rm, cameraMotion = cm })
	end
	local cam, vig = parts("High", false, false, 1)
	expect.truthy(cam and vig)
	cam, vig = parts("High", false, true, 1)
	expect.truthy(not cam and vig, "Reduced Motion: camera part only removed")
	cam, vig = parts("Medium", false, false, 0)
	expect.truthy(not cam and vig, "Camera Motion 0: camera part only removed")
	cam, vig = parts("Low", false, false, 1)
	expect.truthy(cam and not vig, "Low: no vignette")
	cam, vig = parts("High", true, false, 1)
	expect.truthy(not cam and not vig, "Reduced Effects: neither")
end

cases["gap 8: vignette tops out at 0.25 and is exactly 0 from 0.35 s; cuts on Surge end and swap"] = function()
	expect.equal(confirmCfg.VignetteAlpha, 0.25)
	local top = 0
	for i = 0, 50 do
		local a = ConfirmLogic.vignetteAlpha(i * 0.01, confirmCfg)
		expect.truthy(a >= 0 and a <= 0.25 + 1e-9)
		top = math.max(top, a)
	end
	expect.truthy(near(top, 0.25))
	expect.equal(ConfirmLogic.vignetteAlpha(0, confirmCfg), 0)
	expect.equal(ConfirmLogic.vignetteAlpha(0.35, confirmCfg), 0)
	expect.equal(ConfirmLogic.vignetteAlpha(0 / 0, confirmCfg), 0)
	expect.truthy(ConfirmLogic.cutOnFighter(true, false, "Stone", "Stone"), "Surge ended")
	expect.truthy(ConfirmLogic.cutOnFighter(true, nil, "Stone", nil), "fighter gone")
	expect.truthy(ConfirmLogic.cutOnFighter(false, false, "Stone", "Ember"), "hero swap")
	expect.truthy(not ConfirmLogic.cutOnFighter(true, true, "Stone", "Stone"), "still in Surge")
	expect.truthy(not ConfirmLogic.cutOnFighter(nil, true, nil, "Stone"), "first snapshot")
	-- ownership: ConfirmBeat never writes the FOV or CameraType itself; SurgeCamera stays the only FOV writer
	local beat = strip(fs.readFile("src/client/Vfx/ConfirmBeat.luau"))
	for _, banned in { "FieldOfView", "CameraType", "CameraSubject", "Net.", "task.wait" } do
		expect.truthy(string.find(beat, banned, 1, true) == nil, `ConfirmBeat never touches {banned}`)
	end
	expect.truthy(string.find(beat, 'SurgeCamera.punch("Confirm")', 1, true) ~= nil)
	expect.truthy(string.find(beat, "SurgeCamera.cutConfirm()", 1, true) ~= nil)
	for _, hook in { "CharacterAdded", "CharacterRemoving", "Died", "State.fighter", "State.selectOpen" } do
		expect.truthy(string.find(beat, hook, 1, true) ~= nil, `cut hook {hook}`)
	end
	local camera = strip(fs.readFile("src/client/Controllers/SurgeCamera.luau"))
	expect.truthy(string.find(camera, 'Logic.clearKind(punches, "Confirm")', 1, true) ~= nil)
	-- the Ender hit-stop slot is the existing one (no new freeze)
	expect.equal(tune.HitStopEnder, 0.15) -- Feel v40 (was 0.14)
	expect.equal(FeelLogic.hitStopForWeight("Ender", 0, tune), 0.15)
end

-- ───────── R232 fix round (Codex R-review 2026-10-23, block-vfx-fix MUST FIX 1-3) ─────────

-- The HitFx handler's camera half, exactly as CombatFx runs it (pinned by the audit below): ConfirmBeat.onHit admits
-- the Confirm beat, then the ordinary punch. `arbitrate` false = the 9b2f4ee/3e52ce1 handler (the control).
local function handlerCamera(
	punches: SurgeCameraLogic.PunchState,
	beat: ConfirmLogic.State,
	now: number,
	finisher: boolean?,
	weight: string,
	kind: number,
	mineAttacker: boolean,
	mineVictim: boolean,
	arbitrate: boolean
)
	if
		ConfirmLogic.involved(finisher, kind, mineAttacker, mineVictim) and ConfirmLogic.accept(beat, now, confirmCfg)
	then
		local camera =
			ConfirmLogic.parts({ tier = "High", reducedEffects = false, reducedMotion = false, cameraMotion = 1 })
		if camera then
			SurgeCameraLogic.addPunch(punches, now, "Confirm", 1, punchCfg)
		end
	end
	local ordinary = SurgeCameraLogic.punchForHit(weight, kind, mineAttacker, mineVictim)
	local hitPunch = if arbitrate
		then ConfirmLogic.ordinaryPunch(finisher, kind, mineAttacker, mineVictim, ordinary)
		else ordinary
	if hitPunch then
		SurgeCameraLogic.addPunch(punches, now, hitPunch, 1, punchCfg)
	end
end

local function fovAt(punches: SurgeCameraLogic.PunchState, now: number): number
	local offset = SurgeCameraLogic.punchOffset(punches, now, punchCfg)
	return SurgeCameraLogic.combine(70, offset, 70, punchCfg)
end

cases["R232 MUST FIX 1: a Finisher's confirm beat owns the camera (attacker 64 at 0.10 s, same as the victim)"] = function()
	local views = {}
	for _, role in { "attacker", "victim" } do
		local punches, beat = SurgeCameraLogic.newPunches(), ConfirmLogic.newState()
		handlerCamera(punches, beat, T0, true, "Ender", 0, role == "attacker", role == "victim", true)
		views[role] = punches
		expect.equal(#punches.punches, 1, `{role}: one beat, no stacked ordinary punch`)
		expect.equal(punches.punches[1].kind, "Confirm")
	end
	for i = 0, 22 do -- (sampling prunes, so in time order)
		local now = T0 + i * 0.01
		expect.truthy(near(fovAt(views.attacker, now), fovAt(views.victim, now), 1e-9), `same beat at {i * 0.01}`)
	end
	local a10 = fovAt(views.attacker, T0 + 0.1 - 1e-6)
	expect.truthy(near(a10, 64, 1e-3), `attacker 64 at 0.10 s, got {a10}`)
	local a22 = fovAt(views.attacker, T0 + 0.22 - 1e-6)
	expect.truthy(near(a22, 74, 1e-3), `attacker 74 at 0.22 s, got {a22}`)
	for i = 23, 40 do
		local now = T0 + i * 0.01
		expect.truthy(near(fovAt(views.attacker, now), fovAt(views.victim, now), 1e-9), `same beat at {i * 0.01}`)
	end
	expect.equal(fovAt(views.attacker, T0 + 0.35), 70) -- exactly BaseFov
	-- control: the unarbitrated handler stacks the Ender punch (Codex's 67.375 at 0.10 s); the test can see it
	local old = SurgeCameraLogic.newPunches()
	handlerCamera(old, ConfirmLogic.newState(), T0, true, "Ender", 0, true, false, false)
	local o10 = fovAt(old, T0 + 0.1 - 1e-6)
	expect.truthy(o10 > 66, `control: the stacked attacker view is off 64 (got {o10})`)
	-- unchanged elsewhere: a non-finisher Ender, a spectator-less finisher Heavy, the blocker's own Parry
	expect.equal(ConfirmLogic.ordinaryPunch(nil, 0, true, false, "Ender"), "Ender")
	expect.equal(ConfirmLogic.ordinaryPunch(false, 0, true, false, "Heavy"), "Heavy")
	expect.equal(ConfirmLogic.ordinaryPunch(true, 2, false, true, "Parry"), "Parry")
	expect.equal(ConfirmLogic.ordinaryPunch(true, 0, false, false, nil), nil)
	-- a repeat finisher inside the dedupe window: still one beat, no ordinary punch sneaks in
	local punches, beat = SurgeCameraLogic.newPunches(), ConfirmLogic.newState()
	handlerCamera(punches, beat, T0, true, "Ender", 0, true, false, true)
	handlerCamera(punches, beat, T0 + 0.2, true, "Ender", 0, true, false, true)
	expect.equal(#punches.punches, 1)
	-- the real handler: Confirm first, then the arbitrated ordinary punch
	local fx = fs.readFile("src/client/Controllers/CombatFx.luau")
	local confirmAt = string.find(fx, "ConfirmBeat.onHit(", 1, true)
	local arbitrateAt = string.find(
		fx,
		"local hitPunch: SurgeCameraLogic.PunchKind? = ConfirmLogic.ordinaryPunch(\n\t\t\tdata.Finisher,",
		1,
		true
	)
	expect.truthy(
		confirmAt and arbitrateAt and confirmAt < arbitrateAt,
		"CombatFx arbitrates the ordinary punch after ConfirmBeat"
	)
	expect.truthy(string.find(fx, "SurgeCameraLogic.punchForHit(\n\t\t\t\thitWeight,", 1, true), "inside ordinaryPunch")
end

-- Frame loop of CombatFx.applyPoses' clock for one pose: returns the wall time the pose ends (age > duration).
local function poseEnd(poseName: string, duration: number, freeze: number): number
	local dt = 1 / 60
	local startedAt, t = 0, 0
	local wall = PoseCurveLogic.wallClock(poseName)
	for _ = 1, 600 do
		t += dt
		startedAt += PoseCurveLogic.freezeShift(t <= freeze + 1e-9, wall, dt)
		if t - startedAt > duration then
			return t
		end
	end
	return math.huge
end

cases["R232 MUST FIX 2: Recoil 0.6 s and PushOut 0.15 s run on the wall clock through the 90 ms parry freeze"] = function()
	local freeze = 0.09
	local recoil = poseEnd("Recoil", Config.Parry.AttackerStun, freeze)
	local push = poseEnd("PushOut", Config.Feel.ParryFeel.PushOut, freeze)
	expect.truthy(recoil <= 0.6 + 1 / 60 + 1e-9, `Recoil ends at {recoil} s, contract 0.6`)
	expect.truthy(push <= 0.15 + 1 / 60 + 1e-9, `PushOut ends at {push} s, contract 0.15`)
	-- control: a hit-stop-held pose (an attack) still holds, so it is the old clock that stretched them
	local held = poseEnd("Jab", Config.Parry.AttackerStun, freeze)
	expect.truthy(held >= 0.6 + freeze - 1 / 60, `an ordinary pose still holds through the freeze ({held})`)
	expect.equal(PoseCurveLogic.freezeShift(true, nil, 0.1), 0.1)
	expect.equal(PoseCurveLogic.freezeShift(false, nil, 0.1), 0)
	expect.equal(PoseCurveLogic.freezeShift(true, true, 0.1), 0)
	local fx = fs.readFile("src/client/Controllers/CombatFx.luau")
	expect.truthy(string.find(fx, "wallClock = PoseCurveLogic.wallClock(poseName),", 1, true), "playPose tags the pose")
	expect.truthy(
		string.find(
			fx,
			"active.startedAt += PoseCurveLogic.freezeShift(Feel.frozen(model), active.wallClock, dt)",
			1,
			true
		),
		"applyPoses uses the wall-clock rule"
	)
	expect.equal(select(2, string.gsub(fx, "active%.startedAt %+= dt", "")), 0, "no unconditional freeze shift left")
end

cases["R232 MUST FIX 3: the white parry path takes the Reduced Motion gate (8 FL/RM/RE cells, graded control, live)"] = function()
	for _, lights in { false, true } do
		for _, motion in { false, true } do
			for _, effects in { false, true } do
				local c = ImpactFrameLogic.newController()
				local _, budget = fakeBudget()
				local r = parry(T0, lights, "a")
				r.reducedEffects = effects
				r.reducedMotion = motion
				local token, reason = ImpactFrameLogic.request(c, r, budget, impactCfg)
				local want = lights and not motion and not effects
				expect.equal(token ~= nil, want, `parry FL={lights} RM={motion} RE={effects}: {reason}`)
				-- control: the graded guard-break cue (Brightness 0, not white) keeps FL + RE only
				local g = ImpactFrameLogic.newController()
				local _, gb = fakeBudget()
				local gr = parry(T0, lights, "a")
				gr.kind, gr.reducedEffects, gr.reducedMotion = 3, effects, motion
				local gt = ImpactFrameLogic.request(g, gr, gb, impactCfg)
				expect.equal(gt ~= nil, lights and not effects, `graded FL={lights} RM={motion} RE={effects}`)
			end
		end
	end
	-- live: RM switched on while a white cue plays cuts it; the graded cue rides through RM; FL off / RE on cut both
	local c = ImpactFrameLogic.newController()
	local _, budget = fakeBudget()
	expect.truthy(ImpactFrameLogic.request(c, parry(T0, true, "a"), budget, impactCfg))
	expect.equal(ImpactFrameLogic.reconcile(c, true, false, false), false)
	expect.equal(ImpactFrameLogic.reconcile(c, true, false, true), true)
	expect.truthy(ImpactFrameLogic.cancel(c, budget))
	expect.equal(ImpactFrameLogic.reconcile(c, true, false, true), false, "nothing on screen")
	local g = ImpactFrameLogic.newController()
	local gr = parry(T0, true, "a")
	gr.kind = 3
	expect.truthy(ImpactFrameLogic.request(g, gr, budget, impactCfg))
	expect.equal(ImpactFrameLogic.reconcile(g, true, false, true), false)
	expect.equal(ImpactFrameLogic.reconcile(g, false, false, false), true)
	expect.equal(ImpactFrameLogic.reconcile(g, true, true, false), true)
	local src = fs.readFile("src/client/Vfx/ImpactFrames.luau")
	expect.truthy(string.find(src, "reducedMotion = VfxBudget.reducedMotion(),", 1, true), "onHit passes RM")
	expect.truthy(string.find(src, "VfxBudget.onMotionChanged(reconcile)", 1, true), "live RM reconciliation")
end

return cases
