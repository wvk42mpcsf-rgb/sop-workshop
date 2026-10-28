-- The true-combo cap (Design Doc §3): no guaranteed sequence may exceed 35% outside Surge or 45% in Surge.
local ComboSim = require("../src/shared/Logic/ComboSim")
local Config = require("../src/shared/Config")
local HeroRegistry = require("../src/shared/Data/HeroRegistry")

local cases = {}

for _, hero in HeroRegistry.order do
	cases[`{hero.id}: true combos stay under the normal cap`] = function()
		local result = ComboSim.worst(hero, false)
		print(
			`        {hero.id} normal worst {string.format("%.1f", result.damage)}%: {table.concat(
				result.sequence,
				" > "
			)}`
		)
		assert(
			result.damage <= Config.ComboCap.Normal,
			`{hero.id} has a {result.damage}% true combo: {table.concat(result.sequence, " > ")}`
		)
	end
	cases[`{hero.id}: true combos stay under the Surge cap`] = function()
		local result = ComboSim.worst(hero, true)
		print(
			`        {hero.id} surge worst {string.format("%.1f", result.damage)}%: {table.concat(
				result.sequence,
				" > "
			)}`
		)
		assert(
			result.damage <= Config.ComboCap.Surge,
			`{hero.id} has a {result.damage}% Surge true combo: {table.concat(result.sequence, " > ")}`
		)
	end
end

return cases
