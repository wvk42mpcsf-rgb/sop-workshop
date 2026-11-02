-- R177 impact frames (Shared/Logic/ImpactFrameLogic + the VfxBudgetLogic slot ledger behind Vfx/VfxBudget):
-- trigger only on a server Ender or a guard break, the 2-per-second rolling cap, the Flashing Lights / Reduced
-- Effects kill switch, and every path that hands the budget slot back.
local Config = require("../src/shared/Config")
local FeelLogic = require("../src/shared/Logic/FeelLogic")
local HeroRegistry = require("../src/shared/Data/HeroRegistry")
local Logic = require("../src/shared/Logic/ImpactFrameLogic")
local VfxLogic = require("../src/shared/Logic/VfxBudgetLogic")
local expect = require("./lib/expect")

-- graphics-r1: the R177 / R178 cap and gap rules below are the "grade" style's; the shipped "stack" style is
-- covered by its own case (one stack per second, Reduced Motion gated).
local config = table.clone(Config.ImpactFrame) :: Logic.ImpactConfig
config.Style = "grade"
local cases = {}

-- A budget like Vfx/VfxBudget's: a slot ledger over an active count with a tier cap.
local function fakeBudget(maxActive: number?, reduced: boolean?)
	local b = { active = 0, slots = VfxLogic.newSlots(), released = 0 }
	local budget: Logic.Budget = {
		claim = function()
			local token = VfxLogic.openSlot(b.slots, b.active, maxActive or 8, reduced == true)
			if token then
				b.active += 1
			end
			return token
		end,
		release = function(token)
			if VfxLogic.closeSlot(b.slots, token) then
				b.active -= 1
				b.released += 1
			end
		end,
	}
	return b, budget
end

local function hit(now: number, weight: string?, kind: number?, attacker: any?): Logic.Request
	return {
		weight = weight,
		kind = kind or 0,
		attacker = attacker,
		now = now,
		flashingLights = true,
		reducedEffects = false,
		tier = "High",
	}
end

-- ───────── trigger ─────────

cases["trigger: only a server Ender or a guard break, never Light/Heavy or soft kinds"] = function()
	expect.truthy(Logic.eligible("Ender", 0), "Ender hit")
	expect.truthy(Logic.eligible("Ender", 4), "Ender counter")
	expect.truthy(Logic.eligible(nil, 3), "guard break with no weight")
	expect.truthy(Logic.eligible("Light", 3), "guard break whatever the weight")
	expect.truthy(not Logic.eligible("Heavy", 0), "Heavy")
	expect.truthy(not Logic.eligible("Light", 0), "Light")
	expect.truthy(not Logic.eligible(nil, 0), "missing Weight never infers from damage")
	for _, kind in { 1, 5 } do
		expect.truthy(not Logic.eligible("Ender", kind), `soft kind {kind} with Ender`)
	end
	-- gap 4 (codex/block-vfx-fix): a perfect block is one cue too, whatever the weight (same caps and switch)
	expect.truthy(Logic.eligible("Light", 2), "perfect block")
	expect.truthy(Logic.eligible(nil, 2), "perfect block with no weight")
end

cases["trigger: a big-damage Heavy (the old >= 8 damage trigger) plays nothing"] = function()
	local c = Logic.newController()
	local b, budget = fakeBudget()
	local token, reason = Logic.request(c, hit(0, "Heavy", 0), budget, config)
	expect.equal(token, nil)
	expect.equal(reason, "ineligible")
	expect.equal(b.active, 0, "no slot taken")
end

cases["trigger: Ender and guard break each play one cue"] = function()
	local c = Logic.newController()
	local _, budget = fakeBudget()
	local _, a = Logic.request(c, hit(0, "Ender", 0, "A"), budget, config)
	local _, g = Logic.request(c, hit(0.6, nil, 3, "B"), budget, config)
	expect.equal(a, "play")
	expect.equal(g, "play")
end

cases["trigger: one attacker's multi-victim ender is one cue (dedupe window)"] = function()
	local c = Logic.newController()
	local _, budget = fakeBudget()
	local _, first = Logic.request(c, hit(0, "Ender", 0, "A"), budget, config)
	local _, second = Logic.request(c, hit(0.01, "Ender", 0, "A"), budget, config)
	expect.equal(first, "play")
	expect.equal(second, "duplicate")
end

-- ───────── 2 per second ─────────

cases["cap: at most 2 cues in any rolling second"] = function()
	expect.equal(config.PerSecond, 2)
	expect.equal(config.Window, 1)
	local c = Logic.newController()
	local _, budget = fakeBudget()
	local played = {}
	-- an Ender every 0.2 s for 3 s from different attackers
	for i = 0, 15 do
		local now = i * 0.2
		local _, reason = Logic.request(c, hit(now, "Ender", 0, i), budget, config)
		if reason == "play" then
			table.insert(played, now)
		end
	end
	for i, t in played do
		local inWindow = 0
		for j = i, #played do
			if played[j] - t < 1 - 1e-9 then
				inWindow += 1
			end
		end
		expect.truthy(inWindow <= 2, `{inWindow} cues in the second from {t}`)
	end
	expect.truthy(#played >= 6, `the cap still lets 2 per second through ({#played})`)
end

cases["cap: the third cue inside a second is refused, then allowed once the window rolls"] = function()
	local c = Logic.newController()
	local _, budget = fakeBudget()
	expect.equal(select(2, Logic.request(c, hit(0, "Ender", 0, 1), budget, config)), "play")
	expect.equal(select(2, Logic.request(c, hit(0.5, nil, 3, 2), budget, config)), "play") -- R178: >= MinGap
	expect.equal(select(2, Logic.request(c, hit(0.95, "Ender", 0, 3), budget, config)), "rate")
	expect.equal(select(2, Logic.request(c, hit(1.0, "Ender", 0, 4), budget, config)), "play")
end

cases["cap: a refused cue takes no slot and does not count toward the window"] = function()
	local c = Logic.newController()
	local b, budget = fakeBudget(0) -- tier full
	expect.equal(select(2, Logic.request(c, hit(0, "Ender", 0, 1), budget, config)), "budget")
	expect.equal(b.active, 0)
	expect.truthy(Logic.underCap(c, 0.1, config), "the denied cue left the window empty")
end

-- ───────── R178 minimum gap (projectile-vfx-cap drop) ─────────

cases["gap: accepted cues are at least 0.5 s apart"] = function()
	expect.equal(config.MinGap, 0.5)
	local c = Logic.newController()
	local _, budget = fakeBudget()
	expect.equal(select(2, Logic.request(c, hit(0, "Ender", 0, 1), budget, config)), "play")
	expect.equal(select(2, Logic.request(c, hit(0.2, "Ender", 0, 2), budget, config)), "rate")
	expect.equal(select(2, Logic.request(c, hit(0.49, nil, 3, 3), budget, config)), "rate")
	expect.equal(select(2, Logic.request(c, hit(0.5, nil, 3, 4), budget, config)), "play")
end

cases["gap: a refused cue does not move the timestamp"] = function()
	local c = Logic.newController()
	local _, budget = fakeBudget()
	expect.equal(select(2, Logic.request(c, hit(0, "Ender", 0, 1), budget, config)), "play")
	for t = 0.1, 0.45, 0.05 do
		expect.equal(select(2, Logic.request(c, hit(t, "Ender", 0, 2), budget, config)), "rate")
	end
	expect.equal(c.lastAt, 0)
	expect.equal(select(2, Logic.request(c, hit(0.5, "Ender", 0, 2), budget, config)), "play")
end

cases["gap: the impact gate never touches the projectile flight ledger, and flights never take its slot"] = function()
	local vfx = Config.Vfx :: VfxLogic.VfxConfig
	local ledger = VfxLogic.newFlightLedger(vfx.FlightCandidateMax)
	local sample = { now = 0, localUserId = 7, hasCamera = true, maxDistance = 240 }
	for i = 1, 20 do
		VfxLogic.admitFlight(ledger, { ownerUserId = i, expiresAt = 5, onScreen = true, distance = i }, sample)
	end
	local c = Logic.newController()
	local b, budget = fakeBudget(1)
	expect.equal(select(2, Logic.request(c, hit(0, "Ender", 0, 1), budget, config)), "play")
	expect.equal(b.active, 1, "20 shots in flight took none of the impact budget")
	expect.equal(ledger.count, 20, "the impact cue left the flight ledger alone")
end

-- ───────── kill switch ─────────

cases["kill switch: Reduced Effects on plays nothing and takes no slot"] = function()
	local c = Logic.newController()
	local b, budget = fakeBudget()
	local r = hit(0, "Ender", 0)
	r.reducedEffects = true
	expect.equal(select(2, Logic.request(c, r, budget, config)), "off")
	local g = hit(0, nil, 3)
	g.reducedEffects = true
	expect.equal(select(2, Logic.request(c, g, budget, config)), "off")
	expect.equal(b.active, 0)
end

cases["kill switch: Flashing Lights off plays nothing"] = function()
	local c = Logic.newController()
	local b, budget = fakeBudget()
	local r = hit(0, nil, 3)
	r.flashingLights = false
	expect.equal(select(2, Logic.request(c, r, budget, config)), "off")
	expect.equal(b.active, 0)
	expect.truthy(not Logic.enabled(false, false) and not Logic.enabled(true, true) and Logic.enabled(true, false))
end

cases["kill switch: the default with no setting is the safe one (off)"] = function()
	expect.equal(config.FlashingLightsDefault, false)
end

cases["kill switch: Low tier skips the grade"] = function()
	local c = Logic.newController()
	local _, budget = fakeBudget()
	local r = hit(0, "Ender", 0)
	r.tier = "Low"
	expect.equal(select(2, Logic.request(c, r, budget, config)), "tier")
end

-- ───────── budget slot release ─────────

cases["slot: a finished cue hands its slot back exactly once"] = function()
	local c = Logic.newController()
	local b, budget = fakeBudget()
	local token = Logic.request(c, hit(0, "Ender", 0), budget, config)
	expect.truthy(token)
	expect.equal(b.active, 1)
	expect.truthy(Logic.finish(c, token :: number, budget))
	expect.equal(b.active, 0)
	expect.truthy(not Logic.finish(c, token :: number, budget), "a late timer is a no-op")
	expect.equal(b.released, 1)
end

cases["slot: a newer cue replaces the old one and the old slot comes back"] = function()
	local c = Logic.newController()
	local b, budget = fakeBudget()
	local first = Logic.request(c, hit(0, "Ender", 0, 1), budget, config)
	local second = Logic.request(c, hit(0.5, nil, 3, 2), budget, config) -- R178: past MinGap, first not finished
	expect.truthy(first and second and first ~= second)
	expect.equal(b.active, 1, "only the newer cue holds a slot")
	expect.truthy(not Logic.finish(c, first :: number, budget), "the old timer doesn't clear the new cue")
	expect.truthy(Logic.finish(c, second :: number, budget))
	expect.equal(b.active, 0)
end

cases["slot: cancel (settings switched off, death, teardown) hands the slot back"] = function()
	local c = Logic.newController()
	local b, budget = fakeBudget()
	local token = Logic.request(c, hit(0, "Ender", 0), budget, config)
	expect.truthy(Logic.cancel(c, budget), "a cue was on screen")
	expect.equal(b.active, 0)
	expect.truthy(not Logic.cancel(c, budget), "nothing left to cancel")
	expect.truthy(not Logic.finish(c, token :: number, budget), "its timer is now stale")
	expect.equal(b.released, 1)
end

cases["slot: the ledger refuses under Reduced Effects and at the tier cap, and ignores unknown tokens"] = function()
	local slots = VfxLogic.newSlots()
	expect.equal(VfxLogic.openSlot(slots, 0, 8, true), nil)
	expect.equal(VfxLogic.openSlot(slots, 8, 8, false), nil)
	local token = VfxLogic.openSlot(slots, 0, 8, false)
	expect.truthy(token)
	expect.equal(VfxLogic.openSlotCount(slots), 1)
	expect.truthy(not VfxLogic.closeSlot(slots, 999))
	expect.truthy(VfxLogic.closeSlot(slots, token :: number))
	expect.truthy(not VfxLogic.closeSlot(slots, token :: number))
	expect.equal(VfxLogic.openSlotCount(slots), 0)
end

-- ───────── look ─────────

cases["look: Ender values stay under the kid-safe caps; no white flash"] = function()
	local peak = Logic.peak(nil, config, Config.Feel.ImpactFrameContrastMax, Config.Feel.ImpactFrameBrightnessMax)
	expect.equal(peak.brightness, 0)
	expect.truthy(peak.contrast <= 0.1 and peak.saturation <= 0.15)
	expect.equal(peak.tint[1], 255)
	expect.truthy(config.Duration <= 0.06, "about 3 frames")
end

cases["look: accent comes from HeroFeel, blended 55% toward neutral; unknown hero is neutral"] = function()
	local stone = HeroRegistry.get("Stone")
	local entry = FeelLogic.HeroFeel[stone.id]
	local rgb = FeelLogic.feelRgb(stone, entry.windup)
	expect.equal(Logic.accent(stone)[1], rgb[1])
	expect.equal(Logic.accent(nil), nil)
	local peak = Logic.peak({ 0, 0, 0 }, config, 0.2, 0.1)
	expect.equal(peak.tint[1], math.floor(255 * 0.55 + 0.5))
end

cases["graphics-r1 item 9: the ImpactFrames stack (B/W 0.1 s, invert 0.05 s, white 0.15 s), opt-in and RM-gated"] = function()
	local cfg = Config.ImpactFrame :: any
	expect.equal(cfg.Style, "stack")
	expect.equal(cfg.FlashingLightsDefault, false, "Flashing Lights stays off by default")
	local timeline, total = Logic.stackTimeline(cfg)
	expect.equal(#timeline, 3)
	expect.equal(timeline[1].phase.Saturation, -1)
	expect.equal(timeline[1].phase.Contrast, 10)
	expect.equal(timeline[2].at, 0.1)
	expect.equal(timeline[2].phase.Contrast, -10)
	expect.truthy(math.abs(timeline[3].at - 0.15) < 1e-9)
	expect.equal(timeline[3].phase.Brightness, 1)
	expect.truthy(math.abs(total - 0.3) < 1e-9)
	expect.truthy(Logic.usesStack(0, cfg) and Logic.usesStack(3, cfg))
	expect.equal(Logic.usesStack(2, cfg), false, "the parry keeps its small white lift")
	local slots = 0
	local budget = {
		claim = function()
			slots += 1
			return slots
		end,
		release = function() end,
	}
	local function req(now: number, over: { [string]: any }?): any
		local r: any = {
			weight = "Ender",
			kind = 0,
			attacker = now,
			now = now,
			flashingLights = true,
			reducedEffects = false,
			tier = "High",
			reducedMotion = false,
		}
		for k, val in over or {} do
			r[k] = val
		end
		return r
	end
	local c = Logic.newController()
	expect.equal(select(2, Logic.request(c, req(0, { flashingLights = false }), budget, cfg)), "off")
	expect.equal(select(2, Logic.request(c, req(0, { reducedMotion = true }), budget, cfg)), "motion")
	expect.equal(select(2, Logic.request(c, req(0, { reducedEffects = true }), budget, cfg)), "off")
	expect.equal(select(2, Logic.request(c, req(0, { tier = "Low" }), budget, cfg)), "tier")
	expect.equal(select(2, Logic.request(c, req(0), budget, cfg)), "play")
	expect.equal(select(2, Logic.request(c, req(0.6), budget, cfg)), "rate", "one stack per second")
	expect.equal(select(2, Logic.request(c, req(1.0), budget, cfg)), "play")
end

return cases
