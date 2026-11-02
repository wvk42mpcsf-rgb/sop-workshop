--!strict
-- IDs remain zero until the experience owner creates the passes/products.
local Monetization = {}

export type PassKey = "AuraPack" | "EmotePack" | "KoEffects" | "Supporter"
export type PassConfig = { id: number, price: number }
export type SkinProduct = { skinId: string, price: number }

Monetization.Passes = {
	AuraPack = { id = 0, price = 199 },
	EmotePack = { id = 0, price = 149 },
	KoEffects = { id = 0, price = 149 },
	Supporter = { id = 0, price = 99 },
} :: { [PassKey]: PassConfig }

-- Add one positive product ID per named skin only after the skin exists and is approved.
Monetization.SkinProducts = {} :: { [number]: SkinProduct }

return table.freeze(Monetization)
