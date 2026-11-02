--!strict
-- graphics-r1 (UI Study P1 "small pooled overheads"): which models get an overhead plate, the pure half.
-- UI/Nameplates applies it with a fixed pool of BillboardGuis: the nearest `cap` fighters within MaxDistance,
-- never the local player's own character, KO'd fighters drop theirs at once.
local NameplateLogic = {}

export type Candidate = { model: any, distance: number, mine: boolean, alive: boolean }

-- The models to plate this tick, nearest first (ties keep input order).
function NameplateLogic.pick(candidates: { Candidate }, cap: number, maxDistance: number): { any }
	local keep: { Candidate } = {}
	for _, c in candidates do
		if not c.mine and c.alive and c.distance == c.distance and c.distance <= maxDistance then
			table.insert(keep, c)
		end
	end
	table.sort(keep, function(a, b)
		return a.distance < b.distance
	end)
	local out = {}
	for i = 1, math.min(cap, #keep) do
		table.insert(out, keep[i].model)
	end
	return out
end

-- Plates per quality tier (Config.Ui.Nameplates.Cap).
function NameplateLogic.cap(tier: string, caps: { [string]: number }): number
	return caps[tier] or caps.Low or 6
end

return NameplateLogic
