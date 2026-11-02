-- Hit audio (Lead Dev's Codex hit-audio drop, R137): its four specs ported to this runner and pointed at the
-- integrated HitAudioLogic + Config.Feel.Audio, plus review cases (voice cap, zero-id no-op, quality tiers).
local Config = require("../src/shared/Config")
local FeelLogic = require("../src/shared/Logic/FeelLogic")
local HitAudioLogic = require("../src/shared/Logic/HitAudioLogic")
local expect = require("./lib/expect")

local feel = Config.Feel :: FeelLogic.FeelConfig
local audio = Config.Feel.Audio :: HitAudioLogic.AudioConfig
local cases = {}

local function half(): number
	return 0.5
end

-- Config.Feel.Audio with real-looking ids swapped in (test-only numbers; never shipped, never requested).
local function withIds(ids: { number }): HitAudioLogic.AudioConfig
	local layers = {}
	for index, layer in audio.Layers do
		local copy = table.clone(layer)
		copy.id = ids[index]
		layers[index] = copy
	end
	local clone = table.clone(audio)
	clone.Layers = layers
	return clone
end

cases["drop: hit weights map to the 40/90/140 ms feel tiers"] = function()
	expect.equal(HitAudioLogic.tailDelay("Light", 0, feel), 0.04)
	expect.equal(HitAudioLogic.tailDelay("Heavy", 0, feel), 0.09)
	expect.equal(HitAudioLogic.tailDelay("Ender", 0, feel), 0.14)
end

cases["drop: three layer balance grows with hit weight"] = function()
	local light = HitAudioLogic.layerScales("Light", audio)
	local heavy = HitAudioLogic.layerScales("Heavy", audio)
	local ender = HitAudioLogic.layerScales("Ender", audio)
	expect.equal(#light, 3)
	expect.truthy(heavy[2] > light[2])
	expect.truthy(ender[3] > heavy[3])
end

cases["drop: voice cap admits only available voices"] = function()
	expect.equal(HitAudioLogic.voiceCount(0, 3, 12), 3)
	expect.equal(HitAudioLogic.voiceCount(10, 3, 12), 2)
	expect.equal(HitAudioLogic.voiceCount(12, 3, 12), 0)
	expect.equal(HitAudioLogic.voiceCount(15, 3, 12), 0)
end

cases["drop: pitch and volume variation stay in safe ranges"] = function()
	local quiet, lowPitch = HitAudioLogic.variation(0.5, 1, 0.1, 0.2, 0)
	local loud, highPitch = HitAudioLogic.variation(0.5, 1, 0.1, 0.2, 1)
	expect.truthy(quiet >= 0 and loud <= 1)
	expect.truthy(lowPitch >= 0.5 and highPitch <= 2)
	expect.truthy(quiet < loud and lowPitch < highPitch)
end

cases["review: shipped config has only 0 placeholder ids, so every hit plans nothing (silent no-op)"] = function()
	for _, layer in audio.Layers do
		expect.equal(layer.id, 0, `{layer.name} must stay a placeholder until real sounds are chosen`)
	end
	for _, weight in { "Light", "Heavy", "Ender" } do
		for _, tier in { "Low", "Medium", "High" } do
			local plan = HitAudioLogic.plan(weight :: FeelLogic.Weight, 0, 0, tier, half, audio, feel)
			expect.equal(#plan, 0)
		end
	end
end

cases["review: a 0 layer is skipped without costing a voice; the rest still play"] = function()
	local plan = HitAudioLogic.plan("Heavy", 0, 0, "High", half, withIds({ 0, 222, 333 }), feel)
	expect.equal(#plan, 2)
	expect.equal(plan[1].name, "Body")
	expect.equal(plan[1].delay, 0)
	expect.equal(plan[2].name, "Tail")
	expect.equal(plan[2].delay, 0.09)
	expect.equal(plan[2].life, audio.Layers[3].life + 0.09)
	-- one free voice: the placeholder snap doesn't take it, the body does
	local tight = HitAudioLogic.plan("Light", 0, 11, "High", half, withIds({ 0, 222, 333 }), feel)
	expect.equal(#tight, 1)
	expect.equal(tight[1].name, "Body")
	-- non-integer / negative ids are treated as placeholders too
	expect.equal(#HitAudioLogic.plan("Light", 0, 0, "High", half, withIds({ -1, 0.5, 0 }), feel), 0)
end

cases["review: the voice cap follows the quality tier (Low 6, Medium 9, High 12)"] = function()
	local full = withIds({ 111, 222, 333 })
	expect.equal(HitAudioLogic.voiceCap("Low", audio), 6)
	expect.equal(HitAudioLogic.voiceCap("Medium", audio), 9)
	expect.equal(HitAudioLogic.voiceCap("High", audio), 12)
	expect.equal(HitAudioLogic.voiceCap("Bogus", audio), 6)
	expect.equal(#HitAudioLogic.plan("Ender", 0, 0, "Low", half, full, feel), 3)
	expect.equal(#HitAudioLogic.plan("Ender", 0, 4, "Low", half, full, feel), 2)
	expect.equal(#HitAudioLogic.plan("Ender", 0, 6, "Low", half, full, feel), 0)
	expect.equal(#HitAudioLogic.plan("Ender", 0, 6, "Medium", half, full, feel), 3)
	expect.equal(#HitAudioLogic.plan("Ender", 0, 12, "High", half, full, feel), 0)
	-- four simultaneous full stacks fill High exactly
	local active = 0
	for _ = 1, 5 do
		active += #HitAudioLogic.plan("Heavy", 0, active, "High", half, full, feel)
	end
	expect.equal(active, 12)
end

cases["review: blocked / parried / immune tails use the short tick; volumes scale with weight"] = function()
	local full = withIds({ 111, 222, 333 })
	for _, kind in { 1, 2, 5 } do
		local plan = HitAudioLogic.plan("Ender", kind, 0, "High", half, full, feel)
		expect.equal(plan[3].delay, feel.HitStopLight)
	end
	local light = HitAudioLogic.plan("Light", 0, 0, "High", half, full, feel)
	local ender = HitAudioLogic.plan("Ender", 0, 0, "High", half, full, feel)
	for index = 1, 3 do
		expect.truthy(ender[index].volume > light[index].volume)
		expect.truthy(ender[index].volume <= 1 and light[index].volume >= 0)
	end
end

-- R142 (R171 follow-up): Reduced Effects is a visual setting only. The client hit audio never reads it, never
-- listens for it and never mutes its SoundGroup; the per-tier voice cap (VfxBudget.tier -> MaxVoices) stays.
cases["R142: Reduced Effects never mutes hit audio; the tier voice cap stays"] = function()
	local fs = require("@lune/fs")
	local source = fs.readFile("src/client/Vfx/HitAudio.luau")
	local code = string.gsub(source, "%-%-[^\n]*", "") -- comments may mention the setting
	expect.equal(string.find(code, "reducedEffects", 1, true), nil, "HitAudio does not read Reduced Effects")
	expect.equal(string.find(code, "onChanged", 1, true), nil, "HitAudio does not listen for Reduced Effects")
	expect.truthy(string.find(code, "made.Volume = 1", 1, true), "the hit SoundGroup always plays at full volume")
	expect.truthy(string.find(code, "VfxBudget.tier()", 1, true), "the voice cap still follows the quality tier")
	-- The cap itself is per tier and the plan has no Reduced Effects input at all.
	expect.truthy(HitAudioLogic.voiceCap("Low", audio) < HitAudioLogic.voiceCap("High", audio))
	local full = withIds({ 111, 222, 333 })
	expect.equal(#HitAudioLogic.plan("Heavy", 0, 0, "High", half, full, feel), 3)
	expect.equal(#HitAudioLogic.plan("Heavy", 0, HitAudioLogic.voiceCap("Low", audio), "Low", half, full, feel), 0)
end

return cases
