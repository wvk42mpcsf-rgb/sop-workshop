--!strict
-- Hexcharge hooks add presentation only; the move selfStatus is already applied by CombatService.
-- Sticky attachment and second-press detonation need a dedicated server charge service.
local Api = require(script.Parent.Api)

local behavior: Api.Behavior = {
    moves = {
        ["Hexcharge.StickyChip"] = { onStart = function(ctx, fighter) ctx.glow(fighter) end },
        ["Hexcharge.BounceBurst"] = { onStart = function(ctx, fighter) ctx.glow(fighter) end },
        ["Hexcharge.FuseFeint"] = { onStart = function(ctx, fighter) ctx.glow(fighter) end },
        ["Hexcharge.Detonate"] = { onStart = function(ctx, fighter) ctx.glow(fighter) end },
        ["Hexcharge.SurgeSticky"] = { onStart = function(ctx, fighter) ctx.glow(fighter) end },
    },
}

return behavior