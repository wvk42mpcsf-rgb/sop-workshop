--!strict
-- Hopscotch behavior: server-approved straight rushes only. Teleport/decoy are not implemented by this data drop.
local Api=require(script.Parent.Api)
local behavior: Api.Behavior={moves={
 ["Hopscotch.BlinkStep"]={onStart=function(ctx,fighter,move) ctx.lunge(fighter,fighter.aim*(move.rush or 14)/0.25,0.25) end},
 ["Hopscotch.CometRun"]={onStart=function(ctx,fighter,move) ctx.lunge(fighter,fighter.aim*(move.rush or 20)/0.3,0.3) end},
}}
return behavior
