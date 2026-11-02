--!strict
-- Surge (ultimate) and Evasive (Break Free) meter gains. Both are 0..100 and only the server changes them.
local Config = require("../Config")

local Meters = {}

function Meters.surgeFromDealt(damage: number): number
	return math.max(0, damage) * Config.Surge.Max / Config.Surge.DamageForFull
end

function Meters.surgeFromTaken(damage: number): number
	return Meters.surgeFromDealt(damage) * Config.Surge.TakenFraction
end

-- Evasive fills from damage taken; faster at low health and under Crowd Guard (being ganged up on).
function Meters.evasiveFromTaken(damage: number, healthAfter: number, crowd: boolean): number
	local gain = math.max(0, damage) * Config.Evasive.PerDamageTaken
	if healthAfter <= Config.Evasive.LowHealthThreshold then
		gain *= Config.Evasive.LowHealthMultiplier
	end
	if crowd then
		gain *= Config.CrowdGuard.EvasiveMultiplier
	end
	return gain
end

function Meters.add(current: number, gain: number, max: number): number
	if gain ~= gain then
		return current
	end
	return math.clamp(current + gain, 0, max)
end

return table.freeze(Meters)
