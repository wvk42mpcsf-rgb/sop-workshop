local Config = require("../src/shared/Config")
local CrowdGuard = require("../src/shared/Logic/CrowdGuard")
local FighterState = require("../src/shared/Logic/FighterState")
local StunTracker = require("../src/shared/Logic/StunTracker")
local expect = require("./lib/expect")

local cases = {}

cases["stun decays inside a combo"] = function()
	local t = StunTracker.new()
	local first = StunTracker.apply(t, 0, 0.5, 3, 35)
	local second = StunTracker.apply(t, 0.3, 0.5, 3, 35)
	expect.equal(first.newCombo, true)
	expect.equal(second.newCombo, false)
	expect.truthy(math.abs(second.stun - 0.5 * Config.Stun.DecayPerHit) < 1e-9, "decayed")
end

cases["no combo holds longer than the automatic Break Free"] = function()
	local t = StunTracker.new()
	local now = 0
	local last
	for _ = 1, 20 do
		last = StunTracker.apply(t, now, 0.8, 1, 999)
		now += 0.3
		if last.forcedBreak then
			break
		end
	end
	expect.truthy(last.forcedBreak, "forced")
	expect.truthy(last.stunUntil <= Config.Stun.AutoBreakFree + 1e-9, "within limit")
end

cases["runtime damage cap ends the combo"] = function()
	local t = StunTracker.new()
	StunTracker.apply(t, 0, 0.5, 20, 35)
	local r = StunTracker.apply(t, 0.2, 0.5, 20, 35)
	expect.equal(r.forcedBreak, true)
	expect.equal(r.stun, 0)
end

cases["FighterState.tick enforces automatic Break Free"] = function()
	local s = FighterState.new("Prism", -10)
	s.stun.comboStart = 0
	s.stunUntil = 5
	FighterState.tick(s, Config.Stun.AutoBreakFree + 0.01, 0.01)
	expect.truthy(s.stunUntil <= Config.Stun.AutoBreakFree + 0.01, "released")
	expect.truthy(s.wakeUntil > Config.Stun.AutoBreakFree, "wake immunity")
end

cases["Crowd Guard: the first attacker is primary, later ones reduced"] = function()
	local log = CrowdGuard.new()
	expect.equal(CrowdGuard.record(log, "A", 0), false)
	expect.equal(CrowdGuard.record(log, "B", 0.5), true)
	expect.equal(CrowdGuard.record(log, "A", 1), false)
	expect.equal(CrowdGuard.attackers(log, 1), 2)
	-- after the window, B is alone and normal again
	expect.equal(CrowdGuard.record(log, "B", 10), false)
end

return cases
