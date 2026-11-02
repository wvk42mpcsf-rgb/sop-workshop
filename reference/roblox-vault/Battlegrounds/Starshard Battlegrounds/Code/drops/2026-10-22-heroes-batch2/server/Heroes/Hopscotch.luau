--!strict
-- Hopscotch movement pulses sell the three-hit rush chain; safe-space blink routing needs a server API.
local Api = require(script.Parent.Api)

local behavior: Api.Behavior = {
    moves = {
        ["Hopscotch.BlinkChain"] = {
            onHit = function(ctx, attacker, _victim, _move, _report)
                ctx.lunge(attacker, attacker.aim * 30, 0.1)
                ctx.glow(attacker)
            end,
        },
        ["Hopscotch.SkySkip"] = { onStart = function(ctx, fighter) ctx.glow(fighter) end },
    },
}

return behavior