--!strict
-- Pure client VFX budget decisions. No Roblox services or Instances.
local Logic = {}

function Logic.highlightCap(quality: number, reducedEffects: boolean): number
	if reducedEffects then
		return 1
	elseif quality < 4 then
		return 8
	elseif quality < 7 then
		return 10
	end
	return 12
end

function Logic.emitterRate(requestedRate: number, quality: number, reducedEffects: boolean): number
	local scale = if reducedEffects then 0.1 elseif quality < 4 then 0.35 elseif quality < 7 then 0.65 else 1
	return math.floor(math.clamp(requestedRate, 0, 100) * scale + 0.5)
end

function Logic.shadowsEnabled(quality: number, reducedEffects: boolean): boolean
	return quality >= 4 and not reducedEffects
end

function Logic.selectHighlights(requests: { any }, quality: number, reducedEffects: boolean): { any }
	local sorted = table.clone(requests)
	table.sort(sorted, function(a, b)
		if a.isLocalTarget ~= b.isLocalTarget then
			return a.isLocalTarget == true
		elseif a.priority ~= b.priority then
			return (a.priority or 0) > (b.priority or 0)
		elseif a.distance ~= b.distance then
			return (a.distance or math.huge) < (b.distance or math.huge)
		end
		return (a.requestedAt or 0) > (b.requestedAt or 0)
	end)
	local selected = {}
	for index = 1, math.min(#sorted, Logic.highlightCap(quality, reducedEffects)) do
		selected[index] = sorted[index]
	end
	return selected
end

return Logic
