--!strict
-- Shieldwright behavior. Rally Stance: the data adds a Counter; this also reflects projectiles while braced.
-- Unbroken: a golden bubble shows the 85% armor.
local Api = require(script.Parent.Api)
local ServerFx = require(script.Parent.Parent.Combat.ServerFx)

local behavior: Api.Behavior = {
	moves = {
		["Shield.RallyStance"] = {
			onStart = function(ctx, fighter)
				ctx.addStatus(fighter, { kind = "Reflect", duration = 1.5 })
				ServerFx.attachedBubble(fighter.root, 7, ctx.glow(fighter), 1.5, "RallyGlow")
			end,
		},
		["Shield.Unbroken"] = {
			onStart = function(ctx, fighter)
				ServerFx.attachedBubble(fighter.root, 7.5, ctx.glow(fighter), 2, "UnbrokenGlow")
			end,
		},
	},
}

return behavior
