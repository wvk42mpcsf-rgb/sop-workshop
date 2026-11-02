--!strict
-- Every playable hero, in character-select order. Adding a hero = add its data module in Data/Heroes/,
-- its behavior module in src/server/Heroes/, and one line here.
local Types = require("./Types")

local Shield = require("./Heroes/Shield")
local Ember = require("./Heroes/Ember")
local Stone = require("./Heroes/Stone")
local Prism = require("./Heroes/Prism")
local Tenfold = require("./Heroes/Tenfold")
local Talonix = require("./Heroes/Talonix")
local Ferrovane = require("./Heroes/Ferrovane")
local Hexcharge = require("./Heroes/Hexcharge")
local Storm = require("./Heroes/Storm")
local Steel = require("./Heroes/Steel")
local Rift = require("./Heroes/Rift")
local Rune = require("./Heroes/Rune")
local Claw = require("./Heroes/Claw")
local Swing = require("./Heroes/Swing")
local Hopscotch = require("./Heroes/Hopscotch")

local order: { Types.Hero } = {
	Shield,
	Ember,
	Stone,
	Prism,
	Tenfold,
	Talonix,
	Ferrovane,
	Hexcharge,
	Hopscotch,
	Storm,
	Steel,
	Rift,
	Rune,
	Claw,
	Swing,
}
local byId: { [string]: Types.Hero } = {}
for _, hero in order do
	byId[hero.id] = hero
end

local HeroRegistry = {}

HeroRegistry.order = table.freeze(order)
HeroRegistry.byId = table.freeze(byId)
HeroRegistry.defaultId = "Shield"
HeroRegistry.starterIds = table.freeze({ "Shield", "Ember", "Stone", "Prism" })

function HeroRegistry.get(id: string): Types.Hero?
	return byId[id]
end

-- Weight -> knockback taken multiplier (Design Doc §4).
HeroRegistry.knockbackTaken = table.freeze({ Light = 1.15, Medium = 1.0, Heavy = 0.85 })

return table.freeze(HeroRegistry)
