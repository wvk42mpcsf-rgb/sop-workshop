--!strict
-- Graphics tiers (reused from Finfathom): low-end phones get softer Bloom, fewer particles and no auras so the
-- neon look stays smooth. Pure so the policy is tested; Controllers/Quality applies it.
export type Tier = "Low" | "Medium" | "High"
export type Budget = {
	particleScale: number,
	bloomScale: number,
	auras: boolean,
	shadows: boolean,
	maxActiveFx: number,
}

local GraphicsTier = {}

GraphicsTier.budget = table.freeze({
	Low = table.freeze({ particleScale = 0.3, bloomScale = 0.45, auras = false, shadows = false, maxActiveFx = 24 }),
	Medium = table.freeze({ particleScale = 0.6, bloomScale = 0.75, auras = true, shadows = false, maxActiveFx = 48 }),
	High = table.freeze({ particleScale = 1, bloomScale = 1, auras = true, shadows = true, maxActiveFx = 96 }),
})

-- savedQuality is the player's 1-10 graphics level, or nil when it is on Automatic.
function GraphicsTier.pick(savedQuality: number?, isTouch: boolean, viewportY: number): Tier
	local tier: Tier = "High"
	if savedQuality then
		if savedQuality <= 3 then
			tier = "Low"
		elseif savedQuality <= 6 then
			tier = "Medium"
		end
	elseif isTouch then
		tier = if viewportY < 500 then "Low" else "Medium"
	end
	return tier
end

return table.freeze(GraphicsTier)
