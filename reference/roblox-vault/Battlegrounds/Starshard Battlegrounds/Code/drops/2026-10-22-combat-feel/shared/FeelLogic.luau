--!strict
-- Pure math; safe for the project runner without Roblox services.
local Logic = {}
function Logic.shakeFalloff(distance: number, near: number, far: number): number
	if distance <= near then
		return 1
	end
	if distance >= far then
		return 0
	end
	return 1 - (distance - near) / math.max(0.001, far - near)
end
function Logic.hitStopForDamage(damage: number, _kind: number, big: boolean, config): number
	local value = config.HitStopLight + math.max(0, damage) * config.HitStopDamageScale
	if damage >= config.HitStopHeavyDamage then
		value = math.max(value, config.HitStopHeavy)
	end
	if big then
		value = config.HitStopEnder
	end
	return math.clamp(value, 0, config.HitStopMax)
end
function Logic.shakeForDamage(damage: number, kind: number, big: boolean, config): number
	if kind == 1 or kind == 2 or kind == 5 then
		return config.ShakeLight * 0.5
	end
	if big then
		return config.ShakeEnder
	end
	if damage >= config.HitStopHeavyDamage then
		return config.ShakeHeavy
	end
	return config.ShakeLight
end
function Logic.debrisBudget(tier: string, config): number
	return config.DebrisCount[tier] or config.DebrisCount.Low
end
function Logic.rubblefistM1HitStop(chainIndex: number, config): number
	if chainIndex >= 4 then
		return config.HitStopEnder
	end
	if chainIndex == 3 then
		return config.HitStopHeavy
	end
	return config.HitStopLight
end
return Logic
