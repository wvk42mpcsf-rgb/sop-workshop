--!strict
-- Rubblefist behavior. Big Hug / Mountain Toss: the grab hit pulls the target in (data); this adds the toss
-- over his head. Pebble Shield: orbiting pebbles show the shield.
local Api = require(script.Parent.Api)
local ServerFx = require(script.Parent.Parent.Combat.ServerFx)

local behavior: Api.Behavior = {
	moves = {
		["Stone.PebbleShield"] = {
			onStart = function(ctx, fighter)
				ServerFx.pebbles(fighter.root, ctx.glow(fighter), 6)
			end,
		},
		["Stone.BigHug"] = {
			onHit = function(ctx, attacker, victim)
				local behind = -attacker.aim * 30 + Vector3.new(0, 45, 0)
				ctx.lunge(victim, behind, 0.3)
			end,
		},
		["Stone.MountainToss"] = {
			onHit = function(ctx, attacker, victim)
				ctx.lunge(victim, attacker.aim * 70 + Vector3.new(0, 60, 0), 0.35)
			end,
		},
	},
}

return behavior
