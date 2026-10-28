--!strict
-- Hero id -> behavior module. Adding a hero: one data module (Shared/Data/Heroes), one behavior module here.
local Api = require(script.Parent.Api)

local behaviors: { [string]: Api.Behavior } = {
	Shield = require(script.Parent.Shield),
	Ember = require(script.Parent.Ember),
	Stone = require(script.Parent.Stone),
	Prism = require(script.Parent.Prism),
	Tenfold = require(script.Parent.Tenfold),
	Talonix = require(script.Parent.Talonix),
	Ferrovane = require(script.Parent.Ferrovane),
	Hexcharge = require(script.Parent.Hexcharge),
	Hopscotch = require(script.Parent.Hopscotch),
}

local Behaviors = {}

function Behaviors.hooks(heroId: string, moveId: string): Api.MoveHooks?
	local behavior = behaviors[heroId]
	return if behavior then behavior.moves[moveId] else nil
end

-- A fighter record is gone for good: every behavior drops what it knew about it (Hexcharge's chips, R067).
function Behaviors.forget(fighter: Api.Fighter)
	for _, behavior in behaviors do
		local forget = behavior.forget
		if forget then
			forget(fighter)
		end
	end
end

return Behaviors
