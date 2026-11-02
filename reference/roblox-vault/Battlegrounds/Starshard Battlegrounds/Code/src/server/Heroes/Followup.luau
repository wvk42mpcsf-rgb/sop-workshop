--!strict
-- Shared move hooks for the follow-up heroes. Movement vectors and timings are server-selected.
local Api=require(script.Parent.Api)
local behavior: Api.Behavior={moves={
 ["Storm.ThunderHop"]={onStart=function(ctx,fighter) ctx.lunge(fighter,Vector3.new(0,34,0),0.3) end},
 ["Hopscotch.BlinkStep"]={onStart=function(ctx,fighter,move) ctx.lunge(fighter,fighter.aim*(move.rush or 14)/0.25,0.25) end},
 ["Hopscotch.CometRun"]={onStart=function(ctx,fighter,move) ctx.lunge(fighter,fighter.aim*(move.rush or 20)/0.3,0.3) end},
 ["Ferrovane.FieldFlip"]={onStart=function(ctx,fighter) ctx.addStatus(fighter,{kind="Reflect",duration=2}) end},
}}
return behavior
