--!strict
-- Jadewind behavior (id Tenfold). Rising Cyclone and Spiral Gale carry Jadewind up on the updraft with the
-- target; Gust Dash, Gale Lance and Orbit Dance are fully data-driven.
local Api = require(script.Parent.Api)

local behavior: Api.Behavior = {
	moves = {
		["Tenfold.RisingCyclone"] = {
			onStart = function(ctx, fighter)
				ctx.lunge(fighter, fighter.aim * 10 + Vector3.new(0, 30, 0), 0.25)
			end,
		},
		["Tenfold.SpiralGale"] = {
			onStart = function(ctx, fighter)
				ctx.lunge(fighter, Vector3.new(0, 26, 0), 0.4)
			end,
		},
	},
}

return behavior
