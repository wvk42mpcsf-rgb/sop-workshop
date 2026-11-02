-- graphics-r1 feel pass (Roblox Dev "Starshard Graphics + Feel Tips" 2026-10-23): shaped shake, combo hit-stop,
-- attacker share, finisher dim, landing beat and combo pitch, with the Low / RE / RM / FL gates.
local fs = require("@lune/fs")
local Config = require("../src/shared/Config")
local FeelLogic = require("../src/shared/Logic/FeelLogic")
local expect = require("./lib/expect")

local tune = Config.Feel :: FeelLogic.FeelConfig
local cases = {}

local function near(a: number, b: number, msg: string)
	expect.truthy(math.abs(a - b) < 1e-6, `{msg}: {a} vs {b}`)
end

cases["shake profiles: Light 0.6/0.12/22, Heavy 1.6/0.20/18 bias 0.6, Ender 3.5/0.28/14 bias 0.4 (Feel v40)"] = function()
	local l = FeelLogic.shakeProfile("Light", 0, tune)
	local h = FeelLogic.shakeProfile("Heavy", 0, tune)
	local e = FeelLogic.shakeProfile("Ender", 0, tune)
	near(l.peak, 0.6, "light peak")
	near(l.duration, 0.12, "light T")
	expect.equal(l.freq, 22)
	near(h.peak, 1.6, "heavy peak")
	near(h.bias, 0.6, "heavy bias")
	near(e.peak, 3.5, "ender peak")
	near(e.duration, 0.28, "ender T")
	expect.truthy(FeelLogic.shakeProfile("Ender", 1, tune).peak <= 0.6, "a blocked hit never shakes like an Ender")
end

cases["shakeAt: quadratic decay under the peak, zero at T, zero for Camera Motion 0, scaled by Camera Motion"] = function()
	local e = FeelLogic.shakeProfile("Ender", 0, tune)
	local maxSeen = 0
	for i = 0, 280 do
		local t = i / 1000
		local p, y, r = FeelLogic.shakeAt(t, e, 0.6, 0.8, 1)
		local k = 1 - t / e.duration
		local bound = e.peak * k * k * 1.6 + 1e-9
		expect.truthy(math.abs(p) <= bound and math.abs(y) <= bound and math.abs(r) <= bound, `bounded at {t}`)
		maxSeen = math.max(maxSeen, math.abs(p), math.abs(y))
	end
	expect.truthy(maxSeen > 0.5, "it does shake")
	local p, y, r = FeelLogic.shakeAt(e.duration, e, 1, 0, 1)
	expect.equal(p + y + r, 0)
	p, y, r = FeelLogic.shakeAt(0.05, e, 1, 0, 0)
	expect.equal(p + y + r, 0)
	local full = select(2, FeelLogic.shakeAt(0.05, e, 1, 0, 1))
	local half = select(2, FeelLogic.shakeAt(0.05, e, 1, 0, 0.5))
	near(half, full * 0.5, "Camera Motion 0.5 halves it")
	-- deterministic: the same t gives the same offset (fixed frequency, no per-frame random)
	near(select(1, FeelLogic.shakeAt(0.1, e, 0, 1, 1)), select(1, FeelLogic.shakeAt(0.1, e, 0, 1, 1)), "same t")
end

cases["combo hit-stop: x0.9 per hit, Light floor 0.6, Heavy floor 0.7, Ender never scaled; attacker share"] = function()
	near(FeelLogic.comboStopScale("Light", 1, tune), 1, "first hit")
	near(FeelLogic.comboStopScale("Light", 2, tune), 0.9, "second")
	near(FeelLogic.comboStopScale("Light", 3, tune), 0.81, "third")
	near(FeelLogic.comboStopScale("Light", 20, tune), 0.6, "light floor")
	near(FeelLogic.comboStopScale("Heavy", 20, tune), 0.7, "heavy floor")
	near(FeelLogic.comboStopScale("Ender", 20, tune), 1, "ender")
	near(FeelLogic.comboStopScale("Light", nil, tune), 1, "no combo")
	near(FeelLogic.attackerShare("Light", tune), 1, "light share")
	near(FeelLogic.attackerShare("Heavy", tune), 0.85, "heavy share")
	near(FeelLogic.attackerShare("Ender", tune), 0.7, "ender share")
	expect.truthy(tune.HitStopEnder <= tune.HitStopMax, "finisher 150 ms within the cap")
end

cases["finisher dim: Ender only, no white, skipped under Reduced Motion / Reduced Effects"] = function()
	local d = FeelLogic.finisherDim("Ender", 0, false, false, false, tune)
	assert(d, "a normal Ender dims")
	near(d.brightness, -0.08, "big dim")
	near(d.contrast, 0.096, "contrast dim x 1.2")
	near(d.saturation, 0.048, "saturation dim x 0.6")
	expect.truthy(d.brightness < 0, "never brightens (no white flash, so Flashing Lights needs no slot)")
	local s = FeelLogic.finisherDim("Ender", 0, true, false, false, tune)
	assert(s, "Surge ender dims")
	near(s.brightness, -0.14, "surge ender")
	expect.equal(FeelLogic.finisherDim("Heavy", 0, true, false, false, tune), nil)
	expect.equal(FeelLogic.finisherDim("Ender", 1, true, false, false, tune), nil)
	expect.equal(FeelLogic.finisherDim("Ender", 0, true, true, false, tune), nil)
	expect.equal(FeelLogic.finisherDim("Ender", 0, true, false, true, tune), nil)
end

cases["landing beat: vy < -25 within 1.5 studs; Low halves dust, RE none, RM / Camera Motion 0 no shake"] = function()
	expect.equal(FeelLogic.landingBeat(-20, 0.5, "High", false, false, 1, tune), nil)
	expect.equal(FeelLogic.landingBeat(-40, 3, "High", false, false, 1, tune), nil)
	expect.equal(FeelLogic.landingBeat(-40, nil, "High", false, false, 1, tune), nil)
	local hi = FeelLogic.landingBeat(-40, 0.5, "High", false, false, 1, tune)
	assert(hi, "beat")
	expect.equal(hi.dust, 6)
	near(hi.shake, 0.4, "0.4 degree dip")
	local low = FeelLogic.landingBeat(-40, 0.5, "Low", false, false, 1, tune)
	assert(low, "low beat")
	expect.equal(low.dust, 3)
	local re = FeelLogic.landingBeat(-40, 0.5, "High", false, true, 1, tune)
	assert(re, "re beat")
	expect.equal(re.dust, 0)
	local rm = FeelLogic.landingBeat(-40, 0.5, "High", true, false, 1, tune)
	assert(rm, "rm beat")
	expect.equal(rm.shake, 0)
	local cm = FeelLogic.landingBeat(-40, 0.5, "High", false, false, 0, tune)
	assert(cm, "cm beat")
	expect.equal(cm.shake, 0)
end

cases["combo pitch: +2% per hit, cap +10%"] = function()
	near(FeelLogic.comboPitch(1, tune), 1, "first")
	near(FeelLogic.comboPitch(3, tune), 1.04, "third")
	near(FeelLogic.comboPitch(50, tune), 1.1, "cap")
	near(FeelLogic.comboPitch(nil, tune), 1, "nil")
end

cases["Feel wiring: shaped shake, RM gate per frame, dim skips an impact frame, no new asset ids"] = function()
	local src = string.gsub(fs.readFile("src/client/Vfx/Feel.luau"), "%-%-[^\n]*", "")
	expect.truthy(string.find(src, "FeelLogic.shakeAt(", 1, true) ~= nil)
	expect.truthy(string.find(src, "VfxBudget.reducedMotion()", 1, true) ~= nil)
	expect.truthy(string.find(src, "FeelLogic.comboStopScale(", 1, true) ~= nil)
	expect.truthy(string.find(src, "FeelLogic.attackerShare(", 1, true) ~= nil)
	expect.truthy(string.find(src, "if dim and not framed then", 1, true) ~= nil)
	expect.truthy(string.find(src, "ImpactFrames.busy()", 1, true) ~= nil)
	expect.equal(string.find(src, "rbxassetid://", 1, true), nil)
	expect.equal(string.find(src, "random:NextNumber(-0.25, 0.25)", 1, true), nil)
	local audio = string.gsub(fs.readFile("src/client/Vfx/HitAudio.luau"), "%-%-[^\n]*", "")
	expect.truthy(string.find(audio, "FeelLogic.comboPitch(", 1, true) ~= nil)
end

return cases
