-- R177 Surge camera (Shared/Logic/SurgeCameraLogic, owner Controllers/SurgeCamera): the base FOV comes from
-- Config.Camera.BaseFov and is restored exactly; overlapping Surges and interrupts (death, hero change) still end on
-- the base; Reduced Effects keeps the camera still.
local Config = require("../src/shared/Config")
local Logic = require("../src/shared/Logic/SurgeCameraLogic")
local expect = require("./lib/expect")

local config = Config.Camera.Surge :: Logic.SurgeConfig
local BASE = Config.Camera.BaseFov
local FULL: Logic.Settings = { tier = "High", reducedEffects = false, reducedShake = false }
local cases = {}

-- Runs a channel frame by frame and returns every FOV it wrote.
local function run(channel: Logic.Channel, from: number, to: number, amp: number?): { number }
	local out = {}
	local t = from
	while t <= to + 1e-9 do
		local fov = Logic.sample(channel, t, BASE, amp or 1, config)
		table.insert(out, fov)
		t += 1 / 60
	end
	return out
end

cases["base: BaseFov is 70 and the beats end on Config.Surge.CinematicTime"] = function()
	expect.equal(BASE, 70)
	expect.equal(Logic.total(config.Beats), Config.Surge.CinematicTime)
end

cases["base: the drop's beat values (Gather -8, Resolve -10, Release +2, Return 0)"] = function()
	local b = config.Beats
	expect.equal(Logic.offsetAt(b, 0), 0)
	expect.equal(Logic.offsetAt(b, 0.3), -8)
	expect.equal(Logic.offsetAt(b, 0.5), -10)
	expect.equal(Logic.offsetAt(b, 0.8), 2)
	expect.equal(Logic.offsetAt(b, 1.2), 0)
	expect.truthy(Logic.offsetAt(b, 0.15) < 0 and Logic.offsetAt(b, 0.15) > -8, "smoothstep between beats")
	for i = 0, 140 do
		local o = Logic.offsetAt(b, i / 100)
		expect.truthy(o >= -10 and o <= 2, `offset {o} at {i / 100} s stays inside -10..+2`)
	end
end

cases["base: a full play ends on exactly the configured base, whatever the camera held before"] = function()
	local ch = Logic.newChannel()
	expect.truthy(Logic.start(ch, 10))
	local fovs = run(ch, 10, 11.3)
	expect.equal(fovs[#fovs], BASE)
	local fov, done = Logic.sample(ch, 11.3, BASE, 1, config)
	expect.equal(fov, BASE)
	expect.truthy(done and not Logic.active(ch))
end

cases["base: a stalled frame past 1.2 s writes the base, never a mid-beat value"] = function()
	local ch = Logic.newChannel()
	Logic.start(ch, 0)
	Logic.sample(ch, 0.4, BASE, 1, config)
	local fov, done = Logic.sample(ch, 5, BASE, 1, config)
	expect.equal(fov, BASE)
	expect.truthy(done)
end

cases["overlap: a second Surge mid-play is ignored and the play still ends on the base"] = function()
	local ch = Logic.newChannel()
	local gen = Logic.start(ch, 0)
	Logic.sample(ch, 0.4, BASE, 1, config) -- mid-tween (the old code captured this FOV as its "base")
	expect.equal(Logic.start(ch, 0.4), nil, "duplicate ignored, nothing queued")
	expect.truthy(Logic.isCurrent(ch, gen :: number))
	local fovs = run(ch, 0.4, 1.3)
	expect.equal(fovs[#fovs], BASE)
end

cases["overlap: back-to-back Surges never drift the base"] = function()
	local ch = Logic.newChannel()
	for round = 1, 5 do
		local t0 = round * 2
		expect.truthy(Logic.start(ch, t0), `round {round} starts`)
		local fovs = run(ch, t0, t0 + 1.25)
		expect.equal(fovs[#fovs], BASE, `round {round} ends on the base`)
	end
end

cases["interrupt: death or hero change mid-play cancels; stale callbacks do nothing"] = function()
	local ch = Logic.newChannel()
	local gen = Logic.start(ch, 0) :: number
	Logic.sample(ch, 0.35, BASE, 1, config)
	expect.truthy(Logic.cancel(ch), "a play was running (owner writes the base back)")
	expect.truthy(not Logic.isCurrent(ch, gen), "the reveal-shake timer of the cancelled play is stale")
	local fov, done = Logic.sample(ch, 0.4, BASE, 1, config)
	expect.equal(fov, BASE)
	expect.truthy(done)
	expect.truthy(not Logic.cancel(ch), "a second cancel is a no-op")
end

cases["interrupt: a new Surge after an interrupt starts fresh and ends on the base"] = function()
	local ch = Logic.newChannel()
	local first = Logic.start(ch, 0) :: number
	Logic.cancel(ch)
	local second = Logic.start(ch, 0.5) :: number
	expect.truthy(second ~= first)
	local fovs = run(ch, 0.5, 1.75)
	expect.equal(fovs[#fovs], BASE)
end

cases["reduced: Reduced Effects means no FOV move and no shake"] = function()
	local s: Logic.Settings = { tier = "High", reducedEffects = true, reducedShake = false }
	expect.equal(Logic.amplitude(s, config), 0)
	expect.equal(Logic.revealShake(s, config), 0)
	local ch = Logic.newChannel()
	Logic.start(ch, 0)
	for _, fov in run(ch, 0, 1.25, Logic.amplitude(s, config)) do
		expect.equal(fov, BASE)
	end
end

cases["reduced: Low and Reduced Shake halve the push and drop the shake; full is capped at 0.6 deg"] = function()
	expect.equal(Logic.amplitude(FULL, config), 1)
	expect.truthy(Logic.revealShake(FULL, config) <= 0.6 and Logic.revealShake(FULL, config) > 0)
	local low: Logic.Settings = { tier = "Low", reducedEffects = false, reducedShake = false }
	expect.equal(Logic.amplitude(low, config), 0.5)
	expect.equal(Logic.revealShake(low, config), 0)
	local calm: Logic.Settings = { tier = "High", reducedEffects = false, reducedShake = true }
	expect.equal(Logic.amplitude(calm, config), 0.5)
	expect.equal(Logic.revealShake(calm, config), 0)
end

return cases
