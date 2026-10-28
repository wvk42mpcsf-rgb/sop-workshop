--!strict
-- Ferrovane behavior. Full server projectile redirection needs a dedicated status implementation; Field Flip uses Reflect.
local Api=require(script.Parent.Api)
local behavior: Api.Behavior={moves={
 ["Ferrovane.FieldFlip"]={onStart=function(ctx,fighter) ctx.addStatus(fighter,{kind="Reflect",duration=2}) end},
}}
return behavior
