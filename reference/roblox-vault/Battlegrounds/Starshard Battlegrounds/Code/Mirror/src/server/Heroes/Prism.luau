--!strict
-- Prismshade behavior. Bubble/Dome visuals (the data adds the Shield), Dome also reflects projectiles, and
-- Glass Cage draws the cage around the trapped target.
local Api = require(script.Parent.Api)
local ServerFx = require(script.Parent.Parent.Combat.ServerFx)

local behavior: Api.Behavior = {
	moves = {
		["Prism.Bubble"] = {
			onStart = function(ctx, fighter)
				ServerFx.attachedBubble(fighter.root, 7, ctx.glow(fighter), 4, "PrismBubble")
			end,
		},
		["Prism.Dome"] = {
			onStart = function(ctx, fighter)
				ctx.addStatus(fighter, { kind = "Reflect", duration = 4 })
				ServerFx.attachedBubble(fighter.root, 12, ctx.glow(fighter), 4, "PrismDome")
			end,
		},
		["Prism.GlassCage"] = {
			onHit = function(ctx, _attacker, victim, _move, report)
				ServerFx.cage(victim.root.Position, ctx.glow(victim), math.max(0.5, report.stun))
			end,
		},
	},
}

return behavior
