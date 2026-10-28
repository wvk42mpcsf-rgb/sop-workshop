--!strict
local expect = require("./lib/expect")
local Logic = require("../shared/HitAudioLogic")
local cases = {}

cases["hit weights map to the 40/90/140 ms feel tiers"] = function()
	expect.equal(Logic.hitStopSeconds("Light"), 0.04)
	expect.equal(Logic.hitStopSeconds("Heavy"), 0.09)
	expect.equal(Logic.hitStopSeconds("Ender"), 0.14)
end

cases["three layer balance grows with hit weight"] = function()
	local light, heavy, ender = Logic.layerScales("Light"), Logic.layerScales("Heavy"), Logic.layerScales("Ender")
	expect.equal(#light, 3)
	expect.truthy(heavy[2] > light[2])
	expect.truthy(ender[3] > heavy[3])
end

cases["voice cap admits only available voices"] = function()
	expect.equal(Logic.voiceCount(0, 3, 12), 3)
	expect.equal(Logic.voiceCount(10, 3, 12), 2)
	expect.equal(Logic.voiceCount(12, 3, 12), 0)
end

cases["pitch and volume variation stay in safe ranges"] = function()
	local quiet, lowPitch = Logic.variation(0.5, 1, 0.1, 0.2, 0)
	local loud, highPitch = Logic.variation(0.5, 1, 0.1, 0.2, 1)
	expect.truthy(quiet >= 0 and loud <= 1)
	expect.truthy(lowPitch >= 0.5 and highPitch <= 2)
	expect.truthy(quiet < loud and lowPitch < highPitch)
end

return cases
