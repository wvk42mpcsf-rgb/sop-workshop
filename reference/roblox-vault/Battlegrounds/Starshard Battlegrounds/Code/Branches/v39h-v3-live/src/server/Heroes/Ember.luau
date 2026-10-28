--!strict
-- Cinderstreak behavior. Flare Hover: a small hop; the Hover status makes the owner's client hold altitude
-- (Controllers/Movement) and counts as airborne for Downslams.
local Api = require(script.Parent.Api)

local behavior: Api.Behavior = {
	moves = {
		["Ember.FlareHover"] = {
			onStart = function(ctx, fighter)
				ctx.lunge(fighter, Vector3.new(0, 34, 0), 0.25)
			end,
		},
		["Ember.CometDive"] = {
			onStart = function(ctx, fighter)
				-- Short forward dive so the burst lands just ahead.
				ctx.lunge(fighter, fighter.aim * 40 + Vector3.new(0, 8, 0), 0.3)
			end,
		},
	},
}

return behavior
