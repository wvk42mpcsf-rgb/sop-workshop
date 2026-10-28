-- codex/ui-overhaul-r1: cooldown numbers, the radial sweep, the health damage trail, tone bands, the KO feed.
local HudMeters = require("../src/shared/Logic/HudMeters")
local expect = require("./lib/expect")

local cases = {}

cases["cooldown numbers: one decimal under 10 s, whole seconds above, blank when ready"] = function()
	expect.equal(HudMeters.cooldownText(0), "")
	expect.equal(HudMeters.cooldownText(0.04), "")
	expect.equal(HudMeters.cooldownText(0.3), "0.3")
	expect.equal(HudMeters.cooldownText(4.26), "4.3")
	expect.equal(HudMeters.cooldownText(9.94), "9.9")
	expect.equal(HudMeters.cooldownText(10), "10")
	expect.equal(HudMeters.cooldownText(12.2), "13")
	expect.equal(HudMeters.cooldownText(0 / 0), "")
end

cases["cooldown fraction is clamped and safe with unknown totals"] = function()
	expect.equal(HudMeters.cooldownFraction(0, 8), 0)
	expect.equal(HudMeters.cooldownFraction(4, 8), 0.5)
	expect.equal(HudMeters.cooldownFraction(9, 8), 1)
	expect.equal(HudMeters.cooldownFraction(2, nil), 1)
	expect.equal(HudMeters.cooldownFraction(2, 0), 1)
	expect.equal(HudMeters.cooldownFraction(-1, 8), 0)
end

local function dark(s: HudMeters.Sweep, angle: number): boolean
	if angle < 180 then
		return s.right and HudMeters.darkAt(angle, s.rightRotation)
	end
	return s.left and HudMeters.darkAt(angle, s.leftRotation)
end

cases["the sweep darkens exactly the remaining wedge, clockwise from 12"] = function()
	for _, p in { 1, 0.9, 0.75, 0.6, 0.5, 0.4, 0.25, 0.1, 0.02 } do
		local s = HudMeters.sweep(p)
		local theta = (1 - p) * 360
		for angle = 2.5, 357.5, 5 do
			local want = angle > theta
			if math.abs(angle - theta) > 3 then
				expect.equal(dark(s, angle), want, `p={p} angle={angle}`)
			end
		end
	end
	local full = HudMeters.sweep(1)
	expect.equal(full.rightRotation, 180)
	expect.equal(full.leftRotation, 0)
	expect.equal(HudMeters.sweep(0.25).leftRotation, 90)
	local ready = HudMeters.sweep(0)
	expect.truthy(not ready.left and not ready.right, "ready = no sweep")
	expect.truthy(not HudMeters.sweep(0 / 0).left, "NaN = no sweep")
end

cases["the damage trail holds, then drains to the fill"] = function()
	local t = HudMeters.newTrail(1)
	HudMeters.stepTrail(t, 0.6, 0.1)
	expect.equal(t.value, 1, "holds the old health right after the hit")
	for _ = 1, 4 do
		HudMeters.stepTrail(t, 0.6, 0.1)
	end
	expect.equal(t.value, 1, "still held inside TRAIL_HOLD")
	for _ = 1, 3 do
		HudMeters.stepTrail(t, 0.6, 0.1)
	end
	expect.truthy(t.value < 1 and t.value > 0.6, `draining ({t.value})`)
	for _ = 1, 20 do
		HudMeters.stepTrail(t, 0.6, 0.1)
	end
	expect.equal(t.value, 0.6, "reaches the fill and stops")
end

cases["a second hit restarts the hold; healing snaps"] = function()
	local t = HudMeters.newTrail(1)
	HudMeters.stepTrail(t, 0.8, 0.1)
	for _ = 1, 3 do
		HudMeters.stepTrail(t, 0.8, 0.1)
	end
	HudMeters.stepTrail(t, 0.5, 0.1)
	expect.truthy(math.abs(t.hold - (HudMeters.TRAIL_HOLD - 0.1)) < 1e-9, "hold restarted")
	expect.equal(t.value, 1)
	HudMeters.stepTrail(t, 1, 0.1)
	expect.equal(t.value, 1)
	expect.equal(t.hold, 0)
	HudMeters.stepTrail(t, 0.9, 0.1)
	HudMeters.stepTrail(t, 0.95, 0.1)
	expect.equal(t.value, 1, "partial heal while held keeps the chip")
end

cases["reduced motion: the chip still shows for the hold, then snaps (no drain animation)"] = function()
	local t = HudMeters.newTrail(1)
	HudMeters.stepTrail(t, 0.4, 0.1, true)
	expect.equal(t.value, 1)
	for _ = 1, 5 do
		HudMeters.stepTrail(t, 0.4, 0.1, true)
	end
	expect.equal(t.value, 0.4)
end

cases["health tone bands"] = function()
	expect.equal(HudMeters.healthTone(100, 100, 25), "full")
	expect.equal(HudMeters.healthTone(50, 100, 25), "mid")
	expect.equal(HudMeters.healthTone(25, 100, 25), "low")
	expect.equal(HudMeters.healthTone(0, 0, 25), "low")
end

cases["KO feed lines are kid-safe, escaped and flag the local player"] = function()
	local line = HudMeters.koLine("Nova<b>", "Rook & Co", "Me")
	expect.truthy(string.find(line.text, "Nova&lt;b&gt;", 1, true) ~= nil, "attacker escaped")
	expect.truthy(string.find(line.text, "Rook &amp; Co", 1, true) ~= nil, "victim escaped")
	expect.truthy(string.find(line.text, "KO", 1, true) ~= nil)
	expect.equal(line.mine, false)
	expect.equal(HudMeters.koLine("Me", "Rook", "Me").mine, true)
	expect.equal(HudMeters.koLine("Rook", "Me", "Me").mine, true)
	local solo = HudMeters.koLine("", "Rook", nil)
	expect.truthy(string.find(solo.text, "was knocked out", 1, true) ~= nil)
	for _, bad in { "kill", "dead", "die", "murder", "blood" } do
		expect.truthy(string.find(string.lower(line.text .. solo.text), bad, 1, true) == nil, `no "{bad}"`)
	end
end

cases["graphics-r1: slim HP tones, hide at full out of combat, Surge outline breathes (no flash), hint life"] = function()
	expect.equal(HudMeters.slimTone(100, 100), "full")
	expect.equal(HudMeters.slimTone(61, 100), "full")
	expect.equal(HudMeters.slimTone(60, 100), "mid")
	expect.equal(HudMeters.slimTone(30, 100), "low")
	expect.equal(HudMeters.slimTone(0, 0), "low")
	expect.equal(HudMeters.hpVisible(80, 100, 100, 0), true, "hurt: always shown")
	expect.equal(HudMeters.hpVisible(100, 100, 2, 0), true, "just out of combat")
	expect.equal(HudMeters.hpVisible(100, 100, 3, 0), false, "full and calm for 3 s: hidden")
	for t = 0, 2.4, 0.05 do
		local w = HudMeters.readyStroke(t)
		expect.truthy(w >= 1 - 1e-9 and w <= 2 + 1e-9, "stroke stays 1..2 px")
		local nextW = HudMeters.readyStroke(t + 0.05)
		expect.truthy(math.abs(nextW - w) < 0.15, "smooth width change, never a jump")
	end
	expect.equal(HudMeters.readyStroke(0.4, true), 2, "steady under Reduced Motion")
	expect.equal(HudMeters.hintVisible(true, 10, 13.9, false), true)
	expect.equal(HudMeters.hintVisible(true, 10, 14, false), false)
	expect.equal(HudMeters.hintVisible(true, 10, 11, true), false, "never in a fight")
	expect.equal(HudMeters.hintVisible(false, 10, 11, false), false)
end

return cases
