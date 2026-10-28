--!strict
-- Pure hit-audio mapping and voice-budget math.
local Logic = {}

function Logic.hitStopSeconds(weight: string): number
	if weight == "Ender" then
		return 0.14
	elseif weight == "Heavy" then
		return 0.09
	end
	return 0.04
end

function Logic.layerScales(weight: string): { number }
	if weight == "Ender" then
		return { 1.15, 1.25, 1.2 }
	elseif weight == "Heavy" then
		return { 1, 1, 0.85 }
	end
	return { 0.8, 0.72, 0.45 }
end

function Logic.voiceCount(activeVoices: number, requested: number, cap: number): number
	return math.max(0, math.min(requested, cap - activeVoices))
end

function Logic.variation(
	baseVolume: number,
	basePitch: number,
	volumeJitter: number,
	pitchJitter: number,
	roll: number
): (number, number)
	local centered = math.clamp(roll, 0, 1) * 2 - 1
	return math.clamp(baseVolume + centered * volumeJitter, 0, 1),
		math.clamp(basePitch + centered * pitchJitter, 0.5, 2)
end

return Logic
