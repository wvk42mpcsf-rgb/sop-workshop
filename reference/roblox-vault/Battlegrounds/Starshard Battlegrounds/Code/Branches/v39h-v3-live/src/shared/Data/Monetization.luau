--!strict
-- Monetization config (Monetization Plan, vault; R047). The ONE place for pass and product ids and prices.
-- Placeholder ids: 0 means "not created on Roblox yet", and a 0 id is never prompted (Logic/Shop.canPrompt).
-- Creating the passes/products and setting live prices is the owner's call (see docs/PLAYTEST.md "Robux
-- setup"); after that, paste the real ids here. Nothing here may change combat: passes only unlock cosmetic
-- choices (`unlocks`), and tests/Shop.spec.luau fails the build if combat code reads this module.
local Types = require("./Types")

local Monetization = {}

export type PassKey = "AuraPack" | "EmotePack" | "KoEffects" | "Supporter"
export type CosmeticSlot = "Aura" | "KoEffect"

export type Pass = {
	id: number, -- Roblox game pass id (0 = placeholder)
	price: number, -- Robux, shown in the Shop exactly as set on Roblox
	name: string,
	blurb: string, -- what you get, plainly
	unlocks: { CosmeticSlot }, -- cosmetic slots it opens (empty = a thank-you/emote pass)
	order: number,
}

export type SkinProduct = { skinId: string, heroId: string, name: string, price: number }

Monetization.Passes = table.freeze({
	AuraPack = {
		id = 0,
		price = 199,
		name = "Aura Pack",
		blurb = "Pick any aura style (Sunburst, Ember, Stone, Prism, Cyclone) for any hero's Surge and showcase.",
		unlocks = { "Aura" },
		order = 1,
	},
	EmotePack = {
		id = 0,
		price = 149,
		name = "Emote Pack",
		blurb = "Friendly victory emotes (coming soon). Cosmetic only.",
		unlocks = {},
		order = 2,
	},
	KoEffects = {
		id = 0,
		price = 149,
		name = "KO Effects",
		blurb = "Swap the KO poof you cause for Confetti, Starburst or Prism Shatter.",
		unlocks = { "KoEffect" },
		order = 3,
	},
	Supporter = {
		id = 0,
		price = 99,
		name = "Supporter",
		blurb = "A thank-you: Supporter title in the lobby. No gameplay effect.",
		unlocks = {},
		order = 4,
	},
} :: { [PassKey]: Pass })

-- Developer products, one per skin: [productId] = skin. Empty until skins exist (plan item 5). Product id 0 is
-- never a valid key.
Monetization.SkinProducts = table.freeze({} :: { [number]: SkinProduct })

-- Cosmetic choices. The first entry of each list is free for everyone; the rest need the pass that unlocks
-- the slot. Aura choices are the Auras module's existing motif styles; "Hero" keeps the hero's own.
Monetization.Choices = table.freeze({
	Aura = { "Hero", "Sunburst", "Ember", "Stone", "Prism", "Cyclone" },
	KoEffect = { "Poof", "Confetti", "Starburst", "PrismShatter" },
} :: { Aura: { string }, KoEffect: { string } })

Monetization.ChoiceNames = table.freeze({
	Hero = "Hero default",
	Sunburst = "Sunburst",
	Ember = "Ember Swirl",
	Stone = "Stone Motes",
	Prism = "Prism Glints",
	Cyclone = "Cyclone",
	Poof = "Sparkle Poof",
	Confetti = "Star Confetti",
	Starburst = "Starburst",
	PrismShatter = "Prism Shatter",
} :: { [string]: string })

-- The type check keeps aura choices in step with Types.Motif.
local _motifCheck: { Types.Motif } = { "Sunburst", "Ember", "Stone", "Prism", "Cyclone" }

return table.freeze(Monetization)
