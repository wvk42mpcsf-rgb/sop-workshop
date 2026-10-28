--!strict
-- Talonix behavior hooks. Wall traversal and target-to-target drone routing need validated server APIs.
local Api = require(script.Parent.Api)

local function tag(ctx: Api.Ctx, victim: Api.Fighter)
    ctx.addStatus(victim, { kind = "Mark", duration = 4, value = 0.1 })
end

local behavior: Api.Behavior = {
    moves = {
        ["Talonix.M1.1"] = { onHit = function(ctx, _attacker, victim, _move, _report) tag(ctx, victim) end },
        ["Talonix.M1.2"] = { onHit = function(ctx, _attacker, victim, _move, _report) tag(ctx, victim) end },
        ["Talonix.M1.3"] = { onHit = function(ctx, _attacker, victim, _move, _report) tag(ctx, victim) end },
        ["Talonix.M1.4"] = { onHit = function(ctx, _attacker, victim, _move, _report) tag(ctx, victim) end },
        ["Talonix.Wallrun"] = { onStart = function(ctx, fighter) ctx.glow(fighter) end },
        ["Talonix.DroneSwarmCage"] = { onStart = function(ctx, fighter) ctx.glow(fighter) end },
        ["Talonix.ChainDash"] = { onStart = function(ctx, fighter) ctx.glow(fighter) end },
        ["Talonix.SurgeChain"] = { onStart = function(ctx, fighter) ctx.glow(fighter) end },
    },
}

return behavior