-- graphics-r1 item 8 (hero intro card) and the UI Study P1 overheads: pure rules + source wiring.
local Intro = require("../src/shared/Logic/HeroIntroLogic")
local Plates = require("../src/shared/Logic/NameplateLogic")
local expect = require("./lib/expect")
local fs = require("@lune/fs")

local cases = {}

local function code(path: string): string
	return (string.gsub(fs.readFile(path), "%-%-[^\n]*", ""))
end

cases["intro: ~1.5 s, push-in 9 -> 5.5 studs eased, fades in and out, Reduced Motion = still card"] = function()
	local plan = Intro.plan(false)
	expect.equal(plan.duration, 1.5)
	expect.truthy(plan.push and plan.slide)
	expect.equal(Intro.distance(0), 9)
	expect.truthy(math.abs(Intro.distance(1.5) - 5.5) < 1e-9)
	expect.truthy(Intro.distance(0.5) < 9 and Intro.distance(0.5) > Intro.distance(1.0))
	expect.equal(Intro.opacity(plan, 0), 0)
	expect.equal(Intro.opacity(plan, 0.7), 1)
	expect.truthy(Intro.opacity(plan, 1.45) < 1)
	expect.equal(Intro.opacity(plan, 1.5), 0)
	local still = Intro.plan(true)
	expect.equal(still.push, false, "no camera move under Reduced Motion")
	expect.equal(still.slide, false)
	expect.equal(Intro.opacity(still, 0), 1, "no fade-in pop either")
end

cases["intro: skippable by keys, clicks, taps and gamepad buttons, not by mouse moves"] = function()
	for _, kind in { "Keyboard", "MouseButton1", "Touch", "Gamepad1" } do
		expect.truthy(Intro.skips(kind), kind)
	end
	expect.equal(Intro.skips("MouseMovement"), false)
	expect.equal(Intro.skips("MouseWheel"), false)
end

cases["intro: source never writes FieldOfView, never flashes, holds and releases the camera as 'intro'"] = function()
	local src = code("src/client/UI/HeroIntro.luau")
	expect.equal(string.find(src, "FieldOfView", 1, true), nil, "SurgeCamera owns FOV")
	expect.equal(string.find(src, "Brightness", 1, true), nil, "no flash")
	expect.truthy(string.find(src, 'CameraFollow.hold("intro")', 1, true) ~= nil)
	expect.truthy(string.find(src, 'CameraFollow.release("intro")', 1, true) ~= nil)
	expect.truthy(string.find(src, 'HeroLook.paletteColor(hero, "glow")', 1, true) ~= nil, "name in its palette")
	expect.truthy(string.find(code("src/client/UI/CharacterSelect.luau"), "State.heroConfirmed:fire(", 1, true) ~= nil)
end

cases["overheads: nearest first, capped per tier, never my own, never KO'd or out of range"] = function()
	local list = {
		{ model = "far", distance = 50, mine = false, alive = true },
		{ model = "me", distance = 0, mine = true, alive = true },
		{ model = "near", distance = 5, mine = false, alive = true },
		{ model = "ko", distance = 3, mine = false, alive = false },
		{ model = "out", distance = 61, mine = false, alive = true },
		{ model = "mid", distance = 20, mine = false, alive = true },
	}
	local picked = Plates.pick(list, 2, 60)
	expect.equal(#picked, 2)
	expect.equal(picked[1], "near")
	expect.equal(picked[2], "mid")
	expect.equal(#Plates.pick(list, 10, 60), 3)
	expect.equal(Plates.cap("Low", { Low = 6, Medium = 10, High = 14 }), 6)
	local src = code("src/client/UI/Nameplates.luau")
	local _, builds = string.gsub(src, 'Instance%.new%("BillboardGui"%)', "")
	expect.equal(builds, 1, "one builder, pooled")
	expect.truthy(string.find(src, "DisplayDistanceType.None", 1, true) ~= nil)
	expect.truthy(string.find(src, "LightInfluence = 0", 1, true) ~= nil)
end

return cases
