--!strict
-- Ferrovane behavior. Data-driven rushes provide the single movement burst; a second lunge would double it.
local Api = require(script.Parent.Api)

local behavior: Api.Behavior = {
    moves = {
        ["Ferrovane.SurfPlate"] = { onStart = function(ctx, fighter) ctx.glow(fighter) end },
        ["Ferrovane.SurgeSurf"] = { onStart = function(ctx, fighter) ctx.glow(fighter) end },
    },
}

return behavior