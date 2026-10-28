--!strict
-- Jadewind behavior (stable id Tenfold), aligned to the R034 spear/cyclone design.
local Api=require(script.Parent.Api)
local behavior: Api.Behavior={moves={
 ["Tenfold.GustDash"]={onStart=function(ctx,fighter,move) ctx.lunge(fighter,fighter.aim*(move.rush or 20)/0.3,0.3) end},
 ["Tenfold.RisingCyclone"]={onStart=function(ctx,fighter) ctx.lunge(fighter,fighter.aim*10+Vector3.new(0,30,0),0.25) end},
 ["Tenfold.SpiralGale"]={onStart=function(ctx,fighter) ctx.lunge(fighter,Vector3.new(0,26,0),0.4) end},
}}
return behavior

